"""Install verified Linux releases and register the versioned tools with Rokit."""

import fcntl
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
import tomllib
import zipfile


def sha256(path):
    with path.open("rb") as source:
        return hashlib.file_digest(source, "sha256").hexdigest()


def download_archive(repository, release, downloads):
    asset = release["asset"]
    digest = release["sha256"]
    archive = downloads / f"{digest}-{asset}"
    if archive.is_file() and sha256(archive) == digest:
        return archive

    url = f"https://github.com/{repository}/releases/download/{release['tag']}/{asset}"
    with tempfile.TemporaryDirectory(dir=downloads) as temp:
        incoming = Path(temp) / asset
        print(f"Downloading {repository} {release['tag']} ({asset})", flush=True)
        subprocess.run(
            ["curl", "--fail", "--silent", "--show-error", "--location",
             "--proto", "=https", "--proto-redir", "=https",
             "--retry", "2", "--connect-timeout", "15", "--max-time", "120",
             "--output", incoming, url],
            check=True,
        )
        if sha256(incoming) != digest:
            raise SystemExit(f"SHA-256 mismatch for {url}")
        incoming.replace(archive)
    return archive


def write_file(destination, contents, mode):
    destination.parent.mkdir(parents=True, exist_ok=True)
    if destination.is_file() and destination.read_bytes() == contents:
        destination.chmod(mode)
        return

    with tempfile.TemporaryDirectory(dir=destination.parent) as temp:
        incoming = Path(temp) / destination.name
        incoming.write_bytes(contents)
        incoming.chmod(mode)
        incoming.replace(destination)


def install_binary(archive, name, destination):
    with zipfile.ZipFile(archive) as release:
        members = [item for item in release.infolist()
                   if not item.is_dir() and Path(item.filename).name == name]
        if len(members) != 1:
            raise SystemExit(f"Expected one {name} executable in {archive.name}")
        write_file(destination, release.read(members[0]), 0o755)


def main():
    releases = tomllib.loads(Path("scripts/releases.toml").read_text())
    specs = tomllib.loads(Path("rokit.toml").read_text())["tools"]
    toolchain = Path(".toolchain")
    downloads = toolchain / "downloads"
    downloads.mkdir(parents=True, exist_ok=True)
    rokit_root = Path(os.environ["ROKIT_ROOT"])

    with (toolchain / "install.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        for name in ("rokit", "luau"):
            release = releases[name]
            archive = download_archive(release["repository"], release, downloads)
            if name == "rokit":
                install_binary(archive, name, rokit_root / "bin" / name)
            else:
                for executable in ("luau", "luau-analyze"):
                    install_binary(archive, executable, toolchain / "bin" / executable)
                print(f"Luau {release['tag']} verified by release SHA-256", flush=True)

        # Rokit v1.2.0 reads these paths and this cache in its project-local ROKIT_ROOT.
        # Seed them from verified archives so Rokit can resolve pins without the GitHub API.
        storage = rokit_root / "tool-storage"
        for name, spec in specs.items():
            repository, version = spec.split("@")
            release = releases[name]
            if release["tag"].removeprefix("v") != version:
                raise SystemExit(f"Version mismatch for {name} in rokit.toml and releases.toml")
            if repository.rsplit("/", 1)[-1].lower() != name:
                raise SystemExit(f"Expected {name} to match its release repository name")
            archive = download_archive(repository, release, downloads)
            install_binary(archive, name, storage / repository.lower() / version / name)

        cache = {
            "installed": list(specs.values()),
            "trusted": [spec.split("@")[0] for spec in specs.values()],
        }
        write_file(storage / "cache.json", json.dumps(cache).encode(), 0o600)
        subprocess.run([rokit_root / "bin/rokit", "install"], check=True)


if __name__ == "__main__":
    main()

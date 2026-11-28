"""Upload reviewed market assets to the experience owner and resolve real mesh IDs."""
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import struct
import subprocess
import tempfile
import time
from urllib.parse import urlsplit

spec = importlib.util.spec_from_file_location("publisher", Path(__file__).with_name("publish-private.py"))
publisher = importlib.util.module_from_spec(spec)
spec.loader.exec_module(publisher)
ROOT = Path("art/library")
CHECKPOINT = Path("build/import-state.json")
MODELS = {"garden-willow", "wine-birch", "market-bench", "rose-briar", "coastal-schist",
          "palmette-fountain", "vesper-lantern"}


def save(path, data):
    temp = path.with_suffix(".tmp")
    temp.write_text(json.dumps(data, indent=2) + "\n")
    temp.replace(path)


def sources():
    return [entry for entry in json.loads((ROOT / "catalog.json").read_text())["assets"]
            if entry["file"].endswith(".png") or Path(entry["file"]).stem in MODELS]


def geometry(entry):
    data = (ROOT / entry["file"]).read_bytes()
    length = struct.unpack_from("<I", data, 12)[0]
    positions = json.loads(data[20:20 + length])["accessors"][0]
    return {"size": [(hi - lo) / .28 for lo, hi in zip(positions["min"], positions["max"])],
            "foliage": entry["atlas"].endswith("foliage-atlas.png")}


def asset_id(key, owner, entry, state):
    path = ROOT / entry["file"]
    is_model = path.suffix == ".glb"
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    if digest != entry["sha256"]:
        raise ValueError("Source checksum changed")
    record = state["uploads"].setdefault(digest, {})
    if "id" in record and re.fullmatch(r"[1-9]\d*", record["id"]):
        return record["id"]
    if "operation" not in record:
        request = {"assetType": "Model" if is_model else "Image", "displayName": "Darling Kingdom " + path.stem,
                   "description": "Private market art " + digest[:12], "creationContext": {"creator": owner, "expectedPrice": 0}}
        mime = "model/gltf-binary" if is_model else "image/png"
        result = publisher.request(key, "/assets/v1/assets", "--form-string", "request=" + json.dumps(request),
                                   "--form", f'fileContent=@"{path}";type={mime}')
        record["operation"] = result.get("path")
        save(CHECKPOINT, state)
    operation = record["operation"]
    if not isinstance(operation, str) or not re.fullmatch(r"operations/[a-zA-Z0-9_-]+", operation):
        raise ValueError("Invalid operation reference")
    for _ in range(90):
        result = publisher.request(key, "/assets/v1/" + operation)
        if result.get("done"):
            if "error" in result:
                del state["uploads"][digest]
                save(CHECKPOINT, state)
                raise ValueError("Asset import rejected for " + path.name)
            match = re.fullmatch(r"assets/([1-9]\d*)", result.get("response", {}).get("path", ""))
            if not match:
                raise ValueError("Missing confirmed asset ID for " + path.name)
            record["id"] = match[1]
            save(CHECKPOINT, state)
            return match[1]
        time.sleep(4)
    raise ValueError("Import pending. Resume using this run's checkpoint.")


def extract_mesh(key, model):
    reply = publisher.request(key, "/asset-delivery-api/v1/assetId/" + model)
    url = reply.get("location", "")
    parsed = urlsplit(url)
    if parsed.scheme != "https" or not (parsed.hostname or "").endswith(".rbxcdn.com") or parsed.username or parsed.password:
        raise ValueError("Roblox did not return an approved delivery host. Check asset moderation and read access.")
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp, "import.rbxm")
        download = subprocess.run(["curl", "--disable", "--silent", "--fail", "--proto", "=https", "--max-time", "90",
                        "--compressed", "--max-filesize", "20971520", "--output", str(path), url], check=False,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if download.returncode or not path.is_file() or not path.stat().st_size:
            raise ValueError("Model download failed")
        header = path.read_bytes()[:20]
        if header.startswith(b"<roblox!"):
            file_format = "Roblox binary"
        elif header.lstrip().startswith((b"<?xml", b"<roblox")):
            file_format = "Roblox XML"
        elif header.startswith(b"\x1f\x8b"):
            file_format = "gzip"
        elif header.startswith(b"PK"):
            file_format = "ZIP"
        else:
            file_format = "unknown (prefix " + header[:8].hex() + ")"
        print("Downloaded imported model format:", file_format, flush=True)
        attempts = [
            ["lune", "run", "scripts/extract-market-mesh.luau", str(path)],
            ["python3", "scripts/read-roblox-mesh.py", str(path)],
        ]
        for command in attempts:
            result = subprocess.run(command, text=True, capture_output=True, check=False)
            if result.returncode == 0:
                descriptor = json.loads(result.stdout.strip())
                if not re.fullmatch(r"[1-9]\d*", descriptor["meshId"]):
                    raise ValueError("Invalid mesh ID inside model")
                return descriptor
        raise ValueError("Imported Roblox model could not be inspected with either model reader "
                         f"(format: {file_format}). Preserve the import checkpoint.")


def main():
    key = os.environ.pop("ROBLOX_ASSET_IMPORT_KEY", "")
    kind, identity = os.getenv("ROBLOX_CREATOR_TYPE"), os.getenv("ROBLOX_CREATOR_ID", "")
    if not re.fullmatch(r"[!-~]+", key) or kind not in ("user", "group") or not re.fullmatch(r"[1-9]\d*", identity):
        raise ValueError("Configure ROBLOX_ASSET_IMPORT_KEY, ROBLOX_CREATOR_TYPE and ROBLOX_CREATOR_ID.")
    owner = {kind + "Id": identity}
    CHECKPOINT.parent.mkdir(exist_ok=True)
    state = json.loads(CHECKPOINT.read_text()) if CHECKPOINT.exists() else {"owner": owner, "uploads": {}}
    if state["owner"] != owner:
        raise ValueError("Checkpoint belongs to another creator")
    bindings = {"models": {}, "images": {}}
    pending = []
    for entry in sources():
        path = Path(entry["file"])
        print("Preparing", path.name, flush=True)
        asset = asset_id(key, owner, entry, state)
        metadata = publisher.request(key, "/assets/v1/assets/" + asset)
        expected_type = "Image" if path.suffix == ".png" else "Model"
        if metadata.get("assetType") != expected_type or metadata.get("path") != "assets/" + asset:
            raise ValueError(f"{path.name} resolved to a different Roblox asset.")
        if metadata.get("creationContext", {}).get("creator", {}).get(kind + "Id") != identity:
            raise ValueError(f"{path.name} is not owned by the configured Roblox creator.")
        status = (metadata.get("moderationResult") or {}).get("moderationState")
        if status == "Rejected":
            raise ValueError(f"{path.name} was rejected by Roblox. Review it in Creator Dashboard.")
        if status != "Approved":
            print(f"{path.name} awaits moderation.", flush=True)
            pending.append(path.name)
            continue
        if path.suffix == ".png":
            bindings["images"][path.stem] = asset
        else:
            record = state["uploads"][entry["sha256"]]
            if "descriptor" not in record:
                record["descriptor"] = extract_mesh(key, asset)
                if record["descriptor"]["meshId"] == asset:
                    raise ValueError(f"{path.name} resolved to its Model package ID instead of a MeshPart ID.")
                save(CHECKPOINT, state)
            bindings["models"][path.stem] = dict(geometry(entry), modelId=asset, **record["descriptor"])
    if pending:
        raise ValueError("Resume this run after moderation: " + ", ".join(pending))
    save(Path("build/market-bindings.json"), bindings)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, publisher.PublishError) as exc:
        raise SystemExit(str(exc)) from None

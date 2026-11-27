"""Publish the validated build to a private Roblox start place using Open Cloud."""

import json
import os
from pathlib import Path
import re
import subprocess
import time

API = "https://apis.roblox.com"
PLACE_FILE = Path("build/First-Roblox-Game.rbxl")


class PublishError(Exception):
    pass


def request(key, path, *options):
    # Supply the key through stdin so it stays out of the command line. Disable
    # curl config files and redirects, and omit raw response bodies and stderr.
    result = subprocess.run(
        ["curl", "--disable", "--silent", "--proto", "=https",
         "--connect-timeout", "10", "--max-time", "60", "--header", "@-",
         "--write-out", "\n%{http_code}", *options, f"{API}{path}"],
        input=f"x-api-key: {key}\n".encode(),
        capture_output=True,
        check=False,
    )
    if result.returncode:
        raise PublishError(f"Roblox request failed (curl exit {result.returncode}).")
    body, _, status = result.stdout.rpartition(b"\n")
    if not re.fullmatch(rb"[1-5][0-9]{2}", status):
        raise PublishError("Roblox request did not return an HTTP status.")
    if not status.startswith(b"2"):
        hint = {
            b"401": " Check whether the API key is active and unexpired.",
            b"403": " Check the key's experience, publish permission, and IP restrictions.",
            b"404": " Check the configured experience and start-place IDs.",
            b"429": " Roblox rate-limited the request.",
        }.get(status, "")
        raise PublishError(f"Roblox returned HTTP {status.decode('ascii')}.{hint}")
    try:
        data = json.loads(body)
    except ValueError:
        raise PublishError("Roblox returned invalid JSON.") from None
    if not isinstance(data, dict):
        raise PublishError("Roblox returned an unexpected response.")
    return data


def publish(key, universe, place, place_file):
    universe_data = request(key, f"/cloud/v2/universes/{universe}")
    if universe_data.get("visibility") != "PRIVATE":
        raise PublishError("The target experience must report PRIVATE visibility. Check Manage Audience in Creator Dashboard.")
    if universe_data.get("rootPlace") != f"universes/{universe}/places/{place}":
        raise PublishError("ROBLOX_PLACE_ID must be the start place of ROBLOX_UNIVERSE_ID.")
    if universe_data.get("mobileEnabled") is not True:
        raise PublishError("The target experience must have phone support enabled in Creator Dashboard.")

    payload = json.dumps({"assetId": int(place), "assetType": "Place", "published": True})
    try:
        accepted = request(
            key, f"/assets/v1/assets/{place}", "--request", "PATCH",
            "--form-string", f"request={payload}",
            "--form", f'fileContent=@"{place_file}";type=application/octet-stream',
        )
    except PublishError as error:
        raise PublishError(f"{error} Check Roblox version history before retrying the upload.") from None
    operation = accepted.get("path")
    if not isinstance(operation, str) or not re.fullmatch(r"operations/[A-Za-z0-9_-]+", operation):
        raise PublishError("Roblox did not return a valid operation ID. Check version history before retrying.")
    print(f"Roblox accepted the upload. Checking {operation}.", flush=True)

    deadline = time.monotonic() + 240
    while time.monotonic() < deadline:
        try:
            state = request(key, f"/assets/v1/{operation}")
        except PublishError as error:
            raise PublishError(f"{error} Upload was accepted. Check Roblox version history before retrying.") from None
        if state.get("done") is True:
            if "error" in state:
                error = state["error"]
                code = error.get("code") if isinstance(error, dict) else None
                detail = f" (code {code})" if type(code) is int else ""
                raise PublishError(f"Roblox rejected the publish operation{detail}. See Creator Dashboard for details.")
            result = state.get("response")
            if not isinstance(result, dict) or result.get("path") != f"assets/{place}" or result.get("isPublished") is not True:
                raise PublishError("Roblox did not confirm publication of the requested start place.")
            revision = result.get("revisionId")
            if not isinstance(revision, str) or not re.fullmatch(r"[0-9]+", revision):
                raise PublishError("Roblox marked the place published but returned an unexpected revision ID. Check version history.")
            return revision
        time.sleep(5)
    raise PublishError("Timed out waiting for Roblox. Check the start place's version history before retrying.")


def main():
    key = os.environ.pop("ROBLOX_OPEN_CLOUD_API_KEY", "")
    if not re.fullmatch(r"[!-~]+", key):
        raise PublishError("Set the ROBLOX_OPEN_CLOUD_API_KEY secret in the roblox-private-test GitHub environment.")
    universe = os.environ.get("ROBLOX_UNIVERSE_ID", "")
    place = os.environ.get("ROBLOX_PLACE_ID", "")
    if not all(re.fullmatch(r"[1-9][0-9]{0,18}", value) for value in (universe, place)):
        raise PublishError("Set ROBLOX_UNIVERSE_ID and ROBLOX_PLACE_ID to the numeric IDs from Creator Dashboard.")
    if not PLACE_FILE.is_file() or PLACE_FILE.stat().st_size == 0:
        raise PublishError("Run scripts/build.sh to produce the validated Roblox place first.")

    revision = publish(key, universe, place, PLACE_FILE)
    message = f"Published private place {place}, version {revision}."
    print(message)
    if summary := os.environ.get("GITHUB_STEP_SUMMARY"):
        with Path(summary).open("a", encoding="utf-8") as output:
            output.write(f"{message}\n\n[Open on Roblox](https://www.roblox.com/games/{place})\n")


if __name__ == "__main__":
    try:
        main()
    except PublishError as error:
        raise SystemExit(str(error)) from None

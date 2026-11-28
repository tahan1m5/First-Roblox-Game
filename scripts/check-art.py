"""Validate the static, single-material GLB profile used by the staged art library."""

import hashlib
import json
import math
from pathlib import Path
import struct
import sys

LIBRARY = Path(__file__).resolve().parents[1] / "art/library"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def png_size(raw):
    require(raw.startswith(b"\x89PNG\r\n\x1a\n") and raw[12:16] == b"IHDR", "expected PNG")
    return struct.unpack_from(">II", raw, 16)


def check_mesh(raw, entry):
    magic, version, length, json_length, tag = struct.unpack_from("<4sIIII", raw)
    require((magic, version, length, tag) == (b"glTF", 2, len(raw), 0x4E4F534A), "invalid GLB header")
    doc = json.loads(raw[20:20 + json_length])
    size, tag = struct.unpack_from("<II", raw, 20 + json_length)
    binary = memoryview(raw)[28 + json_length:]
    require(size == len(binary) and tag == 0x004E4942, "expected one embedded binary chunk")
    require(set(doc) == set("asset scene scenes nodes meshes materials textures images accessors bufferViews buffers".split()),
            "unexpected scene data, animation, extensions or external components")
    require(doc["asset"] == {"version": "2.0"} and doc["scene"] == 0 and doc["scenes"] == [{"nodes": [0]}],
            "unexpected scene metadata")
    require(doc["nodes"] == [{"mesh": 0, "name": Path(entry["file"]).stem}], "expected one static mesh node")
    require(len(doc["meshes"]) == 1 and len(doc["meshes"][0]["primitives"]) == 1, "expected one draw primitive")
    primitive = doc["meshes"][0]["primitives"][0]
    require(primitive == {"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, "indices": 3, "material": 0},
            "unsupported mesh attributes")
    require(len(doc["buffers"]) == 1 and set(doc["buffers"][0]) == {"byteLength"}, "external buffer")
    used_bytes = doc["buffers"][0]["byteLength"]
    require(0 <= size - used_bytes <= 3, "invalid buffer length")
    require(len(doc["bufferViews"]) == 5 and len(doc["accessors"]) == 4, "unexpected data in mesh")
    chunks = []
    for view in doc["bufferViews"]:
        require(set(view) == {"buffer", "byteOffset", "byteLength"} and view["buffer"] == 0, "unsupported view")
        start, count = view["byteOffset"], view["byteLength"]
        require(start >= 0 and count > 0 and start + count <= used_bytes, "view outside buffer")
        chunks.append(binary[start:start + count])

    counts = []
    for i, (fmt, component, kind) in enumerate([("<3f", 5126, "VEC3"), ("<3f", 5126, "VEC3"),
                                              ("<2f", 5126, "VEC2"), ("<H", 5123, "SCALAR")]):
        accessor = doc["accessors"][i]
        require(accessor["bufferView"] == i and accessor["componentType"] == component and accessor["type"] == kind,
                "unexpected accessor")
        count = accessor["count"]
        require(len(chunks[i]) == count * struct.calcsize(fmt) and count > 0, "invalid geometry count")
        counts.append(count)
    require(counts[0] == counts[1] == counts[2], "vertex streams differ")
    require(counts[3] % 3 == 0 and counts[3] // 3 == entry["triangles"] <= 4500, "triangle budget or catalog mismatch")
    require(max(v for v, in struct.iter_unpack("<H", chunks[3])) < counts[0], "index outside mesh")
    heights = []
    for xyz in struct.iter_unpack("<3f", chunks[0]):
        require(all(math.isfinite(v) for v in xyz), "non-finite vertex")
        heights.append(xyz[1])
    require(abs(min(heights)) < 1e-4 and abs(max(heights) / .28 - entry["heightStuds"]) < .01,
            "ground pivot or intended physical scale differs")
    require(doc["textures"] == [{"source": 0}] and doc["images"] == [{"bufferView": 4, "mimeType": "image/png"}],
            "expected one embedded PNG and no external dependencies")
    atlas = entry["atlas"]
    require(atlas in {"materials/kingdom-palette.png", "materials/foliage-atlas.png"}, "unknown atlas")
    require(chunks[4] == (LIBRARY / atlas).read_bytes(), "embedded palette differs from vetted source")
    material, = doc["materials"]
    require(material["pbrMetallicRoughness"] == {
        "baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": .82
    }, "unexpected appearance channels")
    foliage = atlas.endswith("/foliage-atlas.png")
    fields = {"name", "pbrMetallicRoughness"} | ({"alphaMode", "doubleSided", "alphaCutoff"} if foliage else set())
    require(set(material) == fields, "unexpected material settings")
    if foliage:
        require(material["alphaMode"] == "MASK" and material["doubleSided"] and material["alphaCutoff"] == .5,
                "foliage requires two-sided cutouts")


def main():
    entries = json.loads((LIBRARY / "catalog.json").read_text())["assets"]
    names = [entry["file"] for entry in entries]
    files = {str(p.relative_to(LIBRARY)) for p in LIBRARY.rglob("*") if p.is_file() and p != LIBRARY / "catalog.json"}
    require(len(set(names)) == len(names) and set(names) == files, "catalog does not match the library")
    for entry in entries:
        name = entry["file"]
        try:
            path = LIBRARY / name
            require(not path.is_symlink() and path.resolve().is_relative_to(LIBRARY), "invalid library path")
            require(path.stat().st_size <= 2_000_000, "staged asset exceeds file budget")
            raw = path.read_bytes()
            require(hashlib.sha256(raw).hexdigest() == entry["sha256"], "reviewed file hash differs")
            if entry["license"] != "Project original":
                require(all(entry.get(k) for k in ("creator", "source", "licenseEvidence", "upstreamSha256")),
                        "incomplete source record")
            if path.suffix == ".glb":
                check_mesh(raw, entry)
            elif path.suffix == ".png":
                dimensions = png_size(raw)
                require(list(dimensions) == entry["dimensions"] and max(dimensions) <= 512, "texture dimensions differ")
            else:
                raise ValueError("unsupported library file")
        except (KeyError, ValueError, IndexError, StopIteration, struct.error) as exc:
            raise SystemExit(f"{name}: {exc}") from exc
    print(f"Verified {len(entries)} source assets and their recorded budgets.")


if __name__ == "__main__":
    try:
        main()
    except ValueError as exc:
        sys.exit(str(exc))

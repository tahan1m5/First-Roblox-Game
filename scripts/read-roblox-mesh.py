"""Read a single imported mesh reference from Roblox's binary or XML model data.

This narrow reader does not instantiate the downloaded package or execute scripts.
"""

import gzip
import json
from pathlib import Path
import re
import struct
import sys
from xml.etree import ElementTree

MAGIC = b"<roblox!\x89\xff\r\n\x1a\n"
URI = re.compile(rb"(?:rbxassetid://|https?://www\.roblox\.com/asset/\?id=)([1-9][0-9]*)")


def decompress(data, expected):
    out = bytearray()
    index = 0
    while index < len(data):
        token = data[index]
        index += 1
        literal = token >> 4
        if literal == 15:
            while data[index] == 255:
                literal += 255
                index += 1
            literal += data[index]
            index += 1
        out.extend(data[index:index + literal])
        index += literal
        if index == len(data):
            break
        distance = int.from_bytes(data[index:index + 2], "little")
        index += 2
        if not 0 < distance <= len(out):
            raise ValueError("Invalid compressed model")
        length = (token & 15) + 4
        if length == 19:
            while data[index] == 255:
                length += 255
                index += 1
            length += data[index]
            index += 1
        for _ in range(length):
            out.append(out[-distance])
        if len(out) > 20_000_000:
            raise ValueError("Model exceeds inspection limit")
    if len(out) != expected:
        raise ValueError("Model chunk length mismatch")
    return bytes(out)


def chunks(raw):
    if not raw.startswith(MAGIC):
        raise ValueError("Downloaded file is not a Roblox binary model")
    offset = 32
    while offset + 16 <= len(raw):
        name = raw[offset:offset + 4]
        compressed, expected, _ = struct.unpack_from("<III", raw, offset + 4)
        offset += 16
        length = compressed or expected
        block = raw[offset:offset + length]
        if len(block) != length or length > 20_000_000:
            raise ValueError("Incomplete model chunk")
        offset += length
        yield name, decompress(block, expected) if compressed else block
        if name == b"END\x00":
            return
    raise ValueError("Downloaded model has no END chunk")


def vector(data):
    if len(data) != 12:
        raise ValueError("Expected one mesh vector")
    result = []
    for start in (0, 4, 8):
        value = int.from_bytes(data[start:start + 4], "big")
        bits = (value >> 1) | ((value & 1) << 31)
        result.append(struct.unpack("<f", struct.pack("<I", bits))[0])
    if min(result) <= 0:
        raise ValueError("Invalid mesh dimensions")
    return result


def binary_model(raw):
    mesh_classes = set()
    properties = {}
    for name, block in chunks(raw):
        if name == b"INST":
            class_id, length = struct.unpack_from("<II", block)
            klass = block[8:8 + length].decode("utf-8")
            count = struct.unpack_from("<I", block, 9 + length)[0]
            if klass == "MeshPart":
                if count != 1 or mesh_classes:
                    raise ValueError("Expected one MeshPart in the imported model")
                mesh_classes.add(class_id)
            if klass.endswith("Script"):
                raise ValueError("Imported package contains a script")
        elif name == b"PROP":
            class_id, length = struct.unpack_from("<II", block)
            if class_id in mesh_classes:
                key = block[8:8 + length].decode("utf-8")
                properties[key] = (block[8 + length], block[9 + length:])
    if len(mesh_classes) != 1:
        raise ValueError("Imported package has no MeshPart")
    links = [match.group(1).decode() for key, (_, data) in properties.items()
             if key in ("MeshContent", "MeshId") for match in URI.finditer(data)]
    if len(set(links)) != 1:
        raise ValueError("Expected one explicit Roblox mesh ID")
    size = properties.get("size", properties.get("Size"))
    initial = properties.get("InitialSize")
    if "CFrame" in properties:
        raise ValueError("Imported mesh has an orientation requiring Roblox model inspection")
    if not size or not initial or size[0] != 14 or initial[0] != 14:
        raise ValueError("Imported mesh dimensions are missing")
    return {"meshId": links[0], "nativeSize": vector(size[1]),
            "initial": vector(initial[1]), "orientation": [1, 0, 0, 0, 1, 0, 0, 0, 1]}


def xml_model(raw):
    root = ElementTree.fromstring(raw)
    for item in root.iter("Item"):
        if item.get("class", "").endswith("Script"):
            raise ValueError("Imported package contains a script")
    meshes = [item for item in root.iter("Item") if item.get("class") == "MeshPart"]
    if len(meshes) != 1:
        raise ValueError("Expected one MeshPart in the imported model")
    properties = meshes[0].find("Properties")
    values = {node.get("name"): node for node in properties}
    links = [m.group(1).decode() for key in ("MeshContent", "MeshId")
             if key in values for m in URI.finditer(ElementTree.tostring(values[key]))]
    if len(set(links)) != 1:
        raise ValueError("Expected one explicit Roblox mesh ID")
    def get_vector(key):
        node = values.get(key)
        if node is None:
            raise ValueError("Missing " + key)
        return [float(node.findtext(axis)) for axis in "XYZ"]
    return {"meshId": links[0], "nativeSize": get_vector("size" if "size" in values else "Size"),
            "initial": get_vector("InitialSize"), "orientation": [1, 0, 0, 0, 1, 0, 0, 0, 1]}


def read(path):
    raw = Path(path).read_bytes()
    if len(raw) > 20_000_000:
        raise ValueError("Model exceeds inspection limit")
    if raw.startswith(b"\x1f\x8b"):
        raw = gzip.decompress(raw)
    if raw.startswith(MAGIC):
        return binary_model(raw)
    if raw.startswith(b"\xef\xbb\xbf"):
        raw = raw[3:]
    if raw.lstrip().startswith((b"<roblox ", b"<?xml")):
        return xml_model(raw)
    raise ValueError("Downloaded asset is neither Roblox binary nor XML model")


if __name__ == "__main__":
    try:
        print(json.dumps(read(sys.argv[1])))
    except (ValueError, IndexError, KeyError, struct.error, ElementTree.ParseError) as exc:
        raise SystemExit(str(exc)) from None

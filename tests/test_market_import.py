import importlib.util
import gzip
import json
import subprocess
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("market", "scripts/prepare-market.py")
market = importlib.util.module_from_spec(spec)
spec.loader.exec_module(market)


class MarketImport(unittest.TestCase):
    def test_resume_after_accepted_operation(self):
        responses = [{"path": "operations/one"}, {"done": True, "response": {"path": "assets/123"}}]
        state = {"uploads": {}}
        source = market.sources()[0]
        with tempfile.TemporaryDirectory() as tmp, patch.object(market, "CHECKPOINT", Path(tmp, "state.json")), \
                patch.object(market.publisher, "request", side_effect=responses) as request:
            self.assertEqual(market.asset_id("test", {"userId": "1"}, source, state), "123")
            self.assertEqual(market.asset_id("test", {"userId": "1"}, source, json.loads(market.CHECKPOINT.read_text())), "123")
            self.assertEqual(request.call_count, 2)

    def test_extracts_native_mesh_from_serialized_package(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp, "sample.project.json")
            model = Path(tmp, "sample.rbxm")
            project.write_text(json.dumps({"name": "Package", "tree": {"$className": "Model",
                "Imported": {"$className": "MeshPart", "$properties": {
                    "MeshId": "rbxassetid://789", "InitialSize": [1, 2, 3], "Size": [2, 4, 6]}}}}))
            subprocess.run(["rojo", "build", str(project), "--output", str(model)], check=True, capture_output=True)
            descriptor = json.loads(subprocess.check_output(["lune", "run", "scripts/extract-market-mesh.luau",
                                                             str(model)], text=True))
            self.assertEqual(descriptor["meshId"], "789")
            self.assertEqual(descriptor["initial"], [1, 2, 3])
            self.assertEqual(descriptor["nativeSize"], [2, 4, 6])
            self.assertEqual(descriptor["orientation"], [1,0,0,0,1,0,0,0,1])
            import importlib.util
            spec = importlib.util.spec_from_file_location("model_reader", "scripts/read-roblox-mesh.py")
            reader = importlib.util.module_from_spec(spec)
            spec.loader.exec_module(reader)
            self.assertEqual(reader.read(model), descriptor)
            packed = Path(tmp, "sample.gz")
            packed.write_bytes(gzip.compress(model.read_bytes()))
            self.assertEqual(reader.read(packed), descriptor)

    def test_external_download_host_rejected(self):
        with patch.object(market.publisher, "request", return_value={"location": "https://untrusted.example/asset"}):
            with self.assertRaises(ValueError):
                market.extract_mesh("test", "123")


def fixture():
    # Offline IDs for a temporary test place only. Release inputs come from Open Cloud.
    data = {"images": {}, "models": {}}
    for index, entry in enumerate(market.sources(), 1):
        p = Path(entry["file"])
        if p.suffix == ".png":
            data["images"][p.stem] = str(index)
        else:
            geom = market.geometry(entry)
            data["models"][p.stem] = dict(geom, meshId=str(index), nativeSize=geom["size"],
                                          initial=geom["size"], orientation=[1,0,0,0,1,0,0,0,1])
    return data


if __name__ == "__main__":
    import sys
    Path(sys.argv[1]).write_text(json.dumps(fixture()))

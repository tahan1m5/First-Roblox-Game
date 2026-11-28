"""Exercise the reviewed-model boundary with a real Rojo-serialized binary."""

import json
from pathlib import Path
import subprocess
import tempfile
import unittest


class ArtIntake(unittest.TestCase):
    def inspect(self, extra=None):
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp, "review.project.json")
            tree = {
                "$className": "Model",
                "Specimen": {
                    "$className": "MeshPart",
                    "$properties": {
                        "Anchored": True, "CanCollide": False, "CanTouch": False,
                        "MeshId": "rbxassetid://12345", "TextureID": "rbxassetid://67890",
                    },
                },
            }
            tree["Specimen"].update(extra or {})
            project.write_text(json.dumps({"name": "StaticReviewFixture", "tree": tree}))
            model = Path(tmp, "fixture.rbxm")
            subprocess.run(["rojo", "build", str(project), "--output", str(model)], check=True, capture_output=True)
            return subprocess.run(["lune", "run", "scripts/inspect-art-model.luau", str(model)],
                                  text=True, capture_output=True)

    def test_serialized_mesh_and_external_ids(self):
        result = self.inspect()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("MeshContent = 12345", result.stdout)
        self.assertIn("TextureContent = 67890", result.stdout)

    def test_nested_script_is_rejected(self):
        result = self.inspect({"Unexpected": {"$className": "ModuleScript"}})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("contains ModuleScript", result.stderr + result.stdout)

    def test_unused_component_is_rejected(self):
        result = self.inspect({"Unused": {"$className": "ParticleEmitter"}})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("contains ParticleEmitter", result.stderr + result.stdout)

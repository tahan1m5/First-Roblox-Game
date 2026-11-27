"""Exercise the deployment contract without network access or credentials."""

import importlib.util
import json
from pathlib import Path
import subprocess
import unittest
from unittest.mock import patch

script = Path(__file__).resolve().parents[1] / "scripts/publish-private.py"
spec = importlib.util.spec_from_file_location("publish_private", script)
publisher = importlib.util.module_from_spec(spec)
spec.loader.exec_module(publisher)

PRIVATE_UNIVERSE = {
    "visibility": "PRIVATE",
    "rootPlace": "universes/123/places/456",
    "mobileEnabled": True,
}
ACCEPTED = {"path": "operations/test-operation"}
PUBLISHED = {
    "done": True,
    "response": {"path": "assets/456", "revisionId": "7", "isPublished": True},
}


class PublishPrivateTests(unittest.TestCase):
    def test_checks_target_uploads_binary_and_polls_until_published(self):
        with (
            patch.object(publisher, "request", side_effect=[
                PRIVATE_UNIVERSE, ACCEPTED, {"done": False}, PUBLISHED,
            ]) as request,
            patch.object(publisher.time, "sleep"),
        ):
            revision = publisher.publish("fake-key", "123", "456", publisher.PLACE_FILE)

        self.assertEqual(revision, "7")
        first, upload, pending, completed = [call.args for call in request.call_args_list]
        self.assertEqual(first[1], "/cloud/v2/universes/123")
        self.assertEqual(upload[1:5], ("/assets/v1/assets/456", "--request", "PATCH", "--form-string"))
        self.assertEqual(json.loads(upload[5].removeprefix("request=")), {
            "assetId": 456, "assetType": "Place", "published": True,
        })
        self.assertTrue(upload[-1].endswith('First-Roblox-Game.rbxl";type=application/octet-stream'))
        self.assertEqual(pending[1], "/assets/v1/operations/test-operation")
        self.assertEqual(pending, completed)

    def test_refuses_public_unknown_wrong_place_and_disabled_mobile(self):
        targets = (
            {"visibility": "PUBLIC"},
            {"visibility": None},
            {"rootPlace": "universes/123/places/999"},
            {"mobileEnabled": False},
        )
        for fields in targets:
            with (
                self.subTest(fields=fields),
                patch.object(publisher, "request", return_value=PRIVATE_UNIVERSE | fields) as request,
                self.assertRaises(publisher.PublishError),
            ):
                publisher.publish("fake-key", "123", "456", publisher.PLACE_FILE)
            request.assert_called_once()

    def test_rejects_unexpected_operation_path(self):
        with (
            patch.object(publisher, "request", side_effect=[PRIVATE_UNIVERSE, {"path": "https://elsewhere.test"}]) as request,
            self.assertRaisesRegex(publisher.PublishError, "valid operation ID"),
        ):
            publisher.publish("fake-key", "123", "456", publisher.PLACE_FILE)
        self.assertEqual(request.call_count, 2)

    def test_rejects_error_wrong_asset_and_unpublished_operation(self):
        result = PUBLISHED["response"]
        for state in (
            {"done": True, "error": {"code": 3, "message": "untrusted body"}},
            {"done": True, "response": result | {"path": "assets/999"}},
            {"done": True, "response": result | {"isPublished": False}},
        ):
            with (
                self.subTest(state=state),
                patch.object(publisher, "request", side_effect=[PRIVATE_UNIVERSE, ACCEPTED, state]),
                self.assertRaises(publisher.PublishError),
            ):
                publisher.publish("fake-key", "123", "456", publisher.PLACE_FILE)

    def test_http_error_keeps_key_out_of_args_and_response_body_out_of_logs(self):
        response = subprocess.CompletedProcess([], 0, b"untrusted body\n403", b"untrusted stderr")
        with patch.object(publisher.subprocess, "run", return_value=response) as run:
            with self.assertRaisesRegex(publisher.PublishError, "HTTP 403") as error:
                publisher.request("fake-key", "/cloud/v2/universes/123")
        self.assertNotIn("fake-key", " ".join(run.call_args.args[0]))
        self.assertEqual(run.call_args.kwargs["input"], b"x-api-key: fake-key\n")
        self.assertNotIn("untrusted", str(error.exception))


if __name__ == "__main__":
    unittest.main()

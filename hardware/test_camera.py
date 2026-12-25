from unittest import TestCase
from unittest.mock import patch
from hardware import camera

URL = "https://example.org/v1"


class BridgeTests(TestCase):
    @patch.object(camera, "capture_and_send")
    def test_trigger(self, capture):
        for line in (b"", b"INFO", b"TAKE_PHOTOGRAPH"):
            self.assertIsNone(camera.handle_line(line, URL))
        camera.handle_line(b"TAKE_PHOTO\r\n", URL)
        capture.assert_called_once_with(URL)

    @patch.object(camera.requests, "post")
    def test_upload(self, post):
        post.return_value.status_code = 200
        post.return_value.json.return_value = {"result": "example"}
        self.assertEqual(camera.predict(b"jpeg", URL)["result"], "example")
        self.assertEqual(post.call_args.args[0], URL + "/predict-camera")
        self.assertEqual(post.call_args.kwargs["files"]["file"][1], b"jpeg")

    @patch.object(camera.requests, "post")
    def test_missing_or_unsafe_endpoint(self, post):
        for value in ("", "http://example.org", "https://u:p@example.org"):
            with self.assertRaises(ValueError):
                camera.predict(b"jpeg", value)
        post.assert_not_called()

    @patch.object(camera.requests, "post")
    def test_failure(self, post):
        post.return_value.status_code = 503
        with self.assertRaises(RuntimeError):
            camera.predict(b"jpeg", URL)
        post.return_value.status_code = 200
        post.return_value.json.return_value = {}
        with self.assertRaises(ValueError):
            camera.predict(b"jpeg", URL)

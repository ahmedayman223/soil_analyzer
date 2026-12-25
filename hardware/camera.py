"""Bridge ESP32 photo requests to the project's camera prediction API."""

import os
import time
from urllib.parse import urlsplit

import requests


def predict(jpeg, endpoint):
    url = urlsplit(endpoint)
    if (
        url.scheme != "https"
        or not url.hostname
        or url.username is not None
        or url.query
        or url.fragment
    ):
        raise ValueError("Set SOIL_API_URL to the HTTPS gateway base URL")
    result = requests.post(
        endpoint.rstrip("/") + "/predict-camera",
        files={"file": ("soil.jpg", jpeg, "image/jpeg")},
        timeout=(5, 30),
        allow_redirects=False,
    )
    if result.status_code != 200:
        raise RuntimeError("Prediction request failed")
    data = result.json()
    if not isinstance(data, dict) or not data.get("result"):
        raise ValueError("Missing prediction")
    return data


def capture_and_send(endpoint):
    import cv2

    camera = cv2.VideoCapture(int(os.getenv("CAMERA_INDEX", "0")))
    try:
        time.sleep(1)
        ok, frame = camera.read()
        if not ok:
            raise RuntimeError("Capture failed")
        ok, encoded = cv2.imencode(".jpg", frame)
        if not ok:
            raise RuntimeError("JPEG encoding failed")
    finally:
        camera.release()
    return predict(encoded.tobytes(), endpoint)


def handle_line(line, endpoint):
    if line.strip() == b"TAKE_PHOTO":
        return capture_and_send(endpoint)
    return None


def main():
    import serial

    endpoint = os.environ["SOIL_API_URL"]
    port = os.getenv("ESP_PORT", "/dev/ttyUSB0")
    with serial.Serial(port, 115200, timeout=1) as device:
        while True:
            line = device.readline()
            try:
                data = handle_line(line, endpoint)
                if data:
                    print(data["result"])
            except Exception as exc:
                print("Capture or request failed:", type(exc).__name__)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        pass

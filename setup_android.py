"""Rebuild the missing Android runner without overwriting lib or test."""

from pathlib import Path
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parent
target = root / "android"
if target.exists():
    raise SystemExit("android/ already exists. No files were changed.")
with tempfile.TemporaryDirectory() as directory:
    app = Path(directory) / "soil_analyzer"
    subprocess.run(
        [
            shutil.which("flutter") or "flutter",
            "create",
            "--platforms=android",
            "--no-pub",
            "--org",
            "com.example",
            str(app),
        ],
        check=True,
    )
    manifest = app / "android/app/src/main/AndroidManifest.xml"
    text = manifest.read_text(encoding="utf-8")
    if "android.permission.INTERNET" not in text:
        text = text.replace(
            "<application",
            '<uses-permission android:name="android.permission.INTERNET"/>\n    <application',
            1,
        )
    manifest.write_text(text, encoding="utf-8")
    shutil.copytree(app / "android", target)

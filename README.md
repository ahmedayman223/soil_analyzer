# Smart Sand Analyzer

**Student graduation project · Flutter · Firebase · Computer vision · ESP32**

A mobile app for reviewing soil and sand samples. A student can photograph a sample, select an image from the gallery, or retrieve the robot's latest decision. The dashboard counts camera and robot records for the signed-in user.

مشروع تخرج لعرض نتائج تحليل عينات الرمل والتربة من كاميرا الهاتف أو الروبوت. التطبيق يعرض نتائج خدمة خارجية، ويحتاج إلى إعداد Firebase وخادم التحليل قبل استخدامه مع عينات حقيقية.

## Architecture

```mermaid
flowchart TD
    Phone[Flutter app] --> Auth[Firebase Authentication]
    Phone --> History[(Cloud Firestore)]
    Phone -->|Upload image| API[External prediction API]
    Phone -->|Read latest decision| API
    Pad[PS2 controller] --> Board[ESP32]
    Board -->|Serial trigger| Pi[Raspberry Pi camera bridge]
    Pi -->|Upload JPEG| API
```

| Component | Source | Responsibility |
| --- | --- | --- |
| Mobile | [lib](lib) | Sign-in, profile, image selection, results and dashboard |
| Decision service | [Dart client](lib/services/final_decision_service.dart) | Validate the gateway address and parse decisions |
| Computer vision | [Vision notebook](ai/vision.ipynb) | Prepare datasets and train image classifiers with TensorFlow and Keras |
| Sensor analysis | [Sensor notebook](ai/sensor_final.ipynb) | Train a random forest on temperature, moisture, pH, electrical conductivity and turbidity |
| Robot | [Controller sketch](hardware/hardware.ino) and [camera bridge](hardware/camera.py) | Handle controller input and capture an image on a serial command |

The supplied sketch triggers photography. It does not implement the five-sensor acquisition pipeline. The hosted API, training data, trained weights and Firebase credentials are separate from this repository. Sensor training includes synthetic examples. This prototype has not been validated for material certification.

## Android setup

Use Flutter 3.50.4, Dart 3.14, Python 3 and an Android development environment. The SDK generates the platform runner locally so that the repository stays independent of local machine paths.

```bash
flutter pub get
python setup_android.py
```

The helper creates only android/ and adds Android internet access. It stops if the directory already exists. Replace the sample application ID com.example.soil_analyzer with your own before connecting Firebase.

1. Register that Android app in your Firebase project. Enable email/password sign-in and create a Firestore database.
2. Run `flutterfire configure --platforms=android` with the FlutterFire CLI. Verify the Google Services plugin is configured and android/app/google-services.json matches the Android application ID. The app uses the default Android Firebase configuration.
3. Review [firestore.rules](firestore.rules) against your own database before deploying. The sample rules restrict history reads by user ID. The app writes client history, so these records are not independently verified measurements.
4. Use a compatible HTTPS gateway. Keep provider credentials on the server. The app does not include a provider token. A private inference service needs an authenticated gateway and a matching client sign-in policy.

```bash
flutter run --dart-define=SOIL_API_URL=https://your-gateway.example
```

Replace the placeholder with your service. The mobile client and camera bridge use these contracts:

| Request | Expected response |
| --- | --- |
| POST /predict-camera with multipart field file | JSON with a result string and numeric confidence |
| GET /final-decision | JSON with final_message and a details object, optionally ui_color |

The robot view reads details such as camera_status, sensor_status, final_decision, last_update, last_image_base64 and sensor measurements. Use an isolated endpoint per device or team because the client reads the latest result.

## Camera bridge

Install [the Python dependencies](hardware/requirements.txt) on the Raspberry Pi. Open hardware/hardware.ino with the ESP32 board support and PS2X library installed. Review the pin mapping for your hardware before connecting actuators. The bridge waits at 115200 baud for TAKE_PHOTO and sends a JPEG from memory. ESP_PORT defaults to /dev/ttyUSB0 and CAMERA_INDEX defaults to 0.

```bash
python -m pip install -r hardware/requirements.txt
export SOIL_API_URL=https://your-gateway.example
python hardware/camera.py
```

## Tests and limitations

```bash
dart analyze lib test
flutter test
python -m pip install requests
python -m unittest hardware.test_camera
```

The Flutter tests exercise endpoint validation, response parsing and the empty camera submission. The Python tests simulate camera triggers and HTTP responses. These checks do not require a live device, Firebase account or inference server.

The notebooks are training references for an isolated Colab runtime. Some cells delete and rebuild dataset folders or install packages. Review paths before running them and use disposable copies of datasets. Notebook outputs and session metadata have been removed.

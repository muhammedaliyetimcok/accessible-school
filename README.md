# Accessible School

Accessible School is a Flutter-based project that brings together assistive technologies for different disability groups within a single mobile application.

The app is built around 4 main pillars:

1. **Vision Assistant (Voice Navigation)**
2. **Mobility and Control (Physical Access)**
3. **Sign Language Translator**
4. **Alternative Communication**

Thanks to this structure, the project focuses not on a single feature, but on the overall accessibility experience within an institution.

## Main Scope and Roadmap

### 1) Vision Assistant (Active)

Core modules currently working in the app:

- Voice Navigation (location + spoken destination + map guidance)
- Obstacle and Hazard Detection (camera + object labeling + audio feedback)
- Text Reader OCR (camera + text detection + text-to-speech)
- Smart Building Integration (BLE-based elevator calling)
- Face and Person Recognition (camera-based detection + audio feedback)

### 2) Mobility and Control (Planned Expansion)

- Physical access scenarios (on-campus routing, accessible route logic)
- Mobility support via IoT/BLE/NFC-like integrations

### 3) Sign Language Translator (Planned Expansion)

- Translation and assistive modules for sign language communication
- Flows that bridge text/speech and sign language

### 4) Alternative Communication (Planned Expansion)

- Alternative communication panels
- Communication tools customizable to the target audience

## Technical Structure

- Flutter + Dart
- Screen-based modular structure (`lib/screens`)
- Shared service layer (e.g. TTS, permissions, camera bootstrap)
- Device features:
  - Camera
  - Location/GPS
  - Microphone / Speech-to-Text
  - Bluetooth Low Energy (BLE)

## Setup

### Prerequisites

- Flutter SDK (with Dart)
- Android Studio or Xcode (depending on target platform)
- A physical device is recommended (for camera, BLE, and GPS testing)

### Steps

1. Install dependencies:
   - `flutter pub get`
2. Run the app:
   - `flutter run`

## Permissions

Depending on the feature, the app uses the following permissions:

- Camera
- Location
- Microphone
- Gallery
- Bluetooth

Configuration files:

- Android: `android/app/src/main/AndroidManifest.xml`
- iOS: `ios/Runner/Info.plist`

## Testing and Quality

### Static analysis

- `flutter analyze`

### Tests

- `flutter test`

### Quick verification checklist (focused on the 4 main pillars)

- Verify that all 4 pillars are visible on the home screen.
- Verify that the sub-modules under pillar 1 open correctly and follow their core flows.
- Keep navigation/placeholder behavior for pillars 2, 3, and 4 (still planned) under control.

## Project Notes

- Modules using camera, BLE, GPS, and microphone are best tested on a physical device.
- Android/iOS release signing configuration must be completed separately for production deployment.
- This README aims to track the project scope around the 4 main pillars; future development should be updated according to this structure.

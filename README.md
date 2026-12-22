# Accessible School | Erişilebilir Okul

A Flutter mobile prototype exploring practical accessibility tools for university campuses. It combines on-device computer vision, Turkish speech input and output, external walking directions and Bluetooth Low Energy discovery.

## Features

| Module | Implementation |
| --- | --- |
| Voice navigation | Typed or spoken destination, confirmation before opening walking directions in Google Maps, GPS availability check |
| Text reader | On-device ML Kit Latin-script OCR, selectable results and Turkish text-to-speech |
| Object detection | Single-image ML Kit object detection; reports detected objects without claiming distance or safe passage |
| Face detection | Counts visible faces without identifying or enrolling individuals |
| Smart building | Time-limited BLE device discovery and explicitly labeled hardware-free demo |
| Profile | Local preferences and optional profile photo |

Physical accessibility routing, sign-language translation and alternative communication remain roadmap items.

## Architecture

```text
lib/
  screens/                  Navigation, camera tools, BLE, profile
  features/vision/           Vision helpers
  services/                  Speech and permission utilities
test/                        Widget and unit tests
.github/workflows/           Static analysis, tests and Android debug build
```

The camera tools share initialization, permission handling, lifecycle cleanup and capture processing. Captured temporary images are deleted after scanning.

## Run locally

Use a Flutter SDK that supports Dart 3.11.4 or later. Android is the initial build target; camera, GPS, speech and BLE require a supported physical device.

```sh
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter run
```

[GitHub Actions](https://github.com/muhammedaliyetimcok/accessible-school/actions) runs automated checks and attempts an Android debug APK build. Build artifacts, when available, can be downloaded from the corresponding run.

## Limitations and privacy

This is an assistive technology prototype, not a certified navigation or safety device. A missed detection does not indicate a clear path. The app does not estimate physical distance, identify people, or send commands to real elevators. BLE device names alone do not authenticate devices. Walking directions are provided by an external map service and are not verified for accessibility. Speech recognition may use the device provider's network services. Profile fields are stored locally; avoid entering sensitive information on shared devices.

The previous experimental face-matching implementation was removed from the user flow because it had no validated identity accuracy. Existing profiles are not used. Real building integration requires authenticated hardware, a documented protocol and physical safety testing.

iOS support and real-device functionality have not been independently verified. Android debug builds are for evaluation, not production distribution.

## Next steps

- Real-device accessibility and usability testing with informed participants
- Accessible campus route data and verified indoor navigation
- Authenticated BLE integration with a test device
- Alternative communication and sign-language research

## Project context

Developed as a university accessibility project. Repository changes preserve the original project history.

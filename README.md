# Sentinel — Privacy & Spy Detector

Sentinel is a free, offline-first iOS safety application that combines supported iPhone sensors and local-network observations to help people inspect private spaces for potential surveillance concerns.

Sentinel reports observations, uncertainty, and inspection coverage. It does **not** guarantee that a room is safe, identify every surveillance device, act as an RF spectrum analyzer, or establish that a device is malicious.

## Requirements

- macOS with Xcode 16 or newer
- iOS 17 or newer
- XcodeGen (`brew install xcodegen`) only when regenerating from `project.yml`
- A physical iPhone for camera, Bluetooth, magnetometer, microphone, and local-network validation

## Build

Open `Sentinel.xcodeproj`, or run `xcodegen generate` first when changing the project specification.

Select a development team, then build the `Sentinel` scheme. No paid service, account, analytics SDK, StoreKit dependency, or cloud backend is required.

## Privacy and safety

- Processing and evidence storage are local by default.
- Raw microphone audio is not retained by default.
- Network discovery is passive Bonjour/DNS-SD browsing; no attack or credential-bypass behavior is included.
- Router changes require an authenticated, documented provider and explicit confirmation.
- Evidence exports occur only through user action.

See `FEATURE_STATUS.md`, `DETECTION_LIMITATIONS.md`, `SECURITY.md`, and `TESTING.md` before physical-device testing or release.

## License

No license has been selected. The owner should review permissive options such as Apache-2.0 or MPL-2.0 with qualified legal advice before public distribution.

# Testing

## macOS verification

1. Install Xcode 16+ and XcodeGen.
2. Run `xcodegen generate`.
3. Select an iOS 17+ simulator and run `xcodebuild -scheme Sentinel -destination 'platform=iOS Simulator,name=iPhone 16' test`.
4. Resolve all Swift 6 strict-concurrency diagnostics before merging.
5. Archive with release logging and signing settings.

## Physical-device checklist

- Test current and one older supported iPhone.
- Exercise first-run, denied, restricted, and later-enabled permissions.
- Verify local-network prompt and isolated guest Wi-Fi behavior.
- Advertise known `_http`, `_rtsp`, AirPlay, Cast, and IPP fixtures; confirm no fabricated addresses or manufacturers.
- Verify camera cleanup, torch temperature, rotation, interruption, front/rear sensitivity, low light, bright reflections, and remote-control calibration.
- Compare magnetometer baseline near open space, wiring, chargers, magnets, and speakers.
- Confirm BLE behavior with named, unnamed, rotating-ID, weak, and non-advertising devices.
- Confirm microphone indicator, immediate stop, interruptions, route changes, and no raw-audio files.
- Trigger emergency exit from every active scanner.
- Lock the device and background the app while viewing evidence.
- Tamper with an encrypted evidence file and confirm integrity verification fails.
- Check Dynamic Type through accessibility sizes, VoiceOver order, Reduce Motion, contrast, RTL layout, and 44-point targets.
- Profile memory, energy, thermal throttling, and a 30-minute repeated-scan cycle.

The simulator cannot validate infrared visibility, optical behavior, Bluetooth radio behavior, magnetometer values, microphones, torch control, Keychain access-control behavior, or local-network topology.

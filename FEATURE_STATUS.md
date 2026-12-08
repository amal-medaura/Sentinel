# Feature Status

Status reflects source implementation on an environment without Xcode or iOS hardware.

## Implemented but requires physical-device validation

- Contextual camera, microphone, Bluetooth, and authentication permissions
- Bonjour/DNS-SD foreground discovery with cancellation and bounded metadata
- Evidence-based device classification and deduplication
- Camera preview and sampled bright-region candidate overlays
- Lens reflection mode with bounded torch use
- Magnetometer baseline, smoothing, peaks, waveform, and relative anomaly threshold
- BLE advertisements, names, service UUIDs, RSSI history, and deduplication
- Local microphone level and relative frequency visualization without raw-audio retention
- Smart Scan network stage, cancellation, partial coverage, and skipped-stage explanations
- Offline hotel-room checklist and emergency exit
- AES-GCM evidence storage, device-only Keychain key, file protection, and SHA-256 verification

## Implemented and tested in source

- Device classification rules
- Explainable risk assessment and incomplete-scan handling
- Router safety capability policy and manual fallback
- Core domain models and privacy manifest

Tests are authored but cannot run on the current Linux host.

## Requires an external dependency or trained model

- Advanced object recognition: requires a properly licensed, evaluated Core ML model. The production UI reports it unavailable and never creates fake predictions.
- Versioned device signature updates: bundled conservative protocol signatures exist; broader manufacturer data requires verified, licensed sources and provenance.

## Requires compatible router hardware

- Client inventory, block/unblock, and pause/resume. No manufacturer provider is claimed until an official documented API is selected and verified against hardware.

## Requires an Apple entitlement

- Access Wi-Fi Information and multicast networking are not enabled. Add only if the feature case is approved and graceful fallback remains.

## Unsupported by iOS or intentionally unsupported

- General-purpose infrared wavelength sensing
- RF spectrum analysis without external hardware
- Universal AirTag, classic Bluetooth, or non-discoverable device detection
- Arbitrary MAC-address inventory from local network APIs
- Continuous unrestricted background monitoring
- Unauthorized device disconnection or router access

## Not yet complete

- SwiftData scan-history persistence and migrations
- Authenticated evidence-vault browsing and retention UI
- PDF report generation/redaction/share flow
- Front/rear infrared calibration profiles, camera switching, exposure, zoom, grayscale, capture
- Notification, haptic, and audible finding preferences wired to scanner events
- Full permission transparency dashboard and hardware self-test
- Production localization beyond English
- Validated router provider integrations
- Comprehensive integration/UI/accessibility/performance tests

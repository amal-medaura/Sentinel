# App Store Checklist

- [ ] Build and test with the latest stable Xcode and iOS SDK.
- [ ] Select signing team, unique bundle identifier, icons, launch assets, and supported orientations.
- [ ] Verify every usage description matches contextual behavior.
- [ ] Re-evaluate privacy manifest required-reason APIs against the archived binary.
- [ ] Do not request Wi-Fi Information or multicast entitlements without a justified feature and Apple approval.
- [ ] Provide reviewer instructions for local-network, camera, Bluetooth, magnetometer, microphone, evidence, and router fallback flows.
- [ ] Validate that no screen claims universal camera, microphone, infrared, RF, Bluetooth, or room-safety detection.
- [ ] State that scores represent inspection coverage and heuristic attention, not safety probability.
- [ ] Complete accessibility and localization review.
- [ ] Publish final privacy policy and support contact.
- [ ] Verify account deletion is not applicable because no account exists.
- [ ] Confirm no StoreKit, advertising, tracking, paid API, or analytics dependency.
- [ ] Complete export-compliance review for CryptoKit encryption.
- [ ] Review third-party model and data licenses before bundling.
- [ ] Capture metadata and screenshots using real, clearly labeled observations; never stage mock findings as detections.

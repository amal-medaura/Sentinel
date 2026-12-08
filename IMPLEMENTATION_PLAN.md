# Implementation Plan

## Engineering constraints

Sentinel uses public Apple APIs only, Swift 6 strict concurrency, SwiftUI, protocol-based dependency injection, and local processing. Hardware services expose deterministic protocols so tests do not require sensors. Unsupported capabilities use explicit availability states.

## Phases

1. **Foundation** — project configuration, design system, navigation, domain models, permissions, persistence boundaries, logging, accessibility, localization.
2. **Discovery** — Network.framework path monitoring, Bonjour/DNS-SD browsing, bounded metadata, deduplication, classification, device details, history.
3. **Optical tools** — shared AVFoundation capture ownership, adaptive frame sampling, bright-region candidates, temporal filtering, infrared calibration, lens reflection guidance, evidence capture.
4. **Sensors** — CoreMotion magnetometer baseline and smoothing, CoreBluetooth foreground scan, AVAudioEngine local level/spectrum analysis.
5. **Workflows** — Smart Scan stage coordination, Hotel Inspection checklist, on-device model loader and transparent missing-model state.
6. **Assessment and records** — explainable risk rules, authenticated encrypted evidence, SHA-256 integrity, PDF reports and redaction.
7. **Router management** — provider contracts, safeguards, manual administration fallback; add manufacturer providers only after official API verification.
8. **Release readiness** — device matrix, tests, accessibility audit, privacy manifest, performance profiling, localization review, App Store metadata.

## Verification gates

At each phase: compile with strict concurrency, run focused unit tests, inspect sensor cleanup and cancellation, test denied permissions, update `FEATURE_STATUS.md`, and record physical-device requirements.

This repository was initialized on Linux, where Xcode, Apple SDKs, Swift, and iOS hardware are unavailable. Project generation and compilation therefore require the macOS verification gate documented in `TESTING.md`.

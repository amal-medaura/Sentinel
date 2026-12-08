# Architecture

Sentinel follows feature-oriented MVVM with Clean Architecture boundaries:

- `App` owns composition and lifecycle.
- `Core` contains permissions, typed errors, security, logging, design, and dependency injection.
- `Domain` contains framework-light, `Codable` and `Sendable` models.
- `Services` implement protocol-defined hardware, network, assessment, evidence, report, and router capabilities.
- `Features` own focused observable state and SwiftUI views.

`AppContainer` is the composition root. Hardware and storage dependencies are protocols so tests can substitute deterministic actors. Shared mutable state is actor-isolated; user-interface state is `@MainActor`.

## Resource ownership

Smart Scan does not run camera, microphone, Bluetooth, and motion resources indiscriminately. Guided tools own one foreground session, clean up on disappearance, and subscribe to the emergency-exit signal. Network scans are duration-bounded and cancellation-aware.

## Trust boundaries

Bonjour names, service metadata, BLE advertisements, router responses, imported models, and exported files are untrusted. Inputs are length-bounded, classifications are evidence-based, and router state changes require provider authentication, capability checks, confirmation, and post-action verification.

## Persistence

Evidence bytes are AES-GCM encrypted with a device-only Keychain key and complete file protection. Records contain SHA-256 integrity hashes. Schema versioning starts at `v1`; production history persistence will use explicit migration plans rather than implicit destructive changes.

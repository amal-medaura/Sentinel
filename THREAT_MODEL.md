# Threat Model

## Protected assets

Evidence, notes, scan history, router credentials, user expectations, sensor access, and the integrity of classifications and reports.

## Adversaries and failures

- A malicious local device sends spoofed, malformed, oversized, or rapidly changing metadata.
- A person with physical access attempts to open stored evidence.
- A compromised router impersonates capabilities or falsely reports an action.
- Sensitive content leaks through logs, exports, backups, or app-switcher snapshots.
- Resource exhaustion drains battery, heats the device, or crashes scanning.
- Misleading classification causes panic or false reassurance.

## Controls

- Length and count limits, scan timeouts, frame sampling, and bounded histories.
- AES-GCM encryption, device-only Keychain keys, complete file protection, local authentication, and automatic locking.
- Documented router providers only, TLS without validation bypass, explicit authorization, protected-client checks, and post-action verification.
- Privacy-sensitive UI, redacted logs, explicit export, no automatic upload.
- Cancellation, foreground-only ownership, thermal/battery-aware coordination.
- Evidence/uncertainty explanations, conservative signatures, separate confidence and impact, and incomplete-coverage handling.

## Residual risk

A compromised unlocked device, malicious operating system, photographed screen, user-authorized export, or coercion can expose data. Sensor observations can be spoofed or ambiguous. Hashes detect modification relative to the stored digest but do not prove provenance.

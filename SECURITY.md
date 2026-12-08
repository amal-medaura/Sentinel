# Security

## Reporting vulnerabilities

Do not open a public issue for a vulnerability that could expose evidence, credentials, or users. Contact the project owner through a private security advisory after repository hosting is configured. Include affected versions, reproduction steps, impact, and suggested mitigation. Allow reasonable remediation time before disclosure.

## Security properties

- No mandatory backend, account, analytics, ads, StoreKit, or automatic upload.
- Evidence is AES-GCM encrypted with a 256-bit Keychain-managed key using `WhenUnlockedThisDeviceOnly`.
- Original evidence has a SHA-256 integrity digest; hashing does not prove authenticity or legal admissibility.
- Router credentials must never be logged and may only be retained with explicit consent.
- Router operations require documented APIs, authenticated administration, capability checks, protected-client checks, explicit confirmation, and verified results.
- Network metadata is untrusted and bounded before display or classification.
- Sensitive views are privacy-sensitive and lock when the app leaves the foreground.

## Out of scope by design

Sentinel contains no deauthentication, jamming, packet injection, ARP spoofing, brute force, TLS bypass, exploit, jailbreak, private API, or unauthorized access behavior.

Never submit private evidence, credentials, signing assets, or personal data in a vulnerability report.

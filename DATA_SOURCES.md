# Data Sources

## Current bundled classification knowledge

Sentinel currently uses conservative, public protocol identifiers:

- `_rtsp._tcp` — RTSP-capable advertised service
- `_airplay._tcp` — AirPlay-capable advertised service
- `_googlecast._tcp` — Google Cast-capable advertised service
- `_ipp._tcp` — Internet Printing Protocol service

Hostname terms such as `camera`, `nvr`, and `router` are weak supporting signals only. They are user-visible, spoofable metadata and never establish malicious intent.

No manufacturer OUI database is bundled because iOS discovery does not generally expose peer MAC addresses. No proprietary model, scraped inventory, or unverified vendor list is bundled.

Future signature releases must be versioned, signed, source-attributed, license-reviewed, independently validated, and downloadable without uploading a user's network inventory.

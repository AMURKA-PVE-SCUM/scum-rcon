🌐 **Language / Язык:** [Русский](../../SECURITY.md) · **English** | [← Home (README)](../../README.en.md)

# Security Policy

SCUM-RCON grants full administrative control over a SCUM dedicated server. Treat RCON access as equivalent to local administrator privileges on the game server.

## Supported Versions

| Version | Status | Security Fixes |
| --- | --- | --- |
| `2.0.x` (current) | Supported | Yes |
| `1.x` | Unsupported (legacy) | No |
| Third-party forks/builds | Unsupported | No |

## Reporting a Vulnerability

**Do not** open a public GitHub issue for security vulnerabilities. Report them privately via GitHub Security Advisories or maintainer contacts with the version/commit, description, reproduction steps (without real credentials), and impact assessment.

## Threat Model & Trust Boundaries

- **Untrusted boundary:** External network → `RconServer` (or `[uplink]`) — packet parsing, password / HMAC-SHA256 verification, `allowed_ips` filtering.
- **Trusted boundary:** Authenticated session → `CommandDispatcher`.

## Authentication & Brute-Force Protection

- `[rcon] password` is compared in constant time.
- Placeholder `CHANGE_ME_BEFORE_USE` and passwords shorter than 8 characters are rejected at startup (fail-closed).
- After `max_auth_failures` (default `5`) failed attempts, the peer IP is banned for `300` seconds (up to 1024 tracked IPs with LRU eviction).
- `[uplink]` uses **HMAC-SHA256** challenge-response so the shared secret is never transmitted over the network.

## Transport Security & Hardening Checklist

- Source RCON is **unencrypted TCP**. Always bind to `127.0.0.1` behind an SSH/VPN tunnel, use a private network, or use `[uplink]` behind TLS-terminated `ScumRconApi`.
- Use a random 32+ character password/secret.
- Restrict `allowed_ips` when using direct TCP.
- Monitor `rcon-audit.jsonl` (auto-rotates at `10 MiB`).

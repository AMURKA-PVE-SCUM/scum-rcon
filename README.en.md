<div align="center">

🌐 **Language / Язык:** [Русский](README.md) · **English**

# SCUM-RCON

**Valve Source RCON Server Plugin for SCUM Dedicated Servers**  
Powered by **UE4SS 4.0.0** (Unreal Engine 4.27 · Windows x64 · C++23)

[![Release](https://img.shields.io/github/v/release/AMURKA-PVE-SCUM/scum-rcon?label=Release&color=blue)](https://github.com/AMURKA-PVE-SCUM/scum-rcon/releases/latest)
[![Issues](https://img.shields.io/github/issues/AMURKA-PVE-SCUM/scum-rcon?label=Issues&color=orange)](https://github.com/AMURKA-PVE-SCUM/scum-rcon/issues)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![UE4SS](https://img.shields.io/badge/UE4SS-4.0.0-blueviolet.svg)](https://github.com/AMURKA-PVE-SCUM/scum-rcon/releases/latest)

[Download Release](https://github.com/AMURKA-PVE-SCUM/scum-rcon/releases/latest) · [Command Reference](docs/en/COMMANDS.md) · [`config.ini` Setup](docs/en/configuration.md) · [Hosting Guide](docs/en/HOSTING_GUIDE.md) · [Report an Issue](https://github.com/AMURKA-PVE-SCUM/scum-rcon/issues)

</div>

---

## About

**SCUM** dedicated servers do not ship with a built-in RCON server — `AdminCommands` are only available from the in-game console or chat. **SCUM-RCON** provides a full-featured, high-performance remote administration interface for control panels, Discord/Telegram bots, and automation tools without needing a game client.

Built with server tick stability in mind:
- read-only commands execute on a non-blocking `FastPath` outside the game thread;
- `SCUM.db` (SQLite) queries run on a dedicated background worker thread;
- world mutations execute through a time-budgeted `GameThreadScheduler`.

> [!TIP]
> **New in v2.0.3:** exact live base upgrades (`UpgradeBase`) to a target tier or step-by-step (`step`) with zero tier overshooting and zero lost elements/furniture, improved `[uplink]` tunnel stability, fix for the `purchased_entitlement_tag` SQLite error in `SCUM.log`, and full English documentation (`RU / EN`).

---

## Features

| Category | Capabilities |
| --- | --- |
| **Protocol & Network** | Standard **Valve Source RCON** (TCP), `allowed_ips` allowlist, brute-force protection (`max_auth_failures`), connection limits, and token-bucket rate limiting (`command_rate_per_sec` / `command_burst`). |
| **Reverse Uplink `[uplink]`** | Outbound tunnel to `ScumRconApi` with **HMAC-SHA256** challenge-response authentication — works on game hosts (`xlgames`, `gghost`, `g-portal`) where inbound TCP ports are blocked by NAT/firewall. |
| **Performance** | Strict separation between `FastPath` (zero game-thread impact) and `GameThreadScheduler` (native `AdminCommands`). |
| **`SCUM.db` Integration** | Thread-safe queries for players, squads, economy, vehicles, quests, and bases. Automatic `-savedir` / `-userdir` discovery plus manual `[db] path` override. |
| **Bot & Panel API** | Structured `json` output, pagination (`paging_enabled`, `SetPaging`, `offset=/limit=/page=/per_page=`), `dryrun` / `plan` modes, `key=` idempotency, and `batch` execution. |
| **Observability & Audit** | `RconStats` and `ServerHealth` telemetry, `PollEvents` live event stream, reflected `CommandSchema` / `ApiVersion`, and auto-rotating `rcon-audit.jsonl`. |

---

## Architecture Overview

```text
 RCON Client / Bot ──TCP──▶ RconServer (WSAPoll) / UplinkClient (HMAC-SHA256)
                                │  parse / auth / rate-limit
                                ├── FastPath ──▶ CommandDispatcher (off GameThread)
                                └── GameLane ──▶ GameThreadScheduler ──▶ Unreal AdminCommands
                                                        │
                                          SQLite worker ┴──▶ SCUM.db
```

---

## Requirements

| Component | Requirement |
| --- | --- |
| **OS** | Windows 10 / 11 or Windows Server 2019+ (x64) |
| **Loader** | **UE4SS 4.0.0** |
| **Dependencies** | None — `main.dll` is compiled with static MSVC runtime (`/MT`) |

---

## Installation

1. **Stop the SCUM server** and back up your current `config.ini` and `SCUM.db`.
2. **Download the release archive** [`SCUM-RCON-2.0.3-Win64.zip`](https://github.com/AMURKA-PVE-SCUM/scum-rcon/releases/latest) from **Releases** (source code is not needed).
3. **Extract into the server directory** so the layout looks like this:
   ```text
   SCUM\Binaries\Win64\ue4ss\Mods\SCUM_RCON\
   ├── config.ini
   ├── enabled.txt
   └── dlls\
       └── main.dll
   ```
4. **Configure `config.ini`:** set a strong `[rcon] password` (or configure `[uplink]` for managed game hosting). See [docs/en/configuration.md](docs/en/configuration.md) and [docs/en/HOSTING_GUIDE.md](docs/en/HOSTING_GUIDE.md).
5. **Start the server** and verify `SCUM-RCON READY` in `UE4SS.log`, then run smoke-check commands:
   ```text
   ServerHealth
   ListCommands
   ListPlayers
   RconStats
   PollEvents 0 json
   ```

> [!IMPORTANT]
> The Source RCON protocol transmits data over TCP **without encryption**. Never expose a direct RCON port to the public internet: use `bind_address = 127.0.0.1` + SSH/VPN tunnel, a private management network, or `[uplink]` mode.

---

## Quick Configuration

<details>
<summary><b>Option 1: Direct Connection (VPS / Dedicated Server / SSH Tunnel)</b></summary>

```ini
[rcon]
enabled              = true
bind_address         = 127.0.0.1
port                 = 27020
password             = YOUR_STRONG_32_CHAR_PASSWORD
allowed_ips          = 127.0.0.1
command_rate_per_sec = 50
command_burst        = 100
paging_enabled       = true

[logging]
level = info
```

</details>

<details>
<summary><b>Option 2: Game Hosting with Closed Ports (Reverse Uplink)</b></summary>

```ini
[rcon]
enabled = false

[uplink]
enabled      = true
host         = api.your-domain.com
port         = 27025
server_id    = main
secret       = YOUR_STRONG_HMAC_SECRET
reconnect_ms = 5000

[logging]
level = info
```

</details>

Full reference for all sections and keys: [docs/en/configuration.md](docs/en/configuration.md).

---

## Documentation

| Document | Description |
| --- | --- |
| [docs/en/COMMANDS.md](docs/en/COMMANDS.md) | Full command reference (`412` commands, `FastPath` / `GameThread`, `json`, `dryrun`, `plan`, pagination) |
| [docs/en/configuration.md](docs/en/configuration.md) | Detailed `config.ini` reference and validation rules |
| [docs/en/HOSTING_GUIDE.md](docs/en/HOSTING_GUIDE.md) | Setup guide for game hosts (`xlgames`, `gghost`, `G-Portal`, etc.) |
| [docs/en/api-reference.md](docs/en/api-reference.md) | API contract, JSON envelopes, error codes, idempotency |
| [docs/en/runbook.md](docs/en/runbook.md) | Operations, `UE4SS.log` diagnostics, incident response, rollback |
| [docs/en/SECURITY.md](docs/en/SECURITY.md) | Threat model and security hardening checklist |
| [docs/en/CHANGELOG.md](docs/en/CHANGELOG.md) | Release changelog |

---

## Report an Issue

Found a bug, crash, or documentation issue?  
Please open a ticket in **[GitHub Issues](https://github.com/AMURKA-PVE-SCUM/scum-rcon/issues)** and include:
1. Plugin version (from `UE4SS.log` or `ApiVersion`).
2. Relevant `UE4SS.log` lines with `[SCUM-RCON]` errors or warnings.
3. Your `config.ini` (**redact `password` and `secret`!**).
4. The command and steps to reproduce.

---

## License

Licensed under the **MIT** License — see [LICENSE](LICENSE).

🌐 **Language / Язык:** [Русский](../configuration.md) · **English** | [← Home (README)](../../README.en.md)

# Configuration Reference (`config.ini`)

Complete reference for every setting read by `core::ConfigService` (`src/core/config.cpp`). The file is read **once at startup**, validated, and applied fail-closed (any validation error aborts plugin startup). Restart the server after editing `config.ini`.

## Table of Contents

- [File Location & Discovery](#file-location--discovery)
- [Format Rules](#format-rules)
- [Validation](#validation)
- [`[rcon]` Section](#rcon-section)
- [`[uplink]` Section](#uplink-section)
- [`[db]` Section](#db-section)
- [`[quests]` Section](#quests-section)
- [`[logging]` Section](#logging-section)
- [`[synth]` Section](#synth-section)
- [Hardcoded Limits](#hardcoded-limits)

## File Location & Discovery

`ConfigService::ResolveConfigPath()` searches in this order:
1. `<parent of main.dll>/config.ini` (`<ModFolder>/config.ini` next to `dlls/`).
2. `dlls/config.ini`.
3. `config.ini` in the process working directory, walking up to 8 parent directories.

If not found, a default template with `password = CHANGE_ME_BEFORE_USE` is written and startup is aborted.

## Format Rules

- Sections: `[name]` on its own line.
- Key-value pairs: `key = value` (whitespace trimmed).
- Comments: lines starting with `;` or `#`. Inline comments (`port = 25575 ; comment`) are **not** allowed.
- Booleans: `true`/`false`, `1`/`0`, `yes`/`no`, `on`/`off` (case-insensitive).
- Lists: comma-separated (`allowed_ips = 127.0.0.1, 10.0.0.5`).

## Validation

| Field | Rejected when |
| --- | --- |
| `rcon.enabled` | both `rcon.enabled = false` and `uplink.enabled = false` |
| `rcon.port` | `0` when `rcon.enabled = true` (`1..65535`) |
| `rcon.command_burst` / `max_connections` / `max_auth_failures` | `0` |
| `rcon.bind_address` | not a valid IPv4 address (`x.x.x.x`) when `rcon.enabled = true` |
| `rcon.password` | empty, `CHANGE_ME_BEFORE_USE`, `< 8` chars, or `> 4084` bytes when `rcon.enabled = true` |
| `rcon.allowed_ips` | any entry is not a valid IPv4 address |
| `uplink.host` / `server_id` | empty or contains whitespace/control chars when `uplink.enabled = true` |
| `uplink.port` / `reconnect_ms` | `0` when `uplink.enabled = true` |
| `uplink.secret` | resolved secret (falls back to `rcon.password` if empty) is empty, `CHANGE_ME_BEFORE_USE`, or `< 8` chars |
| `quests.auto_unstick_max_delete` | `0` when `auto_unstick = true` |
| `logging.level` | not one of `trace`, `debug`, `info`, `warn`, `error`, `off` |

## `[rcon]` Section

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `enabled` | bool | `true` | Enables the built-in TCP RCON server. Set `false` when using `[uplink]` only |
| `bind_address` | IPv4 | `0.0.0.0` | Listener bind address (`AF_INET`) |
| `port` | uint16 | `25575` | TCP port for incoming RCON connections |
| `password` | string | `CHANGE_ME_BEFORE_USE` | Shared RCON password (8–4084 bytes, constant-time comparison) |
| `auth_log` | bool | `true` | Logs `rcon: auth OK` / `rcon: auth FAIL` |
| `allowed_ips` | list | empty (allow all) | Exact IPv4 allowlist checked at `accept()` |
| `command_rate_per_sec` | size_t | `50` | Sustained commands/sec per connection (`0` disables) |
| `command_burst` | size_t | `100` | Token-bucket burst per connection |
| `max_connections` | size_t | `16` | Maximum concurrent TCP connections |
| `max_auth_failures` | size_t | `5` | Failed auth attempts before 300s IP ban |
| `paging_enabled` | bool | `true` | Enables response pagination (`SetPaging` toggles at runtime) |

## `[uplink]` Section

Outbound Reverse Uplink tunnel to `ScumRconApi` using HMAC-SHA256 authentication.

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `enabled` | bool | `false` | Enables the Reverse Uplink client |
| `host` | string | empty | DNS name or IPv4 of `ScumRconApi` |
| `port` | uint16 | `27025` | `ScumRconApi` uplink listener TCP port |
| `server_id` | string | `main` | Server ID matching `Gateway:Servers.<id>` |
| `secret` | string | empty | Shared HMAC-SHA256 secret (falls back to `[rcon] password` if empty) |
| `reconnect_ms` | size_t | `5000` | Reconnect delay in milliseconds |

## `[db]` Section

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `path` | string | empty | Optional explicit path to `SCUM.db` (or `Saved` directory) |

## `[quests]` Section

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `blocked` | list | empty | Quest stems flagged as lockout-prone for `FindQuestLockouts` / `RunQuestUnstick` |
| `auto_unstick` | bool | `false` | Runs quest cleanup once at boot on the DB worker |
| `auto_unstick_dry_run` | bool | `false` | Logs matches without deleting |
| `auto_unstick_max_delete` | size_t | `100` | Circuit breaker abort threshold |

## `[logging]` Section

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `level` | enum | `info` | `trace`, `debug`, `info`, `warn`, `error`, or `off` |

## `[synth]` Section

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `pc` | bool | `false` | Spawns a synthetic `ConZPlayerController` + pawn so player-context commands (e.g. `SpawnItem ... Location`) work without online players |

## Hardcoded Limits

- Auth ban window: `300s` (up to `1024` tracked IPs, LRU)
- Unauthenticated socket timeout: `10s`; idle session timeout: `300s`
- Max packet size: `4096` bytes; reply chunk size: `4000` bytes
- FastPath queue: `512`; GameThread queue: `256` (`10s` lifetime); DB worker queue: `256`
- Audit queue: `2048` entries; `rcon-audit.jsonl` rotation: `10 MiB`
- Radius / spawn count limits: `500m` / `100` items; heavy command cooldown: `15s`

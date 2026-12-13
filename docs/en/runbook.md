🌐 **Language / Язык:** [Русский](../runbook.md) · **English** | [← Home (README)](../../README.en.md)

# Operations Runbook

Routine procedures for deploying, verifying, troubleshooting, and rolling back **SCUM-RCON** on a SCUM dedicated server.

Expected layout:
```text
<GameDir>/Binaries/Win64/ue4ss/
├── UE4SS.dll
├── UE4SS-settings.ini
├── UE4SS.log
└── Mods/<ModFolder>/
    ├── config.ini
    ├── enabled.txt
    └── dlls/
        ├── main.dll
        ├── rcon-audit.jsonl
        └── rcon-events.jsonl
```

## Installation & Upgrade

1. Stop `SCUMServer.exe`.
2. Back up `dlls/main.dll` and `config.ini`.
3. Copy the new `main.dll` into `<ModFolder>/dlls/`.
4. Verify `enabled.txt` and `config.ini` exist (see [configuration.md](configuration.md)).
5. Add `SCUMServer.exe` and `ue4ss/` to antivirus/EDR exclusions so UE4SS inline hooks are not blocked.
6. Verify `main.dll` SHA-256 against `SHA256SUMS.txt`:
   ```powershell
   (Get-FileHash .\<ModFolder>\dlls\main.dll -Algorithm SHA256).Hash
   ```

## Startup Checks (`UE4SS.log`)

Look for `[SCUM-RCON][INFO]` lines:
- `database worker started; SQLite is forbidden on the game thread`
- `engine-caps: executor=1 destroy=1 spawn=1 static_load=1 transfer=1`
- `game-thread drain installed via EngineTick pre-callback`
- `SCUM-RCON ready - listening on ...` (or `uplink: connected to ...`)
- `SCUM-RCON READY - server up (tick loop live); commands enabled`

Smoke-check commands: `ServerHealth`, `ListCommands`, `ListPlayers`, `CheckServerTime`, `RconStats`.

## Troubleshooting

- **Connection refused / port not listening:** check `UE4SS.log` for `configuration rejected:`, verify `bind_address` and firewall, or switch to `[uplink]` ([HOSTING_GUIDE.md](HOSTING_GUIDE.md)).
- **Auth failed / IP banned:** 5 failed attempts (`max_auth_failures`) ban the peer IP for 300 seconds.
- **`ERR: '...' requires an online player controller`:** command requires an online player (or `[synth] pc = true`).
- **`busy` errors:** inspect `RconStats` for `GameThread` or `DB Worker` queue depth.

## Rollback & Audit

- **Rollback:** stop `SCUMServer.exe`, restore `main.dll.bak` (and `config.ini` if needed), start the server, and verify `ServerHealth`.
- **Audit:** `rcon-audit.jsonl` (JSON Lines) auto-rotates at `10 MiB`.

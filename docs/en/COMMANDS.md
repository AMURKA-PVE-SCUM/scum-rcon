🌐 **Language / Язык:** [Русский](../../COMMANDS.md) · **English**

# 📖 SCUM-RCON Command Reference (C++23 / UE4SS 4.0.0)

Reference for administrative, service, and game commands verified on a live **SCUM-RCON v2.0.3** server (`412` unique commands in `ListCommands`, `462` entries in `verb_map`: `222` native + `240` blueprint).

> 💡 **Syntax & Trailing Switches:**
> - `#` prefix is optional (`ListPlayers` == `#ListPlayers`), case-insensitive.
> - **`FastPath`** commands run **off `GameThread`** (`< 1–15 ms`, zero tick impact).
> - Trailing switches (see [api-reference.md](api-reference.md)): `json`, `dryrun`, `plan`, `key=<id>`, `offset=N`, `limit=N`, `page=N`, `per_page=N`.
> - Commands accepting `SteamID64` execute in server context without needing admin rights on the target player.

---

## 1. System & Diagnostics

- `ListCommands [json]` · `FastPath` — full sorted command list (`412` commands).
- `ApiVersion [json]` (aliases: `Hello`, `Api`) · `FastPath` — API protocol version, build string, schema digest.
- `Help <CommandName> [json]` (aliases: `Man`, `Usage`) · `FastPath` — command syntax and schema help.
- `CommandSchema [CommandName] [json]` · `FastPath` — reflected argument schema.
- `SetPaging [on|off|true|false|1|0|status] [json]` · `FastPath` — toggle pagination at runtime.
- `batch <cmd1> ;; <cmd2> [;; ...]` · `FastPath` / `GameThread` — run multiple commands separated by `;;`.
- `RconStats` · `FastPath` — uptime, sessions, queue depths, `Latency p95`, slowest command.
- `CheckServerTime` · `GameThread` — server local time (`GameThread` health check).
- `DumpProps [SteamID | rpcch]` · `GameThread` — dump UE4 properties to `UE4SS.log`.
- `ShutdownServer` · `GameThread` — graceful server shutdown.

## 2. Players, Dossier & Chat

- `ListPlayers` · `FastPath` — online players (name, Steam name, `SteamID64`, fame, balance, coordinates).
- `Whois <PlayerName | SteamID64>` (aliases: `Dossier`, `PlayerInfo`) · `FastPath` — full `SCUM.db` player dossier (online & offline).
- `Location [PlayerName | SteamID64]` · `GameThread` — player coordinates.
- `SendChat <type 0-7> "<message>" [SteamID64]` · `FastPath` / `GameThread` — send chat message (`0` local, `2` global, `3` squad, `4` yellow, `6` orange, `7` admin).
- `Announce "<message>"` · `GameThread` — center-screen announcement to all players.

## 3. Squads & Flags (Bases)

- `ListSquads` · `FastPath` — all squads (ID, name, score).
- `SquadInfo <SquadId | SquadName>` · `FastPath` — squad roster, roles, `SteamID64`.
- `ListSquadMembers <SquadId>` · `GameThread` — engine squad member list.
- `ListFlags` · `FastPath` — all flags/bases with owner, `FlagId`, `Base #N`, coordinates.
- `ListBases [filter]` · `FastPath` — all `SCUM.db` bases with element count and coordinates.
- `FindBaseNear <PlayerName|SteamID>` · `FastPath` — nearest base within 500m of an online player.
- `RepairBase <PlayerName|SteamID|BaseID> [radius_m=0]` · `FastPath` — restores `element_health = 1.0` in `SCUM.db`.
- `TransferBase <BaseID> <NewOwnerSteamID|PlayerName> [live]` · `FastPath` / `GameThread (live)` — transfers base ownership in `SCUM.db` (plus `NetMulticast_ChangeFlagOwner` with `live`).
- `DestroyFlag <FlagId>` · `GameThread` — destroys flag by `FlagId`.

## 4. Base Upgrade & Downgrade

Live per-element replacement (`GameThread` batched) with structural support preservation and post-pass restoration of non-container furniture (`Table`, `Bench`, `Rug`, `Stool`, `Chair`, `Sofa`, `Bed`).

- **`UpgradeBase <PlayerName|SteamID|BaseID> [tier=concrete|brick|metal|wood|step] [delay_ms=300] [radius_m=0]`** · `FastPath` + `GameThread (live)`
  - Upgrades modular base elements to the exact target tier (`concrete`, `brick`, `metal`, `wood`) or strictly `+1` level (`step` / `+1` / `next`) with zero tier overshooting and no restart required.
  - Examples: `UpgradeBase 12 brick`, `UpgradeBase 6 step`, `UpgradeBase 76561198016591498 concrete 150 150`.
- `UpgradeBaseStatus` · `FastPath` — active upgrade progress.
- `CancelUpgradeBase` · `FastPath` — cancel active upgrade.
- `DowngradeBase <PlayerName|SteamID|BaseID> [tier=brick|metal|wood|twig|step] [radius_m=0] [live]` · `FastPath` / `GameThread (live)` — downgrades modular base elements in `SCUM.db` (default, restart required) or live in-world (`live`).

## 5. Vehicles

- `ListVehicles` (alias: `ListSpawnedVehicles`) · `FastPath` — all `SCUM.db` vehicles.
- `BringVehicle <VehicleId> [PlayerName | SteamID64]` · `FastPath` + `GameThread` — brings vehicle (even from unloaded sectors) to player.
- `SpawnVehicle <VehicleId> [Count] <SteamID64 | Location X Y Z | X=... Y=... Z=...>` · `GameThread` — spawns vehicle and returns `vehicle_id=<id>`.
- `TeleportToVehicle <VehicleId> [SteamID64]` · `GameThread`
- `RenameVehicle <VehicleId> "<NewName>"` · `GameThread`
- `DestroyVehicle <VehicleId>` · `GameThread`
- `DestroyAllVehicles` · `GameThread`

## 6. Spawning & Cleanup

All `Spawn*` commands accept `<SteamID64>` or `Location <X> <Y> <Z>` / `Location "<X> <Y> <Z>"` / `X=... Y=... Z=...` (`[synth] pc = true` required for item/NPC `Location` spawns when no target player is used; `Count` capped at `1..100`):
- `SpawnItem`, `SpawnItem2`, `SpawnItems`, `SpawnAllItems`, `SpawnInventoryFullOf`
- `SpawnZombie`, `SpawnAnimal`, `SpawnArmedNPC`, `SpawnRandomZombie`, `SpawnRandomAnimal`, `SpawnBrenner`, `SpawnRazor`
- Cleanup (max radius `500m`): `DestroyAllItemsWithinRadius <Item> <Radius_m> [SteamID64]`, `DestroyZombiesWithinRadius`, `DestroyAllAnimalsWithinRadius`, `DestroyArmedNPCsWithinRadius`, `DestroyCorpsesWithinRadius`.

## 7. Economy & Fame

- `SetCurrencyBalance <0|1|2> <Amount> <Player>` / `ChangeCurrencyBalance` (`0` cash, `1` bank, `2` gold)
- `SetCurrencyBalanceToAllOnline` / `ChangeCurrencyBalanceToAllOnline`
- `SetFamePoints <Amount> <Player>` / `ChangeFamePoints` / `SetFamePointsToAllOnline`
- `ResetPlayerBalances <PlayerId> true`, `RandomizePriceDeltas`, `ResetEconomy`

## 8. Teleportation & Moderation

- `Unstuck [PlayerName | SteamID64]`, `Teleport <X> <Y> <Z> <SteamID64>`, `TeleportTo`, `TeleportToMe`, `TeleportTo3pm`
- `Kick` / `KickPlayer`, `Ban` / `BanPlayer`, `UnbanPlayer`
- `MutePlayer` / `UnmutePlayer`, `SilencePlayer` / `UnsilencePlayer`, `ListMutedPlayers`, `ListSilencedPlayers`
- `GrantElevatedStatus` / `RevokeElevatedStatus`
- `SetGodMode`, `SetImmortality`, `SetInfiniteStamina`, `SetInfiniteOxygen`, `SetInfiniteAmmo`
- `SetAttributes`, `SetSkillLevel`

## 9. Quests & Lockout Recovery

- `FindQuestLockouts` · `FastPath`, `DeleteActiveQuestsForUser <SteamID64>` · `FastPath`, `RunQuestUnstick` · `FastPath`

## 10. World, Time, Weather & Bunkers

- `SetTime <0..24>`, `SetTimeSpeed <Multiplier>`, `SetWeather <0..1>`, `ScheduleCargoDrop <Player>`, `ListActiveAbandonedBunkers`, `ListActiveSecretBunkers`

## 11. Dedicated Server Guardrails (`CommandPolicy`)

Client-only debug visualization commands, bare `loot`, and `RequiresOnlinePlayer` commands without online players are safely refused on `FastPath` to prevent dedicated server crashes.

## 12. Native Core Kernel Commands (`CoreKernelService` & `EventStream`)

- `ServerHealth` · `FastPath`, `PollEvents [SinceSeq]` · `FastPath`
- `WarnPlayer`, `HudMessage`, `KillFeed`, `SetLiveFame`, `SyncBalance`, `SavePlayer`, `KickNative`
- `DestroyBaseInRadius`, `DamageBaseElement`, `SetBaseOwner`, `ClearBaseOwner`, `TickBaseDecay`
- `LiveSquadInfo`, `CreateSquad`, `SquadAdd`, `SquadRemove`, `CleanupSquads`, `TournamentStatus`, `EndTournament`

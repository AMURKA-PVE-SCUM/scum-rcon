🌐 **Language / Язык:** [Русский](../../COMMANDS.md) · **English** | [← Home (README)](../../README.en.md)

# 📖 SCUM-RCON Command Reference (C++23 / UE4SS 4.0.0)

Up-to-date documentation for all administrative, service, and game commands verified on a live **SCUM-RCON v2.0.3** server (`412` unique commands in `ListCommands`, `462` entries in `verb_map`: `222` native + `240` blueprint).

> [!NOTE]
> **Syntax & Trailing Switches:**
> - The `#` prefix is optional (`ListPlayers` and `#ListPlayers` are equivalent), and command names are case-insensitive.
> - Commands marked **`FastPath`** run **off `GameThread`** (`< 1–15 ms`, zero impact on server tick).
> - Trailing switches can be appended to any command (see [api-reference.md](api-reference.md)):
>   - `json` / `--json` / `format=json` — structured JSON envelope instead of plain text;
>   - `dryrun` / `--dry-run` — preview mutating command plan without executing;
>   - `plan` / `--plan` — describe execution plan for any command without running it;
>   - `key=<id>` — idempotency key for safe retries;
>   - `offset=N`, `limit=N`, `page=N`, `per_page=N` — pagination for long list outputs.
> - Commands accepting `SteamID64` execute in server context; the target player does not need in-game admin rights.

---

## 📑 Table of Contents
1. [System & Diagnostics](#1-system--diagnostics)
2. [Players, Dossier & Chat](#2-players-dossier--chat)
3. [Squads & Flags (Bases)](#3-squads--flags-bases)
4. [Base Upgrade & Downgrade](#4-base-upgrade--downgrade)
5. [Vehicles & Logistics](#5-vehicles--logistics)
6. [Spawning & Cleanup](#6-spawning--cleanup)
7. [Economy & Fame Points](#7-economy--fame-points)
8. [Teleportation & Moderation](#8-teleportation--moderation)
9. [Quests & Lockout Recovery](#9-quests--lockout-recovery)
10. [World, Time, Weather & Bunkers](#10-world-time-weather--bunkers)
11. [Dedicated Server Guardrails](#11-dedicated-server-guardrails)
12. [Native Core Kernel Commands](#12-native-core-kernel-commands)

---

## 1. System & Diagnostics

- `ListCommands [json]` · `FastPath` — full sorted list of registered server commands (`412` unique commands).
- `ApiVersion [json]` (aliases: `Hello`, `Api`) · `FastPath` — API protocol version, build string (`SCUM-RCON 2.0.3+...`), and schema digest.
- `Help <CommandName> [json]` (aliases: `Man`, `Usage`) · `FastPath` — syntax and schema help for a command.
- `CommandSchema [CommandName] [json]` · `FastPath` — reflected argument schema for bots and control panels.
- `SetPaging [on|off|true|false|1|0|status] [json]` · `FastPath` — toggle response pagination at runtime without restarting.
- `batch <cmd1> ;; <cmd2> [;; ...]` · `FastPath` / `GameThread` — execute multiple commands separated by `;;`.
- `RconStats` · `FastPath` — uptime, active sessions, auth stats, `FastPath`/`GameThread` counts, queue depths, `Latency p95`, slowest command.
- `CheckServerTime` · `GameThread` — returns server local time (`GameThread` health check).
- `DumpProps [SteamID | rpcch]` · `GameThread` — dumps UE4 properties (`PlayerController` or `PlayerRpcChannel`) to `UE4SS.log`.
- `ShutdownServer` · `GameThread` — gracefully shuts down the game server.

---

## 2. Players, Dossier & Chat

- `ListPlayers` · `FastPath` — online players (character name, Steam name, `SteamID64`, fame, balance, coordinates) without spamming in-game chat.
- `Whois <PlayerName | SteamID64>` (aliases: `Dossier`, `PlayerInfo`) · `FastPath` — full `SCUM.db` player dossier (works for online and offline players).
- `Location [PlayerName | SteamID64]` · `GameThread` — shows player coordinates.
- `SendChat <type 0-7> "<message>" [SteamID64]` · `FastPath` / `GameThread` — sends an in-game chat message (`0` local, `2` global, `3` squad, `4` yellow, `6` orange, `7` admin). Example: `SendChat 2 "Scheduled restart in 10 minutes"`.
- `Announce "<message>"` · `GameThread` — displays a center-screen announcement to all players.

---

## 3. Squads & Flags (Bases)

- `ListSquads` · `FastPath` — all squads (ID, name, score).
- `SquadInfo <SquadId | SquadName>` · `FastPath` — squad roster with roles (`Leader` / `Member`) and `SteamID64`.
- `ListSquadMembers <SquadId>` · `GameThread` — lists squad members via SCUM engine.
- `ListFlags` · `FastPath` — all flags/bases with owner, `FlagId`, `Base #N`, and coordinates.
- `ListBases [filter]` · `FastPath` — all `SCUM.db` bases with `BaseID`, name, owner, element count, and coordinates.
- `FindBaseNear <PlayerName|SteamID>` · `FastPath` — nearest base within 500m of an online player.
- `RepairBase <PlayerName|SteamID|BaseID> [radius_m=0]` · `FastPath` — restores `element_health = 1.0` for all base elements in `SCUM.db`.
- `TransferBase <BaseID> <NewOwnerSteamID|PlayerName> [live]` · `FastPath` / `GameThread (live)` — transfers base ownership in `SCUM.db` (and broadcasts `NetMulticast_ChangeFlagOwner` with `live`).
- `DestroyFlag <FlagId>` · `GameThread` — removes a flag by `FlagId`.

---

## 4. Base Upgrade & Downgrade

Exact per-element live replacement (`GameThread` batched) with structural support preservation (`Spawn` before `Destroy`) and post-pass restoration of non-container furniture (`Table`, `Bench`, `Rug`, `Stool`, `Chair`, `Sofa`, `Bed`).

- **`UpgradeBase <PlayerName|SteamID|BaseID> [tier=concrete|brick|metal|wood|step] [delay_ms=300] [radius_m=0]`** · `FastPath` + `GameThread (live)`
  - Upgrades modular base elements to an exact target tier (`concrete`, `brick`, `metal`, `wood`) or strictly `+1` level (`step` / `+1` / `next`) with zero tier overshooting, zero lost elements/furniture, and no server restart required.
  - Examples: `UpgradeBase 12 brick`, `UpgradeBase 6 step`, `UpgradeBase 76561198016591498 concrete 150 150`.
- `UpgradeBaseStatus` · `FastPath` — shows active upgrade progress.
- `CancelUpgradeBase` · `FastPath` — safely cancels an active upgrade.
- **`DowngradeBase <PlayerName|SteamID|BaseID> [tier=brick|metal|wood|twig|step] [radius_m=0] [live]`** · `FastPath` / `GameThread (live)`
  - Downgrades modular base elements in `SCUM.db` (default, requires restart) or live in-world (`live`).
  - Examples: `DowngradeBase 12 metal`, `DowngradeBase 12 wood live`.

---

## 5. Vehicles & Logistics

- `ListVehicles` (alias: `ListSpawnedVehicles`) · `FastPath` — all vehicles in `SCUM.db` (ID, class, name, coordinates, owner).
- `BringVehicle <VehicleId> [PlayerName | SteamID64]` · `FastPath` + `GameThread` — brings a vehicle (including unloaded sectors) to a player.
- `SpawnVehicle <VehicleId> [Count] <SteamID64 | Location X Y Z | X=... Y=... Z=...>` · `GameThread` — spawns a vehicle near a player or at `Location` and returns `vehicle_id=<id>`.
  - Examples: `SpawnVehicle BPC_Laika 76561198016591498`, `SpawnVehicle BPC_Rager Location 432830.844 120837.445 11555.470`, `SpawnVehicle BPC_Laika X=432830.844 Y=120837.445 Z=11555.470`.
- `TeleportToVehicle <VehicleId> [SteamID64]` · `GameThread` — teleports a player to the vehicle.
- `RenameVehicle <VehicleId> "<NewName>"` · `GameThread` — renames a vehicle.
- `DestroyVehicle <VehicleId>` · `GameThread` — destroys a vehicle by ID.
- `DestroyAllVehicles` · `GameThread` — destroys all vehicles on the server.

---

## 6. Spawning & Cleanup

### Spawning
`Count` is capped at `1–100` per call. **All** `Spawn*` commands accept either `<SteamID64>` or `Location <X> <Y> <Z>` / `Location "<X> <Y> <Z>"` / `X=... Y=... Z=...` (`[synth] pc = true` in `config.ini` is required for item/inventory/NPC `Location` spawns without a target player):
- `SpawnItem <ItemId> [Count] <SteamID64 | Location X Y Z>`
- `SpawnItem2 <ItemId> [SteamID64 | Location X Y Z>`
- `SpawnItems <ItemId1> ... [SteamID64 | Location X Y Z>`
- `SpawnAllItems [SteamID64 | Location X Y Z]`
- `SpawnInventoryFullOf <Container> <Count> <Item> [SteamID64 | Location X Y Z]`
- `SpawnZombie <Asset> [Count] [SteamID64 | Location X Y Z]`
- `SpawnAnimal <Asset> [Count] [SteamID64 | Location X Y Z]`
- `SpawnArmedNPC <Asset> [Count] [SteamID64 | Location X Y Z]`
- `SpawnRandomZombie [Count] [SteamID64 | Location X Y Z]`
- `SpawnRandomAnimal [Count] [SteamID64 | Location X Y Z]`
- `SpawnBrenner [SteamID64 | Location X Y Z]`
- `SpawnRazor [SteamID64 | Location X Y Z]`

### Radius Cleanup (max 500m)
- `DestroyAllItemsWithinRadius <Item> <Radius_m> [SteamID64]` (note: item ID comes first)
- `DestroyZombiesWithinRadius <Radius_m> [SteamID64]`
- `DestroyAllAnimalsWithinRadius <Radius_m> [SteamID64]`
- `DestroyArmedNPCsWithinRadius <Radius_m> [SteamID64]`
- `DestroyCorpsesWithinRadius <Radius_m> [SteamID64]`

---

## 7. Economy & Fame Points

- `SetCurrencyBalance <CurrencyType 0|1|2> <Amount> <Player>` (`0` cash, `1` bank, `2` gold)
- `ChangeCurrencyBalance <CurrencyType 0|1|2> <Amount> <Player>`
- `SetCurrencyBalanceToAllOnline <CurrencyType 0|1|2> <Amount>`
- `ChangeCurrencyBalanceToAllOnline <CurrencyType 0|1|2> <Amount>`
- `SetFamePoints <Amount> <Player>` / `ChangeFamePoints <Amount> <Player>` / `SetFamePointsToAllOnline <Amount>`
- `ResetPlayerBalances <PlayerId> true`, `RandomizePriceDeltas`, `ResetEconomy`

---

## 8. Teleportation & Moderation

### Teleportation
- `Unstuck [PlayerName | SteamID64]` · `FastPath` (offline) / `GameThread` — lifts a stuck player `+1.5m`.
- `Teleport <X> <Y> <Z> <SteamID64>`
- `TeleportTo <TargetPlayer> [SteamID64]` / `TeleportToMe <PlayerName | SteamID64>` / `TeleportTo3pm [PlayerName | SteamID64]`

### Moderation & God Modes
- `Kick` / `KickPlayer`, `Ban` / `BanPlayer`, `UnbanPlayer <SteamID64>`
- `MutePlayer` / `UnmutePlayer`, `SilencePlayer` / `UnsilencePlayer`, `ListMutedPlayers`, `ListSilencedPlayers`
- `GrantElevatedStatus <SteamID64>` / `RevokeElevatedStatus <SteamID64>`
- `SetGodMode <true|false> [SteamID64]`, `SetImmortality <true|false> [SteamID64]`, `SetInfiniteStamina <true|false> [SteamID64]`, `SetInfiniteOxygen <true|false> [SteamID64]`, `SetInfiniteAmmo <true|false> [SteamID64]`
- `SetAttributes <Strength 1-8> <Constitution 1-5> <Dexterity 1-5> <Intelligence 1-5> <SteamID64>`
- `SetSkillLevel <Skill> <Level 0-5> [Percentage] <SteamID64>`

---

## 9. Quests & Lockout Recovery

- `FindQuestLockouts` · `FastPath` — finds lockout-prone active quests in `SCUM.db`.
- `DeleteActiveQuestsForUser <17-digit SteamID>` · `FastPath` — deletes active quests for a player.
- `RunQuestUnstick` · `FastPath` — bulk cleanup according to `[quests] blocked` in `config.ini`.

---

## 10. World, Time, Weather & Bunkers

- `SetTime <0..24>`, `SetTimeSpeed <Multiplier>`, `SetWeather <0..1>` (`0` clear, `1` storm)
- `ScheduleCargoDrop <Player>`, `ListActiveAbandonedBunkers`, `ListActiveSecretBunkers`

---

## 11. Dedicated Server Guardrails

Blocked at `CommandPolicy` (`FastPath`) to protect dedicated server stability:
1. **Client-only debug visualizers** (`VisualizePlayerAiming`, `VisualizeBulletTrajectories`, `ShowVehicleDebug`, etc.) — prevented `EXCEPTION_ACCESS_VIOLATION` crashes.
2. **Unsafe zero-arg calls:** bare `loot` is blocked; bare `VisualizeVehicleTrajectory` returns `usage:`.
3. **`RequiresOnlinePlayer` commands:** (`Knockout`, `Suicide`, `Inventory`, `EquipParachute`, etc.) immediately return `ERR: '...' requires an online player controller` on `FastPath` when no players are online.

---

## 12. Native Core Kernel Commands

- `ServerHealth` · `FastPath` — kernel health, server FPS, `avg/max tick`, `spikes>66ms`, `DB Worker`, `EventStream latest_seq`, `Engine Hooks`.
- `PollEvents [SinceSeq]` · `FastPath` — live kernel event stream (`pvp_kill`, `flag_overtake`, `vehicle_destroyed`, `player_login`, `player_logout`).
- `WarnPlayer <Player|SteamID> <Message> [DurationSec]`
- `HudMessage <all|Player|SteamID> <Message>`
- `KillFeed <SteamID64> <Prefix> <CharacterName> <Suffix>`
- `SetLiveFame <Player|SteamID> <Value>` / `SyncBalance <Player|SteamID> <CurrencyType(0..2)> <Amount>` / `SavePlayer <Player|SteamID>` / `KickNative <Player|SteamID> [Reason]`
- `DestroyBaseInRadius <X> <Y> <Z> <Radius_cm>` (max `50000 cm` = `500m`) / `DamageBaseElement` / `SetBaseOwner` / `ClearBaseOwner` / `TickBaseDecay`
- `LiveSquadInfo`, `CreateSquad`, `SquadAdd`, `SquadRemove`, `CleanupSquads`, `TournamentStatus`, `EndTournament`

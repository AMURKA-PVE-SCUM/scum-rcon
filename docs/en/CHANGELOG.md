🌐 **Language / Язык:** [Русский](../../CHANGELOG.md) · **English** | [← Home (README)](../../README.en.md)

# Changelog

All notable changes to **SCUM-RCON** are documented in this file.

Based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), following [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.3] — 2026-12-13

### Fixed & Improved
- **Accurate `UpgradeBase` without tier overshooting or element loss:**
  - `UpgradeBaseCommand` now uses exact per-element live replacement (`PlanUpgradeElements` + `ExecuteLiveDowngradeBatched`) instead of the game's `0.3m` sphere radius command (`AdminCommand_UpgradeBaseBuildingElementsWithinRadius`), eliminating tier overshooting (e.g., `UpgradeBase <base> brick` or `step` no longer jumps to `Cement`).
  - `ExecuteLiveDowngradeBatched` now spawns replacement elements **before** destroying old ones, preventing structural cascade collapses, and restores non-container placeables (`Table`, `Bench`, `Rug`, `Stool`, `Chair`, `Sofa`, `Bed`) onto the new floor.
- **Reverse `[uplink]` stability:** improved connection handling, `ping/pong` framing, and automatic reconnect reliability to `ScumRconApi` (`HMAC-SHA256`).
- **Fixed `purchased_entitlement_tag` SQLite error in `SCUM.log`:** removed `StashUserProfile` when creating synthetic controllers (`synth_caller.cpp`), eliminating `NOT NULL constraint failed: (1299)`.

## [2.0.2] — 2026-12-10

### Added & Fixed
- **Asynchronous vehicle ID detection in `SpawnVehicle`:** waits for `VehicleEntityId` actor or `SCUM.db` `vehicle_spawner` entry via `PendingVehicleSpawn`, teleports to `Location` when requested, and returns `vehicle_id=<id>`.
- **Extended `Location` coordinate parsing:** supports `Location X Y Z`, `Location "X Y Z"`, `Location X=... Y=... Z=...`, `Location "X=... Y=... Z=..."`, and bare `X=... Y=... Z=...`.
- **Optional `[Count]` in `SpawnVehicle`:** accepts `SpawnVehicle <VehicleId> [Count] <SteamID64 | Location ...>`.
- **Proper error code:** syntax/`usage:` errors return `invalid_argument` instead of `not_found`, without duplicate `ERR: ERR:` prefixes.

## [2.0.1] — 2026-12-10

### Added
- **`Location <X> <Y> <Z>` support for all `Spawn*` commands** (`SpawnVehicle`, `SpawnItem`, `SpawnItem2`, `SpawnItems`, `SpawnAllItems`, `SpawnInventoryFullOf`, `SpawnZombie`, `SpawnAnimal`, `SpawnArmedNPC`, `SpawnRandomZombie`, `SpawnRandomAnimal`, `SpawnBrenner`, `SpawnRazor`, etc.).
- **`SpawnVehicle` returns spawned `vehicle_id=<id>`** and invalidates `listvehicles` cache.

## [2.0.0] — 2026-11-30

First release on the modular C++23 codebase targeting UE4SS 4.0.0. See [CHANGELOG.md](../../CHANGELOG.md) for the full 2.0.0 and 1.x history.

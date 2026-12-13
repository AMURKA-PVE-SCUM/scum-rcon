🌐 **Язык / Language:** **Русский** · [English](docs/en/COMMANDS.md) | [← Главная (README)](README.md)

# 📖 Справочник команд SCUM-RCON (актуально для C++23 / UE4SS 4.0.0)

Актуальная документация по всем административным, сервисным и игровым командам, проверенным на живом сервере **SCUM-RCON v2.0.0** (`412` уникальных команд в `ListCommands`, `462` записи в `verb_map`: `222` native + `240` blueprint).

> 💡 **Примечания по синтаксису и флагам (switches):**
> - Префикс `#` необязателен (`ListPlayers` и `#ListPlayers` эквивалентны), регистр букв не имеет значения.
> - Команды с пометкой **`FastPath`** выполняются **вне `GameThread`** (`< 1–15 мс`, без нагрузки на тик сервера).
> - В конец любой команды можно добавить управляющие флаги (подробнее в [docs/api-reference.md](docs/api-reference.md)):
>   - `json` / `--json` / `format=json` — структурированный JSON-ответ вместо текста;
>   - `dryrun` / `--dry-run` — проверка плана выполнения разрушающей команды без изменений;
>   - `plan` / `--plan` — описание плана выполнения любой команды без запуска;
>   - `key=<id>` — ключ идемпотентности для безопасных повторов;
>   - `offset=N`, `limit=N`, `page=N`, `per_page=N` — постраничная выдача длинных списков (если включена пагинация).
> - Для команд, принимающих `SteamID64`, ID можно передать как аргумент цели. Такие RCON-вызовы выполняются в серверном контексте, а ID передаётся самой команде; права игрового администратора у целевого игрока не требуются.
> - Команды, которым нужна онлайн-цель, проверяют её наличие до передачи в игровой поток. Без явного SteamID команды, требующие контекст игрока, сохраняют прежнее поведение.

---

## 📑 Оглавление
1. [Системные команды и диагностика](#1-системные-команды-и-диагностика)
2. [Игроки, досье и чат](#2-игроки-досье-и-чат)
3. [Отряды и флаги (базы)](#3-отряды-и-флаги-базы)
4. [Постепенный апгрейд баз (Base Upgrade)](#4-постепенный-апгрейд-баз-base-upgrade)
5. [Транспорт и логистика (Vehicles)](#5-транспорт-и-логистика-vehicles)
6. [Спавн предметов, существ и очистка](#6-спавн-предметов-существ-и-очистка)
7. [Экономика и очки славы](#7-экономика-и-очки-славы)
8. [Телепортация и модерация](#8-телепортация-и-модерация)
9. [Квесты и устранение софтлоков](#9-квесты-и-устранение-софтлоков)
10. [Мир, время, погода и бункеры](#10-мир-время-погода-и-бункеры)
11. [Ограничения выделенного сервера](#11-ограничения-выделенного-сервера)

---

## 1. Системные команды и диагностика

### `ListCommands` · `FastPath`
Выводит полный отсортированный список всех зарегистрированных на сервере команд (`412` уникальных команд на живом сервере). Поддерживает `json`.
- **Синтаксис:** `ListCommands [json]`

### `ApiVersion` (алиасы: `Hello`, `Api`) · `FastPath`
Возвращает версию протокола API, строку сборки (`SCUM-RCON 2.0.0+...`) и поддерживаемые возможности.
- **Синтаксис:** `ApiVersion [json]`

### `Help` (алиасы: `Man`, `Usage`) · `FastPath`
Показывает справку и синтаксис по указанной команде из отражённой схемы и встроенного реестра.
- **Синтаксис:** `Help <CommandName> [json]`

### `CommandSchema` · `FastPath`
Возвращает отражённую схему параметров и типов для команд сервера (используется клиентами и ботами для валидации и генерации форм).
- **Синтаксис:** `CommandSchema [CommandName] [json]`

### `SetPaging` · `FastPath`
Включает или отключает пагинацию длинных ответов на лету (без перезапуска сервера, по умолчанию задаётся через `[rcon] paging_enabled` в `config.ini`).
- **Синтаксис:** `SetPaging [on|off|true|false|1|0|status] [json]`

### `batch` · `FastPath` / `GameThread`
Выполняет несколько RCON-команд за один запрос, разделённых `;;`.
- **Синтаксис:** `batch <cmd1> ;; <cmd2> [;; ...]`

### `RconStats` · `FastPath`
Показывает телеметрию RCON-сервера: аптайм, активные подключения, статистику авторизаций, число `FastPath` и `GameThread` команд, глубину очереди, максимальное время тика, `Latency p95` и самую медленную команду сессии.
- **Синтаксис:** `RconStats`

### `CheckServerTime` · `GameThread`
Возвращает текущее локальное время сервера (удобно использовать как health-check готовности `GameThread`).
- **Синтаксис:** `CheckServerTime`
- **Ответ:** `Server local time is 13:00.`

### `DumpProps` · `GameThread`
Выгружает UE4-свойства объекта (`PlayerController` или `PlayerRpcChannel`) в `UE4SS.log`.
- **Синтаксис:** `DumpProps [SteamID | rpcch]`

### `ShutdownServer` · `GameThread`
Корректно останавливает игровой сервер.
- **Синтаксис:** `ShutdownServer`

---

## 2. Игроки, досье и чат

### `ListPlayers` · `FastPath`
Список онлайн-игроков (имя персонажа, Steam-ник, `SteamID64`, слава, баланс, координаты). Не засоряет игровой чат.
- **Синтаксис:** `ListPlayers`

### `Whois` (алиасы: `Dossier`, `PlayerInfo`) · `FastPath`
Подробное досье игрока из `SCUM.db` (работает как для онлайн, так и для оффлайн игроков).
- **Синтаксис:** `Whois <PlayerName | SteamID64>`
- **Пример:** `Whois Viktoria_Kotova`

### `Location` · `GameThread`
Показывает координаты игрока.
- **Синтаксис:** `Location [PlayerName | SteamID64]`

### `SendChat` · `FastPath` (если нет онлайн-игроков) / `GameThread`
Отправляет сообщение в игровой чат.
- **Синтаксис:** `SendChat <type 0-7> "<message>" [SteamID64]`
- Для адресной отправки укажите SteamID64. Некорректный или отсутствующий в игре адресат возвращает ошибку.
- **Типы чата:** `0` локальный, `2` общий, `3` отряд, `4` жёлтый, `6` оранжевый, `7` админ.
- **Пример:** `SendChat 2 "Плановый рестарт через 10 минут"`

### `Announce` · `GameThread`
Показывает системное объявление по центру экрана всем игрокам.
- **Синтаксис:** `Announce "<message>"`

---

## 3. Отряды и флаги (базы)

### `ListSquads` · `FastPath`
Список всех отрядов сервера с ID, названием и очками.
- **Синтаксис:** `ListSquads`

### `SquadInfo` · `FastPath`
Детальный состав отряда с ролями (`Leader` / `Member`) и `SteamID64` участников.
- **Синтаксис:** `SquadInfo <SquadId | SquadName>`
- **Пример:** `SquadInfo 1`

### `ListSquadMembers` · `GameThread`
Выводит участников отряда средствами движка SCUM.
- **Синтаксис:** `ListSquadMembers <SquadId>`

### `ListFlags` · `FastPath`
Список всех флагов и баз на сервере с владельцем, `FlagId`, `Base #N` и координатами.
- **Синтаксис:** `ListFlags`

### `ListBases` · `FastPath`
Список всех баз в `SCUM.db` с `BaseID`, именем, владельцем, количеством элементов и координатами.
- **Синтаксис:** `ListBases [filter]`

### `FindBaseNear` · `FastPath`
Поиск ближайшей базы в радиусе 500 м от онлайн-игрока.
- **Синтаксис:** `FindBaseNear <PlayerName|SteamID>`

### `RepairBase` · `FastPath`
Восстанавливает `element_health = 1.0` для всех элементов базы в `SCUM.db`.
- **Синтаксис:** `RepairBase <PlayerName|SteamID|BaseID> [radius_m=0]`

### `TransferBase` · `FastPath` / `GameThread (live)`
Передаёт владение базой и всеми её элементами другому игроку в `SCUM.db`. С флагом `live` дополнительно рассылает `NetMulticast_ChangeFlagOwner` через `AConZBaseManager`.
- **Синтаксис:** `TransferBase <BaseID> <NewOwnerSteamID|PlayerName> [live]`

### `DestroyFlag` · `GameThread`
Удаляет флаг базы по `FlagId`.
- **Синтаксис:** `DestroyFlag <FlagId>`

---

## 4. Постепенный апгрейд баз (Base Upgrade)

Асинхронная система постепенного улучшения построек с защитой от переполнения сетевого буфера `FBitWriter`.

> ⚠️ **Важно:**
> - Для баз свыше `100` элементов минимальная задержка автоматически ограничивается `>= 120 мс/элемент`.
> - Поддерживается работа по `BaseID`, даже если владелец базы оффлайн (при наличии хотя бы 1 онлайн-игрока в мире).
> - Для радиуса свыше 3000 см (30 м) укажите конкретного игрока или базу через `UpgradeBase <PlayerName|SteamID|BaseID> step 120 <radius_m>`. Нативная команда возвращает ошибку для такого радиуса.

### `UpgradeBase` · `FastPath` + `GameThread (live)`
Поштучная live-замена модульных элементов базы до точного целевого тира (`concrete`, `brick`, `metal`, `wood`) или строго на `+1` уровень (`step` / `+1` / `next`) без перескока в бетон, без потери элементов/мебели и без рестарта сервера.
- **Синтаксис:** `UpgradeBase <PlayerName|SteamID|BaseID> [tier=concrete|brick|metal|wood|step] [delay_ms=300] [radius_m=0]`
- **Примеры:**
  - `UpgradeBase 12 brick`
  - `UpgradeBase 6 step`
  - `UpgradeBase 76561198016591498 concrete 150 150`

### `UpgradeBaseStatus` · `FastPath`
Показывает прогресс активного апгрейда (проход, элементы, операции, ETA).
- **Синтаксис:** `UpgradeBaseStatus`

### `CancelUpgradeBase` · `FastPath`
Безопасно отменяет активный апгрейд базы.
- **Синтаксис:** `CancelUpgradeBase`

### `DowngradeBase` · `FastPath` / `GameThread (live)`
Обходной даунгрейд модульных построек базы. По умолчанию обновляет `SCUM.db` (100% сохранность элементов; применяется после рестарта). С флагом `live` выполняет пакетную замену в мире без рестарта.
- **Синтаксис:** `DowngradeBase <PlayerName|SteamID|BaseID> [tier=brick|metal|wood|twig|step] [radius_m=0] [live]`
- **Пример:** `DowngradeBase 12 metal` или `DowngradeBase Viktoria_Kotova step`

---

## 5. Транспорт и логистика (Vehicles)

### `ListVehicles` (алиас: `ListSpawnedVehicles`) · `FastPath`
Список всего транспорта из `SCUM.db` (ID, класс, имя, координаты, владелец).
- **Синтаксис:** `ListVehicles`

### `BringVehicle` · `FastPath` (валидация) + `GameThread`
Доставляет транспорт (включая выгруженный в выгруженном секторе) к игроку.
- **Синтаксис:** `BringVehicle <VehicleId> [PlayerName | SteamID64]`
- Если онлайн несколько игроков, укажите цель. При неоднозначном имени используйте SteamID64.

### `SpawnVehicle` · `GameThread`
Спавнит транспорт рядом с игроком или по координатам `Location` и возвращает ID созданного транспорта (`vehicle_id=<id>`).
- **Синтаксис:** `SpawnVehicle <VehicleId> [Count] <SteamID64 | Location X Y Z | X=... Y=... Z=...>`
- **Примеры:**
  - `SpawnVehicle BPC_Laika 76561198016591498`
  - `SpawnVehicle BPC_Rager Location 432830.844 120837.445 11555.470`
  - `SpawnVehicle BPC_Laika X=432830.844 Y=120837.445 Z=11555.470`
  - `SpawnVehicle BPC_Laika Location "432830.844 120837.445 11555.470"`

### `TeleportToVehicle` · `GameThread`
Телепортирует игрока к указанному транспорту.
- **Синтаксис:** `TeleportToVehicle <VehicleId> [SteamID64]`

### `RenameVehicle` · `GameThread`
Переименовывает транспорт.
- **Синтаксис:** `RenameVehicle <VehicleId> "<NewName>"`

### `DestroyVehicle` · `GameThread`
Удаляет транспорт по ID.
- **Синтаксис:** `DestroyVehicle <VehicleId>`

### `DestroyAllVehicles` · `GameThread`
Удаляет весь транспорт на сервере.
- **Синтаксис:** `DestroyAllVehicles`

---

## 6. Спавн предметов, существ и очистка

При передаче `SteamID64` в конце команда выполняется в серверном контексте, а ID остаётся в аргументах команды. Так она не зависит от игровых прав целевого игрока. Для команд, размещающих объект у игрока, цель должна быть онлайн.

### Спавн
Для команд с аргументом `Count` действует предел 1–100 на один вызов. **Все** команды `Spawn*` поддерживают либо `<SteamID64>` целевого игрока, либо координаты `Location <X> <Y> <Z>` (или `Location "<X> <Y> <Z>"`). Для спавна по `Location` в командах предметов, инвентаря и существ требуется `[synth] pc = true` в `config.ini` (для `SpawnVehicle` достаточно любого онлайн-игрока или `[synth] pc = true`).
- `SpawnItem <ItemId> [Count] <SteamID64 | Location X Y Z>` — выдать предмет (пример: `SpawnItem Apple 5 76561198016591498` или `SpawnItem Apple 5 Location 100 200 300`)
- `SpawnItem2 <ItemId> [SteamID64 | Location X Y Z>` — выдать предмет (альтернативная команда)
- `SpawnItems <ItemId1> ... [SteamID64 | Location X Y Z>` — выдать набор предметов
- `SpawnAllItems [SteamID64 | Location X Y Z]` — заспавнить все предметы
- `SpawnInventoryFullOf <Container> <Count> <Item> [SteamID64 | Location X Y Z]` — заспавнить контейнер с предметами
- `SpawnZombie <Asset> [Count] [SteamID64 | Location X Y Z]` — заспавнить зомби
- `SpawnAnimal <Asset> [Count] [SteamID64 | Location X Y Z]` — заспавнить животное
- `SpawnArmedNPC <Asset> [Count] [SteamID64 | Location X Y Z]` — заспавнить вооружённого NPC
- `SpawnRandomZombie [Count] [SteamID64 | Location X Y Z]` — случайные зомби
- `SpawnRandomAnimal [Count] [SteamID64 | Location X Y Z]` — случайные животные
- `SpawnBrenner [SteamID64 | Location X Y Z]` — огнемётчик Brenner
- `SpawnRazor [SteamID64 | Location X Y Z]` — мутант Razor

### Очистка в радиусе
- `DestroyAllItemsWithinRadius <Item> <Radius_m> [SteamID64]` — **важно:** первым аргументом идёт ID предмета (пример: `DestroyAllItemsWithinRadius Apple 50 76561198016591498`)
- `DestroyZombiesWithinRadius <Radius_m> [SteamID64]`
- `DestroyAllAnimalsWithinRadius <Radius_m> [SteamID64]`
- `DestroyArmedNPCsWithinRadius <Radius_m> [SteamID64]`
- `DestroyCorpsesWithinRadius <Radius_m> [SteamID64]`

---

## 7. Экономика и очки славы

- `SetCurrencyBalance <CurrencyType 0|1|2> <Amount> <Player>` — установить баланс (`0` наличные, `1` банк, `2` золото)
- `ChangeCurrencyBalance <CurrencyType 0|1|2> <Amount> <Player>` — изменить баланс (`+/-`)
- `SetCurrencyBalanceToAllOnline <CurrencyType 0|1|2> <Amount>` — установить баланс всем онлайн
- `ChangeCurrencyBalanceToAllOnline <CurrencyType 0|1|2> <Amount>` — изменить баланс всем онлайн
- `SetFamePoints <Amount> <Player>` — установить славу
- `ChangeFamePoints <Amount> <Player>` — изменить славу (`+/-`)
- `SetFamePointsToAllOnline <Amount>` — установить славу всем онлайн
- `ResetPlayerBalances <PlayerId> true` — сбросить финансы и славу игрока
- `RandomizePriceDeltas` — пересчитать колебания цен у торговцев
- `ResetEconomy` — сбросить экономику торговцев

---

## 8. Телепортация и модерация

### Телепортация
- `Unstuck [PlayerName | SteamID64]` · `FastPath` (если оффлайн) / `GameThread` — поднять застрявшего игрока на `+1.5 м`
- `Teleport <X> <Y> <Z> <SteamID64>` — телепорт по координатам
- `TeleportTo <TargetPlayer> [SteamID64]` — телепорт к игроку
- `TeleportToMe <PlayerName | SteamID64>` — телепорт игрока к вызывающему
- `TeleportTo3pm [PlayerName | SteamID64]` — телепорт в случайную точку карты

### Модерация и режимы
- `Kick <PlayerName | SteamID64>` / `KickPlayer <PlayerName | SteamID64>`
- `Ban <PlayerName | SteamID64>` / `BanPlayer <PlayerName | SteamID64>`
- `UnbanPlayer <SteamID64>`
- `MutePlayer <PlayerName | SteamID64>` / `UnmutePlayer <PlayerName | SteamID64>`
- `SilencePlayer <PlayerName | SteamID64>` / `UnsilencePlayer <PlayerName | SteamID64>`
- `ListMutedPlayers` / `ListSilencedPlayers`
- `GrantElevatedStatus <SteamID64>` / `RevokeElevatedStatus <SteamID64>`
- `SetGodMode <true|false> [SteamID64]`
- `SetImmortality <true|false> [SteamID64]`
- `SetInfiniteStamina <true|false> [SteamID64]`
- `SetInfiniteOxygen <true|false> [SteamID64]`
- `SetInfiniteAmmo <true|false> [SteamID64]`
- `SetAttributes <Strength 1-8> <Constitution 1-5> <Dexterity 1-5> <Intelligence 1-5> <SteamID64>`
- `SetSkillLevel <Skill> <Level 0-5> [Percentage] <SteamID64>`

Все нативные команды, которым передан аргумент `SteamID64`, выполняются через серверный RCON-контекст; ID не заменяется `PlayerController` цели. Игровые права игрока не меняются. Для `SetAttributes` и `SetSkillLevel` цель обязательна и должна быть онлайн.

---

## 9. Квесты и устранение софтлоков

- `FindQuestLockouts` · `FastPath` — поиск проблемных активных квестов в `SCUM.db`
- `DeleteActiveQuestsForUser <17-digit SteamID>` · `FastPath` — удалить активные квесты игрока
- `RunQuestUnstick` · `FastPath` — массовая очистка зависших квестов по правилам `config.ini`

---

## 10. Мир, время, погода и бункеры

- `SetTime <0..24>` — установить время суток
- `SetTimeSpeed <Multiplier>` — скорость течения времени (`1` = стандарт)
- `SetWeather <0..1>` — погода (`0` ясно, `1` шторм)
- `ScheduleCargoDrop <Player>` — запланировать аирдроп
- `ListActiveAbandonedBunkers` — статус заброшенных бункеров
- `ListActiveSecretBunkers` — статус секретных бункеров

---

## 11. Ограничения выделенного сервера

Следующие команды движка **намеренно заблокированы** на уровне `CommandPolicy` (`FastPath`, без нагрузки на `GameThread`):

1. **Клиентская debug-отрисовка (вызывала краш `EXCEPTION_ACCESS_VIOLATION` при входе игрока на выделенном сервере):**
   `VisualizePlayerAiming`, `VisualizeBulletTrajectories`, `VisualizeAnimalLocation`, `VisualizeArmedNPCLocation`, `VisualizeBirdFlockLocations`, `VisualizeZombieLocation`, `DrawDebugZombieCapsulesOnLegacySpawnPoints`, `DrawEnemyHealthBars`, `DrawNearbyEncounters`, `ShowVehicleDebug`, `ToggleZombieNavigationLogging`, `ToggleFamePointsDebugVisualization`.
2. **Опасные вызовы без аргументов:**
   - Голый `loot` (без подкоманды) — заблокирован для предотвращения зависания `GameThread`.
   - Голый `VisualizeVehicleTrajectory` (без `<VehicleId>`) — выводит подсказку `usage:` вместо краша.
3. **Команды, требующие онлайн-контроллера (`RequiresOnlinePlayer`):**
   `AddBleedingInjury`, `AddPrisonerBodyEffect`, `AddRadiationPresence`, `RemoveBleedingInjury`, `RemovePrisonerBodyEffect`, `Knockout`, `KnockoutPrisoner`, `Inventory`, `EquipParachute`, `Flash`, `LeaveCorpse`, `Suicide`, `CrashMajestically`, `AdminLight`, `ApexFacility`, `SetFeatureFlag`, `SkipDiseaseIncubationStage`, `VisualizePath` — при отсутствии игроков онлайн мгновенно возвращают `ERR: '...' requires an online player controller` на `FastPath`.

---

## 12. Нативные команды ядра (`CoreKernelService` & `EventStream`)

- `ServerHealth` · `FastPath` — сводка ядра (`Server FPS`, `avg/max tick`, `spikes>66ms`, `DB Worker`, `EventStream latest_seq`, `Engine Hooks`)
- `PollEvents [SinceSeq]` · `FastPath` — чтение живых событий ядра (`pvp_kill`, `flag_overtake`, `vehicle_destroyed`, `player_login`, `player_logout`)
- `WarnPlayer <Player|SteamID> <Message> [DurationSec]` — цветное предупреждение на экран игрока (`ConZPlayerController::ShowWarningMessage`)
- `HudMessage <all|Player|SteamID> <Message>` — HUD-сообщение игроку или всем (`ConZGameMode::SendHUDMessageToAll` / `SendHUDMessageToClient`)
- `KillFeed <SteamID64> <Prefix> <CharacterName> <Suffix>` — кастомное сообщение в KillFeed
- `SetLiveFame <Player|SteamID> <Value>` — изменение Fame Points в реальном времени
- `SyncBalance <Player|SteamID> <CurrencyType(0..2)> <Amount>` — синхронизация реплицируемого баланса игрока
- `SavePlayer <Player|SteamID>` — принудительное сохранение состояния профиля (`SaveState`)
- `KickNative <Player|SteamID> [Reason]` — нативный кик через `ConZGameMode::KickPlayer`
- `DestroyBaseInRadius <X> <Y> <Z> <Radius_cm>` — удаление построек в радиусе, максимум 50000 см (500 м; `ConZBaseManager::NetMulticast_DestroyAllElementsInRadius`)
- `DamageBaseElement <BaseId> <ElementId> <X> <Y> <Z> <Damage>` — точечный урон элементу базы (`NetMulticast_ApplyDamageToBaseElement`)
- `SetBaseOwner <BaseId> <UserProfileId>` / `ClearBaseOwner <BaseId>` — назначить/снять владельца базы (`NetMulticast_SetBaseOwnerPlayerId` / `ClearBaseOwnerPlayerId`)
- `TickBaseDecay <DeltaSeconds>` — принудительный шаг распада баз (`NetMulticast_ProcessDecay`)
- `LiveSquadInfo <UserProfileId>` / `CreateSquad <SquadId>` / `SquadAdd <Player|SteamID> <SquadId>` / `SquadRemove <UserProfileId> [SquadId]` / `CleanupSquads` — прямое управление отрядами в `ConZGameState`
- `TournamentStatus` / `EndTournament` — статус и завершение турниров в `ConZGameState`

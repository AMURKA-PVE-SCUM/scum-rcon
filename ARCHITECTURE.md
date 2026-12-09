# Архитектура

SCUM-RCON — это сервер Source RCON, работающий внутри процесса выделенного сервера SCUM
(Unreal Engine 4.27, плагин загрузчика UE4SS 4.0.0). Он принимает TCP-клиентов RCON
(и при необходимости подключается по `[uplink]` к шлюзу `ScumRconApi`), проверяет команды,
маршрутизирует их либо в неигровой контур (`FastPath`), либо в игровой поток Unreal
(`GameThread`) и возвращает результат в виде ответа RCON.

## Содержание

- [Контекст и цели](#контекст-и-цели)
- [Диаграмма компонентов](#диаграмма-компонентов)
- [Слои и правило зависимостей](#слои-и-правило-зависимостей)
- [Поток обработки команды](#поток-обработки-команды)
- [Модель потоков](#модель-потоков)
- [Владение и время жизни](#владение-и-время-жизни)
- [Обработка ошибок и деградация](#обработка-ошибок-и-деградация)
- [Расширение: ICommandHandler и CommandRegistry](#расширение-icommandhandler-и-commandregistry)
- [Ограничения и известные компромиссы](#ограничения-и-известные-компромиссы)
- [Карта файлов](#карта-файлов)

## Контекст и цели

Выделенный сервер SCUM не имеет встроенного RCON-порта. Административные команды движка
существуют как `UFunction` на `UClass`-объектах (например,
`AdminCommand_UpgradeBaseBuildingElementsWithinRadius`), и единственный поддерживаемый
способ вызова их извне процесса — плагин загрузчика с доступом к отражению Unreal.

| Цель | Как достигается |
| --- | --- |
| Совместимость протокола | Бинарный формат Valve Source RCON, изолирован в модуле `rcon::protocol` |
| Отсутствие фризов GameThread | Явная политика команд: чистое чтение никогда не попадает в игровой поток |
| Один писатель SQLite | `db::DbContext::AssertWorkerThread()` и выделенный поток записи `DbWorker` |
| Наблюдаемость | Счётчики `RconStats` / `ServerHealth`, сведения о сборке, асинхронный аудит JSONL |
| Детерминированное завершение | RAII везде, только `std::jthread`, явный порядок остановки в `RconMod` |

## Диаграмма компонентов

```mermaid
flowchart TB
    subgraph client["RCON-клиент"]
        c1["rcon-cli / бот / веб-панель"]
    end

    subgraph dll["main.dll (плагин UE4SS)"]
        subgraph net["rcon / uplink"]
            srv["RconServer<br/>WSAPoll reactor + rate limiter"]
            up["UplinkClient<br/>Reverse RCON + HMAC-SHA256"]
            proto["rcon::protocol<br/>ParsePacket / BuildPacket / BuildReply"]
            audit["AsyncAuditLogger<br/>rcon-audit.jsonl"]
        end
        subgraph disp["dispatch"]
            pol["CommandPolicy<br/>GetCommandPolicy()"]
            reg["CommandRegistry<br/>ICommandHandler"]
            dis["CommandDispatcher"]
            trk["PlayerTracker"]
            cache["TtlResponseCache"]
        end
        subgraph conc["concurrency"]
            gts["GameThreadScheduler"]
            dbw["DbWorker<br/>1 writer + 2 readers"]
        end
        subgraph dom["domain"]
            snap["PlayerSnapshot"]
            upg["BaseUpgradeService"]
        end
        subgraph data["db"]
            ctx["DbContext"]
            repo["ScumDatabaseService<br/>+ Репозитории"]
        end
        subgraph ue["unreal"]
            refl["UnrealReflector / UFunctionCall"]
            kern["CoreKernelService"]
            base["BaseEngineService"]
            hooks["HookManager / DetourHook"]
            ev["EventStream"]
        end
        subgraph corel["core"]
            cfg["ConfigService"]
            log["Logger"]
        end
    end

    c1 <-->|"Source RCON (TCP)"| srv
    up <-->|"Reverse Uplink (TCP)"| c1
    srv --> proto --> dis
    up --> dis
    dis --> reg
    dis --> pol
    dis --> cache
    dis --> audit
    dis -->|"FastPath"| dbw
    dis -->|"GameLane"| gts
    gts --> refl
    dbw --> ctx --> repo
```

## Слои и правило зависимостей

Зависимости направлены строго сверху вниз (без циклов):
`mod` → `rcon` → `dispatch` → `concurrency` / `domain` / `api` / `schema` → `db` / `unreal` → `core`.
Слой `core` не зависит ни от одного доменного или движкового модуля.

## Поток обработки команды

1. `RconServer` (или `UplinkClient`) читает фрейм, проверяет авторизацию, лимит частоты
   (`command_rate_per_sec` / `command_burst`) и передаёт строку в `CommandDispatcher`.
2. `CommandDispatcher` разбирает аргументы и снимает хвостовые флаги (`json`, `dryrun`,
   `plan`, `key=`, `offset=/limit=/page=/per_page=`).
3. Проверяется идемпотентность (`TtlResponseCache`) и схема аргументов (`CommandSchemaRegistry`).
4. По `CommandPolicy` команда направляется либо:
   - в **FastPath** (пул рабочих потоков + `DbWorker`), не затрагивая `GameThread`;
   - либо в **GameThreadScheduler**, который дренирует задачи на `EngineTick` с бюджетом
     времени на тик (`12` задач / `4 мс` в обычном режиме).
5. Ответ нормализуется (пагинация при необходимости, либо JSON-конверт) и возвращается клиенту,
   а событие фиксируется в `AsyncAuditLogger`.

## Модель потоков

- **Reactor-поток (`RconServer`)**: `WSAPoll` для всех TCP-сессий, парсинг пакетов, auth/rate-limit.
- **Uplink-поток (`UplinkClient`)**: исходящее соединение к `ScumRconApi` с переподключением.
- **FastPath WorkerPool**: выполнение read-only и встроенных команд вне `GameThread`.
- **DbWorker**: 1 поток записи + 2 потока чтения SQLite (`SCUM.db` в WAL/read-only режимах).
- **GameThread**: единственный поток, имеющий право вызывать `UObject` / `UFunction` Unreal.
- **Audit-поток (`AsyncAuditLogger`)**: асинхронная запись `rcon-audit.jsonl` с ротацией на 10 МиБ.

## Владение и время жизни

Единый владелец жизненного цикла — `RconMod`. При выгрузке (`~RconMod`) остановка идёт
в строгом порядке: сначала сетевые слушатели (`RconServer`, `UplinkClient`), затем воркеры
(`CommandDispatcher` / `DbWorker`), затем хуки `HookManager`, затем логгер аудита.

## Обработка ошибок и деградация

- **Конфигурация (fail-closed):** любая ошибка парсинга или валидации `config.ini`
  отменяет запуск слушателя.
- **Перегрузка очередей:** при заполнении очередей `GameThread` или `DbWorker` команды
  отклоняются с кодом `busy` без блокировки сервера.
- **Сбой хуков движка:** при отсутствии `EngineTick` используется fallback через `ProcessEvent`.

## Расширение: ICommandHandler и CommandRegistry

Новые встроенные команды реализуют интерфейс `ICommandHandler` (`Execute(CommandContext&)`,
`IsMutating()`) и регистрируются в `CommandDispatcher::RegisterBuiltinCommands()` в
`src/dispatch/builtin_commands.cpp`.

## Ограничения и известные компромиссы

- Source RCON не шифрует трафик (используйте loopback + SSH/VPN или `[uplink]`).
- Единый пароль для всех RCON-клиентов (разграничение прав реализуется во внешнем шлюзе).
- Отражённые команды движка не содержат флага необязательности аргументов в метаданных UE4.

## Карта файлов

- `include/scum_rcon/core/` и `src/core/` — конфигурация (`config.cpp`), логирование, версия.
- `include/scum_rcon/rcon/` и `src/rcon/` — бинарный протокол, `RconServer`, `UplinkClient`, `AsyncAuditLogger`.
- `include/scum_rcon/dispatch/` и `src/dispatch/` — диспетчер, встроенные команды, политики, пагинация, валидатор.
- `include/scum_rcon/concurrency/` и `src/concurrency/` — `GameThreadScheduler`, `DbWorker`.
- `include/scum_rcon/db/` и `src/db/` — `DbContext` и SQLite-репозитории.
- `include/scum_rcon/unreal/` и `src/unreal/` — отражение UE4, хуки, `EventStream`.
- `include/scum_rcon/mod/` и `src/mod/` — интеграция с UE4SS (`RconMod`, `dllmain.cpp`).

🌐 **Язык / Language:** **Русский** · [English](en/runbook.md) | [← Главная (README)](../README.md)

# Руководство по эксплуатации (Runbook)

Регламентные процедуры эксплуатации SCUM-RCON на выделенном сервере SCUM: установка,
проверка сборки, диагностика при запуске, разбор инцидентов, откат и работа с журналом
аудита.

Ожидаемая структура файлов (имя папки мода может быть любым — `config.ini` ищется
относительно `main.dll`):

```
<GameDir>/Binaries/Win64/ue4ss/
├── UE4SS.dll
├── UE4SS-settings.ini
├── UE4SS.log
└── Mods/<ПапкаМода>/
    ├── config.ini
    ├── enabled.txt
    └── dlls/
        ├── main.dll
        ├── rcon-audit.jsonl
        └── rcon-events.jsonl
```

## Содержание

- [Установка](#установка)
- [Проверка сборки](#проверка-сборки)
- [Проверки при запуске](#проверки-при-запуске)
- [Инциденты](#инциденты)
- [Откат](#откат)
- [Работа с журналом аудита](#работа-с-журналом-аудита)
- [Регулярное обслуживание](#регулярное-обслуживание)

## Установка

1. Остановите игровой сервер и убедитесь, что `SCUMServer.exe` завершил работу.
2. Сделайте резервную копию текущей DLL:

   ```powershell
   $mod = 'C:\SCUM\SCUM\Binaries\Win64\ue4ss\Mods\SCUM_RCON'
   Copy-Item "$mod\dlls\main.dll" "$mod\dlls\main.dll.bak" -Force
   ```

3. Скопируйте новый `main.dll` в `<ПапкаМода>/dlls/`.
4. Убедитесь, что в папке мода есть `enabled.txt` и `config.ini` (см. [docs/configuration.md](configuration.md)).
   Задайте реальный `password` (минимум 8 символов) и безопасный `bind_address` (или настройте `[uplink]`).
   Порядок поиска `config.ini`:
   1. `<родитель папки dlls>/config.ini` → `<ПапкаМода>/config.ini`
   2. `dlls/config.ini`
   3. `config.ini` в рабочем каталоге процесса или до 8 каталогов выше.
5. Добавьте `SCUMServer.exe` и папку `ue4ss` в исключения антивируса/EDR (без этого
   могут блокироваться inline-хуки UE4SS).
6. Запустите сервер и проверьте `UE4SS.log`.

Если `config.ini` отсутствует, плагин создаст шаблон с `password = CHANGE_ME_BEFORE_USE`,
запишет `config.ini not found - a default template was written; set a password and restart`
и не запустит слушатель.

## Проверка сборки

Сравните SHA-256 установленной DLL с `SHA256SUMS.txt`:

```powershell
(Get-FileHash .\<ПапкаМода>\dlls\main.dll -Algorithm SHA256).Hash
```

Сборка рассчитана на **UE4SS 4.0.0**. Другая мажорная версия UE4SS приведёт к ошибке
загрузки или сбою при первом обращении к движку.

## Проверки при запуске

### 1. Загрузчик и слушатель активны

Проверьте `UE4SS.log` (записи начинаются с `[SCUM-RCON][LEVEL]`):

```
[SCUM-RCON][INFO] SCUM-RCON 2.0.0+<commit> Release (MSVC ...)
[SCUM-RCON][INFO] database worker started; SQLite is forbidden on the game thread
[SCUM-RCON][INFO] engine-caps: executor=1 destroy=1 spawn=1 static_load=1 transfer=1
[SCUM-RCON][INFO] game-thread drain installed via EngineTick pre-callback
[SCUM-RCON][INFO] SCUM-RCON ready - listening on 0.0.0.0:27020 (WSAPoll Reactor + WorkerPool)
[SCUM-RCON][INFO] SCUM-RCON READY - server up (tick loop live); commands enabled
```

Расшифровка проблемных строк:

| Строка в логе | Причина |
| --- | --- |
| `database worker started` отсутствует | Ошибка запуска воркера БД; команды к БД будут возвращать отказ очереди |
| `engine-caps: executor=0` | Не найден нативный исполнитель команд; большинство админ-команд не сработает |
| `game-thread drain on FALLBACK path (ProcessEvent)` | Работает, но медленнее; включите `HookEngineTick = 1` в `UE4SS-settings.ini` |
| `startup aborted: no safe game-thread command drain` | Нет доступного хука; исправьте настройки UE4SS и перезапустите сервер |
| `configuration rejected:` + строки `field: message` | Ошибка валидации `config.ini`; слушатель не запущен |

### 2. Проверка ответа RCON и игрового потока

Выполните по очереди:
- `ServerHealth` — проверка состояния ядра, FPS сервера и воркера БД;
- `ListCommands` — проверка собранной карты команд;
- `ListPlayers` — проверка доступа к `SCUM.db` и онлайн-контроллерам;
- `CheckServerTime` — проверка прохождения команды через `GameThread`;
- `RconStats` — проверка статистики подключений и задержек.

## Инциденты

- **Порт не отвечает / `connection refused`:** проверьте, что сервер не отклонил `config.ini`
  (смотрите `configuration rejected:` в `UE4SS.log`), и проверьте `bind_address` / файрвол.
  Если используете хостинг с закрытыми портами — переключитесь на `[uplink]` (см. `HOSTING_GUIDE.md`).
- **Ошибка авторизации / блокировка IP:** после 5 неудачных попыток (`max_auth_failures`)
  IP блокируется на 300 секунд. Проверьте пароль и дождитесь истечения окна блокировки.
- **Команда возвращает `ERR: '...' requires an online player controller`:** команда требует
  живой контроллер игрока, а на сервере нет онлайн-игроков (или не передан `SteamID64`).
- **Ошибки `busy` / переполнение очереди:** проверьте `RconStats` (глубина очереди `GameThread`
  или `DB Worker`) и частоту опроса внешними ботами.

## Откат

1. Остановите игровой сервер (`SCUMServer.exe`).
2. Восстановите `main.dll.bak` в `<ПапкаМода>/dlls/main.dll` (и при необходимости
   предыдущий `config.ini`).
3. Запустите сервер и проверьте `ServerHealth`.

## Работа с журналом аудита

Файл `rcon-audit.jsonl` пишется рядом с `main.dll` в формате JSON Lines (одна строка —
одна выполненная команда: `ts_ms`, `peer`, `verb`, `lane`, `us`, `request_id`, `outcome`, `ok`).
При достижении `10 МиБ` выполняется автоматическая ротация.

## Регулярное обслуживание

- Проверяйте счётчик отброшенных записей аудита и `p95` задержки в `RconStats`.
- Перед обновлением сборки игры SCUM делайте резервную копию `SCUM.db` и проверяйте
  `ListCommands json` (хэш `schema`) после обновления.

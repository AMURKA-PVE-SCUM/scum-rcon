# SCUM-RCON

[![CI](https://github.com/scum-rcon/scum-rcon/actions/workflows/ci.yml/badge.svg)](https://github.com/scum-rcon/scum-rcon/actions/workflows/ci.yml)
[![CodeQL](https://github.com/scum-rcon/scum-rcon/actions/workflows/codeql.yml/badge.svg)](https://github.com/scum-rcon/scum-rcon/actions/workflows/codeql.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![C++23](https://img.shields.io/badge/C%2B%2B-23-00599C.svg)](CMakeLists.txt)

Серверный плагин **Valve Source RCON** для выделенных серверов SCUM, загружаемый через
**UE4SS 4.0.0** на **Unreal Engine 4.27**. Написан на C++23 для Windows x64, с полной
изоляцией работы SQLite от игрового потока.

> Статус: **версия 2.0.0**. Слои протокола, планировщика, конфигурации и работы с БД
> покрыты автоматическими юнит-тестами и проверены на живом выделенном сервере SCUM
> (см. [docs/release-process.md](docs/release-process.md)).

---

## Зачем нужен этот плагин

Выделенные серверы SCUM предоставляют администрирование через `AdminCommands` Unreal,
которые доступны только из консоли сервера или игрового чата. Этот плагин добавляет
стандартный слушатель Source RCON, чтобы внешние инструменты (панели управления, боты,
CI-тесты) могли запрашивать и изменять состояние сервера без игрового клиента, при этом
все вызовы Unreal выполняются в игровом потоке (`GameThread`), а все обращения к SQLite —
в отдельном рабочем потоке.

## Возможности

- TCP-сервер Source RCON с аутентификацией, блокировкой по IP при подборе пароля,
  белым списком IP, лимитами подключений и ограничением частоты команд на соединение.
- Исходящий **обратный RCON-туннель** (`[uplink]`, аутентификация HMAC-SHA256) для
  игровых хостингов, где входящие пользовательские TCP-порты закрыты файрволом/NAT.
- Два контура исполнения: неблокирующий быстрый путь (`FastPath`) для чистого чтения и
  ограниченный планировщик игрового потока (`GameThread`) для операций с объектами Unreal.
- Репозитории игроков, отрядов, экономики, транспорта, квестов и баз поверх SQLite в
  отдельном рабочем потоке (с автопоиском `-savedir` / `-userdir` и ручным переопределением
  через `[db] path`).
- Структурированный вывод JSON (`json`), пагинация ответов (`paging_enabled`, `SetPaging`,
  `offset=/limit=/page=/per_page=`), режимы `dryrun`/`plan`, ключи идемпотентности
  (`key=`) и пакетное выполнение (`batch`).
- Структурированный журнал аудита JSONL (`request_id`, `verb`, `lane`, `outcome`, `latency`)
  с ротацией и учётом отброшенных записей.
- Операционная телеметрия через `RconStats` и `ServerHealth`, поток живых событий
  (`PollEvents`), отражённая схема команд (`CommandSchema`, `ApiVersion`) и сведения
  о сборке в логах запуска.
- Справочник команд описан в [COMMANDS.md](COMMANDS.md), таблицы политик — в
  [include/scum_rcon/dispatch/command_policy.hpp](include/scum_rcon/dispatch/command_policy.hpp).

## Архитектура вкратце

```
 RCON-клиент ──TCP──▶ RconServer reactor (WSAPoll)
                          │  разбор / авторизация / лимиты
                          ├── FastPath ───▶ CommandDispatcher (только чтение, вне GameThread)
                          └── GameLane ───▶ GameThreadScheduler ──▶ Unreal AdminCommands
                                                    │
                                      SQLite worker ┴──▶ SCUM.db
```

Полная модель компонентов, владение потоками и стратегия обработки ошибок: [ARCHITECTURE.md](ARCHITECTURE.md).
Модель безопасности и границы доверия: [SECURITY.md](SECURITY.md).

## Требования

| Компонент | Версия |
|---|---|
| Выделенный сервер SCUM | Steam build `26864403` |
| Загрузчик UE4SS | 4.0.0 |
| Windows | 10/11 или Server 2019+ x64 |
| Инструментарий сборки | MSVC 19.4x (VS 2022/2026 Build Tools), CMake ≥ 3.22 |
| Среда выполнения | Статический MSVC runtime (`/MT`), установка Redistributable не требуется |

## Сборка

```powershell
# Основной путь (CMake + CTest)
cmake --preset windows-x64-release -DUE4SS_IMPORT_LIB=C:\SCUM\ue4ss\UE4SS.dll
cmake --build --preset windows-x64-release
ctest --preset windows-x64-release --output-on-failure

# Запасной путь без CMake (прямой вызов MSVC, те же исходники)
.\build.ps1 -Ue4ssDll C:\SCUM\ue4ss\UE4SS.dll -Configuration Release
```

Плагин линкуется с библиотекой импорта, сгенерированной из точной версии `UE4SS.dll`,
поэтому случайное обновление загрузчика не приведёт к скрытому несоответствию ABI.
Итоговый файл `main.dll` появляется в `build\`.

Запуск юнит-тестов:

```powershell
ctest --preset windows-x64-release --output-on-failure
# или напрямую:
.\build\cmake\Release\scum_rcon_unit_tests.exe
```

## Установка

1. Остановите сервер. Сделайте резервную копию `main.dll`, `config.ini` и текущего сохранения.
2. Скопируйте `main.dll` в `<ПапкаМода>\dlls\` (обычно
   `SCUM\Binaries\Win64\ue4ss\Mods\SCUM_RCON\dlls\`; имя папки может быть любым — плагин
   ищет `config.ini` относительно расположения DLL).
3. Убедитесь, что `enabled.txt` и `config.ini` находятся рядом с папкой `dlls\`.
4. Задайте надёжный пароль в `[rcon] password`, затем запустите сервер.
5. Проверьте работу командами `ServerHealth`, `ListCommands`, `ListPlayers`, `RconStats`,
   `PollEvents 0 json`.

Пошаговые инструкции по эксплуатации, разбор инцидентов и откат: [docs/runbook.md](docs/runbook.md).
Справочник конфигурации: [docs/configuration.md](docs/configuration.md).

## Конфигурация

```ini
[rcon]
enabled = true
bind_address = 127.0.0.1
port = 27020
password = <надёжный общий секрет>
allowed_ips = 127.0.0.1
command_rate_per_sec = 50
command_burst = 100
paging_enabled = true

[logging]
level = info
```

Конфигурация проверяется перед применением: пароль по умолчанию, некорректный IPv4-адрес
привязки или ошибка в белом списке прерывают запуск плагина вместо тихой деградации.
Протокол Source RCON не шифруется — привязывайте порт к `127.0.0.1` или частной сети
(см. [SECURITY.md](SECURITY.md)).

## Наблюдаемость

- При старте пишется строка `SCUM-RCON <версия>+<коммит> <конфигурация> (MSVC …, <дата>)`.
- `RconStats` показывает аптайм, подключения, статистику авторизаций, счётчики контуров,
  глубину очереди, p95/максимальную задержку и число отброшенных записей аудита.
- `rcon-audit.jsonl` фиксирует `ts_ms`, `peer`, `verb`, `lane`, `us`, `request_id`,
  `outcome`, `ok`. Подробности: [docs/observability.md](docs/observability.md).

## Структура репозитория

```
include/scum_rcon/    публичные заголовки, по папке на каждый ограниченный контекст
src/                  реализация, зеркально повторяющая include/scum_rcon
tests/                фреймворк, юнит-тесты, интеграционный набор, заглушки UE4SS
docs/                 архитектурные решения (ADR), runbook, модель угроз, процесс релиза
scripts/              вспомогательные скрипты сборки, релиза и проверки цепочки поставок
resources/            шаблон ресурса версии Windows
```

## Участие в разработке

Используйте Conventional Commits, обязательные тесты при изменении поведения и ноль
новых предупреждений при `/W4`. Подробнее: [CONTRIBUTING.md](CONTRIBUTING.md) и
[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).

## Безопасность

Сообщайте об уязвимостях конфиденциально, как описано в [SECURITY.md](SECURITY.md).
Не открывайте публичный issue для эксплуатируемых проблем.

## Лицензия

MIT — см. [LICENSE](LICENSE).

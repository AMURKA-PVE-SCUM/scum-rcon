<div align="center">

🌐 **Язык / Language:** **Русский** · [English](README.en.md)

# SCUM-RCON

**Серверный плагин Valve Source RCON для выделенных серверов SCUM**  
Работает на базе **UE4SS 4.0.0** (Unreal Engine 4.27 · Windows x64 · C++23)

[![Release](https://img.shields.io/github/v/release/AMURKA-PVE-SCUM/scum-rcon?label=Релиз&color=blue)](https://github.com/AMURKA-PVE-SCUM/scum-rcon/releases/latest)
[![Issues](https://img.shields.io/github/issues/AMURKA-PVE-SCUM/scum-rcon?label=Issues&color=orange)](https://github.com/AMURKA-PVE-SCUM/scum-rcon/issues)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![UE4SS](https://img.shields.io/badge/UE4SS-4.0.0-blueviolet.svg)](https://github.com/AMURKA-PVE-SCUM/scum-rcon/releases/latest)

[Скачать релиз](https://github.com/AMURKA-PVE-SCUM/scum-rcon/releases/latest) · [Справочник команд](COMMANDS.md) · [Настройка `config.ini`](docs/configuration.md) · [Гайд для хостингов](HOSTING_GUIDE.md) · [Сообщить об ошибке](https://github.com/AMURKA-PVE-SCUM/scum-rcon/issues)

</div>

---

## О проекте

Выделенные серверы **SCUM** не имеют встроенного RCON-сервера — административные команды `AdminCommands` доступны только из игровой консоли или чата. **SCUM-RCON** добавляет полноценный, высокопроизводительный интерфейс управления сервером для панелей, ботов и административных утилит без необходимости запускать игровой клиент.

Плагин спроектирован с упором на стабильность тикрейта:
- команды чтения выполняются в неблокирующем быстром контуре (`FastPath`) вне игрового потока;
- работа с `SCUM.db` (SQLite) полностью вынесена в отдельный рабочий поток;
- изменения игрового мира выполняются через ограниченный по времени планировщик `GameThread`.

> [!TIP]
> **Новое в v2.0.3:** точное live-обновление баз (`UpgradeBase`) по конкретному уровню или пошагово (`step`) без перескока в бетон и без потери элементов/мебели, улучшенная стабильность обратного туннеля `[uplink]`, исправление SQLite-ошибки `purchased_entitlement_tag` в `SCUM.log`, а также полная английская документация (`RU / EN`).

---

## Возможности

| Категория | Что умеет плагин |
| --- | --- |
| **Протокол и сеть** | Классический **Valve Source RCON** (TCP), белый список `allowed_ips`, защита от брутфорса (`max_auth_failures`), лимит сессий и ограничение частоты команд (`command_rate_per_sec` / `command_burst`). |
| **Обратный туннель `[uplink]`** | Исходящее подключение к шлюзу `ScumRconApi` с аутентификацией **HMAC-SHA256** — работает на игровых хостингах (`xlgames`, `gghost`, `g-portal`), где входящие TCP-порты закрыты NAT/файрволом. |
| **Производительность** | Разделение на `FastPath` (чтение без нагрузки на FPS сервера) и `GameThreadScheduler` (вызов нативных `AdminCommands`). |
| **Работа с `SCUM.db`** | Потокобезопасные запросы по игрокам, отрядам, экономике, транспорту, квестам и базам. Автоматический поиск `-savedir` / `-userdir` и поддержка ручного пути `[db] path`. |
| **API для ботов и панелей** | Структурированный вывод `json`, пагинация (`paging_enabled`, `SetPaging`, `offset=/limit=/page=/per_page=`), режимы `dryrun` / `plan`, ключи идемпотентности `key=`, пакетные запросы `batch`. |
| **Наблюдаемость и аудит** | Метрики `RconStats` и `ServerHealth`, поток живых событий `PollEvents`, отражённая схема команд `CommandSchema` / `ApiVersion` и журнал аудита `rcon-audit.jsonl` с авторотацией. |

---

## Архитектура вкратце

```text
 RCON-клиент / бот ──TCP──▶ RconServer (WSAPoll) / UplinkClient (HMAC-SHA256)
                                │  разбор / авторизация / лимиты
                                ├── FastPath ──▶ CommandDispatcher (вне GameThread)
                                └── GameLane ──▶ GameThreadScheduler ──▶ Unreal AdminCommands
                                                        │
                                          SQLite worker ┴──▶ SCUM.db
```

---

## Требования

| Компонент | Требование |
| --- | --- |
| **ОС** | Windows 10 / 11 или Windows Server 2019+ (x64) |
| **Загрузчик** | **UE4SS 4.0.0** |
| **Зависимости** | Не требуются — `main.dll` собран со статическим MSVC runtime (`/MT`) |

---

## Установка

1. **Остановите сервер SCUM** и сделайте резервную копию текущего `config.ini` и сохранения `SCUM.db`.
2. **Скачайте архив** [`SCUM-RCON-2.0.3-Win64.zip`](https://github.com/AMURKA-PVE-SCUM/scum-rcon/releases/latest) из раздела **Releases** (исходный код для установки не нужен).
3. **Распакуйте содержимое** в каталог сервера, чтобы получилась структура:
   ```text
   SCUM\Binaries\Win64\ue4ss\Mods\SCUM_RCON\
   ├── config.ini
   ├── enabled.txt
   └── dlls\
       └── main.dll
   ```
4. **Настройте `config.ini`:** задайте надёжный пароль в `[rcon] password` (или настройте `[uplink]` для хостинга). Подробнее — в [docs/configuration.md](docs/configuration.md) и [HOSTING_GUIDE.md](HOSTING_GUIDE.md).
5. **Запустите сервер** и проверьте в `UE4SS.log` строку готовности `SCUM-RCON READY`, затем выполните проверочные команды:
   ```text
   ServerHealth
   ListCommands
   ListPlayers
   RconStats
   PollEvents 0 json
   ```

> [!IMPORTANT]
> Протокол Source RCON передаёт данные по TCP **без шифрования**. Не открывайте прямой RCON-порт в публичный интернет: используйте `bind_address = 127.0.0.1` + SSH/VPN-туннель, частную сеть управления или режим `[uplink]`.

---

## Быстрая конфигурация

<details>
<summary><b>Вариант 1: Прямое подключение (VPS / выделенный сервер / SSH-туннель)</b></summary>

```ini
[rcon]
enabled              = true
bind_address         = 127.0.0.1
port                 = 27020
password             = ВАШ_НАДЁЖНЫЙ_ПАРОЛЬ_ОТ_32_СИМВОЛОВ
allowed_ips          = 127.0.0.1
command_rate_per_sec = 50
command_burst        = 100
paging_enabled       = true

[logging]
level = info
```

</details>

<details>
<summary><b>Вариант 2: Игровой хостинг с закрытыми портами (Reverse Uplink)</b></summary>

```ini
[rcon]
enabled = false

[uplink]
enabled      = true
host         = api.ваш-домен.ru
port         = 27025
server_id    = main
secret       = ВАШ_ОБЩИЙ_СЕКРЕТ_HMAC
reconnect_ms = 5000

[logging]
level = info
```

</details>

Полное описание всех секций и параметров на русском языке: [docs/configuration.md](docs/configuration.md).

---

## Документация

| Документ | Описание |
| --- | --- |
| [COMMANDS.md](COMMANDS.md) | Полный справочник команд (`412` команд, `FastPath` / `GameThread`, флаги `json`, `dryrun`, `plan`, пагинация) |
| [docs/configuration.md](docs/configuration.md) | Подробный справочник параметров `config.ini` и правил валидации |
| [HOSTING_GUIDE.md](HOSTING_GUIDE.md) | Инструкция для игровых хостингов (`xlgames`, `gghost`, `G-Portal` и др.) |
| [docs/api-reference.md](docs/api-reference.md) | Контракт API, JSON-формат ответов, коды ошибок, идемпотентность |
| [docs/runbook.md](docs/runbook.md) | Эксплуатация, диагностика по `UE4SS.log`, инциденты и откат |
| [SECURITY.md](SECURITY.md) | Модель угроз и чек-лист безопасности |
| [CHANGELOG.md](CHANGELOG.md) | История изменений |

---

## Сообщить об ошибке

Нашли баг, падение, неточность в команде или есть предложение по улучшению?  
Пожалуйста, создайте обращение в разделе **[GitHub Issues](https://github.com/AMURKA-PVE-SCUM/scum-rcon/issues)**.

Чтобы мы быстрее разобрались, приложите к обращению:
1. Версию плагина (из `UE4SS.log` или `ApiVersion`).
2. Фрагмент `UE4SS.log` с ошибкой или предупреждениями `[SCUM-RCON]`.
3. Ваш `config.ini` (**обязательно удалите или скройте `password` и `secret`!**).
4. Команду и шаги для воспроизведения проблемы.

---

## Лицензия

Проект распространяется под лицензией **MIT** — подробности в файле [LICENSE](LICENSE).

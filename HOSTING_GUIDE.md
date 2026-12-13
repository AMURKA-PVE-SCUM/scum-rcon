🌐 **Язык / Language:** **Русский** · [English](docs/en/HOSTING_GUIDE.md) | [← Главная (README)](README.md)

# Подключение SCUM на игровых хостингах (xlgames, gghost, G-Portal, PingPerfect)

На игровых хостингах (**xlgames**, **gghost**, **G-Portal**, **PingPerfect**, **GTXGaming** и др.) у администратора обычно есть только **FTP/SFTP и веб-панель хостинга**, без доступа к Windows/Linux-оболочке, RDP и `steamcmd`.

Поэтому компоненты разделяются так:

1. **На самом игровом хостинге (только по FTP)** — лежит плагин `SCUM-RCON` (`main.dll` + `config.ini` в папке `SCUM\Binaries\Win64\ue4ss\Mods\SCUM_RCON\`). Никаких `.NET` и дополнительных программ запускать на хостинге не нужно.
2. **Вне хостинга (на недорогой VPS Linux/Windows за ~200–300₽, в Docker, на Railway/Fly.io или домашнем ПК)** — работает шлюз **`ScumRconApi`** (и при желании ваши боты / веб-панель / `ScumRconClient`).

---

## Какой режим выбрать для вашего хостинга?

### Вариант 1 — Обратный туннель `[uplink]` (РЕКОМЕНДУЕТСЯ, если порты закрыты)

На многих игровых хостингах (`xlgames`, `gghost`, `g-portal` и т.д.) проброшены только игровые UDP-порты и порт панели, а **входящие подключения к произвольному TCP-порту закрыты файрволом/NAT хостера**.

В режиме **Reverse Uplink** плагин `SCUM-RCON` сам подключается **исходящим соединением** с игрового сервера на ваш `ScumRconApi` и проходит защищённую **HMAC-SHA256** проверку вызов-ответ (секрет не передаётся в открытом виде). При рестартах на хостинге плагин переподключается автоматически.

#### 1. Настройка на вашей VPS / в Docker (`ScumRconApi`)

Откройте TCP-порт `27025` (для туннеля от хостинга) и `8080` (или `443` за Nginx/Caddy для ботов/панели), затем запустите через `docker compose` (см. `docker-compose.yml`):

```yaml
environment:
  SCUM_API_TOKEN: "ДЛИННЫЙ_СЕКРЕТНЫЙ_ТОКЕН_API"
  SCUM_RCON_MODE: "Reverse"
  SCUM_UPLINK_PORT: "27025"
  SCUM_UPLINK_SECRET: "СИЛЬНЫЙ_ОБЩИЙ_СЕКРЕТ_ТUNNEL"
```

Или через `appsettings.json` (можно сразу несколько серверов с разных хостингов в одном шлюзе, см. `appsettings.hosting.example.json`):

```json
"UplinkListenPort": 27025,
"Servers": {
  "xlgames-pvp": {
    "Name": "XLGames PvP",
    "Mode": "Reverse",
    "UplinkSecret": "СИЛЬНЫЙ_ОБЩИЙ_СЕКРЕТ_ТUNNEL"
  }
}
```

#### 2. Настройка на игровом хостинге по FTP (`SCUM\Binaries\Win64\ue4ss\Mods\SCUM_RCON\config.ini`)

Входящий RCON-сокет на хостинге можно полностью отключить (`enabled = false`):

```ini
[rcon]
enabled = false

[uplink]
enabled      = true
host         = api.ваш-домен.ru     ; IP или домен вашей VPS со ScumRconApi
port         = 27025
server_id    = xlgames-pvp          ; должен совпадать с ключом в Gateway:Servers
secret       = СИЛЬНЫЙ_ОБЩИЙ_СЕКРЕТ_ТUNNEL
reconnect_ms = 5000
```

Перезапустите сервер в панели `xlgames`/`gghost`. Через пару секунд проверьте:
- В `UE4SS.log`: `[SCUM-RCON][INFO] uplink: connected to api.ваш-домен.ru:27025 as server 'xlgames-pvp'`
- По HTTP `GET /api/v1/servers`: `"mode": "Reverse", "connected": true`.

---

### Вариант 2 — Прямое подключение (`Direct`), если хостинг выдаёт открытый TCP-порт

Если техподдержка или панель `xlgames`/`gghost` выделила вам дополнительный открытый TCP-порт (например `27021`):

1. В `config.ini` на хостинге укажите:
   ```ini
   [rcon]
   enabled      = true
   bind_address = 0.0.0.0
   port         = 27021
   password     = СИЛЬНЫЙ_ПАРОЛЬ_RCON
   allowed_ips  = IP_ВАШЕЙ_VPS_ИЛИ_ПК
   ```
   *(Некоторые хостинги требуют привязку к выделенному IP сервера вместо `0.0.0.0` — в этом случае впишите IP сервера в `bind_address`.)*
2. В `ScumRconApi` укажите `"Mode": "Direct"`, `"Host": "IP_СЕРВЕРА_НА_ХОСТИНГЕ"`, `"Port": 27021`, `"Password": "СИЛЬНЫЙ_ПАРОЛЬ_RCON"`.

---

## Частые особенности хостингов (учтены автоматически)

1. **Нестандартный путь к `SCUM.db` (`-savedir=...` / `-userdir=...`):** многие хостинги запускают `SCUMServer.exe` с параметром `-savedir="..."` в отдельной папке клиента. Плагин автоматически считывает `-savedir=` и `-userdir=` из командной строки процесса, а также проверяет `%LOCALAPPDATA%\SCUM\Saved`. Если у хостера совсем нестандартная схема каталогов — задайте путь вручную в `config.ini`:
   ```ini
   [db]
   path = D:\Path\To\Saved\SaveFiles\SCUM.db
   ```
2. **Обрыв неактивных TCP-соединений NAT хостера:** на сокетах включены `TCP_NODELAY` и аппаратный `SIO_KEEPALIVE_VALS` (проверка каждые `25` сек), плюс `ScumRconApi` по умолчанию опрашивает события раз в `1.5` сек.
3. **Зависимости Windows на хостинге:** `main.dll` собран со статическим MSVC runtime (`/MT`), использует только встроенные системные библиотеки Windows (`ws2_32`, `bcrypt`, `kernel32`) — установка C++ Redistributable или `.NET` на игровом хостинге **не требуется**.

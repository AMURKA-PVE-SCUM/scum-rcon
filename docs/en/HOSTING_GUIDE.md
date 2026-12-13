🌐 **Language / Язык:** [Русский](../../HOSTING_GUIDE.md) · **English** | [← Home (README)](../../README.en.md)

# Deploying SCUM-RCON on Game Hosting (xlgames, gghost, G-Portal, PingPerfect)

On managed game hosts (**xlgames**, **gghost**, **G-Portal**, **PingPerfect**, **GTXGaming**, etc.), administrators typically only have **FTP/SFTP and a web panel**, with no shell/RDP access.

Components are split as follows:

1. **On the game host (FTP only)** — place `SCUM-RCON` (`main.dll` + `config.ini` in `SCUM\Binaries\Win64\ue4ss\Mods\SCUM_RCON\`). No `.NET` or extra binaries are needed on the game host.
2. **Off-host (an inexpensive Linux/Windows VPS, Docker, Railway/Fly.io, or home PC)** — run **`ScumRconApi`** (and your bots / web panel / `ScumRconClient`).

---

## Choosing a Connection Mode

### Option 1 — Reverse Uplink `[uplink]` (RECOMMENDED when TCP ports are closed)

Most game hosts only forward game UDP ports and the panel port, blocking **inbound connections to custom TCP ports** via firewall/NAT.

In **Reverse Uplink** mode, `SCUM-RCON` initiates an **outbound TCP connection** from the game server to your `ScumRconApi` and authenticates using **HMAC-SHA256** challenge-response (the secret is never sent in plaintext). It reconnects automatically after server restarts.

#### 1. Configure `ScumRconApi` on your VPS / Docker

Open TCP port `27025` (for the uplink tunnel) and `8080`/`443` (for bots/panels):

```yaml
environment:
  SCUM_API_TOKEN: "LONG_API_SECRET_TOKEN"
  SCUM_RCON_MODE: "Reverse"
  SCUM_UPLINK_PORT: "27025"
  SCUM_UPLINK_SECRET: "STRONG_SHARED_HMAC_SECRET"
```

Or in `appsettings.json`:

```json
"UplinkListenPort": 27025,
"Servers": {
  "xlgames-pvp": {
    "Name": "XLGames PvP",
    "Mode": "Reverse",
    "UplinkSecret": "STRONG_SHARED_HMAC_SECRET"
  }
}
```

#### 2. Configure `config.ini` on the Game Host via FTP

Disable the inbound RCON socket (`enabled = false`) and enable `[uplink]`:

```ini
[rcon]
enabled = false

[uplink]
enabled      = true
host         = api.your-domain.com
port         = 27025
server_id    = xlgames-pvp
secret       = STRONG_SHARED_HMAC_SECRET
reconnect_ms = 5000
```

Restart the server in your hosting panel and verify in `UE4SS.log`:
`[SCUM-RCON][INFO] uplink: connected to api.your-domain.com:27025 as server 'xlgames-pvp'`

---

### Option 2 — Direct Connection (`Direct`) when an open TCP port is provided

If your host assigns an extra open TCP port (e.g. `27021`):

```ini
[rcon]
enabled      = true
bind_address = 0.0.0.0
port         = 27021
password     = STRONG_RCON_PASSWORD
allowed_ips  = YOUR_VPS_IP
```

*(Some hosts require binding to the server's dedicated IP instead of `0.0.0.0`.)*

---

## Common Hosting Quirks (Handled Automatically)

1. **Custom `SCUM.db` path (`-savedir=...` / `-userdir=...`):** automatically parsed from the `SCUMServer.exe` command line, with `%LOCALAPPDATA%\SCUM\Saved` fallback. You can also set `[db] path = D:\Path\To\Saved\SaveFiles\SCUM.db`.
2. **NAT idle TCP drops:** `TCP_NODELAY` and hardware `SIO_KEEPALIVE_VALS` (`25s`) are enabled.
3. **Zero runtime dependencies:** `main.dll` links the MSVC runtime statically (`/MT`) and uses only built-in Windows DLLs (`ws2_32`, `bcrypt`, `kernel32`).

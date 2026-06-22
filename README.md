# ARFG_Server — Arma Reforger Dedicated Server

A **fully self-contained** Arma Reforger dedicated server. Everything — SteamCMD,
the server binaries, config, logs, mods, and saves — lives inside this one project
folder. Nothing is written outside it.

All management is done through **`Server_Manager.bat`** (double-click to run).

---

## Quick start

```text
1. Copy  config.example.json  ->  config_saved.json   and fill in your passwords.
2. Double-click  Server_Manager.bat
3. Press 1  (Install / Update Server)   — first run downloads ~11 GB
4. Press 2  (Start Server)
```

---

## Folder layout

| Path | Purpose | Tracked in Git? |
|------|---------|:---:|
| `Server_Manager.bat` | The cmd-based GUI manager | ✅ |
| `config.example.json` | Sanitized config template (passwords blank) | ✅ |
| `config_saved.json` | **Your real config** (copied from the template) | ❌ gitignored |
| `README.md` | This file | ✅ |
| `steamcmd\` | SteamCMD toolchain (auto-bootstrapped) | ❌ |
| `arma_reforger\` | Server binaries (`ArmaReforgerServer.exe`, ~11 GB) | ❌ |
| `saves\` | Profile root — engine fills the folders below | skeleton only |
| `saves\profile\` | Profile data + persistence saves (`.save`, `ownerToken.bin`) | ❌ |
| `saves\logs\` | Live logs (`logs_<timestamp>\console.log`) | ❌ |
| `saves\addons\` | Workshop mod storage / downloads | ❌ |
| `saves\backups\` | Save & log archives (manager options 4 & 5) | ❌ |

> **Note:** the engine always creates an empty `saves\addons\saves\` subfolder —
> that nesting is normal Enfusion behavior, not a misconfiguration.

---

## Manager menu

| Option | Action |
|:---:|--------|
| **1** | Install / Update Server via SteamCMD (auto-retries up to 5×) |
| **2** | Start Server |
| **3** | Start Server with **auto-restart watchdog** (relaunches on crash) |
| **4** | Backup saves → `saves\backups` (excludes mods, logs, old backups) |
| **5** | Archive logs → `saves\backups` |
| **6** | Edit config in Notepad |
| **7** | Validate config JSON syntax |
| **8** | View the latest `console.log` |
| **9** | Bootstrap / update SteamCMD only |
| **0** | Exit |

The header shows a live status line: `SteamCMD: OK  Server: OK  Config: OK`.

---

## First-time setup

0. **Create your config from the template** (the real config is gitignored):
   copy `config.example.json` → `config_saved.json`, then set your `password`,
   `passwordAdmin`, `rcon.password`, and your Steam ID in `admins`.
1. Run `Server_Manager.bat`.
2. Press **1 — Install / Update Server**. The first run downloads the dedicated
   server (Steam AppID `1874900`, ~11 GB) into `arma_reforger\`. SteamCMD
   bootstraps itself if missing.
3. Press **7 — Validate Config** to confirm `config_saved.json` parses.
4. Press **2 — Start Server** (or **3** for the auto-restart watchdog).

---

## How the server is launched

The manager `pushd`'s into `arma_reforger\` first (so the engine resolves the
vanilla `.\addons` game data), then runs:

```bat
ArmaReforgerServer.exe ^
  -config "config_saved.json" ^
  -profile "saves" ^
  -maxFPS 60 -logStats 30000 -logLevel normal
```

`-profile saves` alone makes the engine auto-generate `saves\logs`,
`saves\profile`, and `saves\addons`. `-addonsDir` / `-addonDownloadDir` are
**intentionally omitted** — passing them on top of `-profile` produced redundant
nested `addons\addons\` folders.

### Tunables (top of `Server_Manager.bat`)

| Variable | Default | Meaning |
|----------|:-------:|---------|
| `MAXFPS` | `60` | Server FPS cap. Keep **60–120**; never run uncapped (pegs a CPU core). |
| `LOGSTATS` | `30000` | Performance-log interval (ms). |
| `LOGLEVEL` | `normal` | `normal` / `warning` / `error` / `fatal`. |
| `RESTART_DELAY` | `10` | Watchdog wait (s) before relaunch. |
| `MAX_RETRIES` | `5` | Install attempts before giving up. |
| `RETRY_DELAY` | `5` | Wait (s) between install retries. |

---

## Ports to forward

| Service | Port | Protocol |
|---------|:----:|:--------:|
| Game | `2001` | UDP |
| A2S query | `17777` | UDP |
| RCON | `19999` | TCP |

---

## Notes & troubleshooting

- **Public visibility:** `publicAddress` is empty by default — fine for LAN/local.
  For the internet server browser, set it to your public IPv4.
- **`Game addon … not found` on start:** the server must launch with its working
  directory inside `arma_reforger\` so `.\addons` resolves. The manager handles
  this with `pushd`; only an issue if you launch the exe manually.
- **SteamCMD `state is 0x602`:** a transient Steam CDN error, not a real failure.
  Option 1 retries automatically (resuming the partial download).
- **Crossplay:** set `crossPlatform` to `true` and add `PLATFORM_XBL` /
  `PLATFORM_PSN` to `supportedPlatforms`.
- **Mods:** add entries to the `mods` array as `{ "modId": "...", "name": "..." }`.
  Verify each `modId` against the in-game Workshop — an invalid ID blocks mod load.

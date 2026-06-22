# ARFG_Server — Arma Reforger Dedicated Server (Self-Contained)

Everything lives inside this project folder. Nothing is written outside it.
All management is done through **`Server_Manager.bat`** (double-click to run).

## Folder layout

| Path | Purpose | Engine parameter |
|------|---------|------------------|
| `Server_Manager.bat` | GUI menu manager | — |
| `config_saved.json` | Active server config | `-config` |
| `steamcmd\` | SteamCMD toolchain | `+force_install_dir` source |
| `arma_reforger\` | Server binaries (`ArmaReforgerServer.exe`) | install target |
| `saves\` | Profile root — engine auto-creates `logs\`, `profile\`, `addons\` under it | `-profile` |
| `saves\profile\` | Profile data + persistence saves (`.save`, `ownerToken.bin`) | (auto) |
| `saves\logs\` | Live logs (`logs_<timestamp>\console.log`) | (auto) |
| `saves\addons\` | Workshop mod storage / downloads (engine makes an empty `saves\` subfolder here — normal) | (auto) |
| `saves\backups\` | Save + log archives (manager options 4 & 5) | — |

## First-time setup

0. **Create your config from the template** (the real config is gitignored):
   copy `config.example.json` to `config_saved.json`, then fill in your
   `password`, `passwordAdmin`, `rcon.password`, and your Steam ID in `admins`.
1. Run `Server_Manager.bat`.
2. Choose **1 — Install / Update Server**. This downloads the dedicated server
   (AppID 1874900, several GB) into `arma_reforger\`. SteamCMD is already
   bootstrapped in `steamcmd\`.
3. Choose **7 — Validate Config** to confirm `config_saved.json` parses.
4. Choose **2 — Start Server** (or **3** for the auto-restart watchdog).

## Launch command used by the manager

The manager `pushd`'s into `arma_reforger\` first (so the engine finds the vanilla
`.\addons` game data), then runs:

```
ArmaReforgerServer.exe ^
  -config "config_saved.json" ^
  -profile "saves" ^
  -maxFPS 60 -logStats 30000 -logLevel normal
```

`-profile saves` alone makes the engine generate `saves\logs`, `saves\profile`,
and `saves\addons` automatically — so `-addonsDir` / `-addonDownloadDir` are
intentionally omitted (passing them on top of `-profile` caused redundant nested
`addons\addons\` folders).

Tunables (`MAXFPS`, `LOGSTATS`, `LOGLEVEL`, `RESTART_DELAY`) are set near the top
of the `.bat`.

## Ports to forward (from config_saved.json)

| Service | Port | Protocol |
|---------|------|----------|
| Game    | 2001 | UDP |
| A2S query | 17777 | UDP |
| RCON    | 19999 | TCP |

## Notes / things to verify

- **`publicAddress` is empty.** Fine for LAN/auto-detect. For a public internet
  server that won't appear, set it to your public IPv4.
- **Mod IDs `1337C0DE5DABBEEF` (RHS Content Pack 01) and `BADC0DEDABBEDA5E`
  (RHS Content Pack 02)** look like placeholder/leetspeak IDs rather than real
  Workshop IDs. Verify them against the in-game Workshop before relying on them —
  an invalid mod ID can block the server from loading mods.
- `crossPlatform` is `false` / PC-only. Set `true` + add `PLATFORM_XBL` /
  `PLATFORM_PSN` to `supportedPlatforms` if you want console crossplay.

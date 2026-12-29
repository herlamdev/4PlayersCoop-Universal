<h1 align="center">4PlayersCoop Universal (v2.3.0)</h1>

<p align="center">
  <b>2–4 Player Local Co-op Mod — Automatic Multi-Engine Installer + Built-In Crash Detector</b><br>
  Supports <b>Garuda</b> · <b>LARP / LarpCity</b> · <b>VODKA / vodka-continued</b> · <b>LMB (larp-more-better)</b> · <b>Suspect</b> · <b>AMER</b> · <b>Whiskey</b> · <b>Custom Engines</b>
</p>

<p align="center">
  <a href="https://github.com/herlamdev/4PlayersCoop-Universal/releases/latest"><b>Download v2.3.0</b></a> ·
  <a href="#screenshots"><b>Screenshots</b></a> ·
  <a href="#english-guide"><b>English</b></a> ·
  <a href="#panduan-bahasa-indonesia"><b>Bahasa Indonesia</b></a> ·
  <a href="./REQUIREMENTS.md"><b>Requirements (EN / ID)</b></a> ·
  <a href="./CONTROLS.md"><b>Controls (EN / ID)</b></a> ·
  <a href="./CRASH-DETECTION.md"><b>Crash Detection (EN / ID)</b></a> ·
  <a href="./CHANGELOG.md"><b>Changelog</b></a>
</p>

<p align="center">
  <img src="docs/GTAVI-Coop-Image1.jpg" alt="4PlayersCoop Universal — Shared-Screen 2–4 Player Story Mode Co-op" width="100%">
</p>

---

> **Important / Penting:** This repository contains **NO copyrighted game files, NO user saves, NO proprietary GPU vendor SDKs, and NO DRM bypass tools**. You must legally own retail build `1.0.2.1` (`timestamp 1794606036`). Licensed under **GNU GPL v3.0** — see [LICENSE](./LICENSE) and [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md). Preview screenshots credited to upstream [vyksav/4PlayersCoop](https://github.com/vyksav/4PlayersCoop).

---

<a id="screenshots"></a>
## Screenshots / Cuplikan Gameplay

| Story Characters & NPC Skins (Beta) | In-Game Co-op Menu & Health/Ammo HUD |
| :---: | :---: |
| ![Four players with custom Story Character and NPC skins](docs/GTAVI-Coop-Image4.jpg) | ![4PlayersCoop menu with four active players and health/ammo HUD](docs/GTAVI-Coop-Image5.jpg) |

| Dynamic Camera & Co-op Auto-Aim | Beach Co-op & Classic Menu View |
| :---: | :---: |
| ![Dynamic camera with P2 auto-aim reticle and side HUD](docs/GTAVI-Coop-Image6.jpg) | ![Four players on the beach in co-op](docs/GTAVI-Coop-Image2.jpg) |

<details>
<summary><b>Close-up: Main In-Game Co-op Menu / Tampilan Detail Menu Utama Co-op</b></summary>
<br>
<p align="center">
  <img src="docs/GTAVI-Coop-Image3.jpg" alt="Close-up of the main 4PlayersCoop in-game menu" width="85%">
</p>
</details>

---

<a id="english-guide"></a>
# English Guide

## What's New in v2.3.0

- **Automatic Multi-Engine Mod Installer (`Install-Coop.cmd` + `scripts/install-coop.ps1` + `Uninstall-Coop.cmd`):**
  - Automatically scans your PC for **Garuda**, **LARP / LarpCity**, **VODKA / `vodka-continued`**, **LMB (`larp-more-better`)**, **Suspect**, **AMER**, and **Whiskey** installations (including portable folders, AppData configs, `launcher-config.json`, shader caches, and native ABI 1.8 symbols).
  - Supports **Guided Interactive Mode** (double-click `Install-Coop.cmd`), **One-Click Auto Mode (`-Auto`)**, **All-Engine Batch Mode (`-AllDetected` — creates `Play-Coop-<Engine>.cmd` wrappers for every detected engine)**, **Safe Dry-Run (`-DryRun`)**, and **Clean Uninstaller (`Uninstall-Coop.cmd`)** that never touches single-player saves or shader caches.
  - Saves your engine, game path, shader cache path, console profile (`series-s` / `series-x`), and CPU host preference into **`coop-config.json`**, automatically loaded by `Play-Coop.cmd` on every launch.
  - Enforces **ScriptHook VI Safety Rules** (automatically blocks installation inside `game_scarlett_master.exe` or protected Windows folders) and runs **Pre-Flight Verification** immediately after installing.
- **Official Gameplay Preview Gallery:** Includes screenshots from upstream [vyksav/4PlayersCoop](https://github.com/vyksav/4PlayersCoop) (`docs/GTAVI-Coop-Image1.jpg`–`6.jpg`).

## Multi-Engine Compatibility Matrix

| Engine / Fork | Auto-Installer Scan | Shader Cache & Save Reuse | Universal PGO Host | Native ABI 1.8 Patch (`patches/`) |
| :--- | :---: | :---: | :---: | :---: |
| **Garuda Launcher / `garuda.exe`** | Yes | Yes (isolated Co-op save copy) | Yes (Intel + AMD PGO) | Yes |
| **LARP / LarpCity (`larp.exe`)** | Yes | Yes | Yes | Yes |
| **VODKA / `vodka-continued` (`vodka.exe`)** | Yes | Yes | Yes | Yes |
| **LMB (`larp-more-better`)** | Yes | Yes | Yes | Yes |
| **Suspect (`suspect.exe`)** | Yes | Yes | Yes | Yes |
| **AMER / Whiskey / Custom Forks** | Yes / `-EngineDir` | Yes | Yes | Yes |

### Core Features

1. **Universal Multi-Engine Compatibility (2 Modes):**
   - **Universal Hosted Mode (Default — Works Immediately With Any Engine):** Auto-detects your existing Garuda / LARP / VODKA / LMB / Suspect / AMER / Whiskey install, reuses your existing **shader cache** (`0` recompilation!), **DLSS/FSR/XeSS SDKs**, and clones your saves into an **isolated `data-4playerscoop` folder** so your single-player saves are never touched. Automatically chooses between **Generic `x86-64-v3` PGO** (all AVX2 Intel & AMD CPUs) and **Alder Lake AVX-VNNI PGO** (Intel 12th Gen+).
   - **Native Engine Mode (`-UseNativeEngine` + `patches/`):** If you compile our included Co-op ABI 1.8 patch (`patches/coop-abi-1.8-universal.patch`, `patches/scripthook_host.rs`, `patches/coop_input.rs`) directly into your own `garuda.exe` / `larp.exe` / `vodka.exe` / `lmb.exe` / `suspect.exe`, `Install-Coop.cmd` and `Play-Coop.cmd` verify ABI 1.8 symbols and launch natively.
2. **Built-In Pre-Flight Validator & Live Crash Detection Engine (`scripts/coop-crash-detector.ps1`):**
   - **Pre-Flight Check:** Validates OS, RAM, CPU ISA (prevents `0xC000001D` Alder Lake crashes on AMD/older Intel), PE build timestamp (`1794606036`), SHA-256 integrity of `shvi_core.dll` / `story_probe.asi` / `1794606036.json`, conflicting running processes, overlays (`RTSS`/`Afterburner`), and double-controller tools (`DS4Windows`/`DualSenseX`).
   - **Live Crash Watchdog + Post-Mortem Report:** Decodes 15+ Windows NTSTATUS/DXGI crash codes (`0xC0000005`, `0xC000001D`, `0x80000003`, `0xC00000FD`, `0x887A0005`, etc.), queries Windows Event Log (**GPU TDR `4101`** and **Application Crash `1000`**), scans `coop-stderr`, `shvi.log`, and `crashes.log`, and saves a detailed bilingual report in **`logs/crash-report-<timestamp>.md`** & **`.json`**.
3. **Zero Single-Player Save Risk:** Single-player saves are copied once to `data-4playerscoop` on first Co-op launch and never overwritten.

## Automatic Installation & Quick Start (English)

> Check **[REQUIREMENTS.md](./REQUIREMENTS.md)** first for full hardware, software, controller, and runtime prerequisites.

1. Download **`4PlayersCoop-Universal-v2.3.0-Windows-x64.zip`** from **[Releases](https://github.com/herlamdev/4PlayersCoop-Universal/releases/latest)** (or `Runtime-Only.zip` if your engine already has Co-op ABI 1.8 compiled in).
2. Extract to any writable SSD folder **outside** your game directory (e.g. `D:\4PlayersCoop-Universal\`).
3. **Double-click `Install-Coop.cmd`** to launch the Automatic Multi-Engine Installer:
   - It scans all installed engines (**Garuda, LARP, VODKA, LMB, Suspect, AMER, Whiskey**), detects your game folder and shader cache, saves `coop-config.json`, optionally creates a Desktop shortcut, and runs the Pre-Flight Health Check automatically!
   - **CLI / Automation Examples:**
     ```powershell
     # One-click automatic install (auto-detects engine, game, and shader cache)
     .\Install-Coop.cmd -Auto

     # Install + generate Play-Coop-<Engine>.cmd launchers for EVERY engine detected on your PC
     .\Install-Coop.cmd -Auto -AllDetected

     # Install for a specific engine into a custom folder + create Desktop shortcut
     .\Install-Coop.cmd -Engine lmb -TargetDir "D:\Mods\4PlayersCoop" -GameDir "C:\Games\project" -CreateDesktopShortcut -Silent

     # Preview what the installer detects without making changes
     .\Install-Coop.cmd -Auto -DryRun

     # Cleanly uninstall mod (preserves single-player saves and shader cache)
     .\Uninstall-Coop.cmd
     ```
4. Connect 1–3 controllers (or keyboard+mouse for P1 + controllers for P2–P4) and double-click **`Play-Coop.cmd`** (or any generated `Play-Coop-<Engine>.cmd`).
5. Load into **Story Mode** until you can move your character, then press **`F8`** (Keyboard) or **`LB + D-Pad Left`** (Xbox) / **`L1 + D-Pad Left`** (PlayStation):
   - Go to **`P1 → Device`** and assign P1's input (e.g., Keyboard).
   - Go to **`P2 → Add P2`**, wait until status is **Active**, then set **`P2 → Device`** (e.g., Controller 1). Repeat for P3/P4.
   - Press **`F8`** to close the menu and play!
6. If anything ever crashes, double-click **`Diagnose-Coop.cmd`** to inspect the bilingual crash report in `logs/`.

## Developer Guide — Adding Native Co-op ABI 1.8 to Any Engine Fork

To integrate native Co-op support directly into **LARP, VODKA, LMB, Suspect, AMER, Whiskey, or custom Rust forks**:
1. Apply [`patches/coop-abi-1.8-universal.patch`](./patches/coop-abi-1.8-universal.patch) or copy:
   - [`patches/scripthook_host.rs`](./patches/scripthook_host.rs) → `apps/<crate>/src/scripthook_host.rs` (call `scripthook_host::start(...)` after imports are bound and before `spawn_main`).
   - [`patches/coop_input.rs`](./patches/coop_input.rs) → `crates/<hle>/src/modules/gameinput/coop_input.rs` (maps shared 96-byte page at `0x5A52_434F_0000`, magic `0x504F_4F43`, version `1`).
   - Reserve the scene publisher hook when `VICTORY_SCRIPTHOOK=1` so SHVI camera hooks remain intact.
2. Compile with `--profile release` / `--profile garuda`, run `.\Install-Coop.cmd -Engine <your-engine> -UseNativeEngine`, and launch via `Play-Coop.cmd`.

---

<a id="panduan-bahasa-indonesia"></a>
# Panduan Bahasa Indonesia

## Yang Baru di v2.3.0

- **Installer Mod Otomatis Multi-Engine (`Install-Coop.cmd` + `scripts/install-coop.ps1` + `Uninstall-Coop.cmd`):**
  - Memindai otomatis seluruh instalasi engine di PC Anda: **Garuda**, **LARP / LarpCity**, **VODKA / `vodka-continued`**, **LMB (`larp-more-better`)**, **Suspect**, **AMER**, dan **Whiskey** (termasuk folder portable, konfigurasi AppData, `launcher-config.json`, cache shader, dan deteksi ABI 1.8 native).
  - Mendukung **Mode Interaktif Terpandu** (klik ganda `Install-Coop.cmd`), **Mode Otomatis 1-Klik (`-Auto`)**, **Mode Semua Engine (`-AllDetected` — membuat shortcut `Play-Coop-<Engine>.cmd` untuk setiap engine yang terdeteksi)**, **Simulasi Aman (`-DryRun`)**, dan **Uninstaller Bersih (`Uninstall-Coop.cmd`)** yang tidak pernah menyentuh save single-player maupun cache shader Anda.
  - Menyimpan konfigurasi engine, folder game, cache shader, profil konsol (`series-s` / `series-x`), dan pilihan host CPU ke **`coop-config.json`** agar langsung dipakai otomatis oleh `Play-Coop.cmd`.
  - Menerapkan **Proteksi Anti-Crash ScriptHook VI** (menolak instalasi di dalam folder `game_scarlett_master.exe` atau folder sistem Windows) dan menjalankan **Pre-Flight Check** otomatis setelah instalasi selesai.
- **Galeri Cuplikan Resmi:** Menampilkan 6 gambar cuplikan gameplay dari upstream [vyksav/4PlayersCoop](https://github.com/vyksav/4PlayersCoop).

## Matriks Kompatibilitas Multi-Engine

| Engine / Fork | Scan Installer Otomatis | Pakai Ulang Cache & Save | Universal PGO Host | Patch Native ABI 1.8 (`patches/`) |
| :--- | :---: | :---: | :---: | :---: |
| **Garuda Launcher / `garuda.exe`** | Ya | Ya (save co-op terisolasi) | Ya (Intel + AMD PGO) | Ya |
| **LARP / LarpCity (`larp.exe`)** | Ya | Ya | Ya | Ya |
| **VODKA / `vodka-continued` (`vodka.exe`)** | Ya | Ya | Ya | Ya |
| **LMB (`larp-more-better`)** | Ya | Ya | Ya | Ya |
| **Suspect (`suspect.exe`)** | Ya | Ya | Ya | Ya |
| **AMER / Whiskey / Engine Custom** | Ya / `-EngineDir` | Ya | Ya | Ya |

## Instalasi Otomatis & Cara Pakai Cepat (Bahasa Indonesia)

> Baca **[REQUIREMENTS.md](./REQUIREMENTS.md)** untuk daftar lengkap kebutuhan hardware, software, controller, dan file sebelum bermain.

1. Unduh **`4PlayersCoop-Universal-v2.3.0-Windows-x64.zip`** dari halaman **[Releases](https://github.com/herlamdev/4PlayersCoop-Universal/releases/latest)**.
2. Ekstrak ke folder SSD **di luar** folder game (misalnya `D:\4PlayersCoop-Universal\`).
3. **Klik ganda `Install-Coop.cmd`** untuk menjalankan Installer Otomatis Multi-Engine:
   - Installer akan memindai semua engine di PC Anda (**Garuda, LARP, VODKA, LMB, Suspect, AMER, Whiskey**), mendeteksi folder game dan cache shader, menyimpan `coop-config.json`, membuat shortcut (opsional), dan langsung menguji kesiapan sistem (*Pre-Flight Check*).
   - **Contoh Perintah CLI / Otomatis:**
     ```powershell
     # Instalasi otomatis 1-klik (deteksi otomatis engine, game, dan cache shader)
     .\Install-Coop.cmd -Auto

     # Instal untuk SEMUA engine terdeteksi (otomatis membuat Play-Coop-<Engine>.cmd per engine)
     .\Install-Coop.cmd -Auto -AllDetected

     # Instal khusus untuk engine tertentu ke folder pilihan + buat shortcut Desktop
     .\Install-Coop.cmd -Engine vodka -TargetDir "D:\Mods\4PlayersCoop" -GameDir "C:\Games\project" -CreateDesktopShortcut -Silent

     # Cek hasil deteksi tanpa mengubah file apa pun (Dry-Run)
     .\Install-Coop.cmd -Auto -DryRun

     # Hapus instalasi mod secara bersih (save single-player & cache shader tetap aman 100%)
     .\Uninstall-Coop.cmd
     ```
4. Sambungkan controller (misal P1 Keyboard+Mouse, P2–P4 Controller Xbox/PlayStation) lalu klik ganda **`Play-Coop.cmd`** (atau `Play-Coop-<Engine>.cmd`).
5. Masuk ke **Mode Cerita** sampai karakter bisa digerakkan, lalu tekan **`F8`** (atau **`LB + D-Pad Kiri`** di Xbox / **`L1 + D-Pad Kiri`** di PlayStation):
   - Buka **`P1 → Perangkat`** → pilih perangkat P1 (misal *Papan ketik*).
   - Buka **`P2 → Tambahkan P2`** → tunggu status **Aktif** → buka **`P2 → Perangkat`** → pilih *Kontroler 1*. Ulangi untuk P3/P4.
   - Tutup menu dengan **`F8`** dan mulai bermain bersama!
6. Jika terjadi kendala/crash, klik ganda **`Diagnose-Coop.cmd`** untuk membaca laporan crash lengkap 2 bahasa di folder `logs/`.

---

## License & Attribution / Lisensi & Kredit

**GNU GPL v3.0** — see [LICENSE](./LICENSE) and [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md). Based on upstream [4PlayersCoop](https://github.com/vyksav/4PlayersCoop) (including preview screenshots `docs/GTAVI-Coop-Image1.jpg`–`6.jpg`) and ScriptHook VI, extended with the Automatic Multi-Engine Installer, Universal Dual-CPU PGO Host, and Built-In Crash Detection Engine.

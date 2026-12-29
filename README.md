<h1 align="center">4PlayersCoop Universal (v2.2.0)</h1>

<p align="center">
  <b>2–4 Player Local Co-op Mod — Universal Multi-Engine Edition + Built-In Crash Detector</b><br>
  Supports <b>Garuda</b> · <b>LARP / LarpCity</b> · <b>VODKA</b> · <b>LMB (larp-more-better)</b> · <b>Suspect</b> · <b>AMER</b> · <b>Whiskey</b> · <b>Custom Engines</b>
</p>

<p align="center">
  <a href="#english-guide"><b>English</b></a> ·
  <a href="#panduan-bahasa-indonesia"><b>Bahasa Indonesia</b></a> ·
  <a href="./REQUIREMENTS.md"><b>Requirements (EN / ID)</b></a> ·
  <a href="./CONTROLS.md"><b>Controls (EN / ID)</b></a> ·
  <a href="./CRASH-DETECTION.md"><b>Crash Detection (EN / ID)</b></a> ·
  <a href="./CHANGELOG.md"><b>Changelog</b></a>
</p>

---

> **Important / Penting:** This repository contains **NO copyrighted game files, NO user saves, NO proprietary GPU vendor SDKs, and NO DRM bypass tools**. You must legally own retail build `1.0.2.1` (`timestamp 1794606036`). Licensed under **GNU GPL v3.0** — see [LICENSE](./LICENSE) and [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md).

---

<a id="english-guide"></a>
# English Guide

## Overview

**4PlayersCoop Universal v2.2.0** brings **2–4 player local Story Mode Co-op** on a single PC (shared screen & dynamic camera, independent keyboard/Xbox/PlayStation controller slots P1–P4) to **every major compatibility engine**:

| Engine / Fork | Auto-Detected | Cache & Save Reuse | Universal Host Mode | Native ABI 1.8 Patch Included |
| :--- | :---: | :---: | :---: | :---: |
| **Garuda Launcher / `garuda.exe`** | Yes | Yes (isolated Co-op save copy) | Yes (Intel + AMD PGO) | Yes (`patches/`) |
| **LARP / LarpCity (`larp.exe`)** | Yes | Yes | Yes | Yes (`patches/`) |
| **VODKA / `vodka-continued` (`vodka.exe`)** | Yes | Yes | Yes | Yes (`patches/`) |
| **LMB (`larp-more-better`)** | Yes | Yes | Yes | Yes (`patches/`) |
| **Suspect (`suspect.exe`)** | Yes | Yes | Yes | Yes (`patches/`) |
| **AMER / Whiskey / Custom LARP Forks** | Yes / `-EngineDir` | Yes | Yes | Yes (`patches/`) |

### Key Features

1. **Universal Multi-Engine Compatibility (2 Modes):**
   - **Universal Hosted Mode (Default — Works Immediately With Any Engine):** Auto-detects your existing Garuda / LARP / VODKA / LMB / Suspect / AMER / Whiskey install, reuses your existing **shader cache** (`0` recompilation!), **DLSS/FSR/XeSS SDKs**, and clones your saves into an **isolated `data-4playerscoop` folder** so your single-player saves are never touched. Automatically chooses between **Generic `x86-64-v3` PGO** (all AVX2 Intel & AMD CPUs) and **Alder Lake AVX-VNNI PGO** (Intel 12th Gen+).
   - **Native Engine Mode (`-UseNativeEngine` + `patches/`):** If you compile our included Co-op ABI 1.8 patch (`patches/coop-abi-1.8-universal.patch`, `patches/scripthook_host.rs`, `patches/coop_input.rs`) directly into your own `garuda.exe` / `larp.exe` / `vodka.exe` / `lmb.exe` / `suspect.exe`, `Launch-Coop.ps1 -UseNativeEngine` verifies the binary's ABI 1.8 symbols and launches it natively.
2. **Built-In Pre-Flight Validator & Live Crash Detection Engine (`scripts/coop-crash-detector.ps1`):**
   - **Pre-Flight Check:** Validates OS, RAM, CPU ISA (prevents `0xC000001D` Alder Lake crashes on AMD/older Intel), PE build timestamp (`1794606036`), SHA-256 integrity of `shvi_core.dll` / `story_probe.asi` / `1794606036.json`, conflicting running processes, overlays (`RTSS`/`Afterburner`), and double-controller tools (`DS4Windows`/`DualSenseX`).
   - **Live Crash Watchdog + Post-Mortem Report:** Decodes 15+ Windows NTSTATUS/DXGI crash codes (`0xC0000005`, `0xC000001D`, `0x80000003`, `0xC00000FD`, `0x887A0005`, etc.), queries Windows Event Log (**GPU TDR `4101`** and **Application Crash `1000`**), scans `coop-stderr`, `shvi.log`, and `crashes.log`, and saves a detailed bilingual report in **`logs/crash-report-<timestamp>.md`** & **`.json`**.
3. **Zero Single-Player Save Risk:** Single-player saves are copied once to `data-4playerscoop` on first Co-op launch and never overwritten.

## Quick Start (English)

> Check **[REQUIREMENTS.md](./REQUIREMENTS.md)** first for full hardware, software, controller, and runtime prerequisites.

1. Download **`4PlayersCoop-Universal-v2.2.0-Windows-x64.zip`** from **[Releases](https://github.com/herlamdev/4PlayersCoop-Universal/releases/latest)** (or `Runtime-Only.zip` if your engine already has Co-op ABI 1.8 compiled in).
2. Extract to any writable SSD folder **outside** your game directory (e.g. `D:\4PlayersCoop-Universal\`).
3. Connect 1–3 controllers (or keyboard+mouse for P1 + controllers for P2–P4).
4. Run **`Play-Coop.cmd -Check`** first to confirm all pre-flight checks pass.
5. Double-click **`Play-Coop.cmd`** (or pass explicit flags):
   ```powershell
   # Auto-detect installed engine (Garuda / LARP / VODKA / LMB / Suspect / AMER / Whiskey)
   .\Play-Coop.cmd

   # Explicitly target an engine & game/cache directory
   .\Play-Coop.cmd -Engine lmb -GameDir "C:\Games\project" -CacheDir "D:\LMB\cache" -SeriesS

   # Force AMD / older Intel compatible CPU binary
   .\Play-Coop.cmd -ForceGenericCpu

   # Use your own ABI 1.8 patched native engine executable
   .\Play-Coop.cmd -Engine larp -EngineDir "D:\larp\bin" -UseNativeEngine

   # Analyze latest crash logs without launching the game
   .\Diagnose-Coop.cmd
   ```
6. Load into **Story Mode** until you can move your character, then press **`F8`** (Keyboard) or **`LB + D-Pad Left`** (Xbox) / **`L1 + D-Pad Left`** (PlayStation):
   - Go to **`P1 → Device`** and assign P1's input (e.g., Keyboard).
   - Go to **`P2 → Add P2`**, wait until status is **Active**, then set **`P2 → Device`** (e.g., Controller 1). Repeat for P3/P4.
   - Press **`F8`** to close the menu and play!

## Developer Guide — Adding Native Co-op ABI 1.8 to Any Engine Fork

To integrate native Co-op support directly into **LARP, VODKA, LMB, Suspect, AMER, Whiskey, or custom Rust forks**:
1. Apply [`patches/coop-abi-1.8-universal.patch`](./patches/coop-abi-1.8-universal.patch) or copy:
   - [`patches/scripthook_host.rs`](./patches/scripthook_host.rs) → `apps/<crate>/src/scripthook_host.rs` (call `scripthook_host::start(...)` after imports are bound and before `spawn_main`).
   - [`patches/coop_input.rs`](./patches/coop_input.rs) → `crates/<hle>/src/modules/gameinput/coop_input.rs` (maps shared 96-byte page at `0x5A52_434F_0000`, magic `0x504F_4F43`, version `1`).
   - Reserve the scene publisher hook when `VICTORY_SCRIPTHOOK=1` so SHVI camera hooks remain intact.
2. Compile with `--profile release` / `--profile garuda` and launch with `.\Play-Coop.cmd -UseNativeEngine`.

---

<a id="panduan-bahasa-indonesia"></a>
# Panduan Bahasa Indonesia

## Ringkasan

**4PlayersCoop Universal v2.2.0** menghadirkan **Co-op Lokal 2–4 Pemain di Mode Cerita** pada satu PC (satu layar dengan kamera dinamis, perangkat P1–P4 terpisah untuk keyboard/Xbox/PlayStation) yang mendukung **semua engine utama**:

| Engine / Fork | Auto-Deteksi | Pakai Ulang Cache & Save | Mode Universal Host | Patch Native ABI 1.8 Tersedia |
| :--- | :---: | :---: | :---: | :---: |
| **Garuda Launcher / `garuda.exe`** | Ya | Ya (save co-op terisolasi) | Ya (Intel + AMD PGO) | Ya (`patches/`) |
| **LARP / LarpCity (`larp.exe`)** | Ya | Ya | Ya | Ya (`patches/`) |
| **VODKA / `vodka-continued` (`vodka.exe`)** | Ya | Ya | Ya | Ya (`patches/`) |
| **LMB (`larp-more-better`)** | Ya | Ya | Ya | Ya (`patches/`) |
| **Suspect (`suspect.exe`)** | Ya | Ya | Ya | Ya (`patches/`) |
| **AMER / Whiskey / Engine Custom** | Ya / `-EngineDir` | Ya | Ya | Ya (`patches/`) |

### Fitur Utama

1. **Kompatibilitas Multi-Engine Universal (2 Mode):**
   - **Mode Universal Host (Bawaan — Langsung Jalan di Semua Engine):** Mendeteksi otomatis instalasi Garuda / LARP / VODKA / LMB / Suspect / AMER / Whiskey di PC Anda, langsung memakai **cache shader yang sudah ada** (**0 kompilasi ulang!**), memakai ulang **SDK DLSS/FSR/XeSS**, dan menyalin save ke folder terisolasi **`data-4playerscoop`** agar save single-player Anda 100% aman. Memilih otomatis antara **`coop-host-generic.exe` (`x86-64-v3` PGO untuk semua Intel & AMD AVX2)** dan **`coop-host-adl.exe` (Alder Lake AVX-VNNI PGO untuk Intel Gen-12+)**.
   - **Mode Native Engine (`-UseNativeEngine` + `patches/`):** Jika engine `garuda.exe`/`larp.exe`/`vodka.exe`/`lmb.exe`/`suspect.exe` Anda sudah dikompilasi dengan patch ABI 1.8 bawaan kami, jalankan langsung dengan `-UseNativeEngine`.
2. **Deteksi Crash & Diagnostik Otomatis (`scripts/coop-crash-detector.ps1`):**
   - **Pre-Flight Check (`-Check`):** Memeriksa OS, RAM, fitur CPU (mencegah crash `0xC000001D`), PE timestamp game (`1794606036`), integritas SHA-256 file co-op, konflik proses, overlay (`RTSS`/`Afterburner`), dan aplikasi ganda controller (`DS4Windows`/`DualSenseX`).
   - **Live Crash Watchdog + Laporan Post-Mortem:** Mendekode 15+ kode crash Windows/DXGI (`0xC0000005`, `0xC000001D`, `0x80000003`, `0x887A0005`, dll.), membaca **Windows Event Log (GPU TDR `4101` & Application Error `1000`)**, memindai `coop-stderr`, `shvi.log`, dan `crashes.log`, lalu menyimpan laporan lengkap 2 bahasa di **`logs/crash-report-<waktu>.md`** & **`.json`**.

## Cara Pakai Cepat (Bahasa Indonesia)

> Baca **[REQUIREMENTS.md](./REQUIREMENTS.md)** untuk daftar lengkap semua kebutuhan hardware, software, controller, dan file sebelum bermain.

1. Unduh **`4PlayersCoop-Universal-v2.2.0-Windows-x64.zip`** dari halaman **[Releases](https://github.com/herlamdev/4PlayersCoop-Universal/releases/latest)**.
2. Ekstrak ke folder SSD **di luar** folder game (misalnya `D:\4PlayersCoop-Universal\`).
3. Sambungkan controller (misal P1 Keyboard+Mouse, P2–P4 Controller Xbox/PlayStation).
4. Jalankan **`Play-Coop.cmd -Check`** untuk memastikan seluruh pengecekan pra-jalan lulus.
5. Klik ganda **`Play-Coop.cmd`** (atau pakai perintah CLI untuk memilih engine tertentu):
   ```powershell
   # Auto-deteksi engine (Garuda / LARP / VODKA / LMB / Suspect / AMER / Whiskey)
   .\Play-Coop.cmd

   # Pilih engine & lokasi game/cache secara eksplisit
   .\Play-Coop.cmd -Engine vodka -GameDir "C:\Games\project" -CacheDir "D:\VODKA\cache" -SeriesS

   # Paksa build generik (CPU AMD Ryzen / Intel di bawah Gen-12)
   .\Play-Coop.cmd -ForceGenericCpu

   # Analisa crash terakhir tanpa membuka game
   .\Diagnose-Coop.cmd
   ```
6. Masuk ke **Mode Cerita** sampai karakter bisa digerakkan, lalu tekan **`F8`** (atau **`LB + D-Pad Kiri`** di Xbox / **`L1 + D-Pad Kiri`** di PlayStation):
   - Buka **`P1 → Perangkat`** → pilih perangkat P1 (misal *Papan ketik*).
   - Buka **`P2 → Tambahkan P2`** → tunggu status **Aktif** → buka **`P2 → Perangkat`** → pilih *Kontroler 1*. Ulangi untuk P3/P4.
   - Tutup menu dengan **`F8`** dan mulai bermain bersama!

---

## License / Lisensi

**GNU GPL v3.0** — see [LICENSE](./LICENSE) and [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md). Based on upstream [4PlayersCoop v2.1.0](https://github.com/vyksav/4PlayersCoop) and ScriptHook VI with Universal Multi-Engine Host, dual-CPU PGO builds, and automated Crash Detection.

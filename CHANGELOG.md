# Changelog — 4PlayersCoop Universal

## [2.3.0] - 2026-12-29

### English
- **Automatic Multi-Engine Mod Installer (`Install-Coop.cmd` + `scripts/install-coop.ps1` + `Uninstall-Coop.cmd`):**
  - Deep multi-engine auto-scanner discovers all installed **Garuda**, **LARP / LarpCity**, **VODKA / `vodka-continued`**, **LMB (`larp-more-better`)**, **Suspect**, **AMER**, and **Whiskey** installations (including portable folders, AppData configs, `launcher-config.json`, shader caches, and native ABI 1.8 binary symbols).
  - Supports **Guided Interactive Mode**, **One-Click Auto Mode (`-Auto`)**, **Multi-Engine All-Detected Mode (`-AllDetected` — generates `Play-Coop-<Engine>.cmd` wrappers for every engine found)**, **Non-Interactive Silent CLI (`-Silent`)**, **Safe Dry-Run (`-DryRun`)**, and **Clean Uninstaller (`-Uninstall` / `Uninstall-Coop.cmd`)** that preserves single-player saves and shared shader caches.
  - Enforces **SHVI Anti-Crash Guardrails** (blocks installing inside `game_scarlett_master.exe` or Windows/Program Files directories) and automatically executes `coop-crash-detector.ps1` Pre-Flight verification after installation.
- **Persistent Config Integration (`coop-config.json`):**
  - `scripts/launch-coop.ps1` now automatically loads saved engine, game directory, shader cache directory, isolated Co-op save path, console profile (`series-s` / `series-x`), and CPU host preferences from `coop-config.json` (while still allowing CLI flags to override any field).
- **Official Gameplay Preview Gallery (`docs/GTAVI-Coop-Image1.jpg`–`6.jpg`):**
  - Added the 6 preview screenshots from upstream [vyksav/4PlayersCoop](https://github.com/vyksav/4PlayersCoop) to `README.md`, release archives, and release notes with full upstream attribution.

### Bahasa Indonesia
- **Installer Mod Otomatis Multi-Engine (`Install-Coop.cmd` + `scripts/install-coop.ps1` + `Uninstall-Coop.cmd`):**
  - Pemindai multi-engine otomatis mendeteksi semua instalasi **Garuda**, **LARP / LarpCity**, **VODKA / `vodka-continued`**, **LMB (`larp-more-better`)**, **Suspect**, **AMER**, dan **Whiskey** (termasuk folder portable, konfigurasi AppData, `launcher-config.json`, cache shader, dan simbol native ABI 1.8).
  - Mendukung **Mode Interaktif Terpandu**, **Mode Otomatis 1-Klik (`-Auto`)**, **Mode Semua Engine (`-AllDetected` — membuat launcher `Play-Coop-<Engine>.cmd` untuk setiap engine terdeteksi)**, **CLI Silent (`-Silent`)**, **Simulasi Aman (`-DryRun`)**, dan **Uninstaller Bersih (`Uninstall-Coop.cmd`)** yang menjaga save single-player & cache shader tetap utuh.
  - Menegakkan **Aturan Keamanan SHVI** (menolak instalasi di dalam folder game atau folder sistem Windows) dan menjalankan verifikasi Pre-Flight otomatis di akhir instalasi.
- **Integrasi Konfigurasi Otomatis (`coop-config.json`):**
  - `scripts/launch-coop.ps1` kini memuat otomatis profil engine, lokasi game, cache shader, folder save Co-op terisolasi, profil konsol (`series-s` / `series-x`), dan pilihan host CPU dari `coop-config.json` (tetap bisa ditimpa lewat argumen CLI).
- **Galeri Cuplikan Resmi (`docs/GTAVI-Coop-Image1.jpg`–`6.jpg`):**
  - Menambahkan 6 gambar cuplikan gameplay dari upstream [vyksav/4PlayersCoop](https://github.com/vyksav/4PlayersCoop) ke `README.md`, arsip rilis, dan catatan rilis dengan atribusi lengkap.

## [2.2.0] - 2026-12-29

### English
- **Universal Multi-Engine Support:** Auto-detects and integrates with **Garuda**, **LARP / LarpCity**, **VODKA**, **LMB (`larp-more-better`)**, **Suspect**, **AMER**, **Whiskey**, and custom engines via `-Engine` / `-EngineDir` / `-GameDir` / `-CacheDir`.
- **Dual-CPU PGO Universal Host (`x86-64-v3` Generic + `Alder Lake` AVX-VNNI):** Automatically picks the optimal PGO-compiled Co-op ABI 1.8 host binary for both AMD/older Intel CPUs and Intel 12th Gen+ CPUs, reusing existing shader caches with zero shader recompilation.
- **Native Engine ABI 1.8 Patch Pack (`patches/`):** Ships `coop-abi-1.8-universal.patch`, `scripthook_host.rs`, and `coop_input.rs` plus `-UseNativeEngine` ABI verification so any engine fork can run Co-op natively.
- **Built-In Crash Detection & Diagnostic Engine (`scripts/coop-crash-detector.ps1`):**
  - Pre-flight validator (`-Check`): checks OS, RAM, CPU ISA, PE build timestamp `1794606036`, SHA-256 integrity, process conflicts, overlays, and double-controller tools.
  - Post-mortem crash analyzer (`-Diagnose` / automatic after exit): decodes 15+ NTSTATUS/DXGI exit codes, queries Windows Event Log (`Display 4101` GPU TDR & `Application Error 1000`), scans stderr + `shvi.log` + `crashes.log`, and writes bilingual Markdown + JSON reports to `logs/`.
- **Isolated Co-op Save Seeding:** Clones saves into `data-4playerscoop` on first run so single-player saves remain untouched.
- **Complete Bilingual Documentation (EN / ID):** Added `README.md`, `REQUIREMENTS.md`, `CONTROLS.md`, `CRASH-DETECTION.md`, `Play-Coop.cmd`, and `Diagnose-Coop.cmd`.

### Bahasa Indonesia
- **Dukungan Multi-Engine Universal:** Auto-deteksi dan integrasi untuk **Garuda**, **LARP / LarpCity**, **VODKA**, **LMB (`larp-more-better`)**, **Suspect**, **AMER**, **Whiskey**, dan engine custom lewat `-Engine` / `-EngineDir` / `-GameDir` / `-CacheDir`.
- **Dual-CPU PGO Universal Host (`x86-64-v3` Generik + `Alder Lake` AVX-VNNI):** Memilih otomatis build PGO Co-op ABI 1.8 terbaik untuk CPU AMD / Intel lama maupun Intel Gen-12+, memakai ulang cache shader tanpa recompile.
- **Paket Patch Native Engine ABI 1.8 (`patches/`):** Menyertakan `coop-abi-1.8-universal.patch`, `scripthook_host.rs`, dan `coop_input.rs` + mode `-UseNativeEngine` dengan cek simbol ABI 1.8 otomatis.
- **Mesin Deteksi Crash & Diagnostik Bawaan (`scripts/coop-crash-detector.ps1`):**
  - Validasi Pra-Jalan (`-Check`): memeriksa OS, RAM, ISA CPU, PE timestamp `1794606036`, SHA-256 file, konflik proses, overlay, dan remapper controller ganda.
  - Analisa Crash Otomatis (`-Diagnose` / otomatis saat keluar): mendekode 15+ kode NTSTATUS/DXGI, memeriksa Event Log Windows (`Display 4101` TDR & `Application Error 1000`), memindai log engine + `shvi.log` + `crashes.log`, lalu menyimpan laporan 2 bahasa di `logs/`.
- **Isolasi Save Co-op:** Menyalin save ke `data-4playerscoop` pada jalan pertama sehingga save single-player tetap 100% aman.
- **Dokumentasi Lengkap 2 Bahasa (EN / ID):** `README.md`, `REQUIREMENTS.md`, `CONTROLS.md`, `CRASH-DETECTION.md`, `Play-Coop.cmd`, dan `Diagnose-Coop.cmd`.

## [2.1.0] - Upstream Base
- Local 2–4 player Story Mode Co-op (ABI 1.8), dynamic shared camera, vehicle driver camera control, pause isolation, native DS4/DualSense + XInput support, squad gather & revive menu (`F8` / `LB+D-Pad Left` / `L1+D-Pad Left`).

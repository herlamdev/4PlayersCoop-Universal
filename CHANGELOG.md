# Changelog — 4PlayersCoop Universal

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

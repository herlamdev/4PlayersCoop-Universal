# Built-In Crash Detection & Diagnostic Engine / Panduan Deteksi Crash Otomatis

Every launch through **`Play-Coop.cmd`** or **`scripts/launch-coop.ps1`** automatically runs the **4PlayersCoop Crash Detection Engine (`scripts/coop-crash-detector.ps1`)** in three stages:

1. **Pre-Flight Health Gate (Before Launch):** Blocks broken setups before the game can crash.
2. **Live Process Watchdog (During Session):** Records full stdout/stderr logs and tracks session timing & process exit code.
3. **Post-Mortem Root-Cause Analyzer (On Exit or Crash):** Decodes Windows NTSTATUS/DXGI exit codes, inspects **Windows Event Logs** (`Display` Event ID **`4101`** GPU TDR and `Application Error` Event ID **`1000`**), scans engine stderr, `shvi.log`, and `crashes.log`, and generates a bilingual Markdown + JSON diagnostic report in **`logs/crash-report-<YYYYMMDD-HHMMSS>.md`**.

---

## Running Diagnostics Manually

```powershell
# 1. Pre-flight check only (verifies hardware, PE timestamp, SHA-256, overlays, conflicts)
.\Play-Coop.cmd -Check

# 2. Analyze the most recent session/crash logs without starting the game
.\Diagnose-Coop.cmd
# or:
.\Play-Coop.cmd -Diagnose
```

---

## Detected Crash Signatures & Solutions (EN / ID)

| Code / Signature | Root Cause (EN / ID) | Recommended Fix (EN / ID) |
| :--- | :--- | :--- |
| **`0xC000001D`** (`STATUS_ILLEGAL_INSTRUCTION`) | **EN:** Alder Lake (`AVX-VNNI`) binary ran on an AMD or pre-12th-Gen Intel CPU.<br>**ID:** Binary Alder Lake (`AVX-VNNI`) dijalankan di CPU AMD atau Intel di bawah Gen-12. | Run `.\Play-Coop.cmd -ForceGenericCpu` (uses `coop-host-generic.exe` `x86-64-v3`). |
| **`0x887A0005` / `0x887A0006` / Event `4101`** (`DXGI_ERROR_DEVICE_REMOVED` / TDR) | **EN:** GPU driver reset due to VRAM overflow, unstable GPU OC, or heavy RT/RR.<br>**ID:** Reset driver GPU karena VRAM penuh, OC GPU tidak stabil, atau Ray Reconstruction berat. | Use `-SeriesS`, disable Ray Reconstruction on 8 GB GPUs, check GPU OC stability, close overlays. |
| **`0xC0000005`** (`STATUS_ACCESS_VIOLATION`) | **EN:** Null/OOB memory read/write or third-party ASI/overlay hook conflict.<br>**ID:** Akses memori tidak valid atau konflik hook mod ASI / overlay eksternal. | Close RTSS/Afterburner/Discord overlays; test Co-op without extra third-party `.asi` mods; check `logs/crash-report-*.md`. |
| **`0x80000003`** (`STATUS_BREAKPOINT`) | **EN:** Internal title pool/heap trap or watchdog break.<br>**ID:** Trap internal pool/heap game penuh atau watchdog. | Ensure you use the bundled Universal Co-op Host (which includes `jobpool`, `poolfull`, `vehfree`, and streaming pool guards). |
| **`0xC0000135`** (`STATUS_DLL_NOT_FOUND`) | **EN:** Missing VC++ Runtime, `SDL3.dll`, or `D3D12Core.dll`.<br>**ID:** DLL sistem hilang (`vcruntime140.dll`, `SDL3.dll`, `D3D12Core.dll`). | Install **Visual C++ 2015–2022 x64** and re-extract the complete release ZIP. |
| **`0xC0000017`** (`STATUS_NO_MEMORY`) | **EN:** System RAM + Pagefile commit limit exhausted.<br>**ID:** RAM sistem + Pagefile (commit memory) habis. | Set Windows Pagefile to 16–32 GB on SSD and close browsers/heavy apps. |
| **`SHVI_STARTUP_FAILED`** | **EN:** `shvi_core.dll` skipped or rejected startup (placed inside game dir or corrupted).<br>**ID:** `shvi_core.dll` gagal dimuat (ditaruh di dalam folder game atau file rusak). | Keep `4PlayersCoop-Universal` **outside** the game directory and verify with `.\Play-Coop.cmd -Check`. |
| **Double Controller Warning** | **EN:** `DS4Windows` / `DualSenseX` duplicates PlayStation controller slots.<br>**ID:** `DS4Windows` / `DualSenseX` membuat controller PS muncul dua kali. | Close DS4Windows/DualSenseX — native DS4/DualSense HID is supported directly. |

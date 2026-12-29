# Requirements & Prerequisites / Persyaratan Lengkap Menggunakan Mod Co-op

<p align="center">
  <a href="#english-requirements"><b>English Requirements</b></a> ·
  <a href="#persyaratan-bahasa-indonesia"><b>Persyaratan Bahasa Indonesia</b></a>
</p>

---

<a id="english-requirements"></a>
# English Requirements

## 1. Required Hardware

| Component | Minimum | Recommended (2–4 Players Smooth) |
| :--- | :--- | :--- |
| **OS** | Windows 10 22H2 (64-bit) | Windows 11 23H2+ (64-bit) |
| **CPU** | 6-core x86-64-v3 (AVX2 / FMA / BMI2: Intel 4th Gen+ / AMD Zen+) | 8+ core Intel 12th Gen+ (auto-uses Alder Lake AVX-VNNI PGO) or AMD Ryzen 5000/7000/9000+ |
| **RAM** | 16 GB + 16 GB SSD Pagefile | 32 GB RAM |
| **GPU** | DirectX 12 Ultimate (Shader Model 6.6, Mesh Shaders, RT): RTX 20 / RX 6000 / Arc A (6–8 GB VRAM) | RTX 3060 8–12 GB / RTX 4060+ / RX 6700 XT+ (8–16 GB VRAM) |
| **Storage** | 30 GB free on SSD (for shared shader cache) | 50 GB+ free on NVMe SSD |

## 2. Required Input Devices (2–4 Players on One PC)

Each player requires **one dedicated input device**:
- **Keyboard + Mouse** counts as **1 device** (recommended for **P1**).
- **Supported Controllers (1 to 4 simultaneous):**
  - Xbox One / Xbox Series X|S / standard XInput controllers (USB or Bluetooth).
  - PlayStation DualShock 4 (DS4) and DualSense (PS5) — native HID supported directly!
- **Important Controller Rule:** Close virtual controller remappers (**DS4Windows**, **DualSenseX**, or Steam Input desktop translation) if a PlayStation controller shows up twice in the Co-op menu.

## 3. Required Software & Game Build

1. **Legally Owned Retail Title Build `1.0.2.1`:**
   - Must contain `game_scarlett_master.exe` with PE build timestamp **`1794606036`**.
   - `Launch-Coop.ps1 -Check` automatically verifies the PE header and timestamp before launch.
2. **Microsoft Visual C++ Redistributable 2015–2022 (x64):**
   - Required by `shvi_core.dll` and `story_probe.asi` (bundled runtime DLLs `vcruntime140.dll` / `msvcp140.dll` are also included in `bin/`).
3. **PowerShell 5.1+ (built into Windows 10/11):**
   - Used by `Install-Coop.cmd`, `Uninstall-Coop.cmd`, `Play-Coop.cmd`, `scripts/install-coop.ps1`, `scripts/launch-coop.ps1`, and `scripts/coop-crash-detector.ps1`.
4. **Updated GPU Driver:**
   - NVIDIA 572.16+ (set **Shader Cache Size = Unlimited** in NVIDIA Control Panel or via Garuda Auto Setting), AMD Adrenalin 25.x+, or latest Intel Arc driver.
5. **Existing Engine Installation (Optional — Recommended for Instant Zero-Recompile Cache Reuse):**
   - Works standalone OR alongside **Garuda**, **LARP / LarpCity**, **VODKA**, **LMB (`larp-more-better`)**, **Suspect**, **AMER**, or **Whiskey**.
   - If you already built a shader cache in any of those engines, `Launch-Coop.ps1` detects and reuses it automatically (or pass `-CacheDir "<path>"`).

## 4. Required Folder Rules (Anti-Crash)

- **Extract `4PlayersCoop-Universal` OUTSIDE your game folder** (for example `D:\4PlayersCoop-Universal\`). ScriptHook VI enforces this rule for safety — placing `runtime\shvi\` inside `C:\Games\project` will be rejected.
- Avoid write-protected folders (`C:\Program Files\`) and cloud-synced folders (`OneDrive\`).
- Disable conflicting third-party GPU overlays (**RivaTuner / RTSS**, **MSI Afterburner OSD**, **Discord Overlay**) if using Frame Generation.

---

<a id="persyaratan-bahasa-indonesia"></a>
# Persyaratan Bahasa Indonesia

## 1. Kebutuhan Hardware

| Komponen | Minimum | Disarankan (Lancar 2–4 Pemain) |
| :--- | :--- | :--- |
| **OS** | Windows 10 22H2 (64-bit) | Windows 11 23H2+ (64-bit) |
| **CPU** | 6-core x86-64-v3 (AVX2 / FMA / BMI2: Intel Gen-4+ / AMD Zen+) | 8+ core Intel Gen-12+ (otomatis pakai Alder Lake AVX-VNNI PGO) atau AMD Ryzen 5000/7000/9000+ |
| **RAM** | 16 GB + Pagefile 16 GB di SSD | 32 GB RAM |
| **GPU** | DirectX 12 Ultimate (SM 6.6, Mesh Shader, RT): RTX 20 / RX 6000 / Arc A (VRAM 6–8 GB) | RTX 3060 8–12 GB / RTX 4060+ / RX 6700 XT+ (VRAM 8–16 GB) |
| **Penyimpanan** | 30 GB kosong di SSD (untuk cache shader bersama) | 50 GB+ kosong di SSD NVMe |

## 2. Kebutuhan Perangkat Kontrol (2–4 Pemain di 1 PC)

Setiap pemain butuh **1 perangkat kontrol masing-masing**:
- **Keyboard + Mouse** dihitung sebagai **1 perangkat** (disarankan untuk **P1**).
- **Controller yang Didukung (hingga 4 sekaligus):**
  - Xbox One / Xbox Series X|S / semua controller XInput (USB / Bluetooth).
  - PlayStation DualShock 4 (DS4) dan DualSense (PS5) — didukung native secara langsung!
- **Catatan Penting Controller:** Tutup aplikasi remapper virtual (**DS4Windows**, **DualSenseX**, atau Steam Input) jika 1 controller PlayStation muncul ganda di menu Co-op.

## 3. Kebutuhan Software & Versi Game

1. **Game Asli Build Retail `1.0.2.1`:**
   - Folder game wajib berisi `game_scarlett_master.exe` dengan PE timestamp **`1794606036`**.
   - `Play-Coop.cmd -Check` otomatis memeriksa validitas file game sebelum dijalankan.
2. **Microsoft Visual C++ Redistributable 2015–2022 (x64):**
   - Dibutuhkan oleh `shvi_core.dll` dan `story_probe.asi` (DLL runtime dasar juga sudah disertakan di `bin/`).
3. **PowerShell 5.1+ (bawaan Windows 10/11):**
   - Dipakai oleh `Install-Coop.cmd`, `Uninstall-Coop.cmd`, `Play-Coop.cmd`, `scripts/install-coop.ps1`, `scripts/launch-coop.ps1`, dan detektor crash `scripts/coop-crash-detector.ps1`.
4. **Driver GPU Terbaru:**
   - NVIDIA 572.16+ (atur **Shader Cache Size = Unlimited**), AMD Adrenalin 25.x+, atau driver Intel Arc terbaru.
5. **Instalasi Engine yang Sudah Ada (Opsional — Sangat Disarankan Agar Nol Recompile Shader):**
   - Bisa jalan standalone maupun mendampingi **Garuda**, **LARP / LarpCity**, **VODKA**, **LMB (`larp-more-better`)**, **Suspect**, **AMER**, atau **Whiskey**.
   - Cache shader yang sudah Anda miliki langsung dipakai ulang secara otomatis (atau arahkan manual dengan `-CacheDir "<lokasi>"`).

## 4. Aturan Lokasi Folder (Anti-Crash)

- **Ekstrak `4PlayersCoop-Universal` DI LUAR folder game** (contoh: `D:\4PlayersCoop-Universal\`). ScriptHook VI menolak berjalan jika `runtime\shvi\` ditaruh di dalam folder `game_scarlett_master.exe`.
- Hindari `C:\Program Files\` (terproteksi izin admin) dan folder `OneDrive`.
- Tutup overlay eksternal (**RTSS / RivaTuner**, **MSI Afterburner OSD**, **Discord Overlay**) bila memakai Frame Generation.

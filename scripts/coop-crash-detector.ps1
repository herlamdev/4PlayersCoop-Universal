# 4PlayersCoop Universal — Pre-Flight Validator, Live Watchdog & Crash Diagnostic Engine
# Supports Garuda, LARP, VODKA, LMB (larp-more-better), Suspect, AMER, Whiskey, and custom engines.
param(
    [Parameter(Mandatory = $true)][string]$RootDir,
    [ValidateSet('Preflight', 'Analyze', 'DiagnoseLatest')][string]$Mode = 'DiagnoseLatest',
    [string]$GameExe = '',
    [string]$EngineExe = '',
    [string]$EngineName = 'unknown',
    [string]$DataDir = '',
    [string]$StdErrLog = '',
    [string]$StdOutLog = '',
    [int]$ExitCode = 0,
    [datetime]$SessionStart = (Get-Date).AddMinutes(-10),
    [double]$DurationSec = 0
)

$ErrorActionPreference = 'Stop'

function Get-NtStatusInfo {
    param([int]$Code)
    $u = [uint32]([BitConverter]::ToUInt32([BitConverter]::GetBytes($Code), 0))
    $hex = '0x{0:X8}' -f $u
    $map = @{
        '0x00000000' = @{ Name='STATUS_SUCCESS'; Severity='OK'; En='Clean normal exit.'; Id='Keluar normal tanpa crash.' }
        '0xC0000005' = @{ Name='STATUS_ACCESS_VIOLATION'; Severity='CRASH'; En='Invalid memory read/write (null pointer, OOB access, or mod/overlay hook conflict).'; Id='Akses memori tidak valid (null pointer, OOB, atau konflik mod/overlay).' }
        '0xC000001D' = @{ Name='STATUS_ILLEGAL_INSTRUCTION'; Severity='CRASH'; En='CPU executed an unsupported instruction (likely Alder Lake AVX-VNNI build on AMD or older Intel CPU). Use -ForceGenericCpu.'; Id='CPU tidak mendukung instruksi binary (biasanya build Alder Lake AVX-VNNI dijalankan di CPU AMD / Intel lama). Gunakan -ForceGenericCpu.' }
        '0x80000003' = @{ Name='STATUS_BREAKPOINT'; Severity='CRASH'; En='Title triggered an internal assertion/int3 trap (pool exhaustion, memory heap limit, or watchdog break).'; Id='Game memicu trap internal int3 (pool penuh, batas heap memori, atau watchdog).' }
        '0xC00000FD' = @{ Name='STATUS_STACK_OVERFLOW'; Severity='CRASH'; En='Stack overflow inside game/plugin thread (e.g. recursive hook or vehicle LOD pause overflow).'; Id='Stack overflow pada thread game/plugin (mis. konflik hook atau overflow daftar posisi kendaraan).' }
        '0xC0000409' = @{ Name='STATUS_STACK_BUFFER_OVERRUN'; Severity='CRASH'; En='Fast-fail security guard triggered (heap/stack corruption or CRT abort).'; Id='Fast-fail security guard terpicu (korupsi memori atau CRT abort).' }
        '0xC0000135' = @{ Name='STATUS_DLL_NOT_FOUND'; Severity='CRASH'; En='Required DLL missing (install VC++ 2015-2022 x64 Redistributable and verify SDL3.dll / D3D12Core.dll).'; Id='DLL wajib tidak ditemukan (pasang VC++ 2015-2022 x64 dan cek SDL3.dll / D3D12Core.dll).' }
        '0xC000007B' = @{ Name='STATUS_INVALID_IMAGE_FORMAT'; Severity='CRASH'; En='32-bit/64-bit DLL architecture mismatch or corrupted DLL.'; Id='Ketidakcocokan arsitektur DLL 32/64-bit atau DLL rusak.' }
        '0xC0000017' = @{ Name='STATUS_NO_MEMORY'; Severity='CRASH'; En='System RAM / pagefile commit exhausted.'; Id='RAM sistem / pagefile (commit memory) habis.' }
        '0x887A0005' = @{ Name='DXGI_ERROR_DEVICE_REMOVED'; Severity='CRASH'; En='GPU device removed / driver TDR reset (VRAM full, unstable GPU OC, or driver hang).'; Id='GPU device removed / reset driver TDR (VRAM penuh, OC GPU tidak stabil, atau hang driver).' }
        '0x887A0006' = @{ Name='DXGI_ERROR_DEVICE_HUNG'; Severity='CRASH'; En='GPU command timeout / hang (TDR 4101).'; Id='GPU hang / timeout eksekusi (TDR 4101).' }
        '0x887A0007' = @{ Name='DXGI_ERROR_DEVICE_RESET'; Severity='CRASH'; En='GPU reset due to badly formed command or VRAM spill.'; Id='GPU reset akibat perintah grafis bermasalah atau VRAM meluap.' }
        '0xC000013A' = @{ Name='STATUS_CONTROL_C_EXIT'; Severity='USER'; En='Terminated by user (Ctrl+C or window closed).'; Id='Dihentikan oleh pengguna (Ctrl+C / jendela ditutup).' }
    }
    if ($map.ContainsKey($hex)) {
        $info = $map[$hex]
        return [pscustomobject]@{ Hex=$hex; Name=$info.Name; Severity=$info.Severity; En=$info.En; Id=$info.Id }
    }
    $sev = if ($Code -eq 0) { 'OK' } else { 'CRASH' }
    return [pscustomobject]@{
        Hex=$hex; Name='UNKNOWN_EXIT_CODE'; Severity=$sev;
        En="Non-zero process exit code $Code ($hex). Inspect stderr/shvi logs below.";
        Id="Proses keluar dengan kode tidak nol $Code ($hex). Periksa log stderr/shvi di bawah."
    }
}

function Test-CpuAvxVnni {
    try {
        $cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name
        if ($cpu -match 'Intel.*(1[2-9]th|Core\(TM\) i[3579]-1[234]\d{2}|Core\(TM\) Ultra|Xeon.*(Sapphire|Emerald|Granite))') {
            return @{ Supported=$true; CpuName=$cpu }
        }
        return @{ Supported=$false; CpuName=$cpu }
    } catch {
        return @{ Supported=$false; CpuName='Unknown CPU' }
    }
}

function Invoke-PreflightCheck {
    $issues = New-Object System.Collections.Generic.List[string]
    $warnings = New-Object System.Collections.Generic.List[string]
    $infos = New-Object System.Collections.Generic.List[string]

    # 1. OS & RAM
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $ramGb = if ($os) { [math]::Round($os.TotalVisibleMemorySize / 1MB, 1) } else { 0 }
    $freeRamGb = if ($os) { [math]::Round($os.FreePhysicalMemory / 1MB, 1) } else { 0 }
    if ($ramGb -gt 0 -and $ramGb -lt 15.5) {
        $issues.Add("RAM_LOW: Detected ${ramGb} GB RAM (minimum 16 GB required; 32 GB recommended for full shader preload).")
    } else {
        $infos.Add("RAM: ${ramGb} GB total (${freeRamGb} GB free)")
    }

    # 2. CPU ISA Check
    $cpuInfo = Test-CpuAvxVnni
    $infos.Add("CPU: $($cpuInfo.CpuName) (AVX-VNNI Alder Lake build eligible=$($cpuInfo.Supported))")

    # 3. GPU check
    $gpus = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch 'Microsoft Basic|Parsec|Virtual' })
    foreach ($g in $gpus) {
        $vramGb = if ($g.AdapterRAM -gt 0) { [math]::Round($g.AdapterRAM / 1GB, 1) } else { 0 }
        $infos.Add("GPU: $($g.Name) (Driver $($g.DriverVersion))")
    }

    # 4. Required Co-op runtime files
    $reqFiles = @(
        'runtime\shvi\shvi_core.dll',
        'runtime\shvi\plugins\story_probe.asi',
        'runtime\shvi\natives\1794606036.json',
        'runtime\shvi\coop.ini'
    )
    foreach ($rel in $reqFiles) {
        $full = Join-Path $RootDir $rel
        if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
            $issues.Add("MISSING_COOP_FILE: $rel not found in $RootDir")
        }
    }

    # 5. SHA-256 verification against SHA256SUMS.txt if present
    $sumsFile = Join-Path $RootDir 'SHA256SUMS.txt'
    if (Test-Path -LiteralPath $sumsFile -PathType Leaf) {
        $lines = Get-Content -LiteralPath $sumsFile | Where-Object { $_ -match '^([0-9a-fA-F]{64})\s+(.+)$' }
        foreach ($ln in $lines) {
            if ($ln -match '^([0-9a-fA-F]{64})\s+(.+)$') {
                $expected = $Matches[1].ToLowerInvariant()
                $relPath = $Matches[2].Trim()
                $target = Join-Path $RootDir ($relPath -replace '/', '\')
                if (Test-Path -LiteralPath $target -PathType Leaf) {
                    $actual = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash.ToLowerInvariant()
                    if ($actual -ne $expected) {
                        $issues.Add("HASH_MISMATCH: $relPath corrupted or mismatched (expected $expected, got $actual)")
                    }
                }
            }
        }
    }

    # 6. Game executable timestamp check (1794606036 = retail 1.0.2.1)
    if ($GameExe) {
        if (-not (Test-Path -LiteralPath $GameExe -PathType Leaf)) {
            $issues.Add("MISSING_GAME_EXE: $GameExe not found.")
        } else {
            try {
                $br = [IO.BinaryReader]::new([IO.File]::OpenRead($GameExe))
                try {
                    $br.BaseStream.Position = 0x3C
                    $peOff = $br.ReadUInt32()
                    $br.BaseStream.Position = $peOff
                    $sig = $br.ReadUInt32()
                    $br.BaseStream.Position = $peOff + 8
                    $ts = $br.ReadUInt32()
                    if ($sig -ne 0x00004550) {
                        $issues.Add("INVALID_PE: $GameExe is not a valid PE binary.")
                    } elseif ($ts -ne 1794606036) {
                        $issues.Add("UNSUPPORTED_BUILD: $GameExe timestamp=$ts (expected 1794606036 / Series 1.0.2.1).")
                    } else {
                        $infos.Add("GAME_EXE: Verified PE retail build 1.0.2.1 (timestamp 1794606036)")
                    }
                } finally { $br.Dispose() }
            } catch {
                $issues.Add("GAME_READ_ERR: Could not inspect $GameExe : $_")
            }
        }
    }

    # 7. Running process conflict check
    $conflictNames = @('garuda','larp','larp-znver5','vodka','vodka-coop','lmb','suspect','amer','whiskey','coop-host-generic','coop-host-adl','game_scarlett_master')
    $running = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $conflictNames -contains $_.ProcessName.ToLowerInvariant() })
    if ($running.Count -gt 0) {
        $issues.Add("PROCESS_RUNNING: Another engine/game instance is already running: " + (($running | Select-Object -ExpandProperty ProcessName -Unique) -join ', '))
    }

    # 8. Overlay & double-controller warnings
    $warnProcs = @(
        @{ Name='RTSS'; Msg='RivaTuner (RTSS) detected — overlays can cause FrameGen/ImGui crashes. Close RTSS if crashes occur.' },
        @{ Name='MSIAfterburner'; Msg='MSI Afterburner detected — disable OSD overlay for Co-op stability.' },
        @{ Name='DS4Windows'; Msg='DS4Windows detected — may cause PlayStation controllers to appear twice in Co-op P1-P4.' },
        @{ Name='DualSenseX'; Msg='DualSenseX detected — may duplicate controller slots in Co-op.' }
    )
    foreach ($wp in $warnProcs) {
        if (Get-Process -Name $wp.Name -ErrorAction SilentlyContinue) {
            $warnings.Add($wp.Msg)
        }
    }

    return [pscustomobject]@{
        Passed   = ($issues.Count -eq 0)
        Issues   = $issues
        Warnings = $warnings
        Infos    = $infos
        CpuAvxVnni = $cpuInfo.Supported
    }
}

function Invoke-CrashAnalysis {
    $logsDir = Join-Path $RootDir 'logs'
    New-Item -ItemType Directory -Force -Path $logsDir | Out-Null

    if ($Mode -eq 'DiagnoseLatest') {
        $latestErr = Get-ChildItem -LiteralPath $logsDir -Filter 'coop-stderr-*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($latestErr) { $StdErrLog = $latestErr.FullName }
        $latestOut = Get-ChildItem -LiteralPath $logsDir -Filter 'coop-stdout-*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($latestOut) { $StdOutLog = $latestOut.FullName }
    }

    $exitInfo = Get-NtStatusInfo -Code $ExitCode
    $findings = New-Object System.Collections.Generic.List[object]

    # Collect log sources
    $errText = if ($StdErrLog -and (Test-Path -LiteralPath $StdErrLog)) { Get-Content -LiteralPath $StdErrLog -Raw -ErrorAction SilentlyContinue } else { '' }
    $outText = if ($StdOutLog -and (Test-Path -LiteralPath $StdOutLog)) { Get-Content -LiteralPath $StdOutLog -Raw -ErrorAction SilentlyContinue } else { '' }
    $shviLogPath = Join-Path $RootDir 'runtime\shvi\shvi.log'
    $shviText = if (Test-Path -LiteralPath $shviLogPath) { Get-Content -LiteralPath $shviLogPath -Raw -ErrorAction SilentlyContinue } else { '' }
    $crashLogPath = if ($DataDir) { Join-Path $DataDir 'crashes.log' } else { '' }
    $crashLogText = if ($crashLogPath -and (Test-Path -LiteralPath $crashLogPath)) { Get-Content -LiteralPath $crashLogPath -Raw -ErrorAction SilentlyContinue } else { '' }
    $combined = "$errText`n$outText`n$shviText`n$crashLogText"

    # Query Windows Event Log for GPU TDR (4101) & App Crash (1000)
    $tdrEvents = @(Get-WinEvent -FilterHashtable @{ LogName='System'; ProviderName='Display'; Id=4101; StartTime=$SessionStart } -ErrorAction SilentlyContinue)
    $appCrashEvents = @(Get-WinEvent -FilterHashtable @{ LogName='Application'; ProviderName='Application Error'; Id=1000; StartTime=$SessionStart } -ErrorAction SilentlyContinue | Where-Object { $_.Message -match 'coop|garuda|larp|vodka|lmb|suspect|shvi|story_probe|game_scarlett' })

    if ($tdrEvents.Count -gt 0) {
        $findings.Add([pscustomobject]@{
            Category='GPU_TDR_4101'; Severity='CRITICAL';
            En="Detected $($tdrEvents.Count) Windows GPU Driver TDR reset(s) (Event ID 4101).";
            Id="Terdeteksi $($tdrEvents.Count) reset driver GPU Windows TDR (Event ID 4101).";
            FixEn='Lower resolution/upscaler or switch to Series S profile, disable unstable GPU overclock, disable Ray Reconstruction, and close GPU overlays.';
            FixId='Gunakan profil Series S, matikan Ray Reconstruction, cek stabilitas OC GPU, dan tutup overlay pihak ketiga.'
        })
    }

    if ($exitInfo.Hex -eq '0xC000001D') {
        $findings.Add([pscustomobject]@{
            Category='CPU_ISA_MISMATCH'; Severity='CRITICAL';
            En='Illegal Instruction (0xC000001D): Alder Lake (AVX-VNNI) engine binary ran on an unsupported CPU.';
            Id='Illegal Instruction (0xC000001D): Binary engine Alder Lake (AVX-VNNI) dijalankan di CPU yang tidak mendukung.';
            FixEn='Re-run with -ForceGenericCpu to use bin/cpu/coop-host-generic.exe (x86-64-v3 AVX2).';
            FixId='Jalankan ulang dengan -ForceGenericCpu agar memakai bin/cpu/coop-host-generic.exe (x86-64-v3 AVX2).'
        })
    }

    if ($combined -match 'DXGI_ERROR_DEVICE_REMOVED|DXGI_ERROR_DEVICE_HUNG|device removed|VRAM is full') {
        $findings.Add([pscustomobject]@{
            Category='VRAM_OR_DXGI_REMOVAL'; Severity='CRITICAL';
            En='DirectX 12 GPU device removal or VRAM exhaustion detected in engine logs.';
            Id='Terdeteksi DXGI Device Removed atau VRAM penuh pada log engine.';
            FixEn='Use -SeriesS, keep Ray Reconstruction OFF on 8 GB GPUs, and ensure LARP_VRAM_RESERVE is enabled.';
            FixId='Gunakan -SeriesS, matikan Ray Reconstruction di GPU 8 GB, dan pastikan LARP_VRAM_RESERVE aktif.'
        })
    }

    if ($combined -match 'ScriptHook VI skipped|ScriptHook VI could not load|ScriptHook VI rejected') {
        $m = [regex]::Match($combined, 'ScriptHook VI[^\r\n]+')
        $findings.Add([pscustomobject]@{
            Category='SHVI_STARTUP_FAILED'; Severity='HIGH';
            En="Co-op ScriptHook VI core failed to initialize: $($m.Value)";
            Id="Core Co-op ScriptHook VI gagal inisialisasi: $($m.Value)";
            FixEn='Ensure runtime\shvi\ is outside the game folder, run Play-Coop.cmd -Check to verify SHA-256 integrity, and confirm Visual C++ 2015-2022 x64 is installed.';
            FixId='Pastikan folder runtime\shvi\ berada di luar folder game, jalankan Play-Coop.cmd -Check untuk cek SHA-256, dan pasang Visual C++ 2015-2022 x64.'
        })
    }

    if ($combined -match 'without a stored shader|pipeline.*failed|shader.*mismatch') {
        $findings.Add([pscustomobject]@{
            Category='SHADER_CACHE_WARNING'; Severity='MEDIUM';
            En='Missing shader/pipeline entries detected — shader cache may be incomplete or pointing to a different directory.';
            Id='Terdeteksi shader/pipeline belum tersimpan — cache shader mungkin belum lengkap atau path cache berbeda.';
            FixEn='Point -CacheDir to your existing engine shader cache folder (e.g. garuda_engine\cache) or allow first-run warm-up to complete.';
            FixId='Arahkan -CacheDir ke folder cache shader engine Anda (mis. garuda_engine\cache) atau tunggu kompilasi pertama selesai.'
        })
    }

    if ($combined -match 'VirtualAlloc|out of memory|0xC0000017|commit') {
        $findings.Add([pscustomobject]@{
            Category='MEMORY_PRESSURE'; Severity='HIGH';
            En='Host memory / VirtualAlloc failure detected.';
            Id='Kegagalan alokasi memori host (RAM / pagefile penuh) terdeteksi.';
            FixEn='Increase Windows Pagefile (16-32 GB on SSD) and close browsers/heavy apps before launching Co-op.';
            FixId='Naikkan ukuran Pagefile Windows (16-32 GB di SSD) dan tutup browser/aplikasi berat sebelum menjalankan Co-op.'
        })
    }

    if ($combined -match 'ViceHook|protagonist-swap|mandy-love|\.asi.*exception|unhandled exception') {
        $findings.Add([pscustomobject]@{
            Category='MOD_OR_EXCEPTION_CONFLICT'; Severity='HIGH';
            En='Unhandled exception or third-party ASI/mod hook conflict detected in logs.';
            Id='Terdeteksi unhandled exception atau konflik hook mod/ASI pihak ketiga pada log.';
            FixEn='Test Co-op in clean mode first (without extra third-party ASI mods or overlays) to isolate the conflict.';
            FixId='Uji Co-op pada mode bersih terlebih dahulu (tanpa mod ASI tambahan atau overlay) untuk memastikan sumber konflik.'
        })
    }

    if ($appCrashEvents.Count -gt 0) {
        $msg = ($appCrashEvents[0].Message -replace '\r?\n', ' ')
        $findings.Add([pscustomobject]@{
            Category='WINDOWS_APP_CRASH_1000'; Severity='CRITICAL';
            En="Windows Application Error (Event 1000): $($msg.Substring(0, [math]::Min(280, $msg.Length)))";
            Id="Windows Application Error (Event 1000): $($msg.Substring(0, [math]::Min(280, $msg.Length)))";
            FixEn='Check the faulting module name in this report (e.g. shvi_core.dll, story_probe.asi, D3D12Core.dll, nvwgf2umx.dll).';
            FixId='Periksa nama modul penyebab crash pada laporan ini (mis. shvi_core.dll, story_probe.asi, D3D12Core.dll, nvwgf2umx.dll).'
        })
    }

    $crashed = ($exitInfo.Severity -eq 'CRASH') -or ($tdrEvents.Count -gt 0) -or ($appCrashEvents.Count -gt 0) -or ($crashLogText.Trim().Length -gt 0) -or ($findings | Where-Object { $_.Severity -in @('CRITICAL','HIGH') }).Count -gt 0

    $ts = (Get-Date).ToString('yyyyMMdd-HHmmss')
    $reportMd = Join-Path $logsDir "crash-report-$ts.md"
    $reportJson = Join-Path $logsDir "crash-report-$ts.json"

    $errTail = if ($errText) { ($errText -split "`r?`n" | Select-Object -Last 35) -join "`n" } else { '(no stderr log)' }
    $shviTail = if ($shviText) { ($shviText -split "`r?`n" | Select-Object -Last 25) -join "`n" } else { '(no shvi.log)' }

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("# 4PlayersCoop Universal — Crash & Diagnostic Report ($ts)")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("- **Status:** " + $(if ($crashed) { 'CRASH / ISSUE DETECTED' } else { 'CLEAN / NO CRASH DETECTED' }))
    [void]$sb.AppendLine("- **Engine Profile:** $EngineName (`$EngineExe`)")
    [void]$sb.AppendLine("- **Exit Code:** $ExitCode (`$($exitInfo.Hex)` — `$($exitInfo.Name)`)")
    [void]$sb.AppendLine("- **Session Duration:** $([math]::Round($DurationSec, 1)) s")
    [void]$sb.AppendLine("- **GPU TDR Events (4101):** $($tdrEvents.Count)")
    [void]$sb.AppendLine("- **Windows App Crash Events (1000):** $($appCrashEvents.Count)")
    [void]$sb.AppendLine("- **Meaning (EN):** $($exitInfo.En)")
    [void]$sb.AppendLine("- **Arti (ID):** $($exitInfo.Id)")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("## Detected Findings & Recommended Fixes")
    if ($findings.Count -eq 0) {
        [void]$sb.AppendLine("- No crash signatures detected in logs or Windows Event Log.")
    } else {
        foreach ($f in $findings) {
            [void]$sb.AppendLine("### [$($f.Severity)] $($f.Category)")
            [void]$sb.AppendLine("- **EN:** $($f.En)")
            [void]$sb.AppendLine("- **Fix (EN):** $($f.FixEn)")
            [void]$sb.AppendLine("- **ID:** $($f.Id)")
            [void]$sb.AppendLine("- **Solusi (ID):** $($f.FixId)")
            [void]$sb.AppendLine("")
        }
    }
    [void]$sb.AppendLine("## Engine Stderr Tail (Last 35 Lines)")
    [void]$sb.AppendLine('```text')
    [void]$sb.AppendLine($errTail)
    [void]$sb.AppendLine('```')
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("## ScriptHook VI Log Tail (Last 25 Lines)")
    [void]$sb.AppendLine('```text')
    [void]$sb.AppendLine($shviTail)
    [void]$sb.AppendLine('```')

    [IO.File]::WriteAllText($reportMd, $sb.ToString(), (New-Object Text.UTF8Encoding($false)))
    $summaryObj = [pscustomobject]@{
        timestamp = $ts
        crashed = $crashed
        engine = $EngineName
        exit_code = $ExitCode
        exit_hex = $exitInfo.Hex
        exit_name = $exitInfo.Name
        duration_sec = [math]::Round($DurationSec, 1)
        tdr_4101_count = $tdrEvents.Count
        app_crash_1000_count = $appCrashEvents.Count
        findings = $findings
        report_md = $reportMd
    }
    ($summaryObj | ConvertTo-Json -Depth 5) | Set-Content -LiteralPath $reportJson -Encoding UTF8
    return $summaryObj
}

if ($Mode -eq 'Preflight') {
    $res = Invoke-PreflightCheck
    Write-Output ($res | ConvertTo-Json -Depth 4)
    if (-not $res.Passed) { exit 2 }
    exit 0
} else {
    $res = Invoke-CrashAnalysis
    Write-Output ($res | ConvertTo-Json -Depth 5)
    if ($res.crashed) { exit 1 }
    exit 0
}

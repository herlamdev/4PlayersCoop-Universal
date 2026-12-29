# 4PlayersCoop Universal Multi-Engine Launcher v2.3.0 (ABI 1.8)
# Works with: Garuda, LARP / LarpCity, VODKA, LMB (larp-more-better), Suspect, AMER, Whiskey, and custom LARP-based engines.
param(
    [ValidateSet('auto','garuda','larp','vodka','lmb','suspect','amer','whiskey','custom','standalone')][string]$Engine = 'auto',
    [string]$EngineDir = '',
    [string]$GameDir = '',
    [string]$CacheDir = '',
    [string]$DataDir = '',
    [switch]$SeriesS,
    [switch]$SeriesX,
    [switch]$Intro,
    [switch]$UseNativeEngine,
    [switch]$ForceGenericCpu,
    [switch]$Check,
    [switch]$Diagnose
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$detector = Join-Path $PSScriptRoot 'coop-crash-detector.ps1'
$logsDir = Join-Path $root 'logs'
New-Item -ItemType Directory -Force -Path $logsDir | Out-Null

# Load saved settings from coop-config.json (written by Install-Coop.cmd) unless overridden via CLI flags
$savedConfig = $null
$configPath = Join-Path $root 'coop-config.json'
if (Test-Path -LiteralPath $configPath -PathType Leaf) {
    try {
        $savedConfig = Get-Content -Raw -LiteralPath $configPath | ConvertFrom-Json
        if (-not $PSBoundParameters.ContainsKey('Engine') -and $savedConfig.engine) { $Engine = [string]$savedConfig.engine }
        if (-not $PSBoundParameters.ContainsKey('EngineDir') -and $savedConfig.engineDir) { $EngineDir = [string]$savedConfig.engineDir }
        if (-not $PSBoundParameters.ContainsKey('GameDir') -and $savedConfig.gameDir) { $GameDir = [string]$savedConfig.gameDir }
        if (-not $PSBoundParameters.ContainsKey('CacheDir') -and $savedConfig.cacheDir) { $CacheDir = [string]$savedConfig.cacheDir }
        if (-not $PSBoundParameters.ContainsKey('DataDir') -and $savedConfig.dataDir) { $DataDir = [string]$savedConfig.dataDir }
        if (-not $PSBoundParameters.ContainsKey('UseNativeEngine') -and $savedConfig.useNativeEngine) { $UseNativeEngine = $true }
        if (-not $PSBoundParameters.ContainsKey('ForceGenericCpu') -and $savedConfig.forceGenericCpu) { $ForceGenericCpu = $true }
        if (-not $PSBoundParameters.ContainsKey('SeriesS') -and -not $PSBoundParameters.ContainsKey('SeriesX') -and $savedConfig.console -eq 'series-x') {
            $SeriesX = $true
        }
    } catch {}
}

if ($Diagnose) {
    Write-Host "=== 4PlayersCoop Universal — Post-Crash Diagnostic Mode ===" -ForegroundColor Cyan
    & $detector -RootDir $root -Mode DiagnoseLatest
    exit $LASTEXITCODE
}

function Find-EngineEnvironment {
    param([string]$Requested, [string]$CustomDir)

    $candidates = New-Object System.Collections.Generic.List[object]

    if ($CustomDir -and (Test-Path -LiteralPath $CustomDir -PathType Container)) {
        $candidates.Add([pscustomobject]@{ Name='custom'; BinDir=$CustomDir; AppData=$CustomDir; ConfigJson=$null })
    }

    $local = $env:LOCALAPPDATA
    $roam  = $env:APPDATA
    $parent = Split-Path -Parent $root

    # 1. Portable / extracted directly inside an engine folder (works for ANY engine!)
    foreach ($dir in @($root, $parent)) {
        if (-not $dir -or -not (Test-Path -LiteralPath $dir)) { continue }
        foreach ($pair in @(
            @{ Name='garuda';  Exe='garuda.exe' },
            @{ Name='vodka';   Exe='vodka.exe' },
            @{ Name='lmb';     Exe='lmb.exe' },
            @{ Name='suspect'; Exe='suspect.exe' },
            @{ Name='larp';    Exe='larp.exe' },
            @{ Name='amer';    Exe='amer.exe' }
        )) {
            if (Test-Path -LiteralPath (Join-Path $dir $pair.Exe) -PathType Leaf) {
                $candidates.Add([pscustomobject]@{ Name=$pair.Name; BinDir=$dir; AppData=$dir; ConfigJson=(Join-Path $dir 'launcher-config.json') })
            }
        }
    }

    # 2. Standard installed engine locations
    $known = @(
        @{ Name='garuda';  AppData=(Join-Path $local 'GarudaLauncher');   BinHints=@((Join-Path $parent 'garuda_engine\bin'), 'F:\project_six\garuda_engine\bin', 'C:\Garuda-Launcher\garuda_engine\bin', 'D:\Garuda-Launcher\garuda_engine\bin') },
        @{ Name='vodka';   AppData=(Join-Path $roam  'app.skuza.vodka');  BinHints=@((Join-Path $local 'Programs\VODKA'), (Join-Path $roam 'app.skuza.vodka')) },
        @{ Name='lmb';     AppData=(Join-Path $local 'larp-more-better'); BinHints=@((Join-Path $local 'larp-more-better')) },
        @{ Name='larp';    AppData=(Join-Path $local 'larp');             BinHints=@((Join-Path $local 'larp'), 'G:\garuda_indo\larp_engine\bin') },
        @{ Name='suspect'; AppData=(Join-Path $local 'suspect');          BinHints=@((Join-Path $local 'suspect')) },
        @{ Name='amer';    AppData=(Join-Path $local 'amer');             BinHints=@((Join-Path $local 'amer')) },
        @{ Name='whiskey'; AppData=(Join-Path $local 'whiskey');          BinHints=@((Join-Path $local 'whiskey')) }
    )
    foreach ($k in $known) {
        if ($Requested -ne 'auto' -and $Requested -ne 'custom' -and $k.Name -ne $Requested) { continue }
        $bin = $k.BinHints | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Container) } | Select-Object -First 1
        if ($bin -or (Test-Path -LiteralPath $k.AppData -PathType Container)) {
            $cfg = Join-Path $k.AppData 'launcher-config.json'
            $candidates.Add([pscustomobject]@{ Name=$k.Name; BinDir=$bin; AppData=$k.AppData; ConfigJson=$(if (Test-Path $cfg) { $cfg } else { $null }) })
        }
    }

    if ($Requested -eq 'standalone') {
        return [pscustomobject]@{ Name='standalone'; BinDir=(Join-Path $root 'bin'); AppData=(Join-Path $local '4PlayersCoop-Universal'); ConfigJson=$null }
    }
    if ($Requested -ne 'auto') {
        $match = $candidates | Where-Object { $_.Name -eq $Requested } | Select-Object -First 1
        if ($match) { return $match }
    }
    $first = $candidates | Select-Object -First 1
    if ($first) { return $first }
    return [pscustomobject]@{ Name='standalone'; BinDir=(Join-Path $root 'bin'); AppData=(Join-Path $local '4PlayersCoop-Universal'); ConfigJson=$null }
}

function Find-GameDir {
    param([string]$Explicit, $EngineEnv)
    if ($Explicit -and (Test-Path -LiteralPath (Join-Path $Explicit 'game_scarlett_master.exe'))) { return $Explicit }
    if ($env:LARP_GAME_DIR -and (Test-Path -LiteralPath (Join-Path $env:LARP_GAME_DIR 'game_scarlett_master.exe'))) { return $env:LARP_GAME_DIR }
    if ($EngineEnv.ConfigJson -and (Test-Path -LiteralPath $EngineEnv.ConfigJson)) {
        try {
            $j = Get-Content -Raw -LiteralPath $EngineEnv.ConfigJson | ConvertFrom-Json
            if ($j.paths.gameDir -and (Test-Path -LiteralPath (Join-Path $j.paths.gameDir 'game_scarlett_master.exe'))) { return [string]$j.paths.gameDir }
        } catch {}
    }
    $gameTxt = Join-Path $root 'game-dir.txt'
    if (Test-Path -LiteralPath $gameTxt) {
        $g = (Get-Content -LiteralPath $gameTxt -TotalCount 1).Trim()
        if ($g -and (Test-Path -LiteralPath (Join-Path $g 'game_scarlett_master.exe'))) { return $g }
    }
    foreach ($drive in @('C','D','E','F','G')) {
        foreach ($sub in @('Games\project', 'Games\GTAVI', 'project', 'GTAVI')) {
            $p = "${drive}:\$sub"
            if (Test-Path -LiteralPath (Join-Path $p 'game_scarlett_master.exe')) { return $p }
        }
    }
    return ''
}

function Test-NativeCoopAbi {
    param([string]$ExePath)
    if (-not $ExePath -or -not (Test-Path -LiteralPath $ExePath -PathType Leaf)) { return $false }
    try {
        $bytes = [IO.File]::ReadAllBytes($ExePath)
        $ascii = [Text.Encoding]::ASCII.GetString($bytes)
        return ($ascii.Contains('VICTORY_SCRIPTHOOK') -and $ascii.Contains('victory_on_title_mapped'))
    } catch { return $false }
}

$engineEnv = Find-EngineEnvironment -Requested $Engine -CustomDir $EngineDir
$resolvedGameDir = Find-GameDir -Explicit $GameDir -EngineEnv $engineEnv
$gameExe = if ($resolvedGameDir) { Join-Path $resolvedGameDir 'game_scarlett_master.exe' } else { '' }

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  4PlayersCoop Universal v2.3.0 (Multi-Engine + Crash Guard)" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host ("  Detected Engine : {0} (Bin={1})" -f $engineEnv.Name, $engineEnv.BinDir)
if ($savedConfig) { Write-Host ("  Saved Profile   : coop-config.json (installed v{0})" -f $savedConfig.installerVersion) -ForegroundColor DarkCyan }
Write-Host ("  Game Directory  : {0}" -f $(if ($resolvedGameDir) { $resolvedGameDir } else { '<NOT FOUND - pass -GameDir>' }))

# Run Pre-Flight Health Check
$preRaw = & $detector -RootDir $root -Mode Preflight -GameExe $gameExe -EngineName $engineEnv.Name 2>&1
$preExit = $LASTEXITCODE
try { $pre = ($preRaw | Out-String) | ConvertFrom-Json } catch { $pre = $null }
if ($pre) {
    foreach ($i in $pre.Infos)    { Write-Host "  [INFO] $i" -ForegroundColor Gray }
    foreach ($w in $pre.Warnings) { Write-Host "  [WARN] $w" -ForegroundColor Yellow }
    foreach ($e in $pre.Issues)   { Write-Host "  [FAIL] $e" -ForegroundColor Red }
}
if ($Check) {
    if ($preExit -eq 0) { Write-Host "`nPRE-FLIGHT CHECK PASSED (0 critical issues)." -ForegroundColor Green }
    else { Write-Host "`nPRE-FLIGHT CHECK FAILED. Resolve the [FAIL] items above." -ForegroundColor Red }
    exit $preExit
}
if ($preExit -ne 0) {
    throw "Pre-flight validation failed. Fix the [FAIL] issues above or run with -Check for details."
}

# Select Runner Binary: Native (if requested & ABI 1.8 present) OR Universal Dual-CPU PGO Host
$runner = $null
if ($UseNativeEngine -and $engineEnv.BinDir) {
    $nativeCandidate = Get-ChildItem -LiteralPath $engineEnv.BinDir -Filter '*.exe' -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '^(garuda|larp|vodka|lmb|suspect|amer|whiskey).*\.exe$' -and $_.Name -notmatch 'launcher' } |
        Select-Object -First 1
    if ($nativeCandidate -and (Test-NativeCoopAbi -ExePath $nativeCandidate.FullName)) {
        $runner = $nativeCandidate.FullName
        Write-Host "  [HOST] Using native ABI 1.8 engine: $runner" -ForegroundColor Green
    } else {
        Write-Host "  [WARN] Native engine does not have Co-op ABI 1.8 built in; falling back to Universal Co-op Host." -ForegroundColor Yellow
    }
}
if (-not $runner) {
    $useAdl = (-not $ForceGenericCpu) -and $pre -and $pre.CpuAvxVnni
    $adlExe = Join-Path $root 'bin\cpu\coop-host-adl.exe'
    $genExe = Join-Path $root 'bin\cpu\coop-host-generic.exe'
    $runner = if ($useAdl -and (Test-Path -LiteralPath $adlExe)) { $adlExe } else { $genExe }
    if (-not (Test-Path -LiteralPath $runner)) {
        $runner = Join-Path $root 'bin\coop-host.exe'
    }
    Write-Host ("  [HOST] Selected Universal PGO Host ({0}): {1}" -f $(if ($useAdl) { 'Alder Lake AVX-VNNI' } else { 'Generic x86-64-v3 AVX2' }), $runner) -ForegroundColor Green
}

# Resolve shared shader cache (reuses existing Garuda/LARP/VODKA/LMB/Suspect cache — ZERO recompile!)
$resolvedCache = $CacheDir
if (-not $resolvedCache -and $engineEnv.ConfigJson) {
    try { $resolvedCache = [string]((Get-Content -Raw -LiteralPath $engineEnv.ConfigJson | ConvertFrom-Json).paths.cacheDir) } catch {}
}
if (-not $resolvedCache) {
    $parentBin = if ($engineEnv.BinDir) { Split-Path -Parent $engineEnv.BinDir } else { '' }
    $cacheList = New-Object System.Collections.Generic.List[string]
    if ($parentBin) { $cacheList.Add((Join-Path $parentBin 'cache')) }
    if ($engineEnv.AppData) { $cacheList.Add((Join-Path $engineEnv.AppData 'cache')) }
    $cacheList.Add('F:\project_six\garuda_engine\cache')
    $cacheList.Add((Join-Path $root 'cache'))
    foreach ($c in $cacheList) {
        if ($c -and (Test-Path -LiteralPath $c -PathType Container)) { $resolvedCache = $c; break }
    }
}
if (-not $resolvedCache) { $resolvedCache = Join-Path $root 'cache' }
New-Item -ItemType Directory -Force -Path $resolvedCache | Out-Null

# Isolated Co-op save/data directory (NEVER overwrites single-player saves!)
$resolvedData = if ($DataDir) { $DataDir } else { Join-Path $engineEnv.AppData 'data-4playerscoop' }
if (-not (Test-Path -LiteralPath $resolvedData)) {
    New-Item -ItemType Directory -Force -Path (Join-Path $resolvedData '7952987A') | Out-Null
    foreach ($srcData in @((Join-Path $engineEnv.AppData 'data'), (Join-Path $root 'data'))) {
        if (Test-Path -LiteralPath (Join-Path $srcData '7952987A\saves')) {
            Copy-Item -LiteralPath (Join-Path $srcData '7952987A\saves') -Destination (Join-Path $resolvedData '7952987A\saves') -Recurse -Force
            if (Test-Path -LiteralPath (Join-Path $srcData '7952987A\settings.ini')) {
                Copy-Item -LiteralPath (Join-Path $srcData '7952987A\settings.ini') -Destination (Join-Path $resolvedData '7952987A\settings.ini') -Force
            }
            Write-Host "  [SAVE] Seeded isolated Co-op saves from $srcData (original saves untouched)." -ForegroundColor Green
            break
        }
    }
}

$console = if ($SeriesX) { 'series-x' } elseif ($SeriesS) { 'series-s' } else { 'series-s' }
$runtimeDir = Join-Path $root 'runtime'
$ts = (Get-Date).ToString('yyyyMMdd-HHmmss')
$outLog = Join-Path $logsDir "coop-stdout-$ts.log"
$errLog = Join-Path $logsDir "coop-stderr-$ts.log"

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $runner
$argList = "run `"$gameExe`" --console $console --execute"
if (-not $Intro) { $argList += ' --skip-intro' }
$psi.Arguments = $argList
$psi.WorkingDirectory = (Join-Path $root 'bin')
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true

foreach ($k in @($psi.EnvironmentVariables.Keys)) {
    if ($k -match '^(LARP_|GARUDA_|VICTORY_SCRIPTHOOK)') { $psi.EnvironmentVariables.Remove($k) }
}
$psi.EnvironmentVariables['LARP_GAME_DIR']          = $resolvedGameDir
$psi.EnvironmentVariables['LARP_CACHE_DIR']         = $resolvedCache
$psi.EnvironmentVariables['LARP_DATA_DIR']          = $resolvedData
$psi.EnvironmentVariables['LARP_LOG']               = 'info'
$psi.EnvironmentVariables['NO_COLOR']               = '1'
$psi.EnvironmentVariables['VICTORY_SCRIPTHOOK']     = '1'
$psi.EnvironmentVariables['VICTORY_SCRIPTHOOK_DIR'] = $runtimeDir

# Reuse existing upscaler SDKs if present in the detected engine's AppData
foreach ($sdkPair in @(
    @{ Env='LARP_DLSS_PATH'; Rel='nvidia-sdk\Streamline\bin\x64' },
    @{ Env='LARP_FSR_PATH';  Rel='amd-fidelityfx' },
    @{ Env='LARP_XESS_PATH'; Rel='xess' }
)) {
    $p = Join-Path $engineEnv.AppData $sdkPair.Rel
    if (Test-Path -LiteralPath $p -PathType Container) { $psi.EnvironmentVariables[$sdkPair.Env] = $p }
}

Write-Host "`n  [LAUNCH] Starting Co-op ($console) | Cache: $resolvedCache" -ForegroundColor Cyan
Write-Host "  [LAUNCH] Press F8 (or LB/L1 + D-Pad Left) in Story Mode to open the 4PlayersCoop menu.`n" -ForegroundColor Cyan

$t0 = Get-Date
$proc = New-Object System.Diagnostics.Process
$proc.StartInfo = $psi
$outSw = [IO.StreamWriter]::new($outLog, $false, [Text.Encoding]::UTF8); $outSw.AutoFlush = $true
$errSw = [IO.StreamWriter]::new($errLog, $false, [Text.Encoding]::UTF8); $errSw.AutoFlush = $true
$null = $proc.Start()
$outTask = $proc.StandardOutput.BaseStream.CopyToAsync($outSw.BaseStream)
$errTask = $proc.StandardError.BaseStream.CopyToAsync($errSw.BaseStream)
$proc.WaitForExit()
try { $outTask.Wait(3000) | Out-Null } catch {}
try { $errTask.Wait(3000) | Out-Null } catch {}
$outSw.Dispose(); $errSw.Dispose()

$dur = ((Get-Date) - $t0).TotalSeconds
$exitCode = $proc.ExitCode
Write-Host ("`n  [EXIT] Process ended with code {0} after {1:N1}s — Running Crash Detector..." -f $exitCode, $dur) -ForegroundColor Cyan

$diagRaw = & $detector -RootDir $root -Mode Analyze -GameExe $gameExe -EngineExe $runner -EngineName $engineEnv.Name -DataDir $resolvedData -StdErrLog $errLog -StdOutLog $outLog -ExitCode $exitCode -SessionStart $t0 -DurationSec $dur 2>&1
$diagExit = $LASTEXITCODE
try { $diag = ($diagRaw | Out-String) | ConvertFrom-Json } catch { $diag = $null }
if ($diag) {
    if ($diag.crashed) {
        Write-Host "  [CRASH DETECTED] $($diag.exit_hex) ($($diag.exit_name)) | TDR=$($diag.tdr_4101_count) | AppCrash=$($diag.app_crash_1000_count)" -ForegroundColor Red
        foreach ($f in $diag.findings) {
            Write-Host "    - [$($f.Severity)] $($f.Category): $($f.En)" -ForegroundColor Yellow
            Write-Host "      Fix (EN): $($f.FixEn)" -ForegroundColor Gray
            Write-Host "      Solusi (ID): $($f.FixId)" -ForegroundColor Gray
        }
        Write-Host "  [REPORT] Full crash report saved to: $($diag.report_md)" -ForegroundColor Cyan
    } else {
        Write-Host "  [OK] Session ended cleanly (0 crashes, 0 TDR 4101). Report: $($diag.report_md)" -ForegroundColor Green
    }
}
exit $diagExit

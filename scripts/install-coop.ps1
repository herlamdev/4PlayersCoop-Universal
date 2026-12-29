# 4PlayersCoop Universal v2.3.0 — Automatic Multi-Engine Mod Installer & Uninstaller
# Auto-detects & installs for: Garuda, LARP / LarpCity, VODKA / vodka-continued, LMB (larp-more-better), Suspect, AMER, Whiskey, or Custom engines.
# Enforces SHVI rule (never installs inside game_scarlett_master.exe directory) and NEVER overwrites single-player saves or shader caches.
[CmdletBinding()]
param(
    [ValidateSet('auto','garuda','larp','vodka','lmb','suspect','amer','whiskey','custom','standalone')]
    [string]$Engine = 'auto',
    [string]$EngineDir = '',
    [string]$TargetDir = '',
    [string]$GameDir = '',
    [string]$CacheDir = '',
    [string]$DataDir = '',
    [ValidateSet('series-s','series-x')][string]$Console = 'series-s',
    [switch]$Auto,
    [switch]$AllDetected,
    [switch]$UseNativeEngine,
    [switch]$ForceGenericCpu,
    [switch]$CreateDesktopShortcut,
    [switch]$Silent,
    [switch]$DryRun,
    [switch]$Uninstall,
    [switch]$PurgeCoopSaves
)

$ErrorActionPreference = 'Stop'
$InstallerVersion = '2.3.0'
$SourceRoot = Split-Path -Parent $PSScriptRoot
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Write-Banner {
    Write-Host ''
    Write-Host '====================================================================' -ForegroundColor Cyan
    Write-Host "  4PlayersCoop Universal v$InstallerVersion — Auto Multi-Engine Installer" -ForegroundColor Cyan
    Write-Host '  Garuda | LARP | VODKA | LMB | Suspect | AMER | Whiskey | Custom' -ForegroundColor DarkCyan
    Write-Host '====================================================================' -ForegroundColor Cyan
}

function Normalize-PathSafe {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
    try { return [IO.Path]::GetFullPath($Path).TrimEnd('\') } catch { return $Path.TrimEnd('\') }
}

function Test-PathInside {
    param([string]$Child, [string]$Parent)
    $c = (Normalize-PathSafe $Child).ToLowerInvariant()
    $p = (Normalize-PathSafe $Parent).ToLowerInvariant()
    if (-not $c -or -not $p) { return $false }
    return ($c -eq $p) -or $c.StartsWith($p + '\')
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

function Read-EngineConfigHints {
    param([string]$AppDataDir, [string]$BinDir)
    $res = @{ GameDir = ''; CacheDir = '' }
    $cfgList = New-Object System.Collections.Generic.List[string]
    if ($AppDataDir) { $cfgList.Add((Join-Path $AppDataDir 'launcher-config.json')) }
    if ($BinDir) {
        $cfgList.Add((Join-Path $BinDir 'launcher-config.json'))
        $parentBinTmp = Split-Path -Parent $BinDir
        if ($parentBinTmp) { $cfgList.Add((Join-Path $parentBinTmp 'launcher-config.json')) }
    }
    $cfgCandidates = $cfgList | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Select-Object -Unique

    foreach ($cfg in $cfgCandidates) {
        try {
            $j = Get-Content -Raw -LiteralPath $cfg | ConvertFrom-Json
            if (-not $res.GameDir -and $j.paths -and $j.paths.gameDir -and (Test-Path -LiteralPath (Join-Path $j.paths.gameDir 'game_scarlett_master.exe'))) {
                $res.GameDir = Normalize-PathSafe ([string]$j.paths.gameDir)
            }
            if (-not $res.CacheDir -and $j.paths -and $j.paths.cacheDir -and (Test-Path -LiteralPath $j.paths.cacheDir -PathType Container)) {
                $res.CacheDir = Normalize-PathSafe ([string]$j.paths.cacheDir)
            }
            if (-not $res.GameDir -and $j.gameDir -and (Test-Path -LiteralPath (Join-Path $j.gameDir 'game_scarlett_master.exe'))) {
                $res.GameDir = Normalize-PathSafe ([string]$j.gameDir)
            }
            if (-not $res.CacheDir -and $j.cacheDir -and (Test-Path -LiteralPath $j.cacheDir -PathType Container)) {
                $res.CacheDir = Normalize-PathSafe ([string]$j.cacheDir)
            }
        } catch {}
    }

    # Check cache sibling folders if not yet found
    if (-not $res.CacheDir) {
        $parentBin = if ($BinDir) { Split-Path -Parent $BinDir } else { '' }
        $cacheChecks = New-Object System.Collections.Generic.List[string]
        if ($parentBin) { $cacheChecks.Add((Join-Path $parentBin 'cache')) }
        if ($BinDir) { $cacheChecks.Add((Join-Path $BinDir 'cache')) }
        if ($AppDataDir) { $cacheChecks.Add((Join-Path $AppDataDir 'cache')) }
        foreach ($c in $cacheChecks) {
            if ($c -and (Test-Path -LiteralPath $c -PathType Container)) {
                $res.CacheDir = Normalize-PathSafe $c
                break
            }
        }
    }
    return $res
}

function Find-GameDirAuto {
    param([string]$Explicit, [array]$DetectedEngines)
    if ($Explicit -and (Test-Path -LiteralPath (Join-Path $Explicit 'game_scarlett_master.exe'))) {
        return Normalize-PathSafe $Explicit
    }
    if ($env:LARP_GAME_DIR -and (Test-Path -LiteralPath (Join-Path $env:LARP_GAME_DIR 'game_scarlett_master.exe'))) {
        return Normalize-PathSafe $env:LARP_GAME_DIR
    }
    foreach ($e in $DetectedEngines) {
        if ($e.GameDir -and (Test-Path -LiteralPath (Join-Path $e.GameDir 'game_scarlett_master.exe'))) {
            return Normalize-PathSafe $e.GameDir
        }
    }
    $gameTxt = Join-Path $SourceRoot 'game-dir.txt'
    if (Test-Path -LiteralPath $gameTxt -PathType Leaf) {
        $g = (Get-Content -LiteralPath $gameTxt -TotalCount 1).Trim()
        if ($g -and (Test-Path -LiteralPath (Join-Path $g 'game_scarlett_master.exe'))) {
            return Normalize-PathSafe $g
        }
    }
    foreach ($drive in @('C','D','E','F','G')) {
        foreach ($sub in @('Games\project', 'Games\GTAVI', 'Games\GTA VI', 'project', 'GTAVI')) {
            $p = "${drive}:\$sub"
            if (Test-Path -LiteralPath (Join-Path $p 'game_scarlett_master.exe')) {
                return Normalize-PathSafe $p
            }
        }
    }
    return ''
}

function Discover-AllEngines {
    param([string]$CustomDir)
    $found = New-Object System.Collections.Generic.List[object]
    $seenKeys = New-Object System.Collections.Generic.HashSet[string]

    $local = $env:LOCALAPPDATA
    $roam  = $env:APPDATA
    $parent = Split-Path -Parent $SourceRoot

    function Add-EngineRecord {
        param([string]$Key, [string]$Display, [string]$BinDir, [string]$ExePath, [string]$AppData)
        $normBin = Normalize-PathSafe $BinDir
        $normApp = Normalize-PathSafe $AppData
        $dedup = "$Key|$($normBin.ToLowerInvariant())|$($normApp.ToLowerInvariant())"
        if ($seenKeys.Contains($dedup)) { return }
        $null = $seenKeys.Add($dedup)

        $hints = Read-EngineConfigHints -AppDataDir $normApp -BinDir $normBin
        $abi18 = if ($ExePath) { Test-NativeCoopAbi -ExePath $ExePath } else { $false }
        $found.Add([pscustomobject]@{
            Engine          = $Key
            DisplayName     = $Display
            BinDir          = $normBin
            EngineExe       = $ExePath
            AppData         = $normApp
            GameDir         = $hints.GameDir
            CacheDir        = $hints.CacheDir
            HasNativeAbi18  = $abi18
            RecommendedMode = if ($abi18) { 'Native ABI 1.8 / Universal Host' } else { 'Universal PGO Host' }
        })
    }

    if ($CustomDir -and (Test-Path -LiteralPath $CustomDir -PathType Container)) {
        $exe = Get-ChildItem -LiteralPath $CustomDir -Filter '*.exe' -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -notmatch 'launcher|unins|setup' } | Select-Object -First 1
        Add-EngineRecord -Key 'custom' -Display "Custom Engine ($CustomDir)" -BinDir $CustomDir -ExePath $(if ($exe) { $exe.FullName } else { '' }) -AppData $CustomDir
    }

    $defs = @(
        @{ Key='garuda';  Display='Garuda Launcher';         ExeNames=@('garuda.exe'); AppDirs=@((Join-Path $local 'GarudaLauncher'), (Join-Path $local 'garuda'));
           BinHints=@((Join-Path $parent 'garuda_engine\bin'), 'F:\project_six\garuda_engine\bin', 'G:\garuda_indo\garuda_engine\bin', 'C:\Garuda-Launcher\garuda_engine\bin', 'D:\Garuda-Launcher\garuda_engine\bin', 'E:\Garuda-Launcher\garuda_engine\bin') },
        @{ Key='vodka';   Display='VODKA / vodka-continued'; ExeNames=@('vodka.exe','vodka-continued.exe'); AppDirs=@((Join-Path $roam 'app.skuza.vodka'), (Join-Path $roam 'vodka-continued'), (Join-Path $local 'vodka'));
           BinHints=@((Join-Path $local 'Programs\VODKA'), (Join-Path $roam 'app.skuza.vodka'), 'C:\VODKA', 'D:\VODKA', 'F:\VODKA') },
        @{ Key='lmb';     Display='LMB (larp-more-better)';  ExeNames=@('lmb.exe','larp-more-better.exe','larp.exe'); AppDirs=@((Join-Path $local 'larp-more-better'));
           BinHints=@((Join-Path $local 'larp-more-better'), 'C:\larp-more-better', 'D:\larp-more-better', 'F:\larp-more-better') },
        @{ Key='larp';    Display='LARP / LarpCity';         ExeNames=@('larp.exe'); AppDirs=@((Join-Path $local 'larp'));
           BinHints=@((Join-Path $local 'larp'), 'C:\LARP', 'D:\LARP', 'F:\larp-1.2.3', 'G:\garuda_indo\larp_engine\bin') },
        @{ Key='suspect'; Display='Suspect';                 ExeNames=@('suspect.exe'); AppDirs=@((Join-Path $local 'suspect'));
           BinHints=@((Join-Path $local 'suspect'), 'C:\Suspect', 'D:\Suspect', 'F:\Suspect') },
        @{ Key='amer';    Display='AMER';                    ExeNames=@('amer.exe'); AppDirs=@((Join-Path $local 'amer'));
           BinHints=@((Join-Path $local 'amer'), 'C:\AMER', 'D:\AMER') },
        @{ Key='whiskey'; Display='Whiskey';                 ExeNames=@('whiskey.exe'); AppDirs=@((Join-Path $local 'whiskey'));
           BinHints=@((Join-Path $local 'whiskey'), 'C:\Whiskey', 'D:\Whiskey') }
    )

    # Check portable sibling/parent folders first
    foreach ($dir in @($SourceRoot, $parent)) {
        if (-not $dir -or -not (Test-Path -LiteralPath $dir -PathType Container)) { continue }
        foreach ($d in $defs) {
            foreach ($ex in $d.ExeNames) {
                $fullExe = Join-Path $dir $ex
                if (Test-Path -LiteralPath $fullExe -PathType Leaf) {
                    $app = $d.AppDirs | Where-Object { Test-Path -LiteralPath $_ -PathType Container } | Select-Object -First 1
                    if (-not $app) { $app = $dir }
                    Add-EngineRecord -Key $d.Key -Display "$($d.Display) (Portable)" -BinDir $dir -ExePath $fullExe -AppData $app
                }
            }
        }
    }

    # Check standard installations
    foreach ($d in $defs) {
        $matchedBin = ''
        $matchedExe = ''
        foreach ($b in $d.BinHints) {
            if (-not $b -or -not (Test-Path -LiteralPath $b -PathType Container)) { continue }
            $matchedBin = $b
            foreach ($ex in $d.ExeNames) {
                $cand = Join-Path $b $ex
                if (Test-Path -LiteralPath $cand -PathType Leaf) { $matchedExe = $cand; break }
            }
            if ($matchedExe) { break }
        }
        $matchedApp = $d.AppDirs | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Container) } | Select-Object -First 1
        if ($matchedBin -or $matchedApp) {
            if (-not $matchedApp) { $matchedApp = $d.AppDirs[0] }
            Add-EngineRecord -Key $d.Key -Display $d.Display -BinDir $matchedBin -ExePath $matchedExe -AppData $matchedApp
        }
    }

    return ,$found.ToArray()
}

function Invoke-CoopUninstall {
    param([string]$Dir, [switch]$IsDryRun, [switch]$PurgeSaves)
    Write-Banner
    Write-Host '  [UNINSTALL] Starting clean removal of 4PlayersCoop Universal...' -ForegroundColor Yellow

    $target = if ($Dir) { Normalize-PathSafe $Dir } else { Normalize-PathSafe $SourceRoot }
    $cfgPath = Join-Path $target 'coop-config.json'
    $desktopLnk = ''
    $dataDir = ''
    if (Test-Path -LiteralPath $cfgPath -PathType Leaf) {
        try {
            $cfg = Get-Content -Raw -LiteralPath $cfgPath | ConvertFrom-Json
            if ($cfg.desktopShortcut) { $desktopLnk = [string]$cfg.desktopShortcut }
            if ($cfg.dataDir) { $dataDir = [string]$cfg.dataDir }
        } catch {}
    }

    if ($desktopLnk -and (Test-Path -LiteralPath $desktopLnk -PathType Leaf)) {
        if ($IsDryRun) {
            Write-Host "  [DRY-RUN] Would remove Desktop shortcut: $desktopLnk" -ForegroundColor DarkYellow
        } else {
            Remove-Item -LiteralPath $desktopLnk -Force
            Write-Host "  [OK] Removed Desktop shortcut: $desktopLnk" -ForegroundColor Green
        }
    }

    $itemsToRemove = @(
        'coop-config.json', 'game-dir.txt', 'Play-Coop.cmd', 'Diagnose-Coop.cmd', 'Install-Coop.cmd', 'Uninstall-Coop.cmd',
        'PROVENANCE.json', 'SHA256SUMS.txt', 'README.md', 'REQUIREMENTS.md', 'CONTROLS.md', 'CRASH-DETECTION.md', 'CHANGELOG.md',
        'LICENSE', 'THIRD_PARTY_NOTICES.md', 'bin', 'runtime', 'scripts', 'patches', 'licenses', 'docs', 'logs'
    )
    # Also remove any generated per-engine Play-Coop-*.cmd wrappers
    if (Test-Path -LiteralPath $target -PathType Container) {
        $extraCmds = Get-ChildItem -LiteralPath $target -Filter 'Play-Coop-*.cmd' -File -ErrorAction SilentlyContinue | ForEach-Object { $_.Name }
        $itemsToRemove += $extraCmds
    }

    foreach ($rel in ($itemsToRemove | Select-Object -Unique)) {
        $p = Join-Path $target $rel
        if (Test-Path -LiteralPath $p) {
            if ($IsDryRun) {
                Write-Host "  [DRY-RUN] Would remove: $p" -ForegroundColor DarkYellow
            } else {
                Remove-Item -LiteralPath $p -Recurse -Force
                Write-Host "  [OK] Removed: $rel" -ForegroundColor Gray
            }
        }
    }

    if ($PurgeSaves -and $dataDir -and $dataDir.ToLowerInvariant().EndsWith('data-4playerscoop') -and (Test-Path -LiteralPath $dataDir -PathType Container)) {
        if ($IsDryRun) {
            Write-Host "  [DRY-RUN] Would purge isolated Co-op saves: $dataDir" -ForegroundColor DarkYellow
        } else {
            Remove-Item -LiteralPath $dataDir -Recurse -Force
            Write-Host "  [OK] Purged isolated Co-op saves: $dataDir" -ForegroundColor Yellow
        }
    } elseif ($dataDir) {
        Write-Host "  [SAFE] Preserved isolated Co-op saves at: $dataDir (pass -PurgeCoopSaves to delete)" -ForegroundColor Green
    }

    Write-Host '  [SAFE] Single-player saves and shared shader caches were NOT touched.' -ForegroundColor Green
    Write-Host '  [DONE] Uninstall complete.' -ForegroundColor Cyan
}

if ($Uninstall) {
    Invoke-CoopUninstall -Dir $TargetDir -IsDryRun:$DryRun -PurgeSaves:$PurgeCoopSaves
    exit 0
}

Write-Banner

# 1. Discover all installed engines
$detected = Discover-AllEngines -CustomDir $EngineDir
Write-Host ("  [SCAN] Detected {0} engine installation(s) on this PC:" -f $detected.Count) -ForegroundColor Cyan
if ($detected.Count -eq 0) {
    Write-Host '         (None found automatically — Standalone Universal PGO Host mode will be used)' -ForegroundColor Yellow
} else {
    for ($i = 0; $i -lt $detected.Count; $i++) {
        $e = $detected[$i]
        $abiTag = if ($e.HasNativeAbi18) { '[ABI 1.8 Native]' } else { '[Universal Host]' }
        Write-Host ("    [{0}] {1,-26} {2,-18} Bin={3}" -f ($i + 1), $e.DisplayName, $abiTag, $(if ($e.BinDir) { $e.BinDir } else { $e.AppData })) -ForegroundColor White
        if ($e.CacheDir) { Write-Host ("        Cache : {0}" -f $e.CacheDir) -ForegroundColor DarkGray }
    }
}

# 2. Select target engine
$selected = $null
if ($Engine -ne 'auto' -and $Engine -ne 'standalone') {
    $selected = $detected | Where-Object { $_.Engine -eq $Engine } | Select-Object -First 1
    if (-not $selected) {
        $fallbackApp = switch ($Engine) {
            'garuda'  { Join-Path $env:LOCALAPPDATA 'GarudaLauncher' }
            'vodka'   { Join-Path $env:APPDATA 'app.skuza.vodka' }
            'lmb'     { Join-Path $env:LOCALAPPDATA 'larp-more-better' }
            'larp'    { Join-Path $env:LOCALAPPDATA 'larp' }
            'suspect' { Join-Path $env:LOCALAPPDATA 'suspect' }
            'amer'    { Join-Path $env:LOCALAPPDATA 'amer' }
            'whiskey' { Join-Path $env:LOCALAPPDATA 'whiskey' }
            default   { if ($EngineDir) { Normalize-PathSafe $EngineDir } else { Join-Path $env:LOCALAPPDATA '4PlayersCoop-Universal' } }
        }
        $selected = [pscustomobject]@{
            Engine          = $Engine
            DisplayName     = $Engine.ToUpperInvariant()
            BinDir          = if ($EngineDir) { Normalize-PathSafe $EngineDir } else { '' }
            EngineExe       = ''
            AppData         = $fallbackApp
            GameDir         = ''
            CacheDir        = ''
            HasNativeAbi18  = $false
            RecommendedMode = 'Universal PGO Host'
        }
    }
} elseif ($Engine -eq 'standalone') {
    $selected = [pscustomobject]@{
        Engine          = 'standalone'
        DisplayName     = 'Standalone Universal Host'
        BinDir          = ''
        EngineExe       = ''
        AppData         = Join-Path $env:LOCALAPPDATA '4PlayersCoop-Universal'
        GameDir         = ''
        CacheDir        = ''
        HasNativeAbi18  = $false
        RecommendedMode = 'Universal PGO Host'
    }
} elseif ($Auto -or $Silent) {
    if ($detected.Count -gt 0) {
        $selected = $detected[0]
    } else {
        $selected = [pscustomobject]@{
            Engine          = 'standalone'
            DisplayName     = 'Standalone Universal Host'
            BinDir          = ''
            EngineExe       = ''
            AppData         = Join-Path $env:LOCALAPPDATA '4PlayersCoop-Universal'
            GameDir         = ''
            CacheDir        = ''
            HasNativeAbi18  = $false
            RecommendedMode = 'Universal PGO Host'
        }
    }
} else {
    # Interactive Selection Menu (EN / ID)
    Write-Host ''
    Write-Host '  Select target engine / Pilih engine tujuan:' -ForegroundColor Yellow
    if ($detected.Count -gt 0) {
        Write-Host ("    [Enter] Auto-select [1] ({0})" -f $detected[0].DisplayName) -ForegroundColor Green
    }
    Write-Host '    [A] Install for ALL detected engines (creates Play-Coop-<Engine>.cmd for each)' -ForegroundColor Cyan
    Write-Host '    [C] Custom Engine Directory / Folder Engine Manual' -ForegroundColor Gray
    Write-Host '    [S] Standalone Universal Host (No engine required)' -ForegroundColor Gray
    $choice = (Read-Host '  Choice / Pilihan').Trim()

    if ($choice -eq '' -and $detected.Count -gt 0) {
        $selected = $detected[0]
    } elseif ($choice -match '^[Aa]$') {
        $AllDetected = $true
        $selected = if ($detected.Count -gt 0) { $detected[0] } else { $null }
    } elseif ($choice -match '^[Cc]$') {
        $cDir = (Read-Host '  Enter custom engine folder path / Masukkan path folder engine').Trim('" ')
        $selected = [pscustomobject]@{
            Engine          = 'custom'
            DisplayName     = "Custom ($cDir)"
            BinDir          = Normalize-PathSafe $cDir
            EngineExe       = ''
            AppData         = Normalize-PathSafe $cDir
            GameDir         = ''
            CacheDir        = ''
            HasNativeAbi18  = $false
            RecommendedMode = 'Universal PGO Host'
        }
    } elseif ($choice -match '^[Ss]$' -or $detected.Count -eq 0) {
        $selected = [pscustomobject]@{
            Engine          = 'standalone'
            DisplayName     = 'Standalone Universal Host'
            BinDir          = ''
            EngineExe       = ''
            AppData         = Join-Path $env:LOCALAPPDATA '4PlayersCoop-Universal'
            GameDir         = ''
            CacheDir        = ''
            HasNativeAbi18  = $false
            RecommendedMode = 'Universal PGO Host'
        }
    } elseif ($choice -match '^\d+$' -and [int]$choice -ge 1 -and [int]$choice -le $detected.Count) {
        $selected = $detected[[int]$choice - 1]
    } else {
        throw "Invalid selection: '$choice'"
    }
}

if (-not $selected) {
    $selected = [pscustomobject]@{
        Engine          = 'standalone'
        DisplayName     = 'Standalone Universal Host'
        BinDir          = ''
        EngineExe       = ''
        AppData         = Join-Path $env:LOCALAPPDATA '4PlayersCoop-Universal'
        GameDir         = ''
        CacheDir        = ''
        HasNativeAbi18  = $false
        RecommendedMode = 'Universal PGO Host'
    }
}

# 3. Resolve GameDir, CacheDir, DataDir, and TargetDir
$resolvedGameDir = Find-GameDirAuto -Explicit $GameDir -DetectedEngines (@($selected) + $detected)
if (-not $resolvedGameDir -and -not $Auto -and -not $Silent) {
    $inp = (Read-Host '  Enter Game Directory (containing game_scarlett_master.exe)').Trim('" ')
    if ($inp -and (Test-Path -LiteralPath (Join-Path $inp 'game_scarlett_master.exe'))) {
        $resolvedGameDir = Normalize-PathSafe $inp
    }
}

$resolvedCacheDir = if ($CacheDir) { Normalize-PathSafe $CacheDir } elseif ($selected.CacheDir) { $selected.CacheDir } else { '' }
$resolvedDataDir  = if ($DataDir)  { Normalize-PathSafe $DataDir }  else { Normalize-PathSafe (Join-Path $selected.AppData 'data-4playerscoop') }

# Determine Install Target Directory (defaults to in-place if running from extracted release package, or %LOCALAPPDATA%\4PlayersCoop-Universal)
$isInPlacePackage = (Test-Path -LiteralPath (Join-Path $SourceRoot 'runtime\shvi\shvi_core.dll') -PathType Leaf)
if ($TargetDir) {
    $resolvedTarget = Normalize-PathSafe $TargetDir
} elseif ($isInPlacePackage) {
    $resolvedTarget = Normalize-PathSafe $SourceRoot
} else {
    $resolvedTarget = Normalize-PathSafe (Join-Path $env:LOCALAPPDATA '4PlayersCoop-Universal')
}

# Guardrail: ScriptHook VI forbids installing inside the game directory!
if ($resolvedGameDir -and (Test-PathInside -Child $resolvedTarget -Parent $resolvedGameDir)) {
    throw "BLOCKED (SHVI Safety Rule): TargetDir '$resolvedTarget' is inside GameDir '$resolvedGameDir'. Choose a folder OUTSIDE your game directory (e.g. D:\4PlayersCoop-Universal)."
}
# Guardrail: Never allow TargetDir to overwrite Program Files or Windows directory
foreach ($forbidden in @($env:WINDIR, $env:ProgramFiles, ${env:ProgramFiles(x86)})) {
    if ($forbidden -and (Test-PathInside -Child $resolvedTarget -Parent $forbidden)) {
        throw "BLOCKED: TargetDir '$resolvedTarget' is inside a write-protected Windows folder. Choose a writable SSD folder."
    }
}

if (-not $Auto -and -not $Silent) {
    $consoleAns = (Read-Host "  Console profile [1=series-s (Recommended), 2=series-x] (default: $Console)").Trim()
    if ($consoleAns -eq '2' -or $consoleAns -eq 'series-x') { $Console = 'series-x' }

    if (-not $CreateDesktopShortcut) {
        $lnkAns = (Read-Host '  Create Desktop shortcut? / Buat shortcut di Desktop? [y/N]').Trim()
        if ($lnkAns -match '^[Yy]$') { $CreateDesktopShortcut = $true }
    }
}

Write-Host ''
Write-Host '  --- Installation Plan / Rencana Instalasi ---' -ForegroundColor Cyan
Write-Host ("  Target Engine   : {0} ({1})" -f $selected.DisplayName, $selected.Engine)
Write-Host ("  Host Mode       : {0}" -f $(if ($UseNativeEngine -and $selected.HasNativeAbi18) { 'Native Engine (ABI 1.8)' } else { 'Universal Dual-CPU PGO Host (Auto AVX2 / AVX-VNNI)' }))
Write-Host ("  Install Folder  : {0}" -f $resolvedTarget)
Write-Host ("  Game Directory  : {0}" -f $(if ($resolvedGameDir) { $resolvedGameDir } else { '<Not detected yet - configure in coop-config.json or pass -GameDir>' }))
Write-Host ("  Shader Cache    : {0}" -f $(if ($resolvedCacheDir) { "$resolvedCacheDir (Reused — ZERO recompile!)" } else { "$resolvedTarget\cache" }))
Write-Host ("  Co-op Saves Dir : {0} (Isolated — Single-player saves untouched)" -f $resolvedDataDir)
Write-Host ("  Console Profile : {0}" -f $Console)
Write-Host ("  All-Engine Mode : {0}" -f $(if ($AllDetected) { "Yes ($($detected.Count) wrappers)" } else { 'No (Single primary engine)' }))
Write-Host ("  Desktop Shortcut: {0}" -f $(if ($CreateDesktopShortcut) { 'Yes' } else { 'No' }))

if ($DryRun) {
    Write-Host ''
    Write-Host '  [DRY-RUN] Validation succeeded. No files or shortcuts were modified.' -ForegroundColor Green
    exit 0
}

# 4. Copy files if TargetDir != SourceRoot
$sameRoot = ((Normalize-PathSafe $SourceRoot).ToLowerInvariant() -eq $resolvedTarget.ToLowerInvariant())
New-Item -ItemType Directory -Force -Path $resolvedTarget | Out-Null

if (-not $sameRoot) {
    Write-Host "`n  [COPY] Installing files to $resolvedTarget ..." -ForegroundColor Cyan
    $copyDirs = @('bin', 'runtime', 'scripts', 'patches', 'licenses', 'docs')
    foreach ($d in $copyDirs) {
        $srcD = Join-Path $SourceRoot $d
        if (Test-Path -LiteralPath $srcD -PathType Container) {
            Copy-Item -LiteralPath $srcD -Destination $resolvedTarget -Recurse -Force
        }
    }
    $copyFiles = @(
        'Play-Coop.cmd', 'Diagnose-Coop.cmd', 'Install-Coop.cmd', 'Uninstall-Coop.cmd',
        'README.md', 'REQUIREMENTS.md', 'CONTROLS.md', 'CRASH-DETECTION.md', 'CHANGELOG.md',
        'LICENSE', 'THIRD_PARTY_NOTICES.md', 'SHA256SUMS.txt', 'PROVENANCE.json'
    )
    foreach ($f in $copyFiles) {
        $srcF = Join-Path $SourceRoot $f
        if (Test-Path -LiteralPath $srcF -PathType Leaf) {
            Copy-Item -LiteralPath $srcF -Destination (Join-Path $resolvedTarget $f) -Force
        }
    }
    Write-Host '  [OK] Core mod, dual-CPU host, scripts, and docs installed.' -ForegroundColor Green
} else {
    Write-Host "`n  [IN-PLACE] Configuring existing installation in $resolvedTarget ..." -ForegroundColor Cyan
}

# 5. Write game-dir.txt & per-engine wrappers (if -AllDetected)
if ($resolvedGameDir) {
    [IO.File]::WriteAllText((Join-Path $resolvedTarget 'game-dir.txt'), $resolvedGameDir + "`r`n", $Utf8NoBom)
}

$generatedWrappers = New-Object System.Collections.Generic.List[string]
if ($AllDetected -and $detected.Count -gt 0) {
    foreach ($e in $detected) {
        $safeSlug = ($e.Engine -replace '[^a-zA-Z0-9_-]', '')
        if (-not $safeSlug) { continue }
        $cmdName = "Play-Coop-$safeSlug.cmd"
        $cmdPath = Join-Path $resolvedTarget $cmdName
        $extraArgs = "-Engine $safeSlug"
        if ($e.BinDir)   { $extraArgs += " -EngineDir `"$($e.BinDir)`"" }
        if ($e.CacheDir) { $extraArgs += " -CacheDir `"$($e.CacheDir)`"" }
        $cmdBody = "@echo off`r`nsetlocal`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"%~dp0scripts\launch-coop.ps1`" $extraArgs %*`r`nif errorlevel 1 (`r`n    echo.`r`n    echo Co-op exited with a warning or crash. Check the logs\ folder for the full crash report.`r`n    pause`r`n)`r`nexit /b %errorlevel%`r`n"
        [IO.File]::WriteAllText($cmdPath, $cmdBody, $Utf8NoBom)
        $generatedWrappers.Add($cmdName)
    }
    Write-Host ("  [OK] Generated multi-engine wrappers: {0}" -f ($generatedWrappers -join ', ')) -ForegroundColor Green
}

# 6. Optional Desktop Shortcut (opt-in only!)
$desktopLnkPath = ''
if ($CreateDesktopShortcut) {
    try {
        $desk = [Environment]::GetFolderPath('Desktop')
        $lnkName = "4PlayersCoop Universal ($($selected.Engine.ToUpperInvariant())).lnk"
        $desktopLnkPath = Join-Path $desk $lnkName
        $wsh = New-Object -ComObject WScript.Shell
        $sc = $wsh.CreateShortcut($desktopLnkPath)
        $sc.TargetPath = Join-Path $resolvedTarget 'Play-Coop.cmd'
        $sc.WorkingDirectory = $resolvedTarget
        $sc.Description = "Launch 4PlayersCoop Universal v$InstallerVersion ($($selected.DisplayName))"
        $sc.Save()
        Write-Host "  [OK] Created Desktop shortcut: $desktopLnkPath" -ForegroundColor Green
    } catch {
        Write-Host "  [WARN] Failed to create Desktop shortcut: $($_.Exception.Message)" -ForegroundColor Yellow
        $desktopLnkPath = ''
    }
}

# 7. Write coop-config.json (read automatically by scripts/launch-coop.ps1)
$configObj = [ordered]@{
    schemaVersion     = 1
    installerVersion  = $InstallerVersion
    installedUtc      = (Get-Date).ToUniversalTime().ToString('o')
    engine            = $selected.Engine
    engineDisplayName = $selected.DisplayName
    engineDir         = $selected.BinDir
    gameDir           = $resolvedGameDir
    cacheDir          = $resolvedCacheDir
    dataDir           = $resolvedDataDir
    console           = $Console
    useNativeEngine   = [bool]($UseNativeEngine -and $selected.HasNativeAbi18)
    forceGenericCpu   = [bool]$ForceGenericCpu
    desktopShortcut   = $desktopLnkPath
    multiEngineWrappers = @($generatedWrappers)
    detectedEngines   = @($detected | ForEach-Object {
        [ordered]@{
            engine         = $_.Engine
            displayName    = $_.DisplayName
            binDir         = $_.BinDir
            cacheDir       = $_.CacheDir
            hasNativeAbi18 = $_.HasNativeAbi18
        }
    })
}
$configPath = Join-Path $resolvedTarget 'coop-config.json'
[IO.File]::WriteAllText($configPath, ($configObj | ConvertTo-Json -Depth 5) + "`n", $Utf8NoBom)
Write-Host "  [OK] Saved configuration: $configPath" -ForegroundColor Green

# 8. Final Verification via Pre-Flight Crash Detector
$launchScript = Join-Path $resolvedTarget 'scripts\launch-coop.ps1'
if (Test-Path -LiteralPath $launchScript -PathType Leaf) {
    Write-Host "`n  [VERIFY] Running Pre-Flight Health Check..." -ForegroundColor Cyan
    & $launchScript -Check
    $checkExit = $LASTEXITCODE
    if ($checkExit -eq 0) {
        Write-Host "`n====================================================================" -ForegroundColor Green
        Write-Host "  INSTALLATION COMPLETE! Run Play-Coop.cmd to play 2-4P Co-op!" -ForegroundColor Green
        Write-Host "  INSTALASI SELESAI! Jalankan Play-Coop.cmd untuk mulai Co-op!" -ForegroundColor Green
        Write-Host '====================================================================' -ForegroundColor Green
        exit 0
    } else {
        Write-Host "`n  [WARN] Installation finished, but Pre-Flight reported item(s) to resolve above." -ForegroundColor Yellow
        exit $checkExit
    }
}
exit 0

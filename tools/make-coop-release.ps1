# Packages 4PlayersCoop Universal Release Archives:
#   4PlayersCoop-Universal-<ver>-Windows-x64.zip   Full universal multi-engine bundle (dual-CPU PGO host + SHVI runtime + crash detector + patches)
#   4PlayersCoop-Universal-<ver>-Runtime-Only.zip  Lightweight pack (SHVI runtime + scripts + crash detector + engine ABI 1.8 patches)
#   SHA256SUMS.txt                                 SHA-256 checksums for all release assets
param([Parameter(Mandatory = $true)][string]$Version)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

$repo = Split-Path -Parent $PSScriptRoot
$pkg  = Join-Path $repo 'release\4PlayersCoop-Universal'
$dist = Join-Path $repo 'dist'

# Copy scripts, launchers, docs, and preview images into package
Copy-Item (Join-Path $repo 'Play-Coop.cmd') $pkg -Force
Copy-Item (Join-Path $repo 'Diagnose-Coop.cmd') $pkg -Force
Copy-Item (Join-Path $repo 'Install-Coop.cmd') $pkg -Force
Copy-Item (Join-Path $repo 'Uninstall-Coop.cmd') $pkg -Force
Copy-Item (Join-Path $repo 'scripts\*') (Join-Path $pkg 'scripts\') -Force
foreach ($doc in @('README.md','REQUIREMENTS.md','CONTROLS.md','CRASH-DETECTION.md','CHANGELOG.md')) {
    Copy-Item (Join-Path $repo $doc) $pkg -Force
}
$docsSrc = Join-Path $repo 'docs'
$docsDst = Join-Path $pkg 'docs'
if (Test-Path -LiteralPath $docsSrc -PathType Container) {
    New-Item -ItemType Directory -Force -Path $docsDst | Out-Null
    Copy-Item (Join-Path $docsSrc '*.jpg') $docsDst -Force -ErrorAction SilentlyContinue
}

function Get-Sha([string]$path) { (Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash.ToLowerInvariant() }

# Generate internal SHA256SUMS.txt & PROVENANCE.json for pre-flight integrity verification
$coreRel = @(
    'bin/cpu/coop-host-generic.exe',
    'bin/cpu/coop-host-adl.exe',
    'runtime/shvi/shvi_core.dll',
    'runtime/shvi/plugins/story_probe.asi',
    'runtime/shvi/natives/1794606036.json'
)
$utf8 = New-Object Text.UTF8Encoding($false)
$innerSums = ($coreRel | ForEach-Object {
    $full = Join-Path $pkg ($_ -replace '/', '\')
    if (-not (Test-Path -LiteralPath $full)) { throw "Missing core file: $full" }
    "$(Get-Sha $full)  $_"
}) -join "`n"
[IO.File]::WriteAllText((Join-Path $pkg 'SHA256SUMS.txt'), $innerSums + "`n", $utf8)

$prov = [ordered]@{
    product   = '4PlayersCoop-Universal'
    version   = $Version
    abi       = '1.8'
    built_utc = (Get-Date).ToUniversalTime().ToString('o')
    engines   = @('Garuda','LARP','VODKA','LMB','Suspect','AMER','Whiskey','Custom')
    binaries  = [ordered]@{}
}
foreach ($r in $coreRel) {
    $prov.binaries[$r] = Get-Sha (Join-Path $pkg ($r -replace '/', '\'))
}
[IO.File]::WriteAllText((Join-Path $pkg 'PROVENANCE.json'), ($prov | ConvertTo-Json -Depth 4) + "`n", $utf8)

New-Item -ItemType Directory -Force -Path $dist | Out-Null
Get-ChildItem $dist -File | Where-Object { $_.Name -ne 'release-notes.md' } | Remove-Item -Force

$allFiles = Get-ChildItem $pkg -Recurse -File | ForEach-Object {
    [pscustomobject]@{ Full = $_.FullName; Rel = $_.FullName.Substring($pkg.Length + 1).Replace('\', '/') }
} | Sort-Object Rel

function New-Zip([string]$path, $entries) {
    $fs = [IO.File]::Open($path, 'Create')
    try {
        $zip = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create)
        try {
            foreach ($f in $entries) {
                [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $f.Full, '4PlayersCoop-Universal/' + $f.Rel, [IO.Compression.CompressionLevel]::Optimal) | Out-Null
            }
        } finally { $zip.Dispose() }
    } finally { $fs.Dispose() }
}

$fullZip    = "4PlayersCoop-Universal-$Version-Windows-x64.zip"
$runtimeZip = "4PlayersCoop-Universal-$Version-Runtime-Only.zip"
New-Zip (Join-Path $dist $fullZip) $allFiles
New-Zip (Join-Path $dist $runtimeZip) ($allFiles | Where-Object { -not $_.Rel.StartsWith('bin/') })

$distSums = (@($fullZip, $runtimeZip) | ForEach-Object { "$(Get-Sha (Join-Path $dist $_))  $_" }) -join "`n"
[IO.File]::WriteAllText((Join-Path $dist 'SHA256SUMS.txt'), $distSums + "`n", $utf8)

Get-ChildItem $dist -File | ForEach-Object { '{0,-50} {1,12:N0} bytes' -f $_.Name, $_.Length }
"TOTAL_FILES=$($allFiles.Count)"

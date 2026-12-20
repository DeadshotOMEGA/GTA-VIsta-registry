# Runs on Windows PowerShell and PowerShell Core. No signing key is required.
[CmdletBinding()]
param(
    [string]$Tools = 'registry-tools',
    [string]$Registry,
    [string]$CommunityBase
)

$ErrorActionPreference = 'Stop'
# Windows PowerShell 5 initializes PSScriptRoot after binding parameters with -File.
if (!$Registry) { $Registry = Split-Path -Parent $PSScriptRoot }
$deny = Get-Content -LiteralPath (Join-Path $Registry 'denylist.json') -Raw | ConvertFrom-Json
$entries = Get-ChildItem -LiteralPath (Join-Path $Registry 'mods') -Filter '*.json' -File
foreach ($entry in $entries) {
    $mod = Get-Content -LiteralPath $entry.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
    $repo = ([uri]$mod.homepage).AbsolutePath.Trim('/')
    if ($deny -and ($deny.repo -contains $repo)) {
        throw "The project $repo is on the registry denylist."
    }
}

if ($CommunityBase) {
    $changed = git -C $Registry diff --name-only --diff-filter=AMR $CommunityBase HEAD -- 'mods/*.json'
    if ($LASTEXITCODE) { throw 'Could not list proposed changes.' }
    $selected = @()
    foreach ($file in $changed) {
        if ($file -notmatch '^mods/[a-z0-9-]+\.json$') { throw "Invalid mod path $file" }
        $selected += @('--only', $file)
    }
    if ($selected.Count) {
        & $Tools validate $Registry --community @selected
        if ($LASTEXITCODE) { throw 'Community submission uses restricted operations.' }
    }
}

& $Tools validate $Registry --download
if ($LASTEXITCODE) { throw 'Registry or asset validation failed.' }

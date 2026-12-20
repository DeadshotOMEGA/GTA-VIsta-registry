# Sign a clean main commit on the maintainer's PC. Never run in Actions.
[CmdletBinding()]
param(
    [string]$Tools = 'registry-tools',
    [string]$KeyFile = (Join-Path $HOME '.gtavista-keys/registry.key'),
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$remote = 'https://github.com/DeadshotOMEGA/GTA-VIsta-registry.git'
$publicKey = (Get-Content -LiteralPath (Join-Path $root 'registry.pub') -Raw).Trim()
$tool = (Get-Command $Tools -CommandType Application).Source
$key = (Get-Item -LiteralPath $KeyFile).FullName
if ($key.StartsWith($root + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Keep the signing key outside the registry.'
}
if ($env:GITHUB_ACTIONS) { throw 'Publish from a local maintainer checkout.' }

function Invoke-RegistryGit {
    & git @args
    if ($LASTEXITCODE -ne 0) { throw "Git failed with exit code $LASTEXITCODE." }
}

$commit = Invoke-RegistryGit -C $root rev-parse HEAD
if ((Invoke-RegistryGit -C $root status --porcelain) -or
    (Invoke-RegistryGit -C $root branch --show-current) -ne 'main') {
    throw 'Use a clean main branch.'
}
if (!$CheckOnly) {
    $main = Invoke-RegistryGit ls-remote --exit-code $remote refs/heads/main
    if (($main -split '\s+')[0] -ne $commit) { throw 'Local main differs from the public main branch.' }
}

# Only the reviewed, committed metadata can enter the signed catalog.
$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$leaf = 'gtavista-publish-' + [guid]::NewGuid().ToString('N')
$work = Join-Path $tempRoot $leaf
New-Item -ItemType Directory -Path $work | Out-Null
try {
    $archive = Join-Path $work 'source.zip'
    $source = Join-Path $work 'source'
    $dist = Join-Path $work 'dist'
    $index = Join-Path $dist 'index.json'
    Invoke-RegistryGit -C $root archive --format=zip "--output=$archive" $commit -- builds.json denylist.json mods
    Expand-Archive -LiteralPath $archive -DestinationPath $source
    & (Join-Path $PSScriptRoot 'validate.ps1') -Registry $source -Tools $tool
    & $tool build-index $source --out $dist
    if ($LASTEXITCODE) { throw 'Index build failed.' }
    & $tool sign $index --key-file $key
    if ($LASTEXITCODE) { throw 'Signing failed.' }
    & $tool verify $index --public-key $publicKey
    if ($LASTEXITCODE) { throw 'Signature check failed. Nothing was published.' }
    if ($CheckOnly) { Write-Output 'Local signing check passed. Nothing was published.'; return }

    # Keep publication history separate from main. A non-fast-forward push will fail.
    Invoke-RegistryGit -C $dist init --quiet -b published
    Invoke-RegistryGit -C $dist config core.autocrlf false
    foreach ($setting in 'user.name','user.email') {
        $value = Invoke-RegistryGit -C $root config --get $setting
        Invoke-RegistryGit -C $dist config $setting $value
    }
    if (Invoke-RegistryGit ls-remote $remote refs/heads/published) {
        Invoke-RegistryGit -C $dist fetch --quiet $remote refs/heads/published
        Invoke-RegistryGit -C $dist reset --mixed --quiet FETCH_HEAD
    }
    Invoke-RegistryGit -C $dist add -- index.json index.json.sig
    if (((Invoke-RegistryGit -C $dist ls-files) -join ',') -ne 'index.json,index.json.sig') {
        throw 'Unexpected files on the published branch.'
    }
    foreach ($file in 'index.json','index.json.sig') {
        if ((Invoke-RegistryGit -C $dist rev-parse ":$file") -ne
            (Invoke-RegistryGit -C $dist hash-object --no-filters $file)) {
            throw "Git changed bytes in $file."
        }
    }
    Invoke-RegistryGit -C $dist commit --quiet -m "Publish GTA VIsta catalog from $commit"
    Invoke-RegistryGit -C $dist push $remote HEAD:refs/heads/published
    $release = Invoke-RegistryGit -C $dist rev-parse HEAD
    Write-Output "Published https://github.com/DeadshotOMEGA/GTA-VIsta-registry/commit/$release"
} finally {
    $resolved = (Resolve-Path -LiteralPath $work).ProviderPath
    if ($resolved -eq [IO.Path]::GetFullPath((Join-Path $tempRoot $leaf))) {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}

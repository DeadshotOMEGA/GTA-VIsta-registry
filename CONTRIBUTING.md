# Contributing to the GTA VIsta catalog

## Suggest a mod

Open a [submission](https://github.com/DeadshotOMEGA/GTA-VIsta-registry/issues/new?template=submit-mod.yml) for one mod. Include the project and release URLs, license, installation steps, any conflicts and the builds you have tested. Please leave game files, binaries, scripts and credentials out of this repository.

## Add a manifest

1. Create `mods/<id>.json` with the matching lowercase ID. The [schema](schema/mod.schema.json) provides editor hints.
2. Record the author, project URL, license, English summary, file and hotkey claims, required helpers and known conflicts. Add dependencies to the catalog first.
3. Link each version to the author's own release archive. Record its size in bytes, SHA-256 digest, file placement rules and build compatibility. Mark untested combinations as `untested`.
4. Run the validator and open a pull request for curator review. Reviewers check the license or author permission, archive contents, file destinations, dependencies and test evidence before accepting the entry.

Community submissions may only place switchable files. Curators review special operations such as launchers, installers, INI edits and extra runtimes separately. A project on `denylist.json` is excluded by its `repo` value in `owner/name` format. Include a `reason` for each exclusion.

## Validate locally

Build the validator from the [GTA VIsta source](https://github.com/DeadshotOMEGA/GTA-VIsta) with stable Rust. To reproduce CI, use the app revision pinned in the [validation workflow](.github/workflows/validate.yml). The following commands assume a sibling application checkout named `GTA VIsta` and a Windows PowerShell session in this repository.

```powershell
cargo build --locked --manifest-path '..\GTA VIsta\Cargo.toml' -p registry-tools
$tool = (Resolve-Path '..\GTA VIsta\target\debug\registry-tools.exe').Path
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\scripts\validate.ps1 -Tools $tool
```

Validation downloads available archives to check their content and hashes. It never launches those files.

## Publish from the maintainer PC

The private key stays outside the checkout in the maintainer's user-only `$HOME\.gtavista-keys\registry.key` file. Keep a protected offline backup. Never add it to git, a workflow or an issue. A key rotation needs a coordinated application update because each release embeds a public key.

Start from a clean, reviewed `main` commit with passing CI and push access. Check that `registry.pub` matches the key pinned in GTA VIsta. Review any changes to the scripts and validator before using the key. Use the same `$tool` path as above.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\scripts\publish.ps1 -Tools $tool -CheckOnly
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\scripts\publish.ps1 -Tools $tool
```

The first invocation checks a local signature and discards the result. The second confirms that local and remote `main` match, validates the committed input, builds and signs an index, verifies the signature and pushes both files together to `published`. A concurrent update will stop a conflicting push.

To verify the hosted files independently, use the public key pinned in the application and a fresh temporary directory.

```powershell
$base = 'https://raw.githubusercontent.com/DeadshotOMEGA/GTA-VIsta-registry/published'
$folder = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid().ToString()))
$index = Join-Path $folder.FullName 'index.json'
Invoke-WebRequest "$base/index.json" -UseBasicParsing -OutFile $index
Invoke-WebRequest "$base/index.json.sig" -UseBasicParsing -OutFile "$index.sig"
& $tool verify $index --public-key (Get-Content .\registry.pub -Raw).Trim()
```

The app also reads from GitHub’s [Contents API](https://api.github.com/repos/DeadshotOMEGA/GTA-VIsta-registry/contents/index.json?ref=published) when the raw endpoint is unavailable. Request both `index.json` and `index.json.sig` with `?ref=published` and the `Accept: application/vnd.github.raw` header to verify those same bytes.

If verification fails, keep the last verified index available and investigate the mismatch before publishing another pair. For a rollback, revert the affected metadata on `main` through review and publish the corrected commit.

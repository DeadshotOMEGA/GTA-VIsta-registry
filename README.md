# GTA VIsta registry

This is the official catalog for [GTA VIsta](https://github.com/DeadshotOMEGA/GTA-VIsta). The preview starts with seven game build definitions and zero mods. Curators will review mod submissions individually. Each download stays with its author.

The [build definitions](builds.json) cover LarpCity, larp-more-better, VODKA, Clancy, Darner, VIctory and VIctory Bogdy. These definitions help identify an installation. They do not certify compatibility with a retail game release.

## Using the catalog

GTA VIsta checks the signed [index](https://raw.githubusercontent.com/DeadshotOMEGA/GTA-VIsta-registry/published/index.json) against the [signature](https://raw.githubusercontent.com/DeadshotOMEGA/GTA-VIsta-registry/published/index.json.sig) using its embedded Ed25519 public key. The same public key is recorded in [registry.pub](registry.pub).

The `main` branch holds reviewed metadata. The `published` branch contains just the index and its signature. A merge to `main` does not release changes to players.

## Contributing

[Suggest a mod](https://github.com/DeadshotOMEGA/GTA-VIsta-registry/issues/new?template=submit-mod.yml) or read the [manifest and publication guide](CONTRIBUTING.md). CI validates the registry and builds a temporary unsigned index. Only the maintainer signs releases locally.

## Credits

The initial build definitions and manifest schema come from [CrumbleCode’s aVIary registry](https://github.com/CrumbleCode/aVIary-registry/tree/78683b4a69959b437b7d5b7c47ef5f5b26ed742b), used under the [MIT license](LICENSE). Individual mods retain their authors’ licenses.

GTA VIsta is an independent community project with no affiliation to Rockstar Games or Take-Two Interactive. This repository contains no game files.

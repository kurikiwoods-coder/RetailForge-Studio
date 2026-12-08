[简体中文](DUAL-EDITION-MAINTENANCE.zh-CN.md) | English

# Dual-edition maintenance

The branch policy assigns Original to `main` and the 08J Bilingual Edition to `08j`. Target the appropriate branch with a pull request. Keep both edition histories and protect their long-lived refs against force pushes and deletion. Source merges require reviewed changes, valid history, a basic build, applicable passing CI, correct edition separation, accurate documentation and clearance of known critical security findings and exposed secrets. Apply G3, G8, G9, G12 and all other stable-release gates before declaring Stable V1.0.

The [Windows Launcher RC.3 prerelease](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/windows-launcher-v1.0-rc.3) records the package source commits separately from the moving edition branches. The G3 compound document security case and independent clean Windows 11 standard-user installation checks G8 and G9 remain open.

## Change ownership

Determine ownership from both branch trees and nearby tests before opening a pull request. An unchanged path name alone cannot establish equivalent behavior.

| Area | Scope | Examples |
| --- | --- | --- |
| Shared core | Reviewed contract and equivalent behavior across editions | `core/knowledge.py`, launcher package builder and common runtime scripts |
| Original application | `main` | Original launcher configuration, edition identity and Original implementation of shared interfaces |
| Bilingual application | `08j` | Language preferences, localized UI and API, write-operation receipts and the associated migration |
| Shared tests | Both branches, independently run | Launcher packaging tests and common database, import, export and recovery contracts |
| Edition tests | Owning branch | Bilingual UI and localized API checks, edition startup, ports and data directories |
| Shared documentation | Reviewed in both languages | Project scope, release verification, recovery prerequisites and contribution policy |
| Edition documentation | Owning branch | Edition installation, screenshots, defaults and compatibility notes |

## Synchronize a shared fix

1. Record the source commit, target branch and contract affected in the pull request. Inspect path and dependency differences between the branches.
2. Apply the reviewed patch to the other branch through a focused cherry-pick or an equivalent change. Preserve the target edition's runtime configuration, migrations, UI and API behavior.
3. Run the affected tests independently on each edition. For cross-edition contracts, review both results and all intentional differences. Include the exact tested source SHAs.
4. Record the destination commit and both test results in the pull requests. Review each branch's own CI before merging.

Synchronize an edition-only change only after reviewing an explicit shared requirement. Review shared fixes individually and keep divergent branch merges out of routine synchronization.

## Versions and releases

| Status | Evidence |
| --- | --- |
| `PUBLIC_SOURCE_AVAILABLE` | The edition source is publicly accessible at a verified Git commit. |
| `PREVIEW_AVAILABLE` | A prerelease contains independently verified artifacts linked to their source commits. Outstanding checks are recorded. |
| `STABLE_RELEASED` | All stable acceptance gates passed and the stable release assets have been verified. |

Use semantic product versions `MAJOR.MINOR.PATCH`. An edition label stays separate from the version. For example, `1.0.0 · 08J Bilingual Edition` labels the edition without making the stable build a SemVer prerelease. Reserve suffixes such as `-rc.3` for prerelease versions. Existing V1.0 RC artifacts retain their published filenames and bytes.

Each new package records the product, edition, version, exact source commit, build identifier and Windows architecture. Match these fields in its filename, internal metadata and release notes. Build and verify each package independently. Use one release page with both edition ZIPs, a manifest recording both commit SHAs and both SHA-256 values, and a checksum file for independent downloads. For a stable pair, use distinct annotated source tags such as `v1.0.0-original` and `v1.0.0-08j`, with each pointing to its own tested source. Preserve existing release assets and tags.

## Data and recovery

| Edition in RC.3 | SQLite schema | Default data folder | Loopback URL |
| --- | ---: | --- | --- |
| Original | 15 | `data-original` | `http://127.0.0.1:8764/` |
| 08J Bilingual | 16 | `data-08j` | `http://127.0.0.1:8765/` |

Use separate install folders, databases and ports when running both editions. Keep each SQLite snapshot with its generated `.sha256` sidecar. Restore into a fresh data directory, verify the digest, integrity and foreign keys, then open the restored copy and confirm the expected records.

Previous synthetic validation covered Original schema 15 to 08J schema 16. For forward migration, back up the Original data with its current edition and restore a copy into a separate 08J directory. Retain the Original backup and installation for rollback. Restoring an 08J backup into Original remains unsupported. Test every migration for existing-data preservation, same-edition backup and restore, failure recovery and applicable behavior on both editions.

[Windows installation](../INSTALLATION.md) · [Backup and recovery tutorial](../../docs-site/src/content/docs/en/tutorial/backup-recovery.md) · [Security policy](../../SECURITY.md) · [Report a vulnerability privately](https://github.com/kurikiwoods-coder/RetailForge-Studio/security/advisories/new)

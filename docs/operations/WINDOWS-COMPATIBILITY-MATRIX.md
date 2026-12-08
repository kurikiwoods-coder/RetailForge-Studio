English | [简体中文](WINDOWS-COMPATIBILITY-MATRIX.zh-CN.md)

# Windows compatibility matrix

Scope is Windows Launcher RC.3, a single-user, local loopback Public Preview. Statuses are `PASS` for the stated tested scope, `PARTIAL` for incomplete coverage, `NOT_TESTED` for absent execution evidence and `UNSUPPORTED` for out-of-scope configurations.

| Environment or behavior | Original | 08J Bilingual | Evidence or requirement |
| --- | --- | --- | --- |
| Standard-user Windows 11 x64, development host | PARTIAL | PARTIAL | Download integrity and launcher command lifecycle have development-host evidence. Full independent client validation is pending. |
| Clean Windows 11 x64 client, Explorer double-click | NOT_TESTED | NOT_TESTED | Complete installation and startup with normal security controls remain open (G8 and G9). |
| Windows 10 x64, Windows on Arm, Windows Server as an end-user environment | UNSUPPORTED | UNSUPPORTED | Launcher requires Windows 11 x64 client. Windows Server CI serves engineering validation. |
| PowerShell | PASS | PASS | The package requires PowerShell 7.5 or newer. Runtime archive verification requires SHA3-256 support. Passing evidence covers the development-host version used in the launcher checks. |
| Separate .NET installation | NOT_TESTED | NOT_TESTED | The product documentation lists PowerShell, without a separate .NET install step. Follow the supported PowerShell installer prerequisites. |
| Chrome and Edge download | PASS | PASS | RC.3 downloaded through both browsers with matching sizes and SHA-256 values. |
| Browser UI versions | PARTIAL | PARTIAL | The launcher opens the default browser. Local browser evidence is limited to the Chromium-based validation performed. A minimum supported browser version is unmeasured. |
| Free disk space | PARTIAL | PARTIAL | Launcher preflight requires at least 1 GiB on a fixed local drive. Plan additional space for application data, exports, caches, backups and any side-by-side update. |
| Minimum RAM | NOT_TESTED | NOT_TESTED | Project workload and setup memory minima are unmeasured. |
| SQLite startup and snapshot integrity | PASS | PASS | RC.3 synthetic recovery passed for schema 15 and schema 16 respectively. |
| Separate launcher paths and loopback ports | PASS | PASS | Original uses `data-original` and `8764`. 08J uses `data-08j` and `8765`. Use separate extraction directories and keep backups separate. Prior simultaneous development-host execution covered separate instances. |

Both RC.3 packages install pinned Python 3.14.10, SQLite 3.54.1, pip 26.3, Node.js 24.23.0 and pnpm 12.23.0. Use the lock file and runtime disclosures for the package you actually install. Setup may need internet access for pinned dependencies. [Runtime lock](../../scripts/windows-runtime.lock.json) · [Runtime disclosures](../../SECURITY.md)

## Snapshot compatibility

| Source snapshot | Restore using | RC.3 scope |
| --- | --- | --- |
| Original, schema 15 | Original | PASS on a synthetic project, with project identity and attachment bytes preserved. |
| 08J, schema 16 | 08J | PASS on a synthetic project, with project identity and attachment bytes preserved. |
| Original, schema 15 | 08J | PASS on a synthetic project, restored into a fresh directory and migrated to schema 16. |
| 08J, schema 16 | Original | UNSUPPORTED. RC.3 verified that Original rejects the newer schema. |

Verify the checksum sidecar and restore into a fresh data directory. Check representative records and attachments before switching daily local work to the restored database. The matrix covers synthetic snapshots and separate installations. Release-level Windows acceptance remains incomplete. [Update and rollback](UPDATE-AND-ROLLBACK-POLICY.md) · [Windows distribution trust](../release/WINDOWS-DISTRIBUTION-TRUST.md) · [RC.3 public verification assets](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/windows-launcher-v1.0-rc.3)

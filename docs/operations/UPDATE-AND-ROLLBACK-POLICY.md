English | [简体中文](UPDATE-AND-ROLLBACK-POLICY.zh-CN.md)

# Update and rollback policy

Use a manual, side-by-side update for the Windows Public Preview. The launcher installs, starts, stops, backs up and repairs an extracted edition. It does not discover updates, replace an installed edition or roll back a database automatically. [Launcher entry point](../../launcher/windows/Launcher.ps1)

## Apply a same-edition update

1. On the official [release page](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases), match the package's edition, source commit, Windows x64 support and SHA-256. Review the release notes and schema compatibility first. Keep the previous package and installation.
2. Stop the current instance with `Stop.cmd`. Run `Backup.cmd` from that edition and confirm successful verification. Save the SQLite snapshot and matching `.sha256` file together in a secure location outside both installations.
3. Verify the new download and extract it into a fresh writable local folder. Run `Install.cmd` there. Keep each edition's launcher configuration intact and keep the saved snapshot separate from the new installation. [Download verification](../release/WINDOWS-DISTRIBUTION-TRUST.md)
4. With the new service stopped, restore the verified snapshot to the new installation's edition data directory using the CLI below. If that directory already exists, use another clean extraction and keep the existing data intact. Restore verifies the copy and applies the migrations shipped with the chosen package.
5. In the new folder run `Start.cmd`. Check `/api/v1/health` at the edition's loopback address, then verify representative project and attachment contents. Make and verify a new backup after the successful upgrade.

From the new package root in PowerShell, choose the directory for the identified edition and set the path to the saved full backup filename. Keep its sidecar at the same location.

~~~powershell
$python = './.runtime/python/python.exe'
$snapshot = 'C:/RetailForge-backups/verified-backup.sqlite3'
$dataDirectory = './data-08j' # Original Edition uses './data-original'
& $python -B -m apps.api restore --source $snapshot --data-dir $dataDirectory
if ($LASTEXITCODE -ne 0) { throw 'Restore failed. Preserve the previous installation and backup.' }
& $python -B -m apps.api check --data-dir $dataDirectory
if ($LASTEXITCODE -ne 0) { throw 'Database verification failed. Keep the new instance stopped.' }
~~~

## Recover when an update fails

Stop the new instance and keep its diagnostic logs, project data and saved snapshots private. Bring back the previous installation with its untouched data directory. If its database needs recovery, use the previous version to restore the pre-update snapshot and sidecar into a fresh directory and verify representative project records before starting normal work. Preserve any new work saved after cutover in a separately retained backup for review.

Original-to-08J migration was verified on synthetic RC.3 data. Use an Original backup and restore a copy with 08J in a distinct installation. Restoring an 08J schema 16 backup into Original schema 15 is unsupported. Rolling back application files does not reverse SQLite migrations. [Edition and schema matrix](WINDOWS-COMPATIBILITY-MATRIX.md)

## Update tooling assessment

The current ZIP and PowerShell launcher uses a side-by-side manual workflow. Microsoft App Installer supports update policy for MSIX packages and would require an MSIX packaging and signing strategy. Velopack offers Windows installer and application update tooling, which would require a packaging and lifecycle integration review. Any future candidate needs an authenticated update feed, edition and schema checks, a verified pre-update backup, explicit cutover, a health check and a tested data recovery path. Neither tool has been installed or evaluated in an end-to-end RetailForge update. [Microsoft App Installer](https://learn.microsoft.com/en-us/windows/msix/app-installer/update-settings) · [Velopack documentation](https://docs.velopack.io/) · [Velopack license](https://github.com/velopack/velopack/blob/develop/LICENSE)

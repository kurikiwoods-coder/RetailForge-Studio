---
title: Choose a Windows edition
description: Choose the Original or 08J Bilingual Windows Launcher RC.3, verify the ZIP, and keep edition data separate.
---

## Choose an edition

[Windows Launcher V1.0 RC.3](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/windows-launcher-v1.0-rc.3) provides two separate ZIPs for single-user local evaluation on Windows 11 x64. Both editions passed CMD installation and lifecycle checks on a Windows development host. Clean-machine standard-user acceptance, Explorer double-click installation acceptance and the compound active-document test remain open. Use trusted input files only.

<div class="feature-grid">
  <section>
    <h3>Original Edition</h3>
    <p>For the original workflow, built from commit <code>d518c47</code>.</p>
    <p><a href="https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/RetailForge-Studio-Original-Windows-x64-V1.0.zip">Download Original Edition RC.3 ZIP</a></p>
  </section>
  <section>
    <h3>08J Bilingual Edition</h3>
    <p>For local evaluations in English or Simplified Chinese, built from commit <code>8fc208c</code>.</p>
    <p><a href="https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/RetailForge-Studio-08J-Bilingual-Windows-x64-V1.0.zip">Download 08J Bilingual Edition RC.3 ZIP</a></p>
  </section>
</div>

See the [edition comparison and 08J changes](../../project/versions/) before choosing an edition for existing data. The [long-lived 08J branch](https://github.com/kurikiwoods-coder/RetailForge-Studio/tree/08j) contains the bilingual source. Earlier source ZIPs and their checksums remain available in the [historical RetailForge preview](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/retailforge-public-preview-2026-12-06) and [historical R8 preview](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/r8-public-preview-2026-12-06).

## Verify the archive

| Item | Original Edition | 08J Bilingual Edition |
| --- | --- | --- |
| Launcher version | V1.0 RC.3 | V1.0 RC.3 |
| Source | `d518c47622cbdf94649915ad51219e35ce3cda48` | `8fc208c62417d94dcd2a4c7f43858864df4add3c` |
| Archive file | `RetailForge-Studio-Original-Windows-x64-V1.0.zip` | `RetailForge-Studio-08J-Bilingual-Windows-x64-V1.0.zip` |
| Archive size | 814,172 bytes | 921,342 bytes |
| Environment | Windows 11 x64, PowerShell 7.5+ with SHA3-256, and access to pinned dependency sources | Same requirements |
| Initial UI language | English with a Simplified Chinese option | Simplified Chinese with an English option |
| Main workflows | Project records, requirements and report generation | Same core workflows with expanded bilingual coverage for questionnaires, scoring, errors and exports |

Both launcher ZIPs were built from their respective committed Git files. The Windows setup scripts pin CPython 3.14.10, SQLite 3.54.1, Node.js 24.23.0, pip 26.3 and pnpm 12.23.0. [Preview boundaries and runtime limitations](../../project/preview/).

Compare the complete SHA-256 for your ZIP before extracting it. The release also provides [SHA256SUMS.txt](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/SHA256SUMS.txt) and [PACKAGE-MANIFEST.json](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/PACKAGE-MANIFEST.json).

- **Original Edition** `d998a2fdb9bff47c9b48c639c1b96cc2616f93491e51d0bbc6e488a0c5f29d1d`
- **08J Bilingual Edition** `ebe72df5cdc7b90f5a7711d4c08617dc6f91bc74331cbffbd699024aa917e116`

```powershell
Get-FileHash -LiteralPath ./RetailForge-Studio-Original-Windows-x64-V1.0.zip -Algorithm SHA256
Get-FileHash -LiteralPath ./RetailForge-Studio-08J-Bilingual-Windows-x64-V1.0.zip -Algorithm SHA256
```

## Install and open your edition

1. Keep the verified ZIP and extract all its files into a new, writable local folder with a short path.
2. Read the package's `README-FIRST.txt`. Follow the [launcher installation guide](../installation/#windows-launcher-v10-rc3) to run `Install.cmd` and then `Start.cmd`.
3. Wait for the launcher to check the service and open the local UI. For earlier source ZIPs, use [manual setup](../installation/#install-and-launch).

Open the local interface at `http://127.0.0.1:8764/` for Original or `http://127.0.0.1:8765/` for 08J. Visit `/api/v1/health` on the same origin and confirm `{"status":"ok"}`. Use the toolbar to switch languages. The browser remembers each origin's preference.

For 08J, try [the sample retail engagement](../../tutorial/first-workflow/) and [provider configuration](../../reference/operations/#runtime-variables). Manual work and local search work with the optional provider unset.

## Keep data and backups separate

Keep each edition in its own application folder. Give each an explicit, distinct data directory and save backups in separate locations. The default Windows data directory can be shared when no override is provided. Two local processes also need different ports. Use only settings supported by the verified scripts for each edition.

Before upgrading, back up the existing database and keep its SHA-256 sidecar. Use the [recovery guide](../../guides/recovery/) to restore with the same edition into a new directory and verify key records. See the [edition comparison](../../project/versions/) for cross-edition limits. Preserve the original copy and recovery output until verification is complete.

## Compatibility checks on earlier source ZIPs

The editions ran simultaneously on separate loopback ports with separate SQLite databases. Uploaded synthetic attachments are stored as SQLite blobs and remained isolated. A disposable Original Edition backup migrated from schema 15 to 08J schema 16 with project records and attachment bytes preserved. SQLite integrity and foreign-key checks passed. The Original Edition rejected the reverse restore of a schema 16 backup and created no destination. Both source backups retained their original SHA-256 values. This test covers one synthetic forward migration. Keep production and shared database use outside the scope of this local preview.

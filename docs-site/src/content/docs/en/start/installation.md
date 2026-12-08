---
title: Install on Windows
description: Install the pinned Workbench runtime, configure a local data directory and open the application.
---

The application preview supports Windows 11 x64 and runs for one user on the local workstation. Use PowerShell 7.5 or later with SHA3-256 support and a short, writable source directory. Use trusted local inputs and keep the database private.

## Windows Launcher V1.0 RC.3

Choose the correct edition in the [Download Center](../downloads/), verify and keep the downloaded ZIP, and extract every file into a new, writable local folder with a short path. With Windows long-path support disabled, setup requires a path of 120 characters or fewer. If setup reports the Node.js path length limit, choose a shorter extraction path. RC.3 passed CMD installation and lifecycle checks on a Windows development host. Explorer double-click installation and clean-machine standard-user acceptance remain open.

The launcher package provides these action files.

| File | Action |
| --- | --- |
| `Install.cmd` | Verify installation files, install pinned dependencies and build the UI |
| `Start.cmd` | Start the loopback service and open the default browser after a health check |
| `Stop.cmd` | Verify the identity of this instance and request shutdown |
| `Backup.cmd` | Create a SQLite snapshot and its SHA-256 sidecar through the existing backup workflow |
| `Repair.cmd` | Check the runtime, port, frontend build and existing database |

Read the package's `README-FIRST.txt`. Open Command Prompt in the extracted folder, run `Install.cmd` and wait for confirmation, then run `Start.cmd`. Initial setup needs at least 1 GB of free space and access to the pinned dependency sources. The application dependencies stay under `.runtime/` in the extracted folder. Setup reuses an existing verified installation. If a compatible PowerShell is missing, approve the prompted WinGet installation from the official Microsoft source or follow Microsoft's PowerShell 7.5+ installation instructions.

If Windows marks scripts as downloaded from the internet, the launcher compares eligible local ZIPs with the official GitHub asset size and SHA-256. Keep the official ZIP name or the browser's numbered copy. Supply its full path if prompted. If GitHub metadata is unavailable or rate-limited, keep the ZIP and retry later. If the ZIP or extracted checksum list differs, download the matching edition or extract its verified ZIP into a fresh folder.

Approve clearing the mark from the listed scripts only after the launcher verifies the package and your organization permits it. Contact IT if policy blocks execution. The launcher preserves the global PowerShell policy. Windows SmartScreen may still warn about unsigned files.

Original uses `data-original` and port `8764`. 08J uses `data-08j` and port `8765`. Both data directories are relative to their respective extraction folders. A port conflict prompts for an alternate local port or exits, leaving unrelated processes running. Logs are under `.launcher/logs/`. Use `Stop.cmd` before moving an installation folder. Preserve legacy databases and transfer copies through the existing backup and recovery workflow.

## Install and launch

Use these PowerShell steps for a source checkout or earlier source ZIP. Use a short, writable folder. With Windows long-path support disabled, setup requires a path of 120 characters or fewer. If setup reports a Node.js path length limit, move to a shorter path. The pinned Node.js runtime measures its profile path in UTF-8 bytes.

1. Open the source root in **PowerShell 7** (`pwsh`).
2. Run setup. It verifies downloads against the Windows runtime lock, installs hash-locked Python packages, installs the frontend from its frozen pnpm lockfile, and builds the Vite application. The first run needs access to the official package sources unless the verified downloads and packages are already available locally.
3. Start the Workbench, using a dedicated data directory for this first run.

```powershell
./scripts/setup-windows.ps1
./scripts/start-windows.ps1 -DataDir ./workbench-data -Port 8765
```

Open [http://127.0.0.1:8765/](http://127.0.0.1:8765/) in Microsoft Edge. Keep the PowerShell window open while using the Workbench. First startup applies the numbered SQLite migrations and creates `workbench.sqlite3`.

| Application tool | Pinned version |
| --- | --- |
| CPython | 3.14.10 |
| SQLite | 3.54.1 |
| Node.js | 24.23.0 |
| pip | 26.3 |
| pnpm | 12.23.0 |

Setup provisions the application tools in `.runtime/`. Use `./scripts/setup-windows.ps1 -RuntimeOnly` to provision the verified tools as a separate step. The application runtime security disclosures apply to these pins.

## Choose a data directory

An explicit `-DataDir` takes precedence over the process environment. With neither `-DataDir` nor `RETAIL_WORKBENCH_DATA_DIR`, Windows uses `%LOCALAPPDATA%\RetailSolutionWorkbench`. Leave the provider unset for the local tutorial. For the available environment variables, see the [operations reference](../../reference/operations/).

## Check your first launch

The browser should open **Overview**. If port 8765 is occupied, restart with a free `-Port` and open its matching URL. If the [health endpoint](http://127.0.0.1:8765/api/v1/health) reports `{"status":"ok"}` while the UI is unavailable, check for `apps/web/dist` and rerun setup to build it. If SHA3-256 verification fails in Windows PowerShell, run setup in a supported version of `pwsh`.

Continue with [your first retail engagement](../../tutorial/first-workflow/).

Source and verification: [application runtime lock](https://github.com/kurikiwoods-coder/RetailForge-Studio/blob/main/scripts/windows-runtime.lock.json) · [startup script](https://github.com/kurikiwoods-coder/RetailForge-Studio/blob/main/scripts/start-windows.ps1) · [canonical installation guide](https://github.com/kurikiwoods-coder/RetailForge-Studio/blob/main/docs/INSTALLATION.md) · [security and runtime notices](https://github.com/kurikiwoods-coder/RetailForge-Studio/blob/main/SECURITY.md).

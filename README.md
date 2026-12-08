English | [简体中文](README.zh-CN.md)

# RetailForge Studio — 08J Bilingual Edition

<img src="apps/web/src/assets/retailforge-icon.png" alt="RetailForge Studio logo" width="48">

A local-first retail ERP presales and solution design workbench for consultants, solution architects and evaluators. Use one workspace to connect store discovery evidence to requirements, Fit-Gap decisions, financial scenarios and reviewed deliverables.

[![Windows CI on 08j](https://github.com/kurikiwoods-coder/RetailForge-Studio/actions/workflows/windows-ci.yml/badge.svg?branch=08j)](https://github.com/kurikiwoods-coder/RetailForge-Studio/actions/workflows/windows-ci.yml)
[![MIT license](https://img.shields.io/github/license/kurikiwoods-coder/RetailForge-Studio)](LICENSE)

**Personal open-source project · Public Preview.** Intended for Windows 11 x64, one local user and trusted input files. The application serves the browser on loopback.

[Install on Windows](#install-on-windows) · [Documentation](#documentation) · [Security and preview limits](#security-and-preview-limits)

## Choose an edition

| Edition | Source branch | Windows x64 RC.3 package |
| --- | --- | --- |
| 08J Bilingual Edition | [`08j`](https://github.com/kurikiwoods-coder/RetailForge-Studio/tree/08j) | [Download 08J ZIP](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/RetailForge-Studio-08J-Bilingual-Windows-x64-V1.0.zip) |
| Original Edition | [`main`](https://github.com/kurikiwoods-coder/RetailForge-Studio/tree/main) | [Download Original ZIP](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/RetailForge-Studio-Original-Windows-x64-V1.0.zip) |

08J starts in Simplified Chinese on first use and remembers an operator's choice of English or Chinese. The application localizes the maturity questionnaire and scoring guidance, supported API validation messages and supported reports and proposal exports. Imported evidence and user-entered content keep their original wording. The editions are maintained independently. [RC.3 release notes and package manifest](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/windows-launcher-v1.0-rc.3)

## From discovery to proposal

[![Saved stock reconciliation process showing its AS-IS revision, steps and diagram](docs-site/src/assets/workbench-process.png)](docs-site/src/assets/workbench-process.png)

The screenshot shows a saved process revision from a real browser session using synthetic data. [Application screenshots](docs/SCREENSHOT-INVENTORY.md) · [Store receiving demo](docs/screenshots/workbench-process-demo.gif)

1. Define the customer, stakeholders, store scope and assumptions. Record discovery evidence and keep trusted reference documents in the local knowledge base.
2. Score business maturity against a versioned rubric, trace requirements to evidence and assess Fit-Gap against candidate capabilities.
3. Compare TCO, ROI and payback, version AS-IS and TO-BE process designs, then review and approve proposals and reports for export.

[Try a synthetic store receiving pilot](docs-site/src/content/docs/en/tutorial/first-workflow.md)

## Install on Windows

1. Download and keep the 08J ZIP. In PowerShell, compute its SHA-256 and compare it to the value below. Use the actual ZIP path.

   ~~~powershell
   Get-FileHash -Algorithm SHA256 -LiteralPath './RetailForge-Studio-08J-Bilingual-Windows-x64-V1.0.zip'
   ~~~

   **08J RC.3 SHA-256** · `ebe72df5cdc7b90f5a7711d4c08617dc6f91bc74331cbffbd699024aa917e116`

2. Extract the verified ZIP to a new, short, writable path on a local fixed drive with at least 1 GiB free. Read `README-FIRST.txt` in the package. First installation needs internet access and PowerShell 7.5 or later with SHA3-256 support. RC.3 is unsigned and Windows may show a reputation warning. Use a standard-user account and follow workstation security policy.
3. Open Command Prompt in the extracted directory. Run `Install.cmd`, wait for success, then run `Start.cmd`. Open [http://127.0.0.1:8765/](http://127.0.0.1:8765/). Use `Stop.cmd` before moving the installation.

RC.3 was built from 08J source `8fc208c62417d94dcd2a4c7f43858864df4add3c` and Original source `d518c47622cbdf94649915ad51219e35ce3cda48` respectively. The RC.3 package manifest records those frozen sources and checksums independently of current branch heads. [Published checksums](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/SHA256SUMS.txt) · [Windows installation guide](docs-site/src/content/docs/en/start/installation.md)

### Back up and restore

Keep the two editions in separate installation folders. 08J uses `data-08j` and port `8765`. Original uses `data-original` and port `8764`. Run `Backup.cmd` and keep the SQLite snapshot and `.sha256` sidecar together. Restore into a fresh data directory. Synthetic RC.3 tests verified Original schema 15 → 08J schema 16. Retain the Original backup for rollback. 08J → Original is unsupported. [Recovery guide](docs-site/src/content/docs/en/guides/recovery.md)

## Documentation

Browser UI → loopback FastAPI → Python domain services → SQLite. The React and TypeScript frontend is built with Vite and served on the API's local origin. Manual work requires no model provider. Optional Ollama assistance uses a separately configured local endpoint for eligible document excerpts and retains human review. [System architecture and diagrams](docs-site/src/content/docs/en/architecture/system.md)

- [Public docs in English](https://kurikiwoods-coder.github.io/RetailForge-Studio/en/) · [Public docs in Simplified Chinese](https://kurikiwoods-coder.github.io/RetailForge-Studio/)
- [08J API reference](docs-site/src/content/docs/en/reference/api.md) · [08J database schema](docs-site/src/content/docs/en/reference/database.md) · [Configuration, CLI and formats](docs-site/src/content/docs/en/reference/operations.md)
- [Data privacy and handling](docs/security/DATA-PRIVACY-AND-HANDLING.md) · [Update and rollback](docs/operations/UPDATE-AND-ROLLBACK-POLICY.md)
- [Windows distribution trust](docs/release/WINDOWS-DISTRIBUTION-TRUST.md) · [Windows compatibility matrix](docs/operations/WINDOWS-COMPATIBILITY-MATRIX.md)
- [Roadmap](ROADMAP.md) · [Changelog](CHANGELOG.md)

## Develop from source

Use Windows 11 x64 and PowerShell 7.5 or later with SHA3-256 support. Clone `08j` into a writable local directory. Setup verifies pinned runtimes, installs locked dependencies and builds the frontend.

~~~powershell
git clone --branch 08j https://github.com/kurikiwoods-coder/RetailForge-Studio.git
Set-Location RetailForge-Studio
./scripts/setup-windows.ps1
& ./.runtime/python/python.exe -B -m unittest discover -s tests -v
./scripts/start-windows.ps1 -DataDir ./data-08j -Port 8765
~~~

[Development and test guide](DEVELOPMENT.md) · [Dual-edition maintenance](docs/architecture/DUAL-EDITION-MAINTENANCE.md) · [Documentation maintenance skill](.agents/skills/oss-project-docs/SKILL.md)

## Security and preview limits

Keep the API local and use trusted files. Production deployment is outside the preview's scope. RC.3 is a prerelease with partial acceptance. The compound active-document check (G3) is `NOT_RUN`. Independent clean Windows 11 x64 standard-user installation and Explorer launch (G8/G9) remain `BLOCKED`. The full stable-release regression (G12) remains `BLOCKED`. [Security policy and runtime notices](SECURITY.md) · [Public Preview limits](docs/security/public-preview-limitations.md)

## Support, contribution and license

Use synthetic examples when reporting issues or contributing. Keep project records and private diagnostics out of public issues. Follow the security policy to report suspected vulnerabilities privately. [Issue tracker](https://github.com/kurikiwoods-coder/RetailForge-Studio/issues) · [Support](SUPPORT.md) · [Contribution guide](CONTRIBUTING.md)

Project-owned code uses the [MIT License](LICENSE), copyright 2026 kurikiwoods-coder. Third-party components and adapted material retain their applicable terms. [Third-party notices](THIRD-PARTY-NOTICES.md) · [Provenance exceptions](THIRD-PARTY-PROVENANCE-EXCEPTIONS.md) · [Open-source attribution](OPEN-SOURCE-ATTRIBUTION.md) · [Documentation provenance](docs-site/upstream-skills-provenance.md)

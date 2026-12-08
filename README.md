English | [简体中文](README.zh-CN.md)

![RetailForge Studio logo](docs/assets/brand/retailforge-icon.svg)

# RetailForge Studio — Original Edition

A local-first workbench for retail ERP presales and solution engineering. Presales consultants, business analysts, and solution architects use it to turn discovery evidence into requirements, solution decisions, and reviewable deliverables.

[Download Original RC.3](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/RetailForge-Studio-Original-Windows-x64-V1.0.zip) · [08J Bilingual Edition](https://github.com/kurikiwoods-coder/RetailForge-Studio/tree/08j) · [Documentation](https://kurikiwoods-coder.github.io/RetailForge-Studio/en/)

[![Windows CI on main](https://github.com/kurikiwoods-coder/RetailForge-Studio/actions/workflows/windows-ci.yml/badge.svg?branch=main)](https://github.com/kurikiwoods-coder/RetailForge-Studio/actions/workflows/windows-ci.yml) · [MIT license](LICENSE)

**Public Preview · Personal open-source project.** Runs on Windows 11 x64 for one local user on loopback.

## What you can do

![Original project workspace with synthetic retail records](docs-site/public/product/retailforge/dashboard-en.webp)

- **Discover and assess.** Define scope, record customers and stakeholders, capture evidence, search local knowledge, and score maturity against a versioned rubric.
- **Define and evaluate.** Trace requirements to evidence, record Fit-Gap decisions, and compare costs, benefits, ROI, and payback.
- **Design and deliver.** Record AS-IS and TO-BE processes, review and approve proposals and reports, and download approved artifacts.

[First project tutorial](docs-site/src/content/docs/en/tutorial/first-workflow.md) · [Screenshot gallery](docs/SCREENSHOT-INVENTORY.md)

## Choose an edition

| Edition | Language | Default launcher data and address |
| --- | --- | --- |
| **Original** (`main`) | English by default, with Simplified Chinese available | `data-original` · `http://127.0.0.1:8764/` |
| [08J Bilingual](https://github.com/kurikiwoods-coder/RetailForge-Studio/tree/08j) | Simplified Chinese by default, with expanded Chinese and English coverage for questionnaires, scoring, API errors, and supported exports | `data-08j` · `http://127.0.0.1:8765/` |

The editions are maintained independently. Run them in separate installation, data, and backup directories on distinct ports. [Edition comparison](docs-site/src/content/docs/en/project/versions.md) · [RC.3 release](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/windows-launcher-v1.0-rc.3)

## Install on Windows

1. Download the [Original ZIP](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/RetailForge-Studio-Original-Windows-x64-V1.0.zip) for Windows 11 x64. RC.3 was built from [`d518c47622cbdf94649915ad51219e35ce3cda48`](https://github.com/kurikiwoods-coder/RetailForge-Studio/tree/d518c47622cbdf94649915ad51219e35ce3cda48). The source branch can advance independently.
2. Verify the ZIP using the [published checksums](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/SHA256SUMS.txt).

   ~~~powershell
   Get-FileHash -LiteralPath '.\RetailForge-Studio-Original-Windows-x64-V1.0.zip' -Algorithm SHA256
   ~~~

   Expected SHA-256 `d998a2fdb9bff47c9b48c639c1b96cc2616f93491e51d0bbc6e488a0c5f29d1d`
3. Keep the verified ZIP. As a standard user, extract all files into a short, writable path on a fixed local drive and read `README-FIRST.txt`. In Command Prompt at that folder, run `Install.cmd` and then `Start.cmd`. Initial setup needs PowerShell 7.5+ with SHA3-256 support, at least 1 GiB free, and access to pinned dependencies when uncached.
4. Open the [local Original application](http://127.0.0.1:8764/) if the browser does not open automatically. Use `Stop.cmd` to stop the instance.

[Installation and troubleshooting](docs-site/src/content/docs/en/start/installation.md) · [Windows distribution trust](docs/release/WINDOWS-DISTRIBUTION-TRUST.md)

## Back up and restore

Run `Backup.cmd` and keep the SQLite snapshot and its `.sha256` sidecar together. Restore into a new data directory and verify project records and attachments before use. RC.3 synthetic recovery covered Original schema 15 → 08J schema 16. Restoring an 08J schema 16 snapshot into Original schema 15 is unsupported.

[Recovery guide](docs-site/src/content/docs/en/guides/recovery.md) · [Update and rollback](docs/operations/UPDATE-AND-ROLLBACK-POLICY.md)

## Architecture and development

**React and TypeScript browser UI → local FastAPI → Python domain services → SQLite.** The Vite build and API share a local origin. Manual workflows use local storage. Candidate generation can optionally use a separately configured local Ollama provider.

~~~powershell
git clone --branch main https://github.com/kurikiwoods-coder/RetailForge-Studio.git
cd RetailForge-Studio
./scripts/setup-windows.ps1
./scripts/start-windows.ps1 -DataDir ./data-original -Port 8764
~~~

Use PowerShell 7.5+ with SHA3-256 support. The [development guide](DEVELOPMENT.md) provides the backend, TypeScript, production build, browser, and documentation test commands.

[Architecture and diagrams](docs-site/src/content/docs/en/architecture/system.md) · [API reference](docs-site/src/content/docs/en/reference/api.md) · [SQLite reference](docs-site/src/content/docs/en/reference/database.md)

## Preview limits

Use trusted inputs and keep the API on loopback. RC.3 is an unsigned preview for local evaluation, outside production support. The compound active-document test (G3) remains `NOT_RUN`. Independent standard-user installation and Explorer launch on clean Windows 11 x64 (G8/G9), and full regression (G12), remain `BLOCKED`.

[Security and runtime disclosures](SECURITY.md) · [Data handling](docs/security/DATA-PRIVACY-AND-HANDLING.md) · [Windows compatibility](docs/operations/WINDOWS-COMPATIBILITY-MATRIX.md)

## Contribute and get help

[Contributing](CONTRIBUTING.md) · [Issues](https://github.com/kurikiwoods-coder/RetailForge-Studio/issues) · [Support](SUPPORT.md) · [Roadmap](ROADMAP.md) · [Dual-edition maintenance](docs/architecture/DUAL-EDITION-MAINTENANCE.md)

Project-owned code uses the [MIT license](LICENSE). Third-party components retain their applicable terms. [Third-party notices](THIRD-PARTY-NOTICES.md) · [Provenance exceptions](THIRD-PARTY-PROVENANCE-EXCEPTIONS.md) · [Documentation provenance](docs-site/upstream-skills-provenance.md)

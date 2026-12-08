English | [简体中文](DATA-PRIVACY-AND-HANDLING.zh-CN.md)

# Data privacy and handling

RetailForge Studio Public Preview runs locally for one operator. The supported launcher binds the application to IPv4 loopback (`127.0.0.1`). Keep the workstation, browser profile and data directory within the operator's access boundary and use trusted input files. [Public Preview security limits](public-preview-limitations.md)

## Where data goes

| Data | Storage and handling |
| --- | --- |
| Projects, settings and imported knowledge | The launcher stores `workbench.sqlite3` and any active SQLite journal files in its edition's data directory. Imported knowledge includes original attachment bytes and extracted text in SQLite. Keep this directory private and use application backup tools for consistent copies. |
| Browser state | Browser storage is scoped to the loopback origin, including the port. It retains user preferences. 08J also retains metadata for pending writes, including route, operation ID, locale and request fingerprint. Treat this metadata as private. |
| Exports | The browser can preview supported formats or save downloads to its configured destination. Exported content can contain project records. Access and retention controls for the database do not extend to these copies. |
| Backups | `Backup.cmd` creates a SQLite snapshot and matching `.sha256` sidecar under the edition's `backups` directory. Store both together in a separate private location. A checksum checks integrity. Use storage controls to keep the SQLite snapshot confidential. |
| Logs and temporary data | Launcher diagnostics under `.launcher/logs` can include local paths, runtime information and operation results. Setup uses temporary files for dependency work. Backup and restore use staged files near the destination. After an interruption, use the recovery guide and preserve unknown staging entries for inspection. |
| Configuration | Source setup can use process environment variables for data and provider settings. An installation can also leave runtime and dependency caches. Review these locations when archiving or removing an installation. |

Original uses `data-original` and port `8764`. The 08J Bilingual Edition uses `data-08j` and port `8765`. Use distinct extraction folders and separate backup locations. For demonstrations, use a separate copy and synthetic fixtures. Avoid loading real projects or restoring real backups into the demo copy.

## Network and integrations

- Normal manual workflows and local search run with the optional provider unset. The application API is same-origin on the workstation. The launcher may open the default browser. Browser extensions, synchronized browsing services and externally opened links follow the browser's own policies.
- The launcher and setup may contact GitHub for package metadata, Microsoft sources for a user-approved PowerShell install and official dependency hosts for pinned runtimes and dependencies. Installation and dependency requests are separate from project workflows.
- Optional Ollama mode calls `127.0.0.1:11434`. On a provider run it sends the configured model, selected task, search query and numbered text excerpts from matching provider-eligible documents in the current project. The local model service is separately configured and has its own logging and network behavior. Review it before enabling this mode for sensitive projects. Fixture mode is for synthetic tests.

## Retention and deletion

Stop the applicable edition and confirm the directory before removing its local data. Archive a verified SQLite backup and sidecar first if future restoration is needed. Deleting the installation or live database leaves independently stored backups, exports, browser site data and any copies in system backups or synchronized storage. Review each location separately and apply the appropriate retention rules. Ordinary deletion does not establish secure erasure.

For a public issue or private security report, share the edition, source revision, runtime versions and a minimal synthetic example. Redact credentials, local paths, project names and identifiers. Avoid sharing a database, original attachment, full export or unsanitized diagnostic log. [Security reporting](../../SECURITY.md) · [Update and recovery](../operations/UPDATE-AND-ROLLBACK-POLICY.md)

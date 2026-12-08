---
title: Edition and data FAQ
description: Choose a RetailForge Studio application edition and understand local installation, parallel use and recovery.
---

## Which edition should I use?

Choose 08J for expanded English and Simplified Chinese questionnaires, scoring guidance, error messages and exports. Choose Original to examine the earlier workflow or preserve an existing Original installation. [Compare both editions](../versions/).

## What should I check if installation fails?

Use a short, writable path on Windows 11 x64. Keep the first error message and check the ZIP's SHA-256, runtime requirements and connectivity before retrying. RC.3 launcher logs are under `.launcher/logs/`. [Windows installation and troubleshooting](../../start/installation/).

## Can I run both editions on one computer?

Yes, with separate application directories, explicit data directories, backup destinations and loopback ports. The earlier source ZIPs can share a default data directory when no override is provided. [See how to keep both editions separate](../../start/downloads/#keep-data-and-backups-separate).

## Can I restore a backup across editions?

The R8 check restored a synthetic Original backup from SQLite schema 15 into 08J schema 16. Restoration from 08J to Original is unsupported. Keep the original backup and its SHA-256 sidecar together and follow the [recovery guide](../../guides/recovery/).

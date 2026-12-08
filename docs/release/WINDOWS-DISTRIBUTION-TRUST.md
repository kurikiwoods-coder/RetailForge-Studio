English | [简体中文](WINDOWS-DISTRIBUTION-TRUST.zh-CN.md)

# Windows distribution trust

The Windows Launcher RC.3 ZIPs are unsigned Public Preview packages. Use the exact asset and checksum listed by the official release. The release package manifest identifies the edition, source commit and ZIP digest separately for Original and 08J Bilingual. The release tag alone does not identify both source trees. [RC.3 release and assets](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/windows-launcher-v1.0-rc.3)

| Signal | What it establishes |
| --- | --- |
| SHA-256 | The downloaded bytes match a trusted reference digest. A matching digest on its own does not identify a publisher. |
| Authenticode | A valid signature can identify the signer and verify signed content subject to Windows certificate trust. The RC.3 project launcher scripts are unsigned. |
| Windows Defender SmartScreen | Windows can use origin, publisher and reputation signals. A matching package checksum does not eliminate a warning. |
| Internet Zone metadata | Windows can mark files as downloaded. Zone metadata and file contents are separate, so SHA-256 does not measure the zone mark. |

## Check a download

1. Open the official release from the project repository and choose the intended edition. Read the notes and obtain the SHA-256 for that exact ZIP from the release checksums.
2. In a PowerShell window, run the following with your actual path and compare all 64 hexadecimal characters with the release entry. If the values differ or the official digest is unavailable, stop and obtain a verified copy.

   ~~~powershell
   Get-FileHash -LiteralPath 'C:/Downloads/RetailForge-Studio-08J-Bilingual-Windows-x64-V1.0.zip' -Algorithm SHA256
   ~~~

3. Keep the verified ZIP and extract all files to a fresh, writable local directory using a standard-user account. The packaged launcher checks its file checksum list. For marked scripts, the launcher also checks the matching published ZIP and prompts about the four managed project scripts. Follow workstation policy. If Windows, SmartScreen or organization policies block the package, stop and consult the maintainer or IT administrator.

Windows can report signature status for an extracted PowerShell script without executing it. An optional check is `Get-AuthenticodeSignature -FilePath './launcher/windows/Launcher.ps1'`. An unsigned result is expected for the current project script. Signatures on downloaded runtimes represent their own suppliers. [Microsoft SHA-256 verification](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/get-filehash) · [Microsoft Authenticode signature status](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/get-authenticodesignature) · [Microsoft Defender SmartScreen](https://learn.microsoft.com/en-us/windows/security/operating-system-security/virus-and-threat-protection/microsoft-defender-smartscreen/)

## Evidence boundary

Chrome and Edge downloaded both RC.3 packages, and independent checks matched the published size and SHA-256 for both editions. RC.2 had separate Explorer extraction evidence with Internet Zone metadata preserved on the development workstation. Full Explorer installation and start on an independent clean Windows 11 x64 client remain pending for both editions. [Windows compatibility matrix](../operations/WINDOWS-COMPATIBILITY-MATRIX.md)

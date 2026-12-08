RetailForge Studio - 08J Bilingual Edition
Windows Launcher 1.0 | Public Preview

ENGLISH

1. Download the 08J Bilingual Edition ZIP from the official GitHub Release. Keep
   the downloaded ZIP and extract everything into a short, writable local
   path, such as C:\RetailForge\08J if writable by your account.
2. Double-click Install.cmd. This verifies the package and installs the locked
   dependencies within the extracted folder. The first install needs internet
   access and PowerShell 7.5 or later. If offered, confirm the WinGet prompt to
   install PowerShell for your user from the Microsoft package source.
3. If Windows marks the scripts as downloaded from the internet, the
   launcher looks inside the extracted folder, in its parent, and in
   Downloads. It checks the official GitHub asset size and SHA-256.
   If it asks for the ZIP, enter the full path to the matching download.
   Keep the official filename or the browser's numbered copy. If GitHub
   metadata is unavailable or rate-limited, keep the ZIP and retry later.
   If the downloaded bytes or extracted checksum list differ, download
   the correct ZIP or extract it again into a new folder. Approve removal
   of the Internet mark only from the listed, verified project scripts.
   If organization policy blocks the scripts, contact your IT administrator.
4. Double-click Start.cmd. Wait for the browser to open at
   http://127.0.0.1:8765/. Use Stop.cmd before moving the folder.
5. Use Backup.cmd to create a verified SQLite backup with its checksum.
   Store both files together in a separate safe location. See the project
   recovery guide for restoring to a new location with the same edition.
6. Use Repair.cmd to verify runtime files and check the existing database.
   Launcher logs are in the extracted folder under .launcher\logs.

Requirements: Windows 11 x64, a writable local folder, 1 GB free, and access
to the locked dependency sources for setup. The public preview runs for one
local user on loopback. Use trusted input files and keep the API off the public
internet. Windows can still show SmartScreen warnings for unsigned files.

Data is saved in data-08j within this folder. Keep both editions in
separate folders. Earlier installations may use workbench-data or
%LOCALAPPDATA%\RetailSolutionWorkbench. Keep the old data in place, make a
verified backup using the old edition and restore a copy into a separate
installation. Cross-edition restore from 08J to Original is unsupported.

简体中文

1. 从项目官方 GitHub Release 下载 08J 双语版 ZIP。保留下载的 ZIP，将全部文件解压到路径较短的本地可写目录。
2. 双击 Install.cmd。安装程序会核验包，并将锁定版本的运行时和依赖安装在解压目录内。首次安装需要联网和 PowerShell 7.5 或更新版本。如果出现 WinGet 提示，可确认从 Microsoft 软件包来源为当前用户安装 PowerShell。
3. 如果 Windows 给脚本加了互联网来源标记，启动器会在解压目录、其上一级目录和 Downloads 中查找匹配的 ZIP，并核对 GitHub 官方资产的大小和 SHA-256。若提示选择 ZIP，请输入匹配下载文件的完整路径，保留官方文件名或浏览器自动添加的编号。如果 GitHub 元数据暂时不可用或遇到限流，请保留 ZIP 并稍后重试。如果下载文件校验失败或解压出的校验清单不一致，请重新下载正确的 ZIP 或解压到新目录。仅对列出的已核验项目脚本确认移除互联网来源标记。若组织策略阻止运行，请联系 IT 管理员。
4. 双击 Start.cmd，等待默认浏览器打开 http://127.0.0.1:8765/。移动目录前请双击 Stop.cmd。
5. 双击 Backup.cmd 生成已校验的 SQLite 备份。请将备份及其校验文件一起复制到安全位置。恢复时请查阅项目恢复指南，用相同版本恢复到新位置。
6. 双击 Repair.cmd 核验运行时并只读检查现有数据库。日志位于解压目录下的 .launcher\logs。

需要 Windows 11 x64、本地可写目录、至少 1 GB 可用空间，以及安装时可访问锁定的依赖来源。本预览仅供本地单用户从回环地址使用。请仅使用可信输入文件，勿将 API 暴露到公网。Windows 仍可能对未签名文件显示 SmartScreen 提示。

数据位于解压目录内的 data-08j。两个版本应各用独立目录。旧版数据可能位于 workbench-data 或 %LOCALAPPDATA%\RetailSolutionWorkbench。保留旧数据，使用旧版生成已校验备份，再把副本恢复到独立安装目录。08J 备份无法恢复到原版。

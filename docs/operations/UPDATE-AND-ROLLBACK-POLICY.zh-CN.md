[English](UPDATE-AND-ROLLBACK-POLICY.md) | 简体中文

# 更新与回退政策

Windows 公开预览版使用手动的并列安装方式更新。启动器可以安装、启动、停止、备份及修复已解压的版本。启动器无自动检查更新、替换已安装版本或回退数据库的功能。[启动器入口](../../launcher/windows/Launcher.ps1)

## 更新同一版本

1. 在[官方发布页](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases)核对发布包所属版本、源码提交、Windows x64 支持和 SHA-256。先阅读发行说明及数据库模式兼容性，保留旧包和旧安装。
2. 在旧版本目录中运行 `Stop.cmd` 停止实例，再运行 `Backup.cmd` 并确认校验成功。将 SQLite 快照及对应的 `.sha256` 文件一起保存到两个安装目录之外的安全位置。
3. 核验新包后解压到新的本地可写目录，并运行 `Install.cmd`。保留各版本原有启动器配置，将备份保存在新安装目录之外。[下载校验](../release/WINDOWS-DISTRIBUTION-TRUST.zh-CN.md)
4. 保持新应用停止，使用下方命令将已核验快照恢复到新安装中对应版本的数据目录。若该目录已存在，请重新解压到另一个干净位置，并保留现有数据。恢复过程会核验副本并执行所选发布包中的迁移。
5. 在新目录运行 `Start.cmd`。在该版本的回环地址检查 `/api/v1/health`，核对代表性的项目与附件内容。升级成功后重新生成并核验备份。

在 PowerShell 中进入新发布包的根目录，根据版本选择数据目录，并填写已保存的完整备份文件路径。将对应的摘要旁车保存在同一位置。

~~~powershell
$python = './.runtime/python/python.exe'
$snapshot = 'C:/RetailForge-backups/verified-backup.sqlite3'
$dataDirectory = './data-08j' # 原版使用 './data-original'
& $python -B -m apps.api restore --source $snapshot --data-dir $dataDirectory
if ($LASTEXITCODE -ne 0) { throw '恢复失败。请保留旧安装和备份。' }
& $python -B -m apps.api check --data-dir $dataDirectory
if ($LASTEXITCODE -ne 0) { throw '数据库校验失败。请保持新实例停止。' }
~~~

## 更新失败后的恢复

停止新实例，妥善保管诊断日志、项目数据和快照。重新启动旧安装并使用原来未改动的数据目录。如旧数据库需要恢复，请使用旧版把更新前的快照和摘要旁车恢复到一个新目录，并核对代表性项目记录后再恢复正常工作。切换后产生的新记录应另作备份，留待核对。

RC.3 已用合成数据验证原版迁移到 08J。应使用原版生成的备份，在独立的 08J 安装中恢复副本。原版模式 15 不支持恢复 08J 模式 16 的备份。回退应用文件无法逆转 SQLite 迁移。[版本与数据模式矩阵](WINDOWS-COMPATIBILITY-MATRIX.zh-CN.md)

## 更新工具评估

当前 ZIP 包和 PowerShell 启动器采用手动并列安装。Microsoft App Installer 提供 MSIX 更新策略，引入前需要确定 MSIX 打包与签名方案。Velopack 提供 Windows 安装与更新工具，引入前需要评估打包和生命周期集成。未来候选方案需验证更新来源身份，核对产品版本和数据库模式，提供已核验的更新前备份、显式切换、健康检查和经过测试的数据恢复路径。现阶段未安装这两种工具，也没有 RetailForge 端到端更新验证结果。[Microsoft App Installer](https://learn.microsoft.com/en-us/windows/msix/app-installer/update-settings) · [Velopack 文档](https://docs.velopack.io/) · [Velopack 许可证](https://github.com/velopack/velopack/blob/develop/LICENSE)

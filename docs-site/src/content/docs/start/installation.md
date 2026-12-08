---
title: 在 Windows 安装
description: 安装锁定版本的 Workbench 运行时，选择本地数据目录并首次启动。
---

应用预览支持 Windows 11 x64，面向工作站上的单个本地用户。请使用支持 SHA3-256 的 PowerShell 7.5 或更高版本，将源码放在路径较短且可写的目录中，并仅使用可信的本地文件。

## Windows Launcher V1.0 RC.3

从[下载中心](../downloads/)选择对应版本，校验并保留下载的 ZIP，再将全部文件解压到路径较短、可写的新建本地目录。Windows 未启用长路径支持时，安装路径不得超过 120 个字符。如果安装程序提示超过 Node.js 路径长度限制，请解压到更短的路径。RC.3 在 Windows 开发主机上通过 CMD 安装和生命周期检查。资源管理器双击安装及干净环境的标准用户验收仍待完成。

启动器包中提供以下操作入口：

| 文件 | 操作 |
| --- | --- |
| `Install.cmd` | 校验安装文件、安装锁定依赖并构建界面 |
| `Start.cmd` | 启动回环服务，通过健康检查后打开默认浏览器 |
| `Stop.cmd` | 核验本实例的进程身份并请求关闭 |
| `Backup.cmd` | 使用现有备份功能生成 SQLite 快照和 SHA-256 旁车 |
| `Repair.cmd` | 检查运行时、端口、前端构建和现有数据库 |

阅读包内的 `README-FIRST.txt`。在解压目录中打开命令提示符，运行 `Install.cmd`，等待成功提示，再运行 `Start.cmd`。首次安装需要至少 1 GB 可用磁盘空间，并需要访问锁定的依赖来源。依赖安装在解压目录中的 `.runtime/` 下。安装器发现已完成且通过核验的安装时直接复用。缺少兼容 PowerShell 时，可按提示确认通过官方 WinGet 来源进行安装，或按照 Microsoft 的安装指南准备 PowerShell 7.5+。

如果 Windows 给脚本加了互联网来源标记，启动器会核对本地候选 ZIP 与 GitHub 官方资产的大小和 SHA-256。请保留下载文件的官方名称或浏览器自动添加的编号。若出现提示，请输入完整路径。如果 GitHub 元数据暂时不可用或遇到限流，请保留 ZIP 并稍后重试。如果 ZIP 校验失败或解压出的校验清单不一致，请重新下载对应版本，或将已验证的 ZIP 重新解压到新目录。

仅在启动器核验安装包且组织策略允许时，批准清除所列脚本的来源标记。若组织策略阻止运行，请联系 IT 管理员。启动器保留全局 PowerShell 策略。Windows SmartScreen 仍可能提示文件未经签名。

原版使用 `data-original` 和端口 `8764`，08J 使用 `data-08j` 和端口 `8765`。这两个数据目录均相对于各自的解压目录。端口已被占用时，启动器提示选择备用本地端口或退出；不会关闭其他程序。日志位于 `.launcher/logs/`。使用 `Stop.cmd` 关闭应用后再移动安装目录。保留旧版数据库，使用原来的备份和恢复流程转移副本。

## 安装与启动

源码检出或历史源码 ZIP 使用以下 PowerShell 步骤。请选择路径较短且可写的目录。Windows 未启用长路径支持时，安装路径不得超过 120 个字符。如果安装程序提示超过 Node.js 路径长度限制，请改用更短的路径。锁定的 Node.js 运行时按 UTF-8 字节数计算其用户目录路径的长度。

1. 在 **PowerShell 7**（`pwsh`）中进入源码根目录。
2. 运行安装脚本。它按 Windows 运行时锁定清单验证下载文件，安装带散列锁定的 Python 依赖和按 pnpm 锁文件固定的前端依赖，再构建 Vite 应用。没有已验证缓存时，首次安装需访问官方软件包源。
3. 首次启动时为工作台指定单独的数据目录。

```powershell
./scripts/setup-windows.ps1
./scripts/start-windows.ps1 -DataDir ./workbench-data -Port 8765
```

在 Microsoft Edge 中打开 [http://127.0.0.1:8765/](http://127.0.0.1:8765/)。应用运行期间请保留 PowerShell 窗口。首次启动会应用编号数据库迁移，并在指定目录中创建 `workbench.sqlite3`。

| 应用工具 | 锁定版本 |
| --- | --- |
| CPython | 3.14.10 |
| SQLite | 3.54.1 |
| Node.js | 24.23.0 |
| pip | 26.3 |
| pnpm | 12.23.0 |

这些应用工具位于 `.runtime/`。可以用 `./scripts/setup-windows.ps1 -RuntimeOnly` 单独准备已验证的运行时。

## 选择数据目录

显式指定的 `-DataDir` 优先于环境变量。未设置它或 `RETAIL_WORKBENCH_DATA_DIR` 时，Windows 默认使用 `%LOCALAPPDATA%\RetailSolutionWorkbench`。教程无需配置可选模型服务。变量见[运维参考](../../reference/operations/)。锁定版本适用现有运行时安全披露。

## 检查首次启动

浏览器应显示**概览**。如果端口已占用，请用空闲的 `-Port` 重新启动，并打开对应的回环地址。若[健康检查](http://127.0.0.1:8765/api/v1/health)返回 `{"status":"ok"}` 但界面没有显示，请检查 `apps/web/dist`，并重新运行安装脚本以构建界面。若旧版 Windows PowerShell 无法校验 SHA3-256，请用受支持的 `pwsh` 运行脚本。

下一步是[完成首个零售售前项目](../../tutorial/first-workflow/)。

参考：[运行时锁定清单](https://github.com/kurikiwoods-coder/RetailForge-Studio/blob/main/scripts/windows-runtime.lock.json) · [启动脚本](https://github.com/kurikiwoods-coder/RetailForge-Studio/blob/main/scripts/start-windows.ps1) · [仓库安装指南](https://github.com/kurikiwoods-coder/RetailForge-Studio/blob/main/docs/INSTALLATION.md) · [安全与运行时风险说明](https://github.com/kurikiwoods-coder/RetailForge-Studio/blob/main/SECURITY.zh-CN.md)。

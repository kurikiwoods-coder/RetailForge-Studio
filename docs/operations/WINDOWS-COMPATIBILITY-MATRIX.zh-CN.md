[English](WINDOWS-COMPATIBILITY-MATRIX.md) | 简体中文

# Windows 兼容性矩阵

适用于 Windows Launcher RC.3，也就是单用户本机回环运行的公开预览版。`PASS` 表示标明范围内已测试，`PARTIAL` 表示仅覆盖部分场景，`NOT_TESTED` 表示无执行证据，`UNSUPPORTED` 表示超出支持范围。

| 环境或行为 | 原版 | 08J 双语版 | 证据或要求 |
| --- | --- | --- | --- |
| 开发工作站的 Windows 11 x64 标准用户 | PARTIAL | PARTIAL | 开发工作站已验证下载完整性和启动器命令流程。独立客户端完整验证仍待执行。 |
| 干净的 Windows 11 x64 客户端，通过资源管理器双击操作 | NOT_TESTED | NOT_TESTED | 仍待在正常保留安全控制的条件下完成安装与启动（G8、G9）。 |
| Windows 10 x64、Windows on Arm、作为终端环境的 Windows Server | UNSUPPORTED | UNSUPPORTED | 启动器要求 Windows 11 x64 客户端。Windows Server CI 仅用于工程验证。 |
| PowerShell | PASS | PASS | 发布包要求 PowerShell 7.5 或更新版本。运行时压缩包验证需要 SHA3-256。通过范围为启动器检查中实际使用的开发工作站版本。 |
| 单独安装 .NET | NOT_TESTED | NOT_TESTED | 产品文档列出 PowerShell，没有单独的 .NET 安装步骤。请遵循所支持的 PowerShell 安装包要求。 |
| Chrome 和 Edge 下载 | PASS | PASS | 两个浏览器均下载了 RC.3 两版，并核对了大小和 SHA-256。 |
| 浏览器 UI 版本 | PARTIAL | PARTIAL | 启动器打开默认浏览器。本地浏览器证据仅覆盖实际测试的 Chromium 环境。最低支持版本尚未测量。 |
| 可用磁盘空间 | PARTIAL | PARTIAL | 启动器要求本地固定驱动器至少有 1 GiB 空间。请另为业务数据、导出、缓存、备份及并列更新预留空间。 |
| 最低内存 | NOT_TESTED | NOT_TESTED | 尚未测量业务负载和安装所需的最低内存。 |
| SQLite 启动及快照完整性 | PASS | PASS | RC.3 合成恢复分别通过了模式 15 和模式 16 的验证。 |
| 启动器数据路径及回环端口隔离 | PASS | PASS | 原版使用 `data-original` 和 `8764`，08J 使用 `data-08j` 和 `8765`。请分别解压并单独存放备份。开发工作站曾验证独立实例同时运行。 |

RC.3 两个发布包都安装锁定版本的 Python 3.14.10、SQLite 3.54.1、pip 26.3、Node.js 24.23.0 及 pnpm 12.23.0。请核对实际安装包的锁文件与运行时风险披露。安装可能需要联网获取锁定的依赖。[运行时锁文件](../../scripts/windows-runtime.lock.json) · [运行时风险披露](../../SECURITY.zh-CN.md)

## 快照兼容性

| 快照来源 | 用于恢复的版本 | RC.3 验证范围 |
| --- | --- | --- |
| 原版，模式 15 | 原版 | 合成项目验证通过，保留项目标识和附件字节。 |
| 08J，模式 16 | 08J | 合成项目验证通过，保留项目标识和附件字节。 |
| 原版，模式 15 | 08J | 合成项目验证通过，恢复到新目录并迁移到模式 16。 |
| 08J，模式 16 | 原版 | 不支持。RC.3 已验证原版会拒绝更新的模式。 |

核对摘要旁车并恢复到新的数据目录。在将日常本地工作切换到恢复后的数据库前，请核对代表性记录和附件。矩阵覆盖合成快照及独立安装目录。发布级 Windows 验收仍待完成。[更新与回退](UPDATE-AND-ROLLBACK-POLICY.zh-CN.md) · [Windows 分发信任](../release/WINDOWS-DISTRIBUTION-TRUST.zh-CN.md) · [RC.3 公开校验资产](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/windows-launcher-v1.0-rc.3)

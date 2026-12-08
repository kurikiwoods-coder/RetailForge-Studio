[English](WINDOWS-DISTRIBUTION-TRUST.md) | 简体中文

# Windows 分发信任与下载校验

Windows Launcher RC.3 的 ZIP 包是未签名的公开预览包。请使用官方发布页列出的正确资产与校验摘要。发布包清单分别记录原版和 08J 双语版的产品版本、源码提交和 ZIP 摘要。仅凭发布标签无法确定两版源码。[RC.3 发布页和资产](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/windows-launcher-v1.0-rc.3)

| 信号 | 含义 |
| --- | --- |
| SHA-256 | 下载的字节与可信参考摘要一致。摘要一致本身无法证明发布者是谁。 |
| Authenticode | 受 Windows 证书信任规则约束的有效签名可标识签署者并验证签名内容。RC.3 的项目启动脚本未签名。 |
| Windows Defender SmartScreen | Windows 可结合来源、发布者和信誉信号判断。即使包摘要一致，仍可能显示警告。 |
| 互联网区域元数据 | Windows 可标记下载文件。区域元数据和文件内容分别存储，SHA-256 不涵盖该标记。 |

## 核验下载

1. 从项目仓库打开官方发布页，选择所需版本。阅读发布说明，并在发布校验清单中找到该 ZIP 的 SHA-256。
2. 在 PowerShell 中用实际路径运行以下命令，逐一核对返回的 64 个十六进制字符。若摘要不一致或无法取得官方摘要，请停止并取得可验证的副本。

   ~~~powershell
   Get-FileHash -LiteralPath 'C:/Downloads/RetailForge-Studio-08J-Bilingual-Windows-x64-V1.0.zip' -Algorithm SHA256
   ~~~

3. 保留已核验的 ZIP，并使用标准用户账号将全部文件解压到新的本地可写目录。包内启动器会检查文件摘要清单。遇到带来源标记的脚本时，启动器还会核对匹配的官方 ZIP，并就四个受管理的项目脚本提示确认。请遵守工作站政策。若 Windows、SmartScreen 或组织政策阻止操作，请停止并联系维护者或 IT 管理员。

Windows 可读取 PowerShell 脚本的签名而无需执行脚本。可选命令为 `Get-AuthenticodeSignature -FilePath './launcher/windows/Launcher.ps1'`。当前项目脚本预期显示未签名。下载的运行时签名属于各自供应商。[微软 SHA-256 校验](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/get-filehash) · [微软 Authenticode 签名状态](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/get-authenticodesignature) · [Microsoft Defender SmartScreen](https://learn.microsoft.com/en-us/windows/security/operating-system-security/virus-and-threat-protection/microsoft-defender-smartscreen/)

## 验证范围

Chrome 与 Edge 均下载了两个 RC.3 包。两版的独立校验均与公开文件大小和 SHA-256 匹配。RC.2 曾在开发工作站独立验证资源管理器解压并保留互联网区域元数据。两版仍待在独立干净的 Windows 11 x64 客户端完成资源管理器安装与启动验收。[Windows 兼容性矩阵](../operations/WINDOWS-COMPATIBILITY-MATRIX.zh-CN.md)

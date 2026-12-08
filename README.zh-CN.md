[English](README.md) | 简体中文

# RetailForge Studio — 08J 双语版

<img src="apps/web/src/assets/retailforge-icon.png" alt="RetailForge Studio 标志" width="48">

面向顾问、解决方案架构师与评估人员的本地优先零售 ERP 售前与方案设计工作台。在同一个工作区将门店调研证据关联到需求、适配差距决策、价值测算和经评审的交付物。

[![08j 分支的 Windows CI](https://github.com/kurikiwoods-coder/RetailForge-Studio/actions/workflows/windows-ci.yml/badge.svg?branch=08j)](https://github.com/kurikiwoods-coder/RetailForge-Studio/actions/workflows/windows-ci.yml)
[![MIT 许可证](https://img.shields.io/github/license/kurikiwoods-coder/RetailForge-Studio)](LICENSE)

**个人开源项目 · 公开预览。** 面向 Windows 11 x64 单用户本机使用，请使用可信输入文件。应用通过回环地址向浏览器提供服务。

[在 Windows 安装](#在-windows-安装) · [项目文档](#项目文档) · [安全与预览限制](#安全与预览限制)

## 选择版本

| 版本 | 源码分支 | Windows x64 RC.3 安装包 |
| --- | --- | --- |
| 08J 双语版 | [`08j`](https://github.com/kurikiwoods-coder/RetailForge-Studio/tree/08j) | [下载 08J ZIP](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/RetailForge-Studio-08J-Bilingual-Windows-x64-V1.0.zip) |
| 原版 | [`main`](https://github.com/kurikiwoods-coder/RetailForge-Studio/tree/main) | [下载原版 ZIP](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/RetailForge-Studio-Original-Windows-x64-V1.0.zip) |

08J 首次使用默认为简体中文，并记住用户选择的中文或英文。业务成熟度问卷与评分指引、受支持的 API 校验消息及报告和提案导出支持本地化。导入的证据和用户填写的内容保留原文。两个版本独立维护。[RC.3 发布说明及安装包清单](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/windows-launcher-v1.0-rc.3)

## 从调研到提案

[![已保存的库存对账流程，显示 AS-IS 修订、步骤和流程图](docs-site/src/assets/workbench-process.png)](docs-site/src/assets/workbench-process.png)

截图来自真实浏览器会话，显示使用合成数据保存的一次流程修订。[应用截图](docs/SCREENSHOT-INVENTORY.zh-CN.md) · [门店收货演示](docs/screenshots/workbench-process-demo.gif)

1. 确定客户、干系人、门店范围及假设。记录调研证据，在本地知识库中保存可信参考文档。
2. 按带版本的量表评估业务成熟度，将需求追溯到证据，并对照候选能力开展适配差距分析。
3. 比较总拥有成本、投资回报率及投资回收期，为 AS-IS 和 TO-BE 流程方案保存修订，再评审并批准需导出的提案和报告。

[用合成数据体验门店收货试点](docs-site/src/content/docs/tutorial/first-workflow.md)

## 在 Windows 安装

1. 下载并保留 08J ZIP。在 PowerShell 中使用实际文件路径计算 SHA-256，并与下方校验值比对。

   ~~~powershell
   Get-FileHash -Algorithm SHA256 -LiteralPath './RetailForge-Studio-08J-Bilingual-Windows-x64-V1.0.zip'
   ~~~

   **08J RC.3 SHA-256** · `ebe72df5cdc7b90f5a7711d4c08617dc6f91bc74331cbffbd699024aa917e116`

2. 将核验后的 ZIP 解压到本地固定驱动器上路径较短且可写的新目录，驱动器需有至少 1 GiB 可用空间。阅读包内的 `README-FIRST.txt`。首次安装需要联网，并使用支持 SHA3-256 的 PowerShell 7.5 或更新版本。RC.3 未签名，Windows 可能显示信誉警告。请使用标准用户账号并遵守工作站安全策略。
3. 在解压目录中打开命令提示符。运行 `Install.cmd`，等待成功后运行 `Start.cmd`。打开 [http://127.0.0.1:8765/](http://127.0.0.1:8765/)。移动安装目录前运行 `Stop.cmd`。

RC.3 的 08J 包来自 `8fc208c62417d94dcd2a4c7f43858864df4add3c`，原版包来自 `d518c47622cbdf94649915ad51219e35ce3cda48`。发布包清单记录两版冻结的源码和摘要，当前分支头独立更新。[已发布的校验清单](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/SHA256SUMS.txt) · [Windows 安装指南](docs-site/src/content/docs/start/installation.md)

### 备份与恢复

请将两个版本安装到不同目录。08J 使用 `data-08j` 和端口 `8765`，原版使用 `data-original` 和端口 `8764`。运行 `Backup.cmd`，将 SQLite 快照与配套的 `.sha256` 校验文件一起保管。请恢复到新的数据目录。RC.3 的合成测试验证了原版模式 15 → 08J 模式 16。请保留原版备份用于回退。08J → 原版不受支持。[恢复指南](docs-site/src/content/docs/guides/recovery.md)

## 项目文档

浏览器界面 → 回环地址上的 FastAPI → Python 业务服务 → SQLite。React 与 TypeScript 前端由 Vite 构建，并通过本地 API 的同一来源提供。手工流程无需配置模型。可选的 Ollama 辅助功能通过独立配置的本地端点处理符合条件的文档片段，并保留人工审核。[系统架构与图示](docs-site/src/content/docs/architecture/system.md)

- [线上英文文档](https://kurikiwoods-coder.github.io/RetailForge-Studio/en/) · [线上简体中文文档](https://kurikiwoods-coder.github.io/RetailForge-Studio/)
- [08J API 参考](docs-site/src/content/docs/reference/api.md) · [08J 数据库模式](docs-site/src/content/docs/reference/database.md) · [配置、CLI 与导出格式](docs-site/src/content/docs/reference/operations.md)
- [数据隐私与处理](docs/security/DATA-PRIVACY-AND-HANDLING.zh-CN.md) · [更新与回退](docs/operations/UPDATE-AND-ROLLBACK-POLICY.zh-CN.md)
- [Windows 分发信任](docs/release/WINDOWS-DISTRIBUTION-TRUST.zh-CN.md) · [Windows 兼容性矩阵](docs/operations/WINDOWS-COMPATIBILITY-MATRIX.zh-CN.md)
- [路线图](ROADMAP.zh-CN.md) · [更新日志](CHANGELOG.zh-CN.md)

## 从源码开发

使用 Windows 11 x64 和支持 SHA3-256 的 PowerShell 7.5 或更新版本。将 `08j` 克隆到本地可写目录。安装脚本核验锁定的运行时、安装固定版本依赖并构建前端。

~~~powershell
git clone --branch 08j https://github.com/kurikiwoods-coder/RetailForge-Studio.git
Set-Location RetailForge-Studio
./scripts/setup-windows.ps1
& ./.runtime/python/python.exe -B -m unittest discover -s tests -v
./scripts/start-windows.ps1 -DataDir ./data-08j -Port 8765
~~~

[开发和测试指南](DEVELOPMENT.zh-CN.md) · [双版本维护](docs/architecture/DUAL-EDITION-MAINTENANCE.zh-CN.md) · [文档维护技能](.agents/skills/oss-project-docs/SKILL.md)

## 安全与预览限制

请将 API 保持在本机并仅使用可信文件。生产部署超出预览版范围。RC.3 是完成部分验收的预发布。复合主动文档用例（G3）为 `NOT_RUN`。独立干净 Windows 11 x64 标准用户安装与资源管理器启动（G8/G9）仍为 `BLOCKED`，稳定版完整回归（G12）也仍为 `BLOCKED`。[安全政策与运行时说明](SECURITY.zh-CN.md) · [公开预览限制](docs/security/public-preview-limitations.zh-CN.md)

## 支持、贡献与许可

反馈问题或贡献代码时请使用合成示例。请勿将项目记录和私有诊断材料放入公开工单。疑似漏洞请依安全政策私下报告。[问题反馈](https://github.com/kurikiwoods-coder/RetailForge-Studio/issues) · [使用支持](SUPPORT.zh-CN.md) · [贡献指南](CONTRIBUTING.zh-CN.md)

项目自有代码采用 [MIT 许可证](LICENSE)，版权为 2026 kurikiwoods-coder。第三方组件和改编内容遵循各自适用的条款。[第三方声明](THIRD-PARTY-NOTICES.zh-CN.md) · [溯源例外](THIRD-PARTY-PROVENANCE-EXCEPTIONS.zh-CN.md) · [开源归属](OPEN-SOURCE-ATTRIBUTION.zh-CN.md) · [文档溯源](docs-site/upstream-skills-provenance.zh-CN.md)

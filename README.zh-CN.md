简体中文 | [English](README.md)

# RetailForge Studio · 08J 双语版

面向零售 ERP 售前与方案设计的开源工作台。将门店调研证据关联到需求、适配差距决策、财务情景和经评审的交付物。

[![08j 分支的 Windows CI](https://github.com/kurikiwoods-coder/RetailForge-Studio/actions/workflows/windows-ci.yml/badge.svg?branch=08j)](https://github.com/kurikiwoods-coder/RetailForge-Studio/actions/workflows/windows-ci.yml)
[![MIT 许可证](https://img.shields.io/github/license/kurikiwoods-coder/RetailForge-Studio)](LICENSE)

**开发预览 · 个人项目。** 源码已公开，原版和 08J 双语版独立维护。预览版面向 Windows 11 x64 的本地单用户。请使用可信输入文件，并让应用保持在本机回环地址。

[安装](#安装) · [快速开始](#快速开始) · [教程](#教程) · [项目文档](#项目文档) · [预览限制](#安全与已知限制)

## 版本与下载

[原版源码](https://github.com/kurikiwoods-coder/RetailForge-Studio/tree/main) · [08J 双语版源码](https://github.com/kurikiwoods-coder/RetailForge-Studio/tree/08j) · [Windows 启动器 RC.3](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/windows-launcher-v1.0-rc.3) · [历史发布](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases) · [问题反馈](https://github.com/kurikiwoods-coder/RetailForge-Studio/issues)

原版源码分支维护原有应用。08J 双语版源码分支提供简体中文与英文切换及本地化操作流程。Windows 启动器请从 RC.3 预发布页下载，该页面列出两版 ZIP、对应的源码提交、SHA-256 校验值和验收证据。

已运行应用、打包及文档自动化 CI。RC.3 已在 Windows 开发机上通过 CMD 安装和启动检查。G8、G9 所要求的独立干净 Windows 11 标准用户验收及文件资源管理器双击安装验收、G3 复合文档安全用例和 G12 稳定版完整回归仍待完成。项目仍处于开发预览阶段，稳定版 V1.0 尚待验收。两版同时使用时，请分别使用独立的安装目录、数据目录和端口。

## 应用截图

[![工作台中已保存的库存对账 AS-IS 流程，显示步骤、修订和流程图](docs-site/src/assets/workbench-process.png)](docs-site/src/assets/workbench-process.png)

截图为真实 Microsoft Edge 会话中保存的库存对账流程修订，使用合成数据。[浏览九张应用截图](docs/SCREENSHOT-INVENTORY.zh-CN.md) · [打开七秒门店收货演示 GIF](docs/screenshots/workbench-process-demo.gif)

## 项目简介

RetailForge Studio 支持在同一台工作站上进行零售 ERP 售前与方案设计。顾问、解决方案架构师与评估人员可以在本地整理巡店记录、干系人访谈和试点计划。

## 项目用途

零售项目中的调研证据、需求、成本和决策通常分散在多个文件中。工作台将这些记录关联起来，让评审人员能追溯评估使用的证据、选择能力的依据，以及报告或解决方案建议书采用的修订版本。本项目为个人开源项目，目前以源码预览形式提供。

## 核心功能

- **项目范围。** 管理客户、干系人、门店范围和假设。
- **调研与知识。** 保存来源和证据，导入可信文档并检索本地引用。
- **评估与需求。** 按带版本的标准评估成熟度，核对覆盖率并追踪需求修订和依赖。
- **适配差距。** 对照需求评估候选产品能力，记录分类和评审决策。
- **财务情景。** 比较总拥有成本（TCO）、收益、投资回报率（ROI）和投资回收期。
- **设计与产物。** 保存 AS-IS 与 TO-BE 流程修订，批准解决方案建议书和报告，并下载带版本的产物。
- **恢复。** 用 CLI 核验本地 SQLite 备份并恢复到新目录。

## 系统架构

**本地请求链路** · 浏览器界面 → 本机回环 FastAPI → Python 领域服务 → SQLite

Vite 构建的界面和 JSON API 共用本地 HTTP 源。领域服务在将记录、证据、附件和产物写入 SQLite 前，校验项目范围及固定引用的修订。标准手工流程使用这些本地组件。可选的 Ollama 集成使用单独配置的本地端点。[仓库架构](docs/ARCHITECTURE.zh-CN.md) · [架构指南](docs-site/src/content/docs/architecture/system.md) · [系统上下文图源](docs-site/diagrams/zh/system-context.mmd)

## 业务流程

建立 **Northstar Market** 客户以及**门店收货试点**项目。登记一场关于到货差异的虚构访谈，完成零售业务成熟度评分，并将同一份证据关联到库存需求。评审一项示例能力，对比试点成本与收益，保存当前及建议的流程修订。根据经评审的输入批准解决方案建议书和报告，然后下载批准后的产物。

## 技术栈

| 范围 | 技术 |
| --- | --- |
| 前端 | React、TypeScript、Vite |
| 后端与 CLI | FastAPI、Python |
| 数据存储 | SQLite 与编号迁移 |
| 文档 | Astro、Starlight、Mermaid |
| 浏览器检查 | Microsoft Edge、Playwright |

## 安装

在 Windows 11 x64 上从 [Windows 启动器 RC.3](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/windows-launcher-v1.0-rc.3) 下载并保留 08J 双语版 ZIP。按发布页校验值核对 SHA-256，再解压到路径较短、可写的新建目录。阅读包内的 `README-FIRST.txt`，了解安装条件、更新、备份与恢复步骤。在解压目录打开命令提示符，运行 `Install.cmd`，看到成功提示后运行 `Start.cmd`。08J 打开 [http://127.0.0.1:8765/](http://127.0.0.1:8765/)。首次安装需要联网及 PowerShell 7.5 或更新版本。

从源码开发时，将所需分支克隆或下载到路径较短且可写的目录。使用支持 SHA3-256 的 PowerShell 7.5 或更新版本，在源码目录执行下列命令。

~~~powershell
./scripts/setup-windows.ps1
~~~

安装会核验锁定的运行时、安装固定版本的依赖并构建前端。没有已验证缓存时，首次安装需访问官方软件包来源。[Windows 安装、配置与故障排查](docs-site/src/content/docs/start/installation.md)

## 快速开始

安装完成后，在源码目录启动应用。

~~~powershell
./scripts/start-windows.ps1 -DataDir ./data-08j -Port 8765
~~~

用 Edge 打开 [http://127.0.0.1:8765/](http://127.0.0.1:8765/)，并保持 PowerShell 运行。首次启动会应用迁移，并在指定数据目录创建 `workbench.sqlite3`。跟做[首个售前项目教程](#教程)，使用合成数据创建项目。

## 备份与恢复

运行 `Backup.cmd`，将 SQLite 备份和 SHA-256 校验文件一并保管。恢复到新建的 08J 数据目录后，核对关键记录。合成测试验证了原版 schema 15 备份可迁移到 08J schema 16。请保留原版备份以便回退。08J 备份无法恢复到原版。[恢复指南](docs-site/src/content/docs/guides/recovery.md)

## 项目文档

可阅读已发布的[简体中文文档](https://kurikiwoods-coder.github.io/RetailForge-Studio/)和[英文文档](https://kurikiwoods-coder.github.io/RetailForge-Studio/en/)，也可[阅读文档源文件](docs-site/src/content/docs/)、[在本地构建站点](docs-site/README.zh-CN.md)或查阅[双版本维护政策](docs/architecture/DUAL-EDITION-MAINTENANCE.zh-CN.md)。

## 教程

- [首个零售售前项目](docs-site/src/content/docs/tutorial/first-workflow.md) · [业务成熟度评估](docs-site/src/content/docs/tutorial/maturity-assessment.md)
- [需求与追溯](docs-site/src/content/docs/tutorial/requirements.md) · [适配差距评估](docs-site/src/content/docs/tutorial/fit-gap.md)
- [财务评估](docs-site/src/content/docs/tutorial/financial-evaluation.md) · [解决方案建议书](docs-site/src/content/docs/tutorial/solution-proposal.md)
- [报告导出](docs-site/src/content/docs/tutorial/report-export.md) · [备份与恢复](docs-site/src/content/docs/tutorial/backup-recovery.md)

## API 与数据库参考

[FastAPI 操作与数据结构](docs-site/src/content/docs/reference/api.md) · [SQLite 数据结构、关系与迁移](docs-site/src/content/docs/reference/database.md) · [配置、CLI 与导出格式](docs-site/src/content/docs/reference/operations.md)

## Windows 预览版运维

- [数据隐私与处理](docs/security/DATA-PRIVACY-AND-HANDLING.zh-CN.md) · [更新与回退](docs/operations/UPDATE-AND-ROLLBACK-POLICY.zh-CN.md)
- [Windows 分发信任](docs/release/WINDOWS-DISTRIBUTION-TRUST.zh-CN.md) · [Windows 兼容性矩阵](docs/operations/WINDOWS-COMPATIBILITY-MATRIX.zh-CN.md)

## 安全与已知限制

预览支持在 Windows 11 x64 上使用可信输入，供单用户在本机回环地址运行。请勿用于生产环境或将 API 暴露到公共互联网。部分主动安全场景尚未测试。请妥善保管数据库与备份，查阅运行时风险披露，并在依赖备份前验证能否恢复。[安全政策与 Windows 运行时风险说明](SECURITY.zh-CN.md) · [公开预览范围](docs-site/src/content/docs/project/preview.md)

## 路线图

项目持续跟踪文档发布、本地安装和恢复、运行时维护与可复现问题。维护者评审优先级后再安排工作。[路线图](ROADMAP.zh-CN.md) · [更新日志](CHANGELOG.zh-CN.md)

## 参与贡献

请使用目的明确的分支及合成输入。提交 PR 时提供可复现的验证证据，并更新受影响的中英文文档。[贡献指南](CONTRIBUTING.zh-CN.md) · [开发指南](DEVELOPMENT.zh-CN.md) · [使用支持](SUPPORT.zh-CN.md) · [文档维护技能](.agents/skills/oss-project-docs/SKILL.md)

## 许可证

工作台的项目自有代码采用 [MIT 许可证](LICENSE)，版权为 2026 kurikiwoods-coder。第三方组件和改编材料遵循各自适用的条款。[第三方声明](THIRD-PARTY-NOTICES.zh-CN.md) · [溯源例外](THIRD-PARTY-PROVENANCE-EXCEPTIONS.zh-CN.md)

## 致谢

文档使用 Astro Starlight 与 Mermaid，并遵循 Diátaxis 方法。项目展示参考了 agent-docs、doc-superpowers 的工作流及 Best-README-Template 的结构思路。社区政策改编自 Contributor Covenant 2.1。[文档溯源](docs-site/upstream-skills-provenance.zh-CN.md) · [开源归属说明](OPEN-SOURCE-ATTRIBUTION.zh-CN.md)

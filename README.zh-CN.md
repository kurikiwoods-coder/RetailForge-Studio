简体中文 | [English](README.md)

![RetailForge Studio 标志](docs/assets/brand/retailforge-icon.svg)

# RetailForge Studio — Original Edition 原版

面向零售 ERP 售前与方案工程的本地优先工作台，供售前顾问、业务分析师和解决方案架构师整理调研证据、形成需求与方案决策，并产出可审阅的交付物。

[下载 Original RC.3](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/RetailForge-Studio-Original-Windows-x64-V1.0.zip) · [08J 双语版](https://github.com/kurikiwoods-coder/RetailForge-Studio/tree/08j) · [文档站](https://kurikiwoods-coder.github.io/RetailForge-Studio/)

[![main 分支 Windows CI](https://github.com/kurikiwoods-coder/RetailForge-Studio/actions/workflows/windows-ci.yml/badge.svg?branch=main)](https://github.com/kurikiwoods-coder/RetailForge-Studio/actions/workflows/windows-ci.yml) · [MIT 许可证](LICENSE)

**公开预览 · 个人开源项目。** 在 Windows 11 x64 上运行，供单个用户通过本机回环地址使用。

## 主要功能

![Original 原版项目工作区，使用合成零售记录](docs-site/public/product/retailforge/dashboard-en.webp)

- **调研与评估。** 界定范围，记录客户与干系人，收集证据，搜索本地知识，按版本化规则评估成熟度。
- **需求与分析。** 将需求追溯到证据，记录适配差距（Fit-Gap）决策，并比较成本、收益、ROI 和回收期。
- **设计与交付。** 记录 AS-IS 和 TO-BE 流程，审阅并批准解决方案提案与报告，然后下载已批准的交付物。

[首个项目教程](docs-site/src/content/docs/tutorial/first-workflow.md) · [截图集](docs/SCREENSHOT-INVENTORY.zh-CN.md)

## 选择版本

| 版本 | 语言 | 启动器默认数据目录和地址 |
| --- | --- | --- |
| **Original 原版**（`main`） | 默认英语，可切换到简体中文 | `data-original` · `http://127.0.0.1:8764/` |
| [08J 双语版](https://github.com/kurikiwoods-coder/RetailForge-Studio/tree/08j) | 默认简体中文，扩展了问卷、评分、API 错误及已支持导出的中英文覆盖 | `data-08j` · `http://127.0.0.1:8765/` |

两版独立维护。并行运行时，请使用不同的安装、数据和备份目录，以及不同的端口。[版本比较](docs-site/src/content/docs/project/versions.md) · [RC.3 发布页](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/windows-launcher-v1.0-rc.3)

## 在 Windows 上安装

1. 在 Windows 11 x64 上下载 [Original 原版 ZIP](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/RetailForge-Studio-Original-Windows-x64-V1.0.zip)。RC.3 构建自 [`d518c47622cbdf94649915ad51219e35ce3cda48`](https://github.com/kurikiwoods-coder/RetailForge-Studio/tree/d518c47622cbdf94649915ad51219e35ce3cda48)。源码分支可独立更新。
2. 用[发布校验文件](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/SHA256SUMS.txt)核对 ZIP 的 SHA-256。

   ~~~powershell
   Get-FileHash -LiteralPath '.\RetailForge-Studio-Original-Windows-x64-V1.0.zip' -Algorithm SHA256
   ~~~

   预期 SHA-256 `d998a2fdb9bff47c9b48c639c1b96cc2616f93491e51d0bbc6e488a0c5f29d1d`
3. 保留已校验的 ZIP。以标准用户身份将全部文件解压到固定本地磁盘上路径较短的可写目录，阅读 `README-FIRST.txt`。在解压目录中打开命令提示符，先运行 `Install.cmd`，再运行 `Start.cmd`。首次安装需要支持 SHA3-256 的 PowerShell 7.5+、至少 1 GiB 可用空间，且无缓存时需要访问锁定依赖的来源。
4. 如果浏览器未自动打开，请访问[本机 Original 应用](http://127.0.0.1:8764/)。用 `Stop.cmd` 停止实例。

[安装与故障排查](docs-site/src/content/docs/start/installation.md) · [Windows 分发验证](docs/release/WINDOWS-DISTRIBUTION-TRUST.zh-CN.md)

## 备份与恢复

运行 `Backup.cmd`，将 SQLite 快照与其 `.sha256` 校验文件一起保留。恢复到新的数据目录，确认项目记录和附件后再使用。RC.3 的合成数据恢复核验覆盖 Original 模式 15 → 08J 模式 16。从 08J 模式 16 恢复到 Original 模式 15 不受支持。

[恢复指南](docs-site/src/content/docs/guides/recovery.md) · [更新与回退](docs/operations/UPDATE-AND-ROLLBACK-POLICY.zh-CN.md)

## 架构与开发

**React 和 TypeScript 浏览器界面 → 本机 FastAPI → Python 领域服务 → SQLite。** Vite 构建的前端与 API 使用同一本机来源。手动流程使用本地存储。候选项生成功能可选用单独配置的本机 Ollama 服务。

~~~powershell
git clone --branch main https://github.com/kurikiwoods-coder/RetailForge-Studio.git
cd RetailForge-Studio
./scripts/setup-windows.ps1
./scripts/start-windows.ps1 -DataDir ./data-original -Port 8764
~~~

请使用支持 SHA3-256 的 PowerShell 7.5+。[开发指南](DEVELOPMENT.zh-CN.md)列出后端、TypeScript、生产构建、浏览器及文档测试命令。

[架构与图示](docs-site/src/content/docs/architecture/system.md) · [API 参考](docs-site/src/content/docs/reference/api.md) · [SQLite 参考](docs-site/src/content/docs/reference/database.md)

## 预览限制

仅使用可信输入，并保持 API 绑定到本机回环地址。RC.3 是用于本地评估的未签名预览，生产部署不在支持范围内。复合主动文档测试（G3）仍为 `NOT_RUN`。在独立干净 Windows 11 x64 上以标准用户身份安装并从资源管理器启动（G8/G9），以及完整回归（G12），均仍为 `BLOCKED`。

[安全及运行时披露](SECURITY.zh-CN.md) · [数据处理](docs/security/DATA-PRIVACY-AND-HANDLING.zh-CN.md) · [Windows 兼容性](docs/operations/WINDOWS-COMPATIBILITY-MATRIX.zh-CN.md)

## 贡献与支持

[贡献指南](CONTRIBUTING.zh-CN.md) · [问题反馈](https://github.com/kurikiwoods-coder/RetailForge-Studio/issues) · [支持](SUPPORT.zh-CN.md) · [路线图](ROADMAP.zh-CN.md) · [双版本维护](docs/architecture/DUAL-EDITION-MAINTENANCE.zh-CN.md)

项目自有代码采用 [MIT 许可证](LICENSE)。第三方组件保留其各自适用的条款。[第三方声明](THIRD-PARTY-NOTICES.zh-CN.md) · [来源例外](THIRD-PARTY-PROVENANCE-EXCEPTIONS.zh-CN.md) · [文档来源记录](docs-site/upstream-skills-provenance.zh-CN.md)

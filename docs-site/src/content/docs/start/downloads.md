---
title: 选择 Windows 版本
description: 选择 RetailForge Studio Windows Launcher RC.3 的原版或 08J 双语版，校验 ZIP 并隔离两版数据。
---

## 选择版本

[Windows Launcher V1.0 RC.3](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/windows-launcher-v1.0-rc.3) 提供两个独立 ZIP，供 Windows 11 x64 单用户在本地试用。两版在 Windows 开发主机上通过了 CMD 安装和生命周期检查。干净环境的标准用户验收、资源管理器双击安装验收及复合主动文档测试仍待完成。请仅使用可信输入文件。

<div class="feature-grid">
  <section>
    <h3>原版</h3>
    <p>适合原版工作流程，构建自提交 <code>d518c47</code>。</p>
    <p><a href="https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/RetailForge-Studio-Original-Windows-x64-V1.0.zip">下载原版 RC.3 ZIP</a></p>
  </section>
  <section>
    <h3>08J 双语版</h3>
    <p>适合用英文或简体中文进行本地评估，构建自提交 <code>8fc208c</code>。</p>
    <p><a href="https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/RetailForge-Studio-08J-Bilingual-Windows-x64-V1.0.zip">下载 08J 双语版 RC.3 ZIP</a></p>
  </section>
</div>

需要保留旧数据时，先读[版本对照与 08J 更新](../../project/versions/)。[08J 长期分支](https://github.com/kurikiwoods-coder/RetailForge-Studio/tree/08j)提供双语版源码。此前的源码 ZIP 和校验值见 [RetailForge 历史预览](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/retailforge-public-preview-2026-12-06)及 [R8 历史预览](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/tag/r8-public-preview-2026-12-06)。

## 校验安装包

| 项目 | 原版 | 08J 双语版 |
| --- | --- | --- |
| 启动器版本 | V1.0 RC.3 | V1.0 RC.3 |
| 源码 | `d518c47622cbdf94649915ad51219e35ce3cda48` | `8fc208c62417d94dcd2a4c7f43858864df4add3c` |
| 归档文件 | `RetailForge-Studio-Original-Windows-x64-V1.0.zip` | `RetailForge-Studio-08J-Bilingual-Windows-x64-V1.0.zip` |
| 归档大小 | 814,172 字节 | 921,342 字节 |
| 环境 | Windows 11 x64、支持 SHA3-256 的 PowerShell 7.5+，可访问锁定依赖来源 | 要求相同 |
| 初始界面语言 | 英文，可切换简体中文 | 简体中文，可切换英文 |
| 主要流程 | 项目记录、需求和报告生成 | 核心流程相同，问卷、评分、错误提示及导出的双语覆盖更广 |

两个启动器 ZIP 均从各自提交的 Git 文件构建。Windows 安装脚本锁定 CPython 3.14.10、SQLite 3.54.1、Node.js 24.23.0、pip 26.3 和 pnpm 12.23.0。[预览范围与运行时限制](../../project/preview/)。

解压前对比所选 ZIP 的完整 SHA-256。发布页同时提供 [SHA256SUMS.txt](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/SHA256SUMS.txt) 和 [PACKAGE-MANIFEST.json](https://github.com/kurikiwoods-coder/RetailForge-Studio/releases/download/windows-launcher-v1.0-rc.3/PACKAGE-MANIFEST.json)。

- **原版** `d998a2fdb9bff47c9b48c639c1b96cc2616f93491e51d0bbc6e488a0c5f29d1d`
- **08J 双语版** `ebe72df5cdc7b90f5a7711d4c08617dc6f91bc74331cbffbd699024aa917e116`

```powershell
Get-FileHash -LiteralPath ./RetailForge-Studio-Original-Windows-x64-V1.0.zip -Algorithm SHA256
Get-FileHash -LiteralPath ./RetailForge-Studio-08J-Bilingual-Windows-x64-V1.0.zip -Algorithm SHA256
```

## 安装并打开所选版本

1. 保留已校验的 ZIP，将全部文件解压到路径较短、可写的新建本地目录。
2. 阅读包内的 `README-FIRST.txt`，按[启动器安装指南](../installation/#windows-launcher-v10-rc3)运行 `Install.cmd`，再运行 `Start.cmd`。
3. 等待启动器完成健康检查并打开本机界面。历史源码包使用[手动安装步骤](../installation/#安装与启动)。

打开原版的本机界面 `http://127.0.0.1:8764/`，或打开 08J 的 `http://127.0.0.1:8765/`。访问同一来源的 `/api/v1/health` 并确认返回 `{"status":"ok"}`。通过工具栏切换语言，浏览器会分别记住各来源的偏好。

使用 08J 时，可以继续[零售售前示例](../../tutorial/first-workflow/)和[提供程序配置](../../reference/operations/#运行时变量)。不配置可选提供程序时，仍可手工操作和本地检索。

## 隔离数据和备份

每个版本使用自己的应用目录，显式指定不同数据目录并将备份存到不同位置。未指定路径时，两版可能使用同一个 Windows 默认数据目录。要同时运行本机进程，还应使用不同端口。请使用相应版本已核验脚本支持的配置。

升级前备份当前数据库，并保留配套的 SHA-256 旁车文件。按[恢复指南](../../guides/recovery/)使用同一版本恢复到新目录，再核查关键记录。跨版本限制见[版本对照](../../project/versions/)。检查完成前保留原件及恢复输出。

## 历史源码包兼容性验证

两个版本使用不同的回环端口和 SQLite 数据库同时运行。上传的合成附件以 SQLite Blob 存储，并保持隔离。在一次性测试目录中，原版备份从 schema 15 前向迁移至 08J 的 schema 16，项目记录和附件字节均保留。SQLite 完整性和外键检查通过。原版拒绝反向恢复 schema 16 备份，且未创建恢复目标。两个源备份均保留原有 SHA-256。本次检查覆盖一组使用合成数据的前向迁移。本地预览的支持范围限于单用户操作和独立数据库。

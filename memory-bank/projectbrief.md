# Project Brief — Code Time Tracker for Neovim

> 本文件回答「这是什么、为什么存在、与谁有关」。技术细节见 `techContext.md`，架构见 `systemPatterns.md`。

## 一句话

Code Time Tracker for Neovim 是 Code Time Tracker 家族的第三个客户端：在 Neovim 里自动记录编码时长，
把数据写进与 JetBrains 插件同一个本地 SQLite 库，并提供本地统计与可选的 ctt-server 同步。

## 家族关系

| 项目 | 角色 | 本仓库的关系 |
| --- | --- | --- |
| `../code-time-tracker`（JetBrains 插件） | 最早的客户端，**共享 SQLite schema 的唯一拥有者** | 只读回源；schema 变更只能由它发起 |
| `../code-time-tracker-vscode`（VS Code 扩展） | 第二个客户端，同库同格式同协议 | 只读回源；工程规则与本仓库同构 |
| `../ctt-server` | 同步后端；统计口径与语言词表的**权威来源** | 只读回源；契约以它的源码为准 |
| `../ctt-web` | 自托管看板 | 只读回源 |

## 目标用户与价值

- 已经在用 Neovim 做主力开发，同时使用家族其他客户端的人 —— 一份编码历史，多端可见。
- 不想把数据交出去的人 —— 默认本地存储、不联网、密钥只在用户自己的服务器上。

## 范围边界（当前阶段）

- 本仓库只负责 Neovim 客户端；服务端、看板、JetBrains 端均不在范围内。
- 本仓库**不拥有**共享库的 schema：只读写既有表，不迁移、不建表、不加列。
- 当前阶段只做骨架与规则，功能实现按 `.omp/plans/code-time-tracker-nvim-development-plan/plan.md` 推进。

## 版本与发布姿态

- 当前版本 `0.1.0`（`lua/code_time_tracker/version.lua`），**尚未发布**，没有 tag、没有 Release、
  没有可安装的产物。README 的 Status 行必须如实写「under development」。
- 发布前只走 0.x；`1.0.0` 保留给首个公开正式版（条件见 `AGENTS.md` §6）。

# Active Context

> 本文件只记「现在与最近」。**跨轮次可复用的判断在 [`domains/`](./domains/README.md)**（AGENTS.md §1）。
> 超 30 天或超 200 行的条目按 §1 归档至 `memory-bank/archives/`。

## Current Status

- **阶段**：项目初始化 —— 骨架、工程规则、AI 记忆与开发计划就位；**尚无功能实现**。
- **版本**：`0.1.0`（`lua/code_time_tracker/version.lua`）；未发布，无 tag / Release。
- **分支**：`develop` 为工作分支（AI 内容 + 产品内容）；`master` 只收非 AI 内容。
- **验证**：`make gate` 通过（worktree guard、版本门、隐私扫描、`stylua --check`、`selene`、
  headless 测试）。本机工具版本：Neovim 0.13.0（LuaJIT 2.1）、StyLua 2.7.0、Selene 0.33.0。
- **产品代码现状**：只有入口 `lua/code_time_tracker/init.lua`（`setup()` 合并配置）、配置默认值
  `lua/code_time_tracker/config.lua`、版本源 `lua/code_time_tracker/version.lua` 与
  `doc/code-time-tracker.txt`。**没有**采集、统计、同步、状态栏实现。

## 领域索引

| 领域 | 何时读 |
|---|---|
| [`ai-workflow`](./domains/ai-workflow/meta.md) | 关于「AI 在本仓库怎么工作」：记忆维护、版本、提交、验证、资源归属 |
| [`family-contracts`](./domains/family-contracts/meta.md) | 家族契约：共享 SQLite、词表、统计口径、同步协议、导出格式 |

## 已核实的家族事实（摘要，细节见 `domains/family-contracts/`）

- 共享库：`~/.config/code-time-tracker/coding_data.db`（macOS/Linux），本机实测存在，含 3,933 条会话。
- schema 拥有者：JetBrains 插件的 `MigrationManager`；表 `coding_sessions` / `app_user` / `sync_cursor`。
- 语言词表：服务端与 JetBrains 端各存一份**逐字节相同**的副本（实测 39,845 bytes，
  sha256 `be7de602…8ea04`），归一化只影响展示，不改存储。
- 统计口径：全程无时区 `LocalDateTime`，ISO 周一为周起点，范围查询用半开区间。
- 同步端点：`/api/v1/sync/pull`、`/api/v1/sync/push`、`/api/v1/devices`、`/api/v1/auth/api-keys`、
  `/api/v1/users/me`。

---

## [2026-12-21] 项目初始化

- **做了什么**：新建 `~/ghq/github.com/AhogeK/code-time-tracker-nvim`；写入骨架（Makefile、StyLua/Selene/
  LuaLS 配置、门禁与打包脚本、入口与配置模块、Vim 帮助、README/CHANGELOG/CONTRIBUTING/SECURITY/
  CODE_OF_CONDUCT/LICENSE）、`AGENTS.md`、`SKILL_GRAPH.md`（按本机实际技能库重测，633 个）与
  `memory-bank/`；开发计划写在 `.omp/plans/code-time-tracker-nvim-development-plan/plan.md`（不提交）。
- **为什么**：用户要亲自开发这个插件，AI 只负责把项目的规则、记忆与计划地基铺好。
- **技能库变化**：本机技能已迁到 `~/.config/magpie/library/skills/`（实测 633 个 SKILL.md）；
  旧的 `~/.agents/skills`（368）与 `~/.config/opencode/skills`（64）已不存在，家族旧索引因此过期，
  本仓库的 `SKILL_GRAPH.md` 按实测重建。
- **工具**：本机新装 StyLua 2.7.0 与 Selene 0.33.0（Homebrew，零成本），供 `make gate` 使用。

## 待办线索

- 开发计划里的阶段尚未开始；每个阶段落地前先写 `.omp/plans/<topic>/plan.md` 并过评审。
- 需要 JetBrains 插件端配合的 schema 缺口，写 `.omp/requirements/<topic>/requirement.md`。
- 首个公开发布前需要确定分发渠道（Neovim 插件目录 / GitHub Release / luarocks），该决策留给用户。

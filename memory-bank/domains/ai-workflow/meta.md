# ai-workflow — meta

> 来源：本仓库 `AGENTS.md` + 家族仓库（`../code-time-tracker-vscode`、`../ctt-web`、`../ctt-server`）的规则演化与事故记录
> 最后确认：2026-12-21 ｜ 适用范围：本仓库的 AI 工作过程（非产品） ｜ 状态：**已核实**

## Boundary

Agent 在**本仓库内**如何工作：知识存在哪、怎么保证不漂移、工作如何被版本化与提交、如何被验证、
允许触碰什么。本领域讲**工作过程**，不讲产品。

**In scope**：记忆/知识维护、版本管理、提交粒度、分支与 worktree、验证证据、资源归属、只读边界、
多 agent 协作与效率、浏览器与桌面自动化边界。

**Out of scope**：

- 插件架构约定 → [`systemPatterns.md`](../../systemPatterns.md)
- 家族契约（共享库、词表、统计、同步、导出）→ [`family-contracts`](../family-contracts/meta.md)
- 规则条文本身（在 `AGENTS.md`）—— 本领域承载规则**背后的实践与陷阱**

## Owned paths

| 路径 | 角色 |
|---|---|
| `AGENTS.md` | 约束性规则与路由（§0–§8），AI 维护 |
| `SKILL_GRAPH.md` | 技能索引（§7 治理），只列实际存在的技能 |
| `memory-bank/index.yaml` | 定位层：问题 → 文件，不承载结论 |
| `memory-bank/*.md` | 时间线层：状态、进度、横切模式 |
| `memory-bank/domains/` | 领域层：五件套知识 |
| `memory-bank/archives/` | 从时间线层冻结出来的历史 |
| `.omp/` | 本地 AI 工作产物（gitignore，不提交）；含长期主计划 `.omp/plans/code-time-tracker-nvim-development-plan/plan.md` |
| `Makefile`、`scripts/` | 构建与本地门（产品侧，非 AI 产物） |
| `.editorconfig`、`.gitmessage`、`.gitignore` | 仓库卫生 |

## 元语与消歧

**先消歧，再检索。**

| 本仓库的说法 | 必须区分的近似说法 |
|---|---|
| 本地门（`make gate`） | CI —— 本仓库默认无 CI；绿色本地门才是证据 |
| 共享库 | 插件自己的数据库 —— 共享库的 schema 归 JetBrains 插件所有 |
| 词表副本 | 自己维护的映射表 —— 副本必须与服务端逐字节一致 |
| 交付 PR（master） | 同步 PR —— master 交付的是**内容**，不是「同步」 |
| 未发布 | 已发布但没打 tag —— 未发布不得在文档里写成已发布 |

## 回源裁决

| 争议 | 裁决顺序 |
|---|---|
| 本仓库行为 | 本仓库代码/配置 → 本仓库文档 → 本仓库记忆 |
| 家族契约 | `../code-time-tracker` 与 `../ctt-server` 源码（只读）→ 家族记忆 → 本仓库记忆 |
| 产品意图 | 用户确认 → 家族其他客户端的既定行为 |
| 历史原因 | `git log` → 本领域 `practices.md` |

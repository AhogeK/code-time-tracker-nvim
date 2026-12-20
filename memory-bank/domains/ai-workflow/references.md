# ai-workflow — 事实来源

> 来源：本仓库 `AGENTS.md`、`Makefile`、`scripts/`；家族仓库的对应文件；本机实测
> 最后确认：2026-12-21 ｜ 适用范围：本仓库的工作方式 ｜ 状态：**已核实**

## 本仓库的自动化入口

| 命令 | 作用 | 证据 |
| --- | --- | --- |
| `make deps` | 拉取测试期依赖到 `.tests/`（不入用户 runtimepath） | `Makefile` |
| `make test` | headless Neovim 跑 plenary 测试 | `Makefile` |
| `make lint` / `make fmt-check` | Selene / StyLua 检查 | `Makefile` |
| `make gate` | 本地门：worktree guard + 版本门 + 隐私扫描 + 格式 + lint + 测试 | `scripts/gate.sh` |
| `make package` / `make verify-package` | 产物与校验 | `scripts/package.sh`、`scripts/verify-package.sh` |
| `make doc` | 生成 `doc/tags` | `Makefile` |

## 本机实测环境（2026-12-21）

| 项 | 值 |
| --- | --- |
| Neovim | 0.13.0（LuaJIT 2.1.1795877850） |
| StyLua | 2.7.0（Homebrew 安装） |
| Selene | 0.33.0（Homebrew 安装） |
| 技能库 | `~/.config/magpie/library/skills/`（633 个 SKILL.md） |
| 家族仓库 | `../code-time-tracker`、`../ctt-server`、`../ctt-web`、`../code-time-tracker-vscode`（均只读） |

## 家族的同构规则（可直接沿用）

| 主题 | 家族事实 | 来源 |
| --- | --- | --- |
| 分支模型 | `develop` 集成 + `master` 只收非 AI 内容 | `ctt-server/AGENTS.md:34,45`、`ctt-web/AGENTS.md:75-80` |
| AI 文件禁入 master | `AGENTS.md`、`memory-bank/`、`.plans/`、`.omp/`、`.agents/` | 同上 |
| master 同步方式 | 逐个 cherry-pick 本轮新建的非 AI SHA；严禁整分支合并 | `ctt-web/AGENTS.md:80` |
| 禁止不可恢复操作 | 禁 `git reset --hard` | `ctt-server/AGENTS.md:51` |
| worktree 强制 | 实现必须在 `.worktrees/<kebab-purpose>/` | `ctt-server/AGENTS.md:42` |
| 词表副本做法 | 内置逐字节副本 + hash 断言 | JetBrains 端 `util/LanguageVocabularyTest.kt:54,75-89`；VS Code 端 `src/test/vocabulary.test.ts` |
| 隐私门 | 仓库文件 + 变更行 + 新文件 + 提交信息 + PR 文本 | VS Code 端 `scripts/preflight.sh` |

## 参考文件（本机）

| 文件 | 用途 |
| --- | --- |
| `~/.omp/agent/AGENTS.md` | 全局规则（本仓库 `AGENTS.md` 是其项目覆盖） |
| `~/.agents/skills/` | 用户技能工作区（本机现只剩 1 个技能） |
| `~/.config/magpie/library/skills/` | 当前技能库（633 个） |
| `~/.local/share/agent-remote-bridge/mac-bridge` | 远端 Mac 桥接（可选，使用前先 `mac-bridge check`） |

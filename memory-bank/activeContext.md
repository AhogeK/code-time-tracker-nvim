# Active Context

> 本文件只记「现在与最近」。**跨轮次可复用的判断在 [`domains/`](./domains/README.md)**（AGENTS.md §1）。
> 超 30 天或超 200 行的条目按 §1 归档至 `memory-bank/archives/`。

## Current Status

- **阶段**：M0 初始化、M1 存储层、M2 采集、M3 本地统计、M4 同步已完成并交付 master；
  **M5 UI（状态栏 + 汇总命令 + 发布准备）**是最后一步。
- **版本**：`0.5.0`（`lua/code_time_tracker/version.lua`）；未发布，无 tag / Release。
- **分支**：`develop` 为工作分支；`master` 只收非 AI 内容（PR #1–#4 均为 rebase 合并）。
- **验证**：`make gate` 通过（worktree guard、版本门、PCRE2 隐私扫描、`stylua --check`、`selene`、
  headless 测试 179 项 / 22 spec 文件）。隐私扫描已修复：必须带 `--pcre2`，且扫描器报错会直接失败；
  测试在沙箱 HOME 下运行（`scripts/gate.sh`），避免用户 IDE 并发写共享库造成的假阳性。
- **产品代码现状**：
  - `storage/`：`connection`（LuaJIT FFI → 系统 `libsqlite3`，只读/读写不 CREATE，busy timeout 1000 ms）、
    `sessions`（13 列 INSERT + 必填校验 + 重复/跳过回读）、`identity`（`app_user` → `coding_sessions` → UUIDv4）、
    `cursor`、`errors`、`language`（服务端归一镜像）+ 词表副本、`init`（门面 + `check_schema`）。
  - `tracking/`：`events`（4 个活动事件；`VimLeavePre` 仅清理；`FocusLost/Gained` 不算活动）、
    `session`（60 s 阈值、`end_time = last_activity + threshold`、墙钟锚点）、`init`（空闲定时器、写库闭环、
    退出 flush、busy 行不丢弃只按 tick 重试）。
  - `stats/`：`period`（无时区墙钟轴、ISO 周一、半开区间）、`aggregate`（合并/按天切分）、
    `language_display`（Neovim 展示映射，23 条，全部目标为词表 canonical 名）、`init`（merged 与
    raw 两套语义的九个维度 + 与服务端对照表注释）；`tests/fixtures/` 为仓库自带 oracle。
  - `credentials.lua` + `sync/{http,device,client,conflict,errors,time,init}.lua`：0600 密钥文件 +
    前缀脱敏、设备身份六头、可注入 curl 传输 seam、500/批 push、游标 pull + `replayFromChangeId`、
    冲突优先级、两种错误体解析、设备注册；同步默认关闭，`enabled()` 需同时有 server_url 与 key。
  - `uuid.lua`（唯一 UUIDv4 生成器）。
  - 配置：`idle_threshold_ms = 60000`、`idle_check_interval_ms = 5000`、`busy_timeout_ms = 1000`、
    `tracking.enabled = false`。
  - 公开 API：`setup()`、`start_tracking()`、`stop_tracking()`。

## 领域索引

| 领域 | 何时读 |
|---|---|
| [`ai-workflow`](./domains/ai-workflow/meta.md) | 关于「AI 在本仓库怎么工作」：记忆维护、版本、提交、验证、资源归属 |
| [`family-contracts`](./domains/family-contracts/meta.md) | 家族契约：共享 SQLite、词表、统计口径、同步协议、导出格式 |

## 已核实的家族事实（摘要，细节见 `domains/family-contracts/`）

- 共享库：`~/.config/code-time-tracker/coding_data.db`（macOS/Linux），本机实测存在，含 3,933 条会话。
- schema 拥有者：JetBrains 插件的 `MigrationManager`；表 `coding_sessions` / `app_user` / `sync_cursor`。
  `session_uuid` 是 `NOT NULL UNIQUE` + 唯一索引。
- 语言词表：服务端与两个客户端各存一份**逐字节相同**的副本（39,845 bytes，sha256 `be7de602…8ea04`），
  归一化只影响展示；Neovim filetype 覆盖率实测 269/840，缺口在
  `.omp/requirements/language-vocabulary-neovim/requirement.md`（不提交）。
- 统计口径：全程无时区 `LocalDateTime`，ISO 周一为周起点，范围查询用半开区间；merged 与 raw 两套语义。
- 同步端点：`/api/v1/sync/pull`、`/api/v1/sync/push`、`/api/v1/devices`、`/api/v1/auth/api-keys`、
  `/api/v1/users/me`。

---

## [2026-12-21] M1 存储层 + M2 采集交付

- **做了什么**：
  - **M1（PR #1 → master `f47fd82`，版本 0.2.0）**：`storage/` 七个模块、词表逐字节副本 + `storage/language.lua`
    服务端归一镜像、`make vocabulary`、测试模式守卫（`CTT_TEST_MODE=1` 解析到每进程临时路径并拒绝共享库路径）、
    `scripts/gate.sh` 在 `make test` 前后比对共享库大小/mtime；修复 `make vocabulary` 的 sha256 回退不可达；
    补 `check_schema` 与库不可加载的失败路径测试。
  - **M2（PR #2 → master `97cbc01`，版本 0.3.0）**：`tracking/events.lua`、`tracking/session.lua`、
    `tracking/init.lua`、`uuid.lua`；配置 `idle_threshold_ms` 改为 60000 并新增 `idle_check_interval_ms`
    与 `tracking.enabled`；公开 `start_tracking`/`stop_tracking`；退出 flush；空 filetype 也保留会话。
  - 独立 reviewer 在四个阶段（1、1-fix、2a、2b）各给出 CHANGES REQUESTED → 修复 → scoped re-review APPROVE；
    两个 master 交付 PR 各由独立 PR reviewer 复核后合并。
- **为什么**：按主计划逐阶段交付；每个阶段都有证据（测试 RED→GREEN、关键行为在真实 Neovim 复现、门禁输出）。
- **踩过的坑（已写入规则）**：
  - 监控时钟（`vim.uv.now()`）不能当墙钟格式化 → 会话状态必须带墙钟锚点；
  - `INSERT OR IGNORE` 会静默吞掉 NOT NULL 违规 → 写前校验 + 写后回读区分重复与跳过；
  - 隐私扫描用 look-around 必须加 `--pcre2`，否则 `rg` 退出 2 被吞掉导致扫描形同虚设；
  - 退出 Neovim 不 flush 会丢会话 → 必须注册 `VimLeavePre` 调 `tracking.stop()`。
- **待办线索**：
  - M5 UI（状态栏组件 + `:CodeTimeTracker` 汇总 + 真实 Neovim 14 项表面清单验收）+ 发布准备。

## [2026-12-21] M3 本地统计 + M4 同步交付

- **做了什么**：
  - **M3（PR #3 → master `6edf2da`，版本 0.4.0）**：`stats/{period,aggregate,language_display,init}.lua` +
    `tests/fixtures/{sessions,expected_stats}.json`；merged/raw 双语义、ISO 周一、四时段桶、
    墙钟轴、仓库自带 oracle；Neovim 展示映射 23 条（目标均为词表 canonical 名）。
  - **M4（PR #4 → master `ab703f3`，版本 0.5.0）**：`credentials.lua` + `sync/{http,device,client,conflict,errors,time,init}.lua`；
    0600 密钥 + 前缀脱敏；curl 可注入 seam；500/批 push；游标 pull + `replayFromChangeId`；冲突优先级；
    两种错误体；设备注册；同步默认关闭。
  - 门禁假阳性修复：共享库 stat 比对改为测试期沙箱 HOME（用户 IDE 会并发写共享库）。
  - 各阶段独立 reviewer CHANGES REQUESTED → 修复 → scoped re-review APPROVE；PR reviewer 复核后 rebase 合并。
- **踩过的坑（已写入规则）**：
  - 默认窗口把 `summary.total/month/year` 与 `streaks.max` 截断成「本周」——summary/streaks 必须加载全历史；
  - 同步时间解析必须接受家族三种 `ISO_LOCAL_DATE_TIME` 形式，否则 push 会静默卡死；
  - pull 必须带 `replayFromChangeId`，否则 apply 失败会永久丢页；
  - 拉取行不得把安装 id 写进 `owner_user_id`（那是服务端账号 id）；
  - 同步回合要先注册设备。

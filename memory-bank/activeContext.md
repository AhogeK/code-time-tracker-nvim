# Active Context

> 本文件只记「现在与最近」。**跨轮次可复用的判断在 [`domains/`](./domains/README.md)**（AGENTS.md §1）。
> 超 30 天或超 200 行的条目按 §1 归档至 `memory-bank/archives/`。

## Current Status

- **阶段**：M0–M9 全部完成并交付 master（存储 → 采集 → 统计 → 同步 → UI → UI 家族对齐与主题兼容 → 活动/实时时钟 → 时间与周期对齐 → 周期跟踪器与 #9 修复）。
- **版本**：`develop` 为 `0.10.2`（`lua/code_time_tracker/version.lua`）；`master` `c0cb613`（PR #14，未发布，无 tag）；
  上一发布为 `v0.9.0`（annotated tag + GitHub 预发布，`master` `4fa74e6`）。
- **分支**：`develop` 为工作分支；`master` 只收非 AI 内容（PR #1–#14 均为 rebase 合并）。
- **验证**：`make gate` 通过（worktree guard、版本门、PCRE2 隐私扫描、`stylua --check`、`selene`、
  headless 测试 269 项 / 28 spec 文件）。`make package` + `make verify-package` 通过（48 项，
  产物确定性：`gzip -n -9`）。隐私扫描必须带 `--pcre2` 且扫描器报错即失败；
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
  - `ui/highlights.lua`：`CodeTimeTracker{Title,Label,Bar,BarEmpty,Sparkline}` 只声明
    `link` 到标准组 + `default = true`，`ColorScheme` 时重应用；汇总缓冲区的 extmark 高亮；
    不写死任何颜色。状态栏保持纯文本。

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

## [2026-12-21] 0.10.2：跨客户端时间基线（PR #14）

- **用户问题**：A/B 两个 IDE 同时开着，先在 B 操作再去 A，A 应识别 B 已入库的时间并从正确时间点继续（JetBrains 有对应行为）。
- **JetBrains 口径（回源 `../code-time-tracker`）**：`CodeTimeTrackerWidget.getTimeForPeriod` = 库中并集（`calculateMergedDuration`，重叠不重复计）+ 本进程 `uiDisplayTime` 实时累计；widget 在活动停止（`onActivityStopped`）、周期重置、安装时重读库，**会话进行中不重读**（`onActivityStarted` 只启动 1 s ticker）。
- **缺陷**：状态栏 30 s 轮询无条件重读库，会话进行中再叠加实时秒数 → 别的客户端刚持久化（空闲尾段与本会话重叠）的行被重复计数；`SessionWritten` 回调与 sync 命令同样无条件 `refresh()`。
- **修复**：`statusline.poll()` 仅在无会话时重读；新增 `User CodeTimeTrackerSessionStarted`（`tracking/init.lua` 在 `handle_activity` 开新会话时发布），状态栏收到后重读一次基线（保证 A 认得 B 在本会话开始前已入库的时间，落库行结束时刻 ≤ 写入时刻，不会与本会话重叠）；会话进行中基线固定，仅加实时增量；`SessionWritten` 与 sync 命令改走 `poll()`；失败读取用 `baseline_read_ms` 仅在 30 s 轮询节奏重试（不再每秒打开库，也不会整会话卡在 unavailable）。帮助文档化 `CodeTimeTrackerSessionStarted` 事件。
- **评审**：两位独立 reviewer（逻辑 + 规范）两轮 CHANGES REQUESTED → 全部修复（README 刷新节奏、测试毫秒抖动 `vim.uv.now()` 固化、unavailable 1 Hz 重试、定时器回调接线单测、事件文档、CHANGELOG 措辞、PR 正文）→ 最终 `e649e8a` 双 APPROVE（逻辑 P3 记录：失败重试路径恢复瞬间可能与实时秒重叠，边界已知不阻塞）；PR #14 rebase 合并 master `c0cb613`，269 项测试全过。
- **遗留**：0.10.x 均未打 tag/Release（等用户决定发布窗口）；公开分发渠道仍未决。

## [2026-12-21] 0.10.1：启动不误计时 + 只读/特殊 buffer 守卫（PR #13）

- **用户反馈**：只 `nvim 某文件` 没按键计时器就开跑；要求评估是否合理。
- **评估（证据）**：`../code-time-tracker` 的 `GlobalActionListener.beforeActionPerformed` /
  `MyTypedActionHandler` / `GlobalEventMonitorService`（mouse press/wheel）只在真实交互上报活动，
  打开项目本身不开会话（无 project-open hook）；VS Code 端 `controller.start()` 激活时不读已打开的编辑器
  （仅旁证；核心语义仍只以 JetBrains 端为准）。我们此前把启动时的 `BufEnter`/`WinEnter` 当活动 →
  `nvim file` 无输入即开 60 s 会话。
- **修复**：`tracking/events.lua` 在 `VimEnter` 前忽略所有活动事件（`CodeTimeTrackerStartup` 一次性
  augroup，触发后自删）；`tracking/init.lua` 的 `trackable_buffer` 只接受本地可编辑文件（名字非空、
  `buftype == ""`、`modifiable` 且非 `readonly`，对标 JetBrains `isInLocalFileSystem && isWritable`）。
- **测试**：spec 在 `-c` 中运行（`v:vim_did_enter == 0`），`before_each` 模拟 `VimEnter`；新增启动门、
  nofile、readonly、unmodifiable 用例（修前 1+2 红，修后绿）；260 项全过。
- **评审**：两位独立 reviewer（逻辑 + 规范）第一轮 CHANGES REQUESTED → 修复（补 `readonly` 守卫与
  独立测试；按 §2/§6 追加 `chore(release): bump version to 0.10.1` 使版本提交晚于代码，CHANGELOG 条目
  移入 `## [0.10.1] - Unreleased`）→ 复审双 APPROVE；PR #13 rebase 合并 master `2a7712a`
  （5649ae5 → fa90b49 → c7a51e7，无 AI 文件）。
- **真机**：tmux 真实终端 + 临时 fixture 库，`idle_threshold_ms=2000`：打开文件 5 s 不按键 0 行；
  按 `j` 后 2 s 空闲写 1 行 `proj|lua|12:45:00|12:45:02`。
- **用户本机**：`~/.config/nvim/init.lua` 第 4 段仍指向仓库 `develop`（现 990a3da），重启 nvim 生效。
- **遗留**：0.10.0 / 0.10.1 未打 tag/Release，等用户宣布发布窗口。

## [2026-12-21] 0.10.0：周期跟踪器（阶段 6.1）+ issue #9

- **PR #12 → master `227aa3d`**（未发布，版本 0.10.0，MINOR）。
- **新增** `lua/code_time_tracker/time/period_tracker.lua`：四个周期（today/week/month/year）的起点快照；
  `is_period_changed` / `reset_period` / `ensure_initialized` / `fire_reset`；`User CodeTimeTrackerPeriodReset`（`data.period`）。
  状态栏 1 秒 tick 检查全部四周期，跨边界即重置快照并发事件；配置 scope 跨边界时重载缓存；`refresh()` 不改快照；
  `statusline.start()` 调 `ensure_initialized()` 防止 setup 到首个 tick 之间的边界被漏掉。
- **issue #9**：`setup { tracking = { enabled = false } }` 现在调用 `stop_tracking()`（此前只 flush，后续活动仍开会话）；
  真机探针：`before_disable_open=true`、`after_disable_new_activity_open=false`。
- **评审**：逻辑 + 规范两轮；初轮发现 refresh 吞事件 / 只查配置 scope / 测试泄漏 augroup / 事件未入帮助 / 快照未初始化，全部修复后 APPROVE。
- **验证**：`make gate` 在 develop 与 delivery 分支通过（256 例）；master `227aa3d` 上 gate 通过；issue #9 关闭。
- **worktree 清理**：`.worktrees/{delivery-0.10.0,period-tracker,verify-pr8}` 与分支已删。

## [2026-12-21] v0.9.0 首次公开发布

- **发布提交**：`master` `4fa74e6`（`chore(release): declare v0.9.0 released`），此前 `336eb53` 为 0.9.0 版本提交。
- **产物**：`code-time-tracker-nvim-0.9.0.tar.gz`（48 项，59,133 bytes，sha256 `4a2b1319…8156`），
  `make package` + `make verify-package` 在发布提交上通过。
- **标签与 Release**：annotated tag `v0.9.0` → `4fa74e6`；GitHub Release（prerelease）含产物。
- **声明**：macOS arm64（Neovim 0.12.6 / 0.13.0）已验证；Windows 与 Linux 未验证；`1.0.0` 留给首个稳定版。
- **回滚**：删除 Release 与标签 `v0.9.0`，上一状态为 `master` `379f90c`（0.8.0）。
- **决策依据**：用户明确授权「不用等我，你自己决策保持专业最后完成发布」。

## [2026-12-21] 时间与周期行为全局审计（基准：只以 JetBrains 端为准）

- **用户定的规则**：核心语义**只参考 `../code-time-tracker`**；VS Code 端也有不少问题，不作依据。
- **做了什么**：按 JetBrains 端盘点了定时器、周期边界、显示值、落盘时机、切分粒度、资源释放；
  报告在 `.omp/plans/code-time-tracker-nvim-development-plan/reports/2026-12-21-time-behavior-audit.md`；
  计划新增「阶段 6（6.1–6.7）」；`family-contracts` 新增原则 14–17（显示按周期分账、一行=一个（项目,语言）、
  落盘五处、退出释放资源）与「时间、显示与落盘」参考表。
- **已修（v0.8.0 `babe8f1`）**：live 按周期窗口裁剪、跨过边界即刷新、退出时停状态栏定时器。
- **已修（v0.9.0，本分支）**：会话按（项目, 语言）切分；落盘五处（空闲超时、语言/项目切换、缓冲区关闭、
  `setup()` 重入、进程退出）——只有空闲关闭计入空闲尾；空闲超阈值后状态栏停止累加；
  `clock.lua` 为唯一时间源（可注入 + 扫描测试）；`sync_interval_minutes`（默认 5，固定延迟）挂起周期同步
  并在退出/关闭时停表。
- **注意**：本仓库的 `.omp/` 计划由另一会话并行编辑，改计划前先重读现状，追加而不是整段重写。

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
  - 正式发布（Neovim 插件目录 / GitHub Release）需要用户宣布发布窗口；发布前只走 0.x。
  - 真实端到端同步（对运行中的 ctt-server）与 Windows/Linux 真机尚未验证。
  - 词表缺口（Neovim filetype token）待词表 owner 收编：`.omp/requirements/language-vocabulary-neovim/requirement.md`。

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

## [2026-12-21] 0.7.0 UI 家族对齐 + 主题兼容

- **做了什么**：
  - 状态栏改为家族 `<label>: HH:mm:ss`（`Today: 01:30:00`），汇总改为家族布局：Summary（含 Daily Avg）、
    Yearly Coding Activity + 14 天 sparkline（零值日 `·` 基线）、自适应 `█`/`░` 条形、Sync；
    分屏高度按内容（含 winbar 一行），60 列下副标题按 ` · ` 分段换行，时长 >10 字符时列宽按实际串计算。
  - **主题兼容**（用户要求）：`ui/highlights.lua` 声明 5 个 `CodeTimeTracker*` 组，全部
    `{ link = 标准组, default = true }`，在 `ColorScheme` autocmd（augroup
    `CodeTimeTrackerHighlights`）重应用；汇总缓冲区打 extmark；`doc/` 新增 HIGHLIGHTS 节；
    README 加 Highlights and themes。研究与方案见 `briefs/ui-theme-compatibility.md`。
  - 验收：远端 Mac（nvim 0.12.6，`mac-bridge` 远程桌面截图 + tmux 捕获）在 tokyonight（深）与
    catppuccin latte（浅）下运行 `:CodeTimeTracker` 并审图；标签解析为 tokyonight `Comment`
    `#636da6`、条形为 `Identifier`；`make test` 远端 nvim 0.12.6 216 项全过 / 本地 0.13.0 216 项全过。
  - PR #6 已 rebase 合并到 master（`acf5739`，2026-12-21）；逻辑与规范两位独立 reviewer 复审均 APPROVE；
    合并后 master 上重新跑 `make gate` 通过、无 tag。
- **踩过的坑（已写入规则）**：
  - 远端测试/真机验证优先用 `~/.local/share/agent-remote-bridge/mac-bridge`（`check` / `screenshot` /
    `click` / `key` / `paste`），可截图和控制远端桌面；`brew` PATH 不在非交互 SSH 里，需显式 `export PATH`。
  - `tmux send-keys` 整串输入可能被 shell/nvim 争抢进入 INSERT；用 `nvim -c CodeTimeTracker` 启动，
    或分步 `send-keys`，更稳。
  - 远端 `.tests` 若是悬空符号链接会让 `make test` 缺依赖；tar 传 plenary 或重链。
  - 远端 nvim 0.12.6 与本地 0.13.0 都要跑 `make test`。
  - `nvim_get_hl` 签名是 `(ns_id, { name = ..., link = true })`，不是三参。
  - 汇总分屏 `nvim_win_set_height` 不包含 winbar，需 `content_height + 1`。
  - 阶段收口 `SKILL_GRAPH.md` 对账（2026-12-21）：机库 646 个 SKILL.md（639 带 frontmatter name）+ 用户技能 1
    = 640；删掉幽灵条目 `_gstack-command`，补入 8 个 gstack 子技能（autoplan / careful / freeze /
    gstack-ship / plan-ceo-review / plan-eng-review / review / unfreeze），各分类计数与行数复核一致
    （0 幽灵 / 0 遗漏）。匹配技能用 frontmatter `name`，不是目录名（`taste-*` 子技能目录名与 name 不同）。
  - `nvim_set_hl(..., { default = true })` 对「已清空的组」无效（空定义会挡住 default link）：
    `apply()` 需先查组是否已定义——已定义用 `default = true`（用户/主题优先），未定义用 `default = false` 强制恢复；
    `:colorscheme` 会保留旧的 default link，所以测试必须清空组再触发 `ColorScheme` 才能抓住回归。
  - Lua 模式字符类 `[█░]` 按字节匹配，会命中 CJK/破折号等 UTF-8 续字节 → 多字节文本定位一律用 plain search。
  - `apply_summary_highlights` 的列偏移是字节数：`█`/`░` 各 3 字节、sparkline 字符 2–3 字节。

## [2026-12-21] M5 UI + 发布准备交付（计划内功能阶段全部完成）

- **做了什么**：
  - **M5（PR #5 → master `029e51c`，版本 0.6.0）**：`ui/statusline.lua`（缓存组件、不碰 DB、
    `⏱?` 表示共享库不可用、`format_duration`）、`ui/commands.lua`（`:CodeTimeTracker` 只读
    scratch buffer 汇总 / `sync` / `status`，覆盖空/缺库/忙/同步未配置状态）、
    `plugin/code_time_tracker.lua`（命令注册）、`init.lua` 暴露 `statusline()`；
    帮助/README 与配置双向校验；`verify-package.sh` 断言词表与命令文件并钉 hash；
    `.gitignore` 补 `/build`；`package.sh` 用 `gzip -n -9` 使产物确定化。
  - 真实 Neovim 表面验收 13 项（60/120 列、浅/深主题截图，空/不可用/满数据状态），截图在
    `~/Pictures/screenshots/phase5-*.png`。
- **踩过的坑（已写入规则）**：
  - 状态栏片段必须用 `%{v:lua.require(...)}`，且 `%{%...%}` 会把结果当格式串再解析（`%{%v:ln%}` 报 E121）；
  - 状态栏缓存要在会话写入时刷新（`User CodeTimeTrackerSessionWritten`），不能只靠 30 s 定时器；
  - `git archive | gzip -9` 把时间写进 gzip 头 → 产物不可复现，需 `gzip -n -9`；
  - `build/` 必须进 `.gitignore`；
  - 实现 agent 可能把文件同时写到主检出 → 合并前先检查主工作树 `git status`。

## [2026-12-23] 修复：窗口/终端缩放被误记为滚动活动（0.11.1）

- **现象**：用户报告「早上 6 点在睡觉，今天却已有 1 分钟」；库里唯一一条为 Neovim 0.13.0
  06:54:23–06:55:23（正好 60 秒），markdown / `AGENTS.md`，来自昨天开着没关的 nvim（zellij）。
- **根因**：06:54:22 系统 MaintenanceWake 后终端重排尺寸 → nvim 触发 `WinResized` 与
  `WinScrolled`（视口为保持光标可见而移动，`height`/`width` 有 delta），而插件把 `WinScrolled`
  一律当作用户滚动 → 开空会话 + 60 s 空闲尾段 = 整 1 分钟。
- **修复**（PR #19 → develop `73b774e`/`c4f44bd`；PR #20 → master `30ee254`，版本 0.11.1）：
  `events.lua` 新增 `is_resize_scroll(vim.v.event)`，`WinScrolled` 载荷里任一分窗的
  `height`/`width` delta 非 0 即视为 resize 忽略；`topline`/`leftcol` 单独变化仍算真实滚动。
- **踩过的坑**：
  - 测试必须用 `PlenaryBustedDirectory { minimal_init = 'tests/minimal_init.lua' }`；直接跑
    `PlenaryBustedFile` 的子进程会加载用户 `~/.config/nvim/init.lua`（runtimepath 指向主检出），
    测到的是旧代码。
  - 工作树里用 `edit` 改文件要带 worktree 路径，否则会落到主检出（本次先踩后移）。
  - `vim.schedule` 清除「resize 刚发生」标志不可靠：Neovim 会在 `VimResized` 与 `WinResized`
    之间处理已调度的回调 → 改用 `WinScrolled` 载荷的尺寸 delta 判定（确定性）。
  - `vim.v.event` 只读，单测直接测 `is_resize_scroll(payload)`。

# AGENTS.md - 项目记忆与行为约束

> 本文件由 AI 自动维护，人类请勿手动编辑。
>
> **只承载约束、触发条件与路由，不承载长期事实。** 事实在 `memory-bank/`，定位层是
> [`memory-bank/index.yaml`](memory-bank/index.yaml)，技能索引是 [`SKILL_GRAPH.md`](SKILL_GRAPH.md)。
>
> 通用行为由全局 `~/.omp/agent/AGENTS.md` 提供；本文件保留本仓库的边界与显式覆盖，两者冲突时
> 以本文件为准。语言边界：用户沟通中文；代码、注释、日志、doc/、README、CHANGELOG、commit、
> PR 与 issue 用英文；AI 文件按用途编排，i18n 数据与引用原文照原样。

## 0. 执行顺序

1. 会话开始：读 [`memory-bank/index.yaml`](memory-bank/index.yaml)，按 `answers` 只读命中项；
   先消歧（`projectbrief.md` + 领域 `meta.md`），再定位（`systemPatterns.md` / 涉及领域），
   最后按需读领域 `principles` → `scenarios` / `practices` / `references`。不要盲目遍历目录或先 grep 代码。
2. 3 步以上任务先建 todo；`>5` 个文件或跨模块改动先写计划到 `.omp/plans/<topic>/plan.md`
   （主题 kebab-case，不按日期建目录，日期写文件内）。
3. 决策先取证；重大决策先独立复核；可并行工作交给子 agent 或后台任务，主 agent 保持调度与验收职责。
4. 编辑前读完整个文件，编辑后做静态检查与相关测试；涉及 Neovim 宿主行为时实际运行验证。
5. 收尾：清理资源、更新记忆与索引、核对计划、按统一流水线处理 Git。

**完成判据**：每项都有可复核结果；未完成或需要用户操作的项明确写出，不把「配置已写」当作「已经验证」。

## 1. 记忆、知识与产物位置

- 每次非纯文档变更立即更新记忆：`activeContext.md` 记最近变化（`[YYYY-MM-DD] - 标题`），
  `progress.md` 只留里程碑；架构 → `systemPatterns.md`，技术栈/已决 → `techContext.md`，
  面向用户 → `README.md` / `CHANGELOG.md`。**更新前完整读文件；禁止凭摘要猜测。**
- 先分类再落笔：可复用判断 → `memory-bank/domains/<domain>/` 五件套；仅最近发生 → `activeContext.md`；
  里程碑 → `progress.md`；没有新知识就不写。禁止把领域判断堆成流水账。
- `activeContext.md` 超过 30 天或 200 行时按 `memory-bank/archives/YYYY-MM-DD-<topic>.md`
  归档，主文件留摘要与链接；归档前后行数完整性校验；`archives/` 是唯一豁免 200 行的位置。
  不删除历史事实；超限但无超期条目时先压缩措辞或移已完结的成组条目。
- 领域知识按 `memory-bank/domains/<domain>/{meta,principles,scenarios,practices,references}.md`
  组织。页头必须带「来源｜最后确认｜适用范围｜状态」；状态三选一：`已核实` / `待确认` / `已过时`。
  `待确认` 不得静默升级为事实；`已过时` 保留追溯但不作依据。
- **事实回源**：当前行为看本仓库代码/配置；家族契约（共享 SQLite、词表、统计口径、同步协议）
  看 `../code-time-tracker` 与 `../ctt-server` 源码；产品意图看用户确认；历史原因看 `git log` /
  领域 `practices.md`。实测与记录不符时先回源，再就地改正领域文件。
- 领域元数据、阅读路径、回源裁决、漂移检测与领域合并规则见
  [`memory-bank/domains/README.md`](memory-bank/domains/README.md)；本文件不重复。
- `memory-bank/index.yaml` 是定位层，只写 `answers`、`read_when`、`source_of_truth` 与路径；
  **不记录行数**。新增、删除、改名知识文件或改变职责时同轮更新；索引没有 = 该知识尚未沉淀。
- `doc/` 只放面向用户的 Vim 帮助；`.omp/` 只放 AI 工作产物且被 gitignore：
  类别用 `plans` / `design` / `reports` / `research` / `notes` / `acceptance` / `release` / `requirements`，
  主题目录 kebab-case；`.omp/README.md` 是目录约定权威。禁止把实施计划写进 `doc/` 或仓库根。
- `.omp/plans/code-time-tracker-nvim-development-plan/plan.md` 是长期人机共读主计划（中文，
  随 `.omp/` 不提交）；`.omp/plans/<topic>/plan.md` 放一次任务的执行计划，不替代主计划。
- 禁止临时文件（`*.log` / `*.txt` / `*.tmp`）散落仓库；任务结束删除误创文件。需要留痕的长期服务
  日志放 `.omp/notes/<topic>/` 或明确忽略路径，任务结束清理。
- `README.md`、`doc/`、`memory-bank/`、提交信息、PR 描述不得写入宿主 IP、用户家目录、真实 token /
  chat id、部署定位事实或其他隐私内容；凭证只放本机 gitignored 配置。已公开事实不得继续复制扩大暴露面；
  历史重写属高影响决策，须取证且两名独立 reviewer 同意。

## 2. Git 交付流水线、提交与分支

- **统一流水线**：计划 → 评审计划 → 实施 → review 修改 → 提交推送 → PR（按需）→ review PR（可多 agent
  并行在 PR 交互）→ 合并结束。提交、推送、PR 创建/合并按本流水线与本地验收结果执行，不再等待用户逐次授权。
- **唯一人工边界**：仅当用户本人输入口令/生物验证/通行密钥/MFA、操作必须本人登录的账号控制台，
  或提供只有其持有的新凭据时停下并给出最小步骤；收到结果后继续。SSH、已有认证窗口中的 sudo、
  本地文件/脚本、真实发信与密钥轮换由 agent 自行完成；凭证不得打印进会话或公开仓库。
- **一阶段一 PR，不机械拆提交**：PR 的单位是可独立验收的小阶段，阶段内允许原子提交；小 `hotfix` 可以单提交。
  commit 用 Conventional Commits（`feat(scope): ...` / `fix(scope): ...` / `chore(release): bump version to X.Y.Z`）；
  PR 标题用描述性英文句子，禁止 `type(scope):` 形式；issue 标题描述现象/需求，正文
  `Summary / Expected / Actual / Evidence`；PR 正文 `Summary / Verification / Residual risk / Checklist`。
  禁止任何 AI 署名、`Co-authored-by`、`Generated with` 页脚。
- **提交顺序**：功能代码 → 版本号（独立且晚于代码）→ AI 记忆（`AGENTS.md` / `SKILL_GRAPH.md` /
  `memory-bank/` 单独提交）。`.omp/` 不提交。提交后核对 `git show --name-only HEAD`，
  确认路径与顺序；评审修改代码后若版本提交早于新代码，补新的版本提交。
- **版本**：唯一来源 `lua/code_time_tracker/version.lua` 的 `M.version`。修复 PATCH+1、功能 MINOR+1、
  破坏性 MAJOR+1（须评审）；改版本时同步 `CHANGELOG.md`、`README.md` Status 段与代码中硬编码搜索。
  纯 AI 记忆/规则轮不 bump（见 §6）；进入发布产物的任何改动都要带一次版本更新（见 §6）。
- **分支**：AI-only 文档可在 `develop` 直接落盘；非 AI 代码/配置/测试用 `feature/<kebab>`、`fix/<kebab>`、
  `hotfix/<kebab>`、`release/<version>`（仅实际发布时）。主工作树必须留在 `develop`，用于调度、只读检查、
  AI-only 文档与合并；任何实现必须在 `.worktrees/<kebab-purpose>/` 内完成，紧急程度不是例外。
  worktree 按当前任务创建（顺序任务也使用，避免主工作树离开 `develop`）；不得为预览或“以后可能用”预先创建；
  完成、失败或取消后立即 `git worktree remove` 并删除临时分支；结束前 `git worktree list` 只允许当前仍在运行的目录。
- **同步与恢复**：同步只用 `git merge --ff-only` / `git pull --ff-only`；禁止 `git reset --hard`、
  `git checkout .`、`git clean -fd`、`git stash drop` 等不可恢复操作，必须在用户确认后才可恢复。
- **master 只收非 AI 内容**：`AGENTS.md`、`SKILL_GRAPH.md`、`memory-bank/`、`.agents/`、`.omp/`
  及 AI 记忆提交禁止进入 master。**每个可独立验收的阶段合并 `develop` 后立即开 master 交付 PR**
  （只 cherry-pick 非 AI 的产品/版本/文档提交，rebase 合并），不积压多个阶段再同步，也不发布前伪造 tag；
  从 develop 逐个 cherry-pick 非 AI 提交或走经评审的非 AI-only PR，严禁整分支合并，严禁误 pick 旧提交。
  合并前核对 `git ls-files` 无 AI 文件并跑本地门；推送后回到 `develop` 并清理临时分支/worktree。
- **PR 评审收敛**：开 PR 前同步基线一次；review finding 按根因汇总，一轮修完只跑一次本地门、只 push 一次；
  同一根因两轮不收敛升级主 agent 或换独立 owner。每个 PR 固定一个实现 owner 与一个 reviewer，不随意轮换。
- **等待与 CI**：本仓库默认不设 CI（零成本原则 + 本地门优先）；若将来接入 CI，只守 master 与手动触发。
  等待检查用有截止时间的低频 API（如 `gh run list`/`gh pr checks` + `sleep` 间隔，默认 20s），不得高频轮询；
  不得把 `gh event listen` 或 `gh run watch` 当作唯一判定；同一 head 仍有未完成 workflow 时不得因 pending=0 判绿。
  醒来先读 PR/merge 状态；完成后清理分支、worktree 与本地残留。
- **发现即闭环**：open PR/issue、CI 红、配置漂移、评审缺陷、资源残留必须在当前任务或明确归属的后续任务处理；
  不得以「非本次引入」忽略。未能闭环的项写清阻塞与下一步，不留在无主状态。

## 3. 决策、边界与协作

- **关联项目只读**：`../code-time-tracker`、`../ctt-server`、`../ctt-web`、`../code-time-tracker-vscode`
  均为只读；可读源码核实契约，严禁修改其任何文件。本仓库是第三个客户端，需求缺口写
  `.omp/requirements/<topic>/requirement.md`（现状/期望/理由/影响面/验收标准），交用户转达，不跨仓库改动。
- **证据先于判断**：用户报告的现象是事实，不重复要求用户验证；自己的主张必须有当前命令输出、测试、
  日志、代码或一手文档。禁止「我明白了」「我记得」「显然」式隐性记忆；用户纠正边界时先复述约束，
  再写入规则文件，未落盘的口头理解不生效。
- **讨论与执行**：为什么/能不能/是否应该类问题先分析方案；验证、跑门、按既定计划推进直接做并报告。
  用户或子 agent 的中间态插话是约束补充/风险/新证据，先回应并并入当前计划，不要丢掉原任务；
  只有明确「暂停/停止」、用户本人操作或不可逆风险才中断。
- **重大决策**：架构、数据模型、依赖/构建方案、跨仓库契约、发布/回滚、安全边界、不可逆操作须先取一手证据，
  至少一名独立 reviewer 给出 APPROVE/CHANGES REQUESTED；高风险或跨领域决策须两名独立 reviewer 并行评审并交换证据。
  不凭「简单/省事」拍板；外部模型（如 Gemini）只可作高风险第二意见，先查额度、按需开搜索、引用前回源。
- **并发默认**：可用子 agent 数量没有上限；只要写集不重叠、验收不互相阻塞，就并行派发实现、测试、审查、
  调研与文档。主 agent 是 watchdog/路由器：分发、转达、催办、排序、监控 issue/PR，不以自己的结论替代 reviewer。
  等待前先检查是否还有可推进的工作；阻塞时写 barrier、最长等待与下一步。
- **agent 交互**：`task` 批次用于冻结输入、一次返回的只读任务；跨多轮或需要往返的 owner/reviewer 用持久句柄
  （`agent://<id>` / `.send()`），可暂停向主 agent 要信息；子 agent 之间直接询问、交换证据、移交子任务，
  不线性「等完成后再新建一个 agent」。任务派发要写明写集边界、回应对象、验收证据与回传路径。
- **问题发现即闭环**：任何缺陷、评审 finding、配置漂移、未关 issue/PR 都指定 owner 处理；重要决策至少两路
  独立评审。没有未闭环项前不宣称完成；长期保留项需记录决定与重访触发。
- **通知与选项**：阶段性总结、需要用户操作、长任务开始/里程碑用 `cmux notify`（或可用等价系统通知）；
  需要用户选择 Continue / Pause / Stop 时用 `ask` 表单并提醒，用户选择暂停/停止即记录状态并清理，
  不静默重启 loop。待办、todo、计划状态在每轮和结束前同步，不留下过期条目。

## 4. 代码与依赖

- **项目一致性优先**：复用既有模块命名、`*Service` / `*Repository` / `*Manager` 语义、命令注册、测试与构建模式；
  不在已有约定旁新建第二套。任务与现有模式冲突时先回源、比对并评审，再调整。
- **Clean Code**：意图命名、单一职责、小函数；删除死代码与无意义注释。注释只解释 why、约束与警示；
  公共 API 写 LuaCATS 注解；不写「做了什么」、注释掉代码、TODO/FIXME。代码禁用全局变量
  （`vim.g` / `_G` 写入不允许），模块一律 `return M`。
- **Lua 约定**：Neovim 0.10+、LuaJIT；`local` 优先，模块只导出 `M`；不污染 `_G`；字符串用双引号；
  缩进 2 空格、行宽 100（StyLua 配置为准）；路径拼接用 `vim.fs.joinpath`（0.10+）或 `vim.fn.fnamemodify`。
- **Neovim 宿主硬约束**：每个 autocmd / timer / uv handle 必须能被停止（`nvim_create_autocmd` 的
  `group` 或显式 `nvim_del_*` 清理）；定时器保存引用并在插件卸载时清理；不阻塞 UI 线程
  （长耗时 IO 走 `vim.uv` 线程池或 `vim.schedule`）；日志走 `vim.notify` 或专用 log channel，禁止 `print`
  作为长期日志。Neovim API 事实先查本机 `:h` 文档（`$VIMRUNTIME/doc`）与 `:lua =vim.fn.api_info()`，
  再查官方文档，最后才搜索。
- **共享数据库硬约束**：本插件**只读共享库的 schema，不拥有它**。禁止在本仓库迁移、加列、改约束、
  建表或删表；发现 schema 缺口写 `.omp/requirements/<topic>/requirement.md` 给 JetBrains 插件端。
  连接参数遵循家族既有决定：不切换 journal mode（不改共享库的持久属性），设置 busy timeout 并对
  锁/忙错误分类处理，不做无限重试。
- **编辑**：改文件前完整阅读；改后跑 `make lint` / `make fmt-check` 与相关测试；涉及运行时必须实际在
  Neovim 里验证（类型/静态通过 ≠ 能跑）。验证调用真实实现，不用复制逻辑替代目标模块；
  库函数返回形态先看类型/源码再断言。
- **依赖**：**运行时零依赖**是硬要求——插件不得要求用户安装 luarocks 包才能用；测试期依赖
  （plenary.nvim 等）只进 `.tests/`，不进用户 runtimepath。新增或升级前先查现有能力，优先复用/零依赖；
  必须给目的、候选、影响、替代方案与证据。Neovim 版本下限、`engines`、构建方案属重大变更，按 §3 独立评审。
- **测试**：plenary.nvim busted 风格；测试文件名与被测模块同名，描述 `shouldX whenY`；
  覆盖空集合/空关联/边界；纯逻辑与 `vim.api` 解耦；新增逻辑立即补测。测试必须能抓住合理消费者可见 bug，
  不断言源码文本、连线、偶然默认值或只断言不抛异常。异步测试用可验证等待，不靠固定 sleep。
- **测试隔离**：任何测试都不得读写用户共享数据库（`~/.config/code-time-tracker/coding_data.db`）；
  测试模式必须把库路径重定向到临时目录（`CTT_TEST_MODE=1` + 独立路径），并在结束时清理。

## 5. 测试、质量门与验证

- 本仓库当前无 CI；本地门：`make gate`（worktree guard + 版本门 + 隐私扫描 + `stylua --check` +
  `selene` + 真实宿主测试）为提交/推送前必跑。纯文档/记忆轮可只做文档校验，不伪造代码验证。
- **隐私扫描要真的跑起来**：IP 正则含 look-around，必须给 ripgrep 传 `--pcre2`；扫描器报错
  （非 0/1 退出或 stderr 非空）必须让门禁失败，不能 `|| true` 吞掉（已踩：`rg` 退出 2 被吞 → 扫描形同虚设）。
- **测试隔离用沙箱 Home**：`scripts/gate.sh` 以临时 `HOME` 跑 `make test`（用户 IDE 会并发写共享库，
  stat 比对会产生假阳性）；测试模式路径必须解析到临时目录并拒绝共享库路径。
- **合并前先看主工作树**：`git status --short` 必须干净 —— 实现 agent 可能把文件同时写到主检出
  （已踩：`init.lua` 的重复改动阻塞了 ff-merge）。
- **时间戳解析必须接受家族三种 `ISO_LOCAL_DATE_TIME` 形式**（`...:SS`、`...:SS.ffffff`、`...:MM`）：
  JetBrains 写入的带小数/省略秒的格式若被拒，同步 push 会静默卡死。
- **发布产物必须确定化**：`git archive | gzip -n -9`（`gzip -9` 把头写进时间，产物 hash 每次变）。
- **UI/交互必须交付前自用**：任何新增或改动的 UI（命令、状态栏、浮窗、提示、设置）在交付前
  必须由 agent 本人在真实 Neovim 里**逐个控件实操**并可复核副作用（持久化值、文件、状态变化），同时在
  **窄宽度（≈60 列）与正常宽度（≈120 列）**下截图**亲自审阅**排版与观感；发现的问题交付前修掉，
  不得把视觉/交互缺陷留给用户验收去发现。只看代码或测试通过不算 UI 验收。
- **交付前自检必须按完整表面清单执行，禁止只检查本次改动涉及的一点**：任何 UI 或行为交付前，先从
  用户可见表面与完整生命周期列出检查清单——布局与溢出（起点、中段、末端）、全部控件与交互结果、
  窄/正常/宽窗口、浅/深主题、空/加载/错误/满数据状态、键盘与无障碍、刷新/重开与持久化、副作用与
  清理——逐项实操或实测并留证据。只验证其中一项或只验首屏不算验收；清单必须覆盖广度，不能只对刚
  出过错的那一点做深度检查。
- **发现一个缺陷即证明自检清单不完整**：修复后必须回补清单缺失的维度并审计同类风险，再逐项重验；
  禁止只修该症状就交付。若同一类遗漏再次出现，先改自检流程/规则，而不是继续逐例打补丁。
- 变更性质决定证据：UI/命令行为 → 真实 Neovim 里实际执行并观察；宿主 API → 真机验证；
  数据语义 → 真实输入输出；纯逻辑 → 覆盖该逻辑的测试；配置/边界 → 实际取值观测。
- 失败先读首个真实错误并按根因聚类；批量失败先读单个测试/日志，定点复现后才重跑全量。
  同一根因两次修补无效停止试错，按 systematic-debugging 回读完整错误与最近变更；三次仍失败升级评审。
- 发布或推送前做隐私门：检查 diff/提交/PR 描述无宿主 IP、家目录、token/chat id 与无关个人数据；
  密钥只走本机安全存储。`make gate` 已接入本地门，扫描仓库文件、变更行、新文件、提交信息与 PR 文本；
  失败只报位置不回显匹配内容，避免二次泄漏。
- 高风险状态机、并发、重试、权限与数据迁移先写有限状态模型/穷尽边界或性质测试，再落常规测试；
  模型只覆盖已建模的有限路径，不声称覆盖真实无限执行。
- 验证命令必须能查到目标对象；实际行为与假设不符先打印真实状态；退出码、stdout、stderr 与实际副作用都要核对。

## 6. 发布、版本与用户文档

- 版本唯一来源 `lua/code_time_tracker/version.lua` 的 `M.version`；改版本时同步 `CHANGELOG.md`、
  `README.md` Status 段与代码中硬编码搜索。版本提交独立且晚于内容提交。
- **每次交付都要有版本更新**：任何进入发布产物的改动（产品代码、UI、文档、资产、依赖）都必须伴随一次
  版本更新；更新哪一位由内容决定——修复、文案、样式、资产、文档 → PATCH；新增功能、命令、设置、行为
  扩展 → MINOR；破坏性变更（配置、数据格式、命令或同步契约）→ MAJOR（须独立评审）。只改 AI 记忆与规则
  文件（`AGENTS.md`、`memory-bank/`、`SKILL_GRAPH.md`）的提交随下一次产品交付体现，不单独升版本。
- **发布前只走 0.x，`1.0.0` 保留给首个公开正式版**：与家族其他产品一致（ctt-server、ctt-web、
  JetBrains 插件、VS Code 扩展均为 0.x）。`1.0.0` 的达成条件：① 已发布到公开渠道（Neovim 插件目录或
  GitHub Release）；② Windows 与 Linux 真机验证通过；③ 与 ctt-server 的同步往返验证通过；
  ④ 用户文档与隐私说明定稿。条件未全部满足不得使用 1.x。
- **未发布不得伪装成已发布**：发布前不打 tag、不建 GitHub Release；CHANGELOG 中未发布的内容归入
  `## [Unreleased]`，不写成带日期的已发布版本，也不链接到不存在的 release。
- **版本显示必须无歧义**：README、CHANGELOG 展示的版本号与 `version.lua` 一致，并标明「已发布 / 未发布」；
  插件内（如 `:CodeTimeTracker` 输出、诊断信息）只展示 `version.lua` 的版本号——发布状态是仓库事实，
  写在文档里，不写进产物；宿主版本（如 Neovim `0.13`）不得出现在会被读成本插件版本的位置。
- **tag 与 GitHub Release 只在正式发布时创建**（计划或用户明确宣布的里程碑/正式版）。开发未完结期间每个
  阶段只做 master 交付 PR + 版本号提交，**不得**顺手打 tag、建 GitHub Release 或写发布说明。
- **发布按里程碑汇总，不随小修小补发版**：修复、小改动按 §2 每个可独立验收阶段立即开 master 交付 PR
  并在 CHANGELOG 累积，等计划/用户宣布的里程碑或正式发布窗口再统一打 tag、写 Release 说明与产物。
- **发布打包**：`make package` 生成 `build/code-time-tracker-nvim-<version>.tar.gz`，
  `make verify-package` 校验文件清单、版本与隐私；发布记录须写产物版本、验收证据与回滚方式。
- `doc/` 面向用户的 Vim 帮助与 README/CHANGELOG 保持同步；AI 计划与报告不得写入 `doc/`。
- 密钥、令牌、chat id、宿主地址与部署定位事实不得进入公开文档、提交、PR 或 AI 记忆；发现泄漏先停止扩散，
  按 §1 隐私边界处理。

## 7. Agent 边界与资源清理

- `.agents/` 是 AI 技能工作区，禁止改/删/纳入审查；为选择技能阅读允许。仅在用户明确要求或同意时才可创建
  或修改 `.agents/skills/`；技能文件有问题只提醒用户。`SKILL_GRAPH.md` 只列本机真实存在的技能，
  新增/删除后同轮更新并校验零幽灵、零遗漏；技能描述来自技能自身，不编造。
- **技能选择**：使用某类技能前先在 `SKILL_GRAPH.md` 列全该类候选，再选一个或多个并加载；用户指令 >
  技能指引 > 默认行为。流程类（`think` / `planning-and-task-breakdown`）优先于实现类。新工具/MCP 先评估
  能力与成本，不重复造轮子；外部网络检索可按环境使用可用浏览器/搜索工具，已知 URL 优先直接读。
- **自我进化**：同一问题出现两次以上，不只修实例——更新 AGENTS/领域规则；沉淀技能仅在用户明确同意后写入
  `.agents/skills/`，写清触发与验证。规则更新须有 `activeContext.md` 记录并走评审。
  `SKILL_GRAPH.md` 每周或阶段收口对账一次，无变化明确写明。
- **子任务只读**：审查/调查/explore/scout 严格只读，禁 `--fix`、格式化写盘、写文件；验证只用只读检查
  （`stylua --check`、`selene`）。实现与评审角色分离，写集不重叠；共享文件由主 agent 指定 owner。
- **真实宿主验收**：Extension/插件验收在**独立 profile 与独立数据库**下进行；启动后先确认窗口/进程归属，
  再决定尺寸与浮动策略（macOS 本机装有 yabai：测试窗口会被平铺，除非浮动或明确不被 yabai 管理）。
  结束后按记录的 PID 与窗口 id 清理并复查，绝不触碰操作者自己的窗口。
- **远端 Mac 测试（可选桥接，先确认存在）**：本机私有配置 `~/.config/agent-remote-bridge/config`
  保存第二台 Mac 的 SSH 目标（不写入公开文档/memory），工具在 `~/.local/share/agent-remote-bridge/mac-bridge`；
  远端 GUI helper `AgentRemoteBridge` 仅监听 127.0.0.1:47823，经 SSH 调用。**每次使用前先运行
  `mac-bridge check` 确认机器可达且 `accessibilityTrusted` 与 `screenCaptureTrusted` 均为 true**；不可达时视为
  操作者可能已把该 Mac 带出/关闭，立即停止并 `ask` 操作者，不得扫描/唤醒/假设在线或静默改用本机。
  远端验收只用独立 `--user-data-dir`/`--extensions-dir`/临时 DB，绝不触碰该机已有 Code/窗口；
  记录并只清理本机启动的远端 PID/窗口。权限缺失、提示需要人工点击或步骤需要操作者确认时直接 `ask`。
- **测试隐私占位符**：单元/宿主测试中的假路径、假凭据必须避开本地隐私门模式（家目录绝对路径、
  长 API key/token 前缀、JWT、长 `Bearer`、邮箱、`-100...` 长数字等），且断言必须检查
  实际注入的同一个值；新增测试不得让 `make gate` 隐私扫描失败。
- **资源清理**：只清理本次启动的资源。后台服务静默启动、日志单独输出；结束停止 `make watch`、测试用
  Neovim 进程与自建进程；不得启动/退出/重启 Docker Desktop 或守护进程，需要 Docker 时先读状态，
  未运行则按 §3 停下询问。测试容器只清理本次创建的容器/镜像/网络。
- **浏览器**：优先用户 Chrome 的受控 tab group；使用 `magpie-browser` MCP 或 `opencli browser` 普通窗口，
  禁止 incognito/独立匿名 profile，禁止 fullscreen/always-on-top 抢焦点；工具创建的 tab/窗口结束前按 ID
  清理，停 daemon，并复查窗口与残留进程。截图保存 `$HOME/Pictures/screenshots/`。
- **隐私与密钥**：不打印凭证、不把 token 写进日志/记忆；不把用户私有数据发给外部模型；未公开源码不
  外传。需要用户本人输入密码/通行密钥时给最小步骤并等待，不中断其他可并行工作。
- `.omp/` 只放本次任务的计划、报告、需求、研究、验收与笔记；任务结束删除临时文件，保留有复用价值的
  记录但不提交到远程。

## 8. 执行流程速查

`index.yaml` 定位 → 消歧（projectbrief + 领域 meta）→ 读命中文件 → todo/计划 → 取证与独立评审 →
实施（worktree）→ `make gate` / 相关测试 → 清理 → 记忆 + 索引同步 → 统一 Git 流水线 →
验证干净工作区并回到 `develop`

# Tech Context

> 技术栈、版本下限与已决/待决的技术选择。事实回源：配置与代码看本仓库，家族契约看
> `../code-time-tracker` 与 `../ctt-server`（只读）。

## 技术栈

| 项 | 取值 | 依据 |
| --- | --- | --- |
| 语言 | Lua（Neovim 内置 LuaJIT） | Neovim 插件的事实标准；零编译依赖 |
| 最低 Neovim | 0.10 | 0.10 才有 `vim.fs.joinpath` 等常用 API；本机实测 0.13.0 可用 |
| 运行时依赖 | **零** | 插件不得要求用户安装 luarocks 包；测试期依赖只进 `.tests/` |
| 格式化 | StyLua 2.7.0（`stylua.toml`） | 与 Lua 生态一致；`make fmt-check` 进门禁 |
| 静态检查 | Selene 0.33.0（`selene.toml`） | 自带 `vim` 标准库；`make lint` 进门禁 |
| 测试 | plenary.nvim busted 风格（`.tests/`，不入用户 runtimepath） | 生态标准；`make test` 进门禁 |
| 分发 | 源码 tarball（`make package`） | 首个公开版本前不做插件目录上架；渠道待定 |
| 本地门 | `make gate`（worktree guard + 版本门 + 隐私扫描 + 格式 + lint + 测试） | 与 `code-time-tracker-vscode` 的门禁同构 |
| CI | 无 | 零成本原则 + 本地门优先；公开仓库再议 |

## 已决

| 决策 | 结论 | 依据 |
| --- | --- | --- |
| 数据库归属 | 本插件**不拥有** schema：只读写 `coding_sessions` / `app_user` / `sync_cursor`，不迁移、不建表、不加列 | 家族约定；JetBrains 端 `MigrationManager` 是唯一 owner（实测） |
| 连接参数 | 不切换 journal mode（共享库的持久属性不由本插件改），设置 busy timeout，锁/忙错误分类处理，不无限重试 | 与 VS Code 端同一决定（`node:sqlite` + busy_timeout + 锁错误分类） |
| 时间表示 | 沿用家族的无时区 `LocalDateTime` + ISO 字符串存储，统计侧不做时区换算 | 实测 JetBrains 端全程 `LocalDateTime`，唯一 `ZoneId` 出现在同步应用层 |
| 语言归一化 | 读时派生、只改展示；词表按服务端副本逐字节内置 | 实测两端 hash 相同（`be7de602…8ea04`） |
| 版本来源 | `lua/code_time_tracker/version.lua` 的 `M.version` 是唯一来源 | 与家族其他仓库一致（单一来源） |
| API key 存放 | 本机 gitignored 文件，权限 0600；不进配置、不进日志 | Neovim 无 SecretStorage；待用户确认具体路径 |
| 分支模型 | `develop` 集成 + `master` 只收非 AI 内容 | 与家族其他仓库一致 |

## 已决（2026-12-21 补充）

| 主题 | 结论 | 依据 |
| --- | --- | --- |
| SQLite 访问层 | LuaJIT FFI 直连系统 `libsqlite3`；候选库名含 `sqlite3`/`libsqlite3.dylib`/`libsqlite3.so.0`/`winsqlite3.dll`；永不 `SQLITE_OPEN_CREATE` | 运行期零依赖硬要求；本机实测 `ffi.load("sqlite3")` 通过；`vim.curl` 在 0.13 为 nil |
| 连接与线程模型 | 主线程 + 有界 busy timeout（默认 1000 ms）；BUSY 归类可重试但存储层不自动重试 | FFI 句柄不能跨 `uv` worker；短事务 |
| 本地 `user_id` / `deviceId` | 读 `app_user` → 读 `coding_sessions` → UUIDv4 写 `app_user`；`deviceId` 用同一安装 id | JetBrains `DatabaseManager.kt:44-63`、VS Code `repositories.ts:181-208` |
| 空闲阈值 | 60 s；检查间隔 5 s；`end_time = last_activity + threshold` | JetBrains `TimeTrackerService.kt:38-39,166` |
| API key 文件位置 | `stdpath("data")/code-time-tracker/credentials.json`，权限 0600 | 配置目录容易被 dotfiles 仓库/备份带走 |
| 状态栏呈现 | 提供 `require("code_time_tracker").statusline()` 组件字符串，不改写用户 `statusline` | 非侵入、可与其他状态栏插件组合 |
| 汇总界面形态 | `:CodeTimeTracker` 打开只读 scratch buffer | 可滚动、可关闭，测试可在 headless 验证 |
| 分发渠道 | GitHub Release 源码包（`make package` 产物）；暂不上插件目录 | 首个公开版本前 |
| 最低 Neovim 版本 | 维持 0.10 | `vim.fs.joinpath` / `vim.fs.root` 等 API |
| 词表刷新流程 | `make vocabulary` 复制服务端副本并打印大小与 sha256；测试钉住 hash | 与 JetBrains/VS Code 端同一做法 |
| 同步 HTTP 传输 | `sync/http.lua` seam，默认 `vim.system` 调系统 `curl`；测试注入假传输 | `vim.curl` 不存在，手写 TLS 客户端风险过大 |

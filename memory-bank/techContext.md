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

## 待决（需要用户裁决或一手证据）

| 主题 | 问题 | 阻塞在哪 |
| --- | --- | --- |
| API key 文件位置 | 用 `stdpath("data")/code-time-tracker/credentials.json`（0600）还是 `stdpath("config")`？前者随缓存清理，后者随配置备份 | 用户偏好；影响安全说明与文档 |
| 状态栏呈现 | 直接内嵌时间字符串，还是提供 `statusline()` 组件让用户自行拼装？ | 用户偏好；影响 UI 阶段 |
| 汇总界面形态 | 命令输出纯文本表格，还是写入 scratch buffer？ | 用户偏好；影响 UI 阶段 |
| 分发渠道 | GitHub Release 源码包、Neovim 插件目录，还是 luarocks？ | 首个公开版本前决定 |
| 最低 Neovim 版本 | 0.10 是否过严（是否要支持 0.9） | 用户设备矩阵；影响 `vim.fs` 等 API 用法 |
| 词表刷新流程 | 服务端升版本时，本仓库副本如何同步与校验 | 与 JetBrains 端保持同一做法（测试钉住 hash） |

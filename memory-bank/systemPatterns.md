# System Patterns

> 架构分层、模块边界与数据流。与 `techContext.md` 的区别：那里记「用什么」，这里记「怎么组织」。

## 分层

```text
lua/code_time_tracker/
├── init.lua       入口：setup()、配置合并、对外 API
├── config.lua     配置默认值（唯一来源）
├── version.lua    版本号（唯一来源）
├── storage/       共享库访问：连接、语句、会话读写（计划阶段 1 建立）
├── tracking/      活动 → 会话（计划阶段 2 建立）
├── stats/         本地聚合（计划阶段 3 建立）
├── sync/          push/pull（计划阶段 4 建立）
└── ui/            状态栏、命令、帮助（计划阶段 5 建立）
```

- 每个目录是**领域**，不是技术分层；跨领域调用只经由 `init.lua` 暴露的 API。
- 领域之间禁止反向依赖：`stats` 不写库，`tracking` 不算统计，`sync` 不改会话语义。
- 家族契约（词表、表结构、导出格式）集中在 `storage/` 或独立的 `contract/` 资源里，
  **只读**地来自 JetBrains 端 / 服务端，复制后以测试钉住 hash。

## 数据流（计划阶段 1–3 建立后成立）

```mermaid
flowchart LR
  A[Neovim 事件] --> B[tracking: 活动与空闲]
  B -->|会话行| C[storage: 写入 coding_sessions]
  C --> D[(共享 SQLite)]
  D -->|只读查询| E[stats: 聚合]
  E --> F[ui: 状态栏 / 命令]
  D -->|待推送行| G[sync: push]
  H[ctt-server] -->|pull 快照| G
  G --> D
```

- 写入只经 `storage`；统计只读 `storage`；同步只经 `storage` 读写。
- 同步是**唯一**的跨机器通道，且默认关闭。

## 并发与资源约束

- Neovim 是单线程事件循环：任何 SQLite 调用都必须是**短事务**；长查询不得阻塞 UI 线程，
  必要时用 `vim.uv` 线程池或 `vim.schedule` 回到主线程。
- 定时器（空闲检查、状态栏刷新）必须保存句柄并在插件卸载时清理。
- 共享库可能被 JetBrains 插件同时写：写入采用短事务 + busy timeout，忙错误按类别处理，
  不做无限重试、不做 WAL 切换。

## 测试结构

- `tests/` 与 `lua/code_time_tracker/` 同名镜像：`tests/<module>/<name>_spec.lua`。
- 测试一律在 `CTT_TEST_MODE=1` 下运行，数据库路径指向临时目录，绝不碰用户共享库。
- 纯逻辑（聚合、词表归一、冲突裁决）与 `vim.api` 解耦，便于 headless 运行。

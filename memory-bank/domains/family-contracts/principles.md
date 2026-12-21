# family-contracts — 原则

来源｜`../code-time-tracker` 与 `../ctt-server` 源码（只读回源）＋本机共享库实测
最后确认｜2026-12-21
适用范围｜存储 / 采集 / 统计 / 同步 / 导入导出
状态｜已核实

## 1. 共享库只读不拥有

共享库的 schema 由 JetBrains 插件的 `MigrationManager` 独占管理。本插件**不建表、不迁移、
不加列、不改约束**。发现缺口时写 `.omp/requirements/<topic>/requirement.md`，交插件端处理。
（依据：`code-time-tracker/src/main/kotlin/.../database/MigrationManager.kt:7`；家族约定）

## 2. 不改变共享库的持久属性

不切换 journal mode（WAL 是数据库级持久属性，由 owner 决定），连接时设置 busy timeout，
把「库被占用」当正常业务状态分类处理，不做无限重试。
（依据：JetBrains 端全仓无 `PRAGMA journal_mode`/`busy_timeout`；VS Code 端同样不切 WAL，
改用 `node:sqlite` 的 busy_timeout + 锁错误分类）

## 3. 写入只经一层

所有对 `coding_sessions` 的写入收敛到 `storage` 模块；统计只读；同步只经 `storage` 读写。
任何领域模块直接写 SQL 都是越界。

## 4. 存储原始值，展示才归一

`language` 永远存客户端原样上报的值（Neovim 的 `vim.filetype` / `vim.bo.filetype`），
规范名在读取聚合时用词表派生。服务端同样如此（写入路径存原值，读取路径归一）。
（依据：`ctt-server/.../sync/service/SyncPushService.java:408`、`stats/service/StatsCalculator.java:472`）

## 5. 时间语义分两层

- 本地与导出：无时区 `LocalDateTime`，ISO 字符串，周一为周起点，范围查询用半开区间
  `start_time < end AND end_time > start`。
- 同步边界：协议用 `Instant`（ISO-8601 带时区）；本地 `LocalDateTime` 在推送时转 `Instant`，
  拉取回来再转回本地 `LocalDateTime`。统计侧不做任何时区换算。

## 6. 统计口径照 JetBrains 插件

合并区间（merged）与累加（raw accumulation）两种语义按维度区分：总量、热力图、连续天数、
时段分布、星期×小时用合并；语言、项目、小时分布、星期分布用累加。
（依据：`ctt-server/.../stats/service/StatsCalculator.java:36-44` 与 JetBrains 端 `StatsRepository` 同构）

## 7. 同步是唯一跨机器通道，默认关闭

没有配置 `server_url` 与 API key 时，插件不产生任何网络请求。本地数据不出机器。

## 8. 客户端身份要显式声明

请求带 `X-Device-ID`、`X-Device-Name`、`X-Platform`、`X-IDE-Name`、`X-IDE-Version`、
`X-App-Version`；会话行里的 `ide_name` 记录**产生该会话的 IDE**（Neovim 侧写 `Neovim`，
版本取 `vim.version()`），不是推送它的设备。
（依据：`ctt-server/.../common/context/ClientHeaderConstants.java:19-33`）

## 9. 词表副本必须可验证

内置词表是服务端的逐字节副本，用测试钉住 sha256
`be7de60211d7604b68a70bcb399b8252f5d4a51576a88100f995fb9a43a8ea04`（39,845 bytes）。
服务端升级词表时，先在服务端发布，再同步本仓库副本并更新 hash 断言。

## 10. API key 只在本机

API key（`cttak_<8位前缀>_<32位密钥>`）只写入本机权限 0600 的文件，不进配置、不进日志、
不进状态栏；界面只展示前缀。

## 11. 本地用户身份由家族统一解析，不由客户端自造

`coding_sessions.user_id` 是 `NOT NULL`，取值不是客户端自己发明的：家族的解析顺序是
**先读 `app_user` → 再读 `coding_sessions` → 都没有才生成 UUIDv4 并 `INSERT OR IGNORE INTO app_user`**。
`app_user` 因此是**唯一允许写在 `coding_sessions` 之外的表**，且只写本机安装自己的那一行。
`deviceId` 用同一个安装 id，这样 `sync_cursor` 的复合主键 `(user_id, device_id)` 与其他端对齐。
（依据：JetBrains `database/DatabaseManager.kt:44-63`；VS Code `src/storage/repositories.ts:181-208`；
本机实测 `app_user` 只有一行）

## 12. `INSERT OR IGNORE` 会静默吞掉 NOT NULL 违规

`session_uuid` 是 `NOT NULL UNIQUE`，所以家族用 `INSERT OR IGNORE` 做去重——但 SQLite 的
冲突处理算法会**连带跳过 NOT NULL 违规的行**，插入静默成功、行却不存在。
因此写入路径必须：**写前校验必填列非空**（缺列直接报错、什么都不写），
**写后按 `session_uuid` 回读**来区分「重复（已存在）」与「被跳过（失败）」。
把 `changes == 0` 直接当成成功是静默丢数据。
（依据：本机临时库实测；JetBrains 端 `SessionRepository.kt:93-98` 的导入路径同样用 `INSERT OR IGNORE`）

## 13. 语言口径靠共享词表统一，客户端只补「只影响展示」的桥接

三个客户端写入 `language` 的原始值本来就不同（IntelliJ 写 `JAVA`/`Markdown`，
VS Code 写 `markdown`）。统一发生在**读取时**：服务端词表（842 canonical / 489 aliases /
76 nonLanguages，version 2）按「Java 空白集剥离 → 小写 → nonLanguages → canonical/aliases →
未知原样保留」归一，未知值**保持原样**而不是被改写。
每个客户端额外带一张**只影响展示**的本地桥接表，仅在词表判定为 `unknown` 时生效，
且存储值与推送值永不重写——VS Code 端 `src/stats/vscode-language-display.ts` 是这套做法的样板
（当前 3 条），缺口登记在各自的 `.omp/requirements/` 里。
（依据：`ctt-server/.../language/LanguageVocabulary.java:139-154`；
JetBrains `util/LanguageVocabulary.kt:25-26`；VS Code `src/stats/vscode-language-display.ts`）

## 14. 显示值按周期分账，不是「整段会话时长」

家族的状态栏显示 = **数据库值 + 该周期内的实时累计**，而不是「会话开了多久」。
四个周期（today / this week / this month / this year）各自维护「起点快照」与「累计值」；
跨过边界时该周期的累计清零并刷新显示。实时累计只包含**落在当前周期窗口内**的那部分：
会话跨过午夜时，today 只算午夜之后；会话起点早于周期起点时，week/month/year 也不能把整段算进去。
空闲超过阈值后**停止累加**（会话还开着，但用户不在写代码）。
（依据：JetBrains `service/PeriodManager.kt:37-91`、`service/TimeTrackerService.kt:250-262`、
`widget/CodeTimeTrackerWidget.kt:236-244,309-321`）

## 15. 一行 = 一个（项目, 语言）组合

会话在**语言变化**或**项目变化**时必须结束并另开一行；行的 `language` / `project_name`
是该行真正对应的语言与项目，不是会话开始时的值。
（依据：JetBrains `service/TimeTrackerService.kt:121`（语言切换落盘）、
`listeners/ProjectCloseTrackingListener.kt:19`（项目关闭落盘））

## 16. 落盘时机是五处，不是两处

语言/文件切换、空闲超时、手动或设置变更、项目/缓冲区关闭、**进程退出**——五处都要把当前会话写库。
退出那一处最容易被漏：进程退出前必须把未落盘的会话写掉。
（依据：JetBrains `service/TimeTrackerService.kt:121,175,204,304,328`）

## 17. 退出必须释放定时器与自动命令

每个 uv 定时器、autocmd augroup 都要有停止路径，并接到 `VimLeavePre` 或等价的退出钩子上；
否则热重载（`:luafile`）或重复 `setup()` 会留下仍在跑的旧定时器。
（依据：JetBrains `service/TimeTrackerService.kt:326`、`widget/CodeTimeTrackerWidget.kt:352`；
本仓库 `AGENTS.md` §4 硬约束）

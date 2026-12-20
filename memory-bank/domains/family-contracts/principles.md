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

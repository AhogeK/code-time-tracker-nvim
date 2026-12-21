# family-contracts — 事实来源

来源｜`../code-time-tracker`、`../ctt-server` 源码（只读）＋本机共享库实测
最后确认｜2026-12-21
适用范围｜存储 / 采集 / 统计 / 同步 / 导入导出
状态｜已核实

## 共享 SQLite 库

| 项 | 实测值 | 来源 |
| --- | --- | --- |
| 路径（macOS/Linux） | `~/.config/code-time-tracker/coding_data.db` | JetBrains 端 `util/PathUtils.kt:31,62`；本机 `ls` 命中 |
| 路径（Windows） | `%APPDATA%\code-time-tracker\coding_data.db` | 同上 |
| 本机现状 | 文件存在，2,207,744 bytes，3,933 条会话 | 本机实测（2026-12-21） |
| 表 | `coding_sessions`、`app_user`、`sync_cursor` | 本机 `sqlite_master` 实测 |
| `coding_sessions` 列 | `id, session_uuid, user_id, project_name, language, platform, ide_name, start_time, end_time, last_modified, is_deleted, is_synced, synced_at, sync_version, owner_user_id, ide_version` | 本机 `pragma table_info` 实测 |
| `session_uuid` 约束 | `TEXT NOT NULL UNIQUE` + 唯一索引 `idx_session_uuid` | JetBrains `MigrationManager.kt:20,53-56`（`pragma table_info` 不显示 UNIQUE，要看 `pragma index_list`） |
| 其余索引 | `idx_sessions_time_range(is_deleted, start_time, end_time)`、`idx_sessions_min_time(is_deleted, start_time)`、`idx_sessions_sync_state(is_synced, last_modified)` | JetBrains `MigrationManager.kt:58-71` |
| 身份解析顺序 | 读 `app_user` → 读 `coding_sessions` → 生成 UUIDv4 并 `INSERT OR IGNORE INTO app_user` | JetBrains `DatabaseManager.kt:44-63`；VS Code `src/storage/repositories.ts:181-208` |
| `sync_cursor` 列 | `user_id, device_id, last_pulled_change_id, last_push_at, updated_at, last_sync_at`；主键 `(user_id, device_id)` | 本机实测 + JetBrains 端 `database/MigrationManager.kt:93-101` |
| 写入语句（家族端） | `INSERT INTO coding_sessions(session_uuid, user_id, project_name, language, platform, ide_name, ide_version, start_time, end_time, last_modified, is_synced, synced_at, sync_version[, owner_user_id])` | JetBrains 端 `database/SessionRepository.kt:53-56, 249-251` |
| busy_timeout / WAL | 家族两端均未设置 | JetBrains 端全仓 grep 仅命中 `PRAGMA table_info`；VS Code 端决定同样不切 WAL |

## 采集参数（家族参照值）

| 项 | 值 | 来源 |
| --- | --- | --- |
| 空闲阈值 | 60 秒 | JetBrains 端 `service/TimeTrackerService.kt:38` |
| 空闲检查间隔 | 5 秒 | 同上 `:39` |
| 会话结束时间 | `lastActivity + 阈值` | 同上 `checkIdleStatus()` |
| 时间戳格式 | `ISO_LOCAL_DATE_TIME` 字符串 | JetBrains 端 `database/SessionRepository.kt:18` |

## 语言词表

| 项 | 实测值 | 来源 |
| --- | --- | --- |
| 文件 | `src/main/resources/language/vocabulary.json` | 服务端与 JetBrains 端各一份 |
| 大小 | 39,845 bytes | 本机 `wc -c` 实测 |
| sha256 | `be7de60211d7604b68a70bcb399b8252f5d4a51576a88100f995fb9a43a8ea04` | 本机 `shasum -a 256` 实测（两端**完全相同**） |
| 条目 | canonical 842 / aliases 489 / nonLanguages 76，version 2 | `jq` 逐键计数实测（已复核） |
| 归一规则 | `strip().toLowerCase(Locale.ROOT)` 匹配；未命中则原样保留并标 `recognized=false` | `ctt-server/.../language/LanguageVocabulary.java:140-157` |
| Java 空白集 | `\t \n \u000B \f \r \u001C-\u001F \u0020 \u1680 \u2000-\u2006 \u2008-\u200A \u2028 \u2029 \u205F \u3000`（**不含** NBSP / U+2007 / U+FEFF） | `LanguageVocabulary.java:218-220`；VS Code 端逐字镜像 `src/language/language-vocabulary.ts` |
| 词表条目分布 | canonical 842（programming 562 / markup 73 / data 189 / prose 18）、aliases 489、nonLanguages 76、version 2 | `jq` 逐键计数实测（两端 hash 相同的同一份文件） |
| 最长规范名 | 34 字符（`Microsoft Developer Studio Project`），**没有**规范名超过服务端 DTO 的 50 字符上限 | `jq` 实测；50 是服务端 DTO 上限，本地 `language` 列为 TEXT 无长度约束 |
| Neovim 覆盖率 | Neovim 0.13 报告 840 个 filetype，词表只认 **269** 个（缺口如 `cs`→C#、`cl`、`h`/`hpp`、`txt`、`cfg`、`env`、`vimrc`、`ex`/`exs`、`erl`、`hs`、`fs`、`clj`、`tf`、`gql`、`cshtml`） | 本机 `vim.fn.getcompletion("", "filetype")` × 词表索引实测 |
| 客户端展示桥接 | 只在词表判定 `unknown` 时生效；不重写存储值与推送值 | VS Code `src/stats/vscode-language-display.ts`（3 条）+ 其 `.omp/requirements/language-vocabulary-vscode/requirement.md` |
| 归一时机 | 读取/聚合时归一，写入存原值 | `ctt-server/.../sync/service/SyncPushService.java:408`、`stats/service/StatsCalculator.java:472-474` |
| 字段长度上限 | **服务端 DTO** 的 `language` ≤ 50 字符；本地 `coding_sessions.language` 是 `TEXT` 无长度约束 → 超限在**推送边界**截断，本地不截 | `ctt-server/.../sync/dto/SyncSessionDto.java:44-47`；本地 DDL `MigrationManager.kt:26` |

## 同步契约（ctt-server）

| 项 | 值 | 来源 |
| --- | --- | --- |
| 全局前缀 | `/ctt-server`（`server.servlet.context-path`） | `ctt-server/src/main/resources/application.yaml:55-56` |
| 认证头 | `Authorization: Bearer cttak_<8位前缀>_<32位密钥>` | `auth/apikey/crypto/ApiKeyHasher.java:33-76` |
| 作用域 | `READ` / `WRITE` / `SYNC` / `ADMIN`；插件用 `SYNC` | `auth/apikey/enums/ApiKeyScope.java:20-29` |
| 拉取 | `POST /api/v1/sync/pull`，请求 `{deviceId, lastPulledChangeId, replayFromChangeId?}`，响应 `{changes[], nextCursor, hasMore}` | `sync/controller/SyncController.java:47`、`sync/dto/SyncPullRequest.java` |
| 推送 | `POST /api/v1/sync/push`，请求 `{deviceId, sessions[]}`（**≤1000** 条/批），响应 `{nextCursor}` | `sync/dto/SyncPushRequest.java:16-30`、`SyncController.java:285` |
| 会话 DTO | `sessionUuid, projectName(≤255), language(≤50), startTime(Instant), endTime(Instant), clientModifiedAt(Instant), clientVersion, ideName?(≤100), ideVersion?(≤50), deleted` | `sync/dto/SyncSessionDto.java:29-81` |
| 设备注册 | `POST /api/v1/devices`，`{deviceId, deviceName, platform, ideName, ideVersion, appVersion}` | `device/dto/RegisterDeviceRequest.java:26-46` |
| 其他 | `GET /api/v1/devices`、`DELETE /api/v1/devices/{id}`、`GET /api/v1/users/me`、`GET /api/v1/auth/api-keys`（ping） | `device/controller/DeviceController.java`、`AuthController` |
| 客户端身份头 | `X-Device-ID`、`X-Device-Name`、`X-Platform`、`X-IDE-Name`、`X-IDE-Version`、`X-App-Version` | `common/context/ClientHeaderConstants.java:19-33` |
| 冲突裁决 | 删除优先 → 内容相同跳过 → `serverVersion` 大者胜 → `clientVersion` 大者胜 → `clientModifiedAt` 晚者胜 → 保留本地并记冲突 | `sync/service/ConflictResolver.java:63-101` |
| 错误码 | `AUTH_010/011/012/020/025/003`、`RATE_LIMIT_001`、`COMMON_002/003`、`DEVICE_001` | `common/exception/ErrorCode.java` |
| 错误体形状 | 扁平 `ErrorResponse` 与信封 `RestApiResponse{success,message,data,timestamp}` **两种并存**；成功响应统一信封 | `common/response/ErrorResponse.java:39-62`、`RestApiResponse.java:36-59` |
| 限流 | pull 600/60s、push 120/60s、设备注册 10/3600s、stats 60/60s、认证失败 10/60s/IP | 各 controller + `application.yaml` |
| 请求体上限 | 服务端未设限；边缘层 Caddy/nginx 为 4 MiB | `deploy/edge/Caddyfile:54-56`、`deploy/edge/nginx/ctt-server.conf:92` |

## 统计契约（服务端口径，本地参照）

| 项 | 值 | 来源 |
| --- | --- | --- |
| 端点 | `GET /api/v1/stats/{summary,heatmap,streaks,distribution,hourly,hourly-days,week-hour,recent,heatmap-years,heatmap-months,ide-filters,achievements}` | `stats/controller/StatsController.java:62` |
| 时区参数 | `timezoneOffset`（分钟，-720..720，默认 0） | 同上 `:198-199` |
| 维度互斥 | `deviceId` 与 `ideName` 互斥，同传 → 400 `COMMON_003` | `ctt-web/src/lib/api/stats.ts:43-47`、`docs/api-reference.md` |
| 时间语义 | merged：summary/heatmap/streaks/TIME_OF_DAY/week-hour；raw：LANGUAGES/PROJECTS/hourly/weekday | `stats/service/StatsCalculator.java:36-44` |
| 分布枚举 | `LANGUAGES, PROJECTS, TIME_OF_DAY, WEEKDAY, DEVICES, IDES` | `stats/enums/DistributionType.java:4-11` |

## 导入导出格式

| 项 | 值 | 来源 |
| --- | --- | --- |
| 顶层 | `{exportVersion: "1.0", exportTime, totalSessions, sessions[]}` | JetBrains 端 `service/DataExportImportService.kt:35-38` |
| 会话字段 | `sessionUuid, userId, projectName, language, platform, ideName, ideVersion?, startTime, endTime, lastModified` | 同上 `:45-54` |
| 导入校验 | `exportVersion != "1.0"` 拒绝；按 `sessionUuid` 去重；`INSERT OR IGNORE` | 同上 `:130-140`、`database/SessionRepository.kt:99-133` |
| 上限 | 插件端无条数/体积上限（VS Code 端另设 20 MiB / 50,000 条） | JetBrains 端全仓 grep 无上限常量 |

## 时间、显示与落盘（JetBrains 端为基准）

| 项 | 值 | 来源 |
| --- | --- | --- |
| 周期跟踪器 | 四个周期各存「起点快照」；`isPeriodChanged` 重算起点并比较，`resetPeriod` 写回；起点 = today 00:00 / week ISO 周一 00:00 / month 1 日 / year 1 月 1 日 | JetBrains `service/PeriodManager.kt:37-91` |
| 跨天检测 | 不监听任何事件（`TimeListener`/`dayChanged` 全仓 0 命中）；1s ticker + 每分钟门控 → 延迟 ≤ 约 61 秒 | `service/TimeTrackerService.kt:70-77,248-265` |
| 跨天动作 | 该周期内存累计清零 + 广播 `PERIOD_RESET_TOPIC`，状态栏收到后重查库 | `service/TimeTrackerService.kt:250-262`、`widget/CodeTimeTrackerWidget.kt:155-162` |
| 显示值 | 数据库值 + 该周期内存累计 `getUIDisplayTime(period)`；只有 Total 有持久化缓存 | `widget/CodeTimeTrackerWidget.kt:44,309-321` |
| 实时累加条件 | 只在未空闲时按秒加（`idleSeconds <= 60s`） | `widget/CodeTimeTrackerWidget.kt:236-244` |
| 切分粒度 | 一行 = 一个（项目, 语言）组合；语言切换与项目关闭即落盘 | `service/TimeTrackerService.kt:121`、`listeners/ProjectCloseTrackingListener.kt:19` |
| 落盘时机 | 五处：语言切换 / 空闲超时 / 手动或设置变更 / 项目关闭 / 进程退出 | `service/TimeTrackerService.kt:121,175,204,304,328` |
| 会话结束时间 | `lastActivity + 60s`；落盘不按天切分，切分只在查询层 | `service/TimeTrackerService.kt:166`、`database/StatsRepository.kt:160-177` |
| 统计缓存 | 无按天/周/月缓存，热力图与连续天数每次现算；进行中的会话不参与统计 | `database/StatsRepository.kt:123-208` |
| 同步调度 | 固定延迟（默认 5 分钟），与日期边界无关 | `service/sync/SyncScheduler.kt:72-79`、`service/sync/SyncSettingsState.kt:70` |
| 退出释放 | 退出时 `scheduler.shutdown()` + widget `dispose()` | `service/TimeTrackerService.kt:326`、`widget/CodeTimeTrackerWidget.kt:352` |
| JetBrains 端测试缺口 | `TimeTrackerService` / `PeriodManager` / `CodeTimeTrackerWidget` 整类零测试 | `src/test/kotlin` 实测 |

## 尚未用解析器复核的项（待确认）

- 服务端 69 个端点的总数来自逐文件 grep 映射注解，未与运行时 OpenAPI 交叉核对。

## 2026-12-21 新增（已复核）

- 词表条目数 842 / 489 / 76 已用 `jq` 逐键计数复核，与原推算一致。
- `session_uuid` 的 `UNIQUE` 约束与四个索引已从 owner 的 `MigrationManager.kt` 逐行核对。
- 身份解析顺序（`app_user` → `coding_sessions` → 生成 UUIDv4 写 `app_user`）已从两个兄弟端核对。
- Neovim filetype 覆盖率 269/840 已实测，缺口见
  `.omp/requirements/language-vocabulary-neovim/requirement.md`（本仓库 `.omp/`，不提交）。

# family-contracts — 场景

来源｜`../code-time-tracker` 与 `../ctt-server` 源码（只读回源）＋本机共享库实测
最后确认｜2026-12-21
适用范围｜存储 / 采集 / 统计 / 同步 / 导入导出
状态｜已核实

| 场景 | 应该怎么做 |
| --- | --- |
| 共享库不存在（用户还没装 JetBrains 插件） | 只提示「共享库未找到，暂无历史」，**不创建库、不建表**；所有读操作按空集合处理 |
| 共享库存在但 schema 是旧版（缺列） | 读到的行按缺失列的默认值处理；不迁移。需要新列就写需求报告给插件端 |
| 另一个客户端正在写库，写入返回「库被占用」 | 用 busy timeout 等待；超时后按可重试错误分类，退避后有限次重试；仍失败则丢弃本次会话并写日志，不阻塞 UI |
| Neovim 里切换文件 | 会话在切换时按语言/项目切分：结束旧会话、写库、开新会话（沿用 JetBrains 端 `pauseAndPersistSessions` 语义） |
| 用户闲置超过阈值 | 结束当前会话，结束时间取 `lastActivity + 阈值`（与 JetBrains 端一致：阈值 60 秒、检查间隔 5 秒） |
| 语言名不在词表里 | 原样保留并标记未识别；不写回库、不改存储值 |
| 统计窗口跨越夏令时切换 | 一律用本地无时区时间，不做时区换算（与家族两端一致） |
| 推送时本地时间需要转协议格式 | 本地 `LocalDateTime` → 按本地时区转 `Instant`（ISO-8601 带 Z）；拉取回来的 `Instant` → 转回本地 `LocalDateTime` 再落库 |
| 服务端返回 401 `AUTH_010`（key 无效） | 停止本轮同步，提示重新绑定 key；不重试、不回退到明文 key |
| 服务端返回 403 `AUTH_020`（缺 SYNC 作用域） | 明确告诉用户「这个 key 没有同步权限」，提示在 ctt-web 申请带 SYNC 作用域的 key |
| 服务端返回 429 `RATE_LIMIT_001` | 读 `Retry-After` 后退避；不做高频重试 |
| 服务端返回 404 `COMMON_002`（设备不存在） | 重新注册设备后重试一次（自愈），再失败则停在本轮 |
| 推送批次超过 1000 条 | 分批推送（家族端批量 500/批；服务端硬上限 1000/批） |
| 拉取结果 `hasMore=true` | 用响应的 `nextCursor` 继续拉，直到 `hasMore=false`；**不要**用请求里声明的游标跳变更 |
| 导入他人导出的 JSON | 校验 `exportVersion == "1.0"`，否则拒绝；按 `sessionUuid` 去重后写入 |
| 导出当前历史 | 与 JetBrains 端同结构：`exportVersion`/`exportTime`/`totalSessions`/`sessions[]`（字段见 references） |

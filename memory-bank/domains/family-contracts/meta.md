# family-contracts — 家族契约

来源｜`../code-time-tracker`（JetBrains 插件）源码、`../ctt-server` 源码、本机共享库实测
最后确认｜2026-12-21
适用范围｜存储、统计、同步、导入导出四个方向的实现
状态｜已核实

## 这个领域覆盖什么

Neovim 客户端必须与家族其余部分保持一致的**契约**：共享 SQLite 库的 schema 归属、会话行的
字段与时间语义、语言归一化的词表、统计口径、同步协议与端点、导入导出格式。

## 权威来源

| 契约 | 权威方 | 备注 |
| --- | --- | --- |
| SQLite schema | JetBrains 插件（`MigrationManager`） | 本仓库只读，不得迁移/建表/加列 |
| 语言词表 | ctt-server（`src/main/resources/language/vocabulary.json`） | 客户端内置**逐字节副本** |
| 统计口径 | ctt-server（`StatsCalculator`）为裁决者；JetBrains 插件是本地参照 | 本地统计以 JetBrains 端实现为准 |
| 同步协议 | ctt-server（`/api/v1/sync/*`） | 契约以服务端源码为准 |
| 导出格式 | JetBrains 插件（`DataExportImportService`） | 版本号 `1.0` |

## 三条最容易踩的线

1. **时间**——本地库里是无时区 `LocalDateTime` 字符串；同步协议里是 `Instant`（ISO-8601 带时区）。
   两边转换只在同步边界发生，统计侧永远不做时区换算。
2. **语言**——存储永远是客户端原样上报的值，规范名只在读的时候派生；不要在写入前归一化。
3. **schema**——本插件没有 `MigrationManager`，任何“顺手加一列”的念头都要写成需求报告。

## 何时读

实现存储、统计、同步、导入导出之前，以及修改任何与家族其他客户端交互的字段时。

## 事实回源

本目录只放**结论**；字段清单、端点、错误码、实测值见 [`references.md`](./references.md)。
任何一条与源码不符时，先回源（`../code-time-tracker`、`../ctt-server` 为只读），
再就地改正本文件，并在 `activeContext.md` 留一条纠正记录。

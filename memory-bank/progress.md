# Progress

> 只记里程碑，不记流水账（AGENTS.md §1）。最近发生的事在 `activeContext.md`。

## 里程碑

| 里程碑 | 状态 | 证据 |
| --- | --- | --- |
| M0 项目初始化 | ✅ 完成 (2026-12-21) | 骨架 + `AGENTS.md` + `SKILL_GRAPH.md` + `memory-bank/` + `.omp/` 开发计划；`make gate` 通过；GitHub 仓库已建立 |
| M1 存储层（共享库只读连接 + 会话写入） | ✅ 完成 (2026-12-21) | PR #1 → master `f47fd82`；版本 0.2.0；`storage/` 7 模块 + 词表副本（sha256 `be7de602…`）+ 测试隔离守卫；`make gate` 通过 |
| M2 采集（活动 → 会话 → 落库） | ✅ 完成 (2026-12-21) | PR #2 → master `97cbc01`；版本 0.3.0；`tracking/{events,session,init}` + 退出 flush + 60 s 阈值 + `start_tracking`/`stop_tracking`；`make gate` 通过 |
| M3 本地统计 | ✅ 完成 (2026-12-21) | PR #3 → master `6edf2da`；版本 0.4.0；`stats/{period,aggregate,language_display,init}` + 仓库自带 fixture；merged/raw 双语义；`make gate` 通过 |
| M4 同步（ctt-server push/pull） | ✅ 完成 (2026-12-21) | PR #4 → master `ab703f3`；版本 0.5.0；`credentials` + `sync/{http,device,client,conflict,errors,time,init}`；curl seam、500/批 push、游标 pull + replayFromChangeId、冲突优先级、设备注册；`make gate` 通过 |
| M5 UI（状态栏 + 汇总命令 + 帮助） | ✅ 完成 (2026-12-21) | PR #5 → master `029e51c`；版本 0.6.0；`ui/{init,statusline,commands}` + `plugin/code_time_tracker.lua` + 帮助/README/`verify-package` 校验 + 13 项真实 Neovim 表面验收（截图）；`make gate` / `make package` / `make verify-package` 通过 |
| M6 UI 家族对齐 + 主题兼容（0.7.0） | ✅ 完成 (2026-12-21) | PR #6 → master `acf5739`；版本 0.7.0；状态栏家族文本、汇总 sparkline/条形/分屏自适应、`ui/highlights.lua` 标准组链接 + `ColorScheme` 重应用、UI 插件兼容说明；远端 Mac nvim 0.12.6 真机 tokyonight/catppuccin 截图验收；216 测试 / 26 spec；逻辑 + 规范双评审 APPROVE |

## 阶段顺序说明

阶段按依赖排序：存储 → 采集 → 统计 → 同步 → UI。存储不落地，其余阶段都无法验证；
UI 放最后，避免界面先于数据语义定型。详见
`.omp/plans/code-time-tracker-nvim-development-plan/plan.md`。

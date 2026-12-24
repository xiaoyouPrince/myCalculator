# 计算规则扩展指南

myCalculator 的工时、加班、摘要展示都通过**可插拔计算规则**完成。当前只启用默认规则。App 顶部工具栏的「计算规则」按钮打开当前规则说明；所有日 / 周 / 月 / 年视图、侧边栏汇总和 CSV 导出使用同一套规则。

## 架构概览

```text
WorkCalculationContext (日期 + WorkSchedule)
        ↓
WorkCalculationRule (你实现的规则)
        ↓
WorkMetrics + MonthScheduleSummary
        ↓
WorkCalculationEngine (统一入口，负责聚合)
```

核心文件：

| 文件 | 作用 |
| --- | --- |
| `myCalculator/Calculation/WorkCalculationContext.swift` | 计算输入 |
| `myCalculator/Calculation/WorkCalculationRule.swift` | 规则协议 |
| `myCalculator/Calculation/WorkCalculationEngine.swift` | 统一入口 |
| `myCalculator/Calculation/WorkCalculationRegistry.swift` | 规则注册表 |
| `myCalculator/Calculation/Rules/*.swift` | 各条内置规则 |

## 5 分钟新增一条规则

1. 复制 `myCalculator/Calculation/Rules/LegacyTenHourRule.swift` 为新文件，例如 `DinnerBreakRule.swift`。
2. 修改 `id`、`title`、`summary`。
3. 实现 `metrics(for:)` 和 `daySummary(for:)`。
4. 在 `WorkCalculationRegistry.all` 数组中追加你的规则实例。
5. 用 README 2.2 节的表格做 golden case 对照。

示例骨架：

```swift
struct DinnerBreakRule: WorkCalculationRule {
    let id = "dinner-break-v2"
    let title = "晚饭扣减"
    let summary = "基础休息 1 小时；20:00 后下班再扣 1 小时"

    func metrics(for context: WorkCalculationContext) -> WorkMetrics {
        // 纯函数：只读 context，返回 WorkMetrics
    }

    func daySummary(for context: WorkCalculationContext) -> MonthScheduleSummary {
        guard context.schedule.isWorkLog else {
            return NonWorkLogSummaryBuilder.summary(for: context.schedule)
        }
        let metrics = metrics(for: context)
        // 组装 lines，参考 LegacyTenHourRule
    }
}
```

## 输入输出契约

### WorkCalculationContext

- `date`：记录所属日历日。默认规则按记录类型计算；休息日判定用于录入选项和月视图底色。
- `schedule`：上下班时间与记录类型。

### WorkMetrics 字段

| 字段 | 含义 |
| --- | --- |
| `workMinutes` | 原始工作分钟 |
| `declaredWorkHours` | 工时申报（项目人力，三类上班都算） |
| `overtimeHours` | 加班时长（加班工资账） |
| `effectiveOvertimeHours` | 有效加班（年视图、侧边栏高亮用） |
| `compensatoryLeaveHours` | 调休额度（仅「周末调休」；供以后请假） |

不上班各项为 `0`。

### MonthScheduleSummary

- `lines`：Cell 与详情面板逐行展示的内容。
- `isWorkLog`：是否为工作时间记录（影响月视图颜色）。
- 非工作记录可复用 `NonWorkLogSummaryBuilder.summary(for:)`。

## 聚合约定

`WorkCalculationEngine.aggregateSummary` 对标准四字段求和，用于侧边栏周 / 月汇总：

- `workHours` = 总 `workMinutes / 60`
- `declaredWorkHours`、`overtimeHours`、`effectiveOvertimeHours` 直接累加

年视图只展示 `effectiveOvertimeHours` 月合计。

若未来规则需要额外指标（如调休额度），可先扩展 `WorkMetrics`，再在 Engine 中增加对应聚合方法。

## 测试建议

使用 README「2.2 工时与加班计算规则」表格作为 golden cases。对每条规则至少验证：

- 09:00–18:00 → 申报 8.00，加班 0
- 09:00–20:00 → 申报 9.00，有效加班 1.00
- 09:00–19:54 → 有效加班 0（不足 1 小时门槛）

本地编译：

```bash
xcodebuild \
  -project myCalculator.xcodeproj \
  -scheme myCalculator \
  -configuration Debug \
  -derivedDataPath /tmp/myCalculatorDerived \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## 出勤类型与默认规则（`legacy-ten-hour`）

App Help 菜单「工时计算规则」展示当前规则和完整示例。开发对照也可看 [`attendance-and-overtime-rules.md`](./attendance-and-overtime-rules.md)。

工作日 / 补班：超过 10 小时开始算加班，有效加班满 1 小时起算。  
休息日加班：扣除午休 `12:00-13:00`；晚休在 `17:30-18:30` 与 `18:00-19:00` 中取更有利的一档，只扣 1 小时。  
换调休：不计加班工资，调休额度只扣除午休 `12:00-13:00` 重叠时间。

同一组 `09:00-20:00`（出勤 11h）：

| 类型 | 工时申报 | 加班 | 有效加班 | 调休额度 |
| --- | ---: | ---: | ---: | ---: |
| 正常上班 / 补班 | 9.00 | 1.00 | 1.00 | 0 |
| 休息日加班工资 | 9.00 | 9.00 | 9.00 | 0 |
| 换调休 | 9.00 | 0 | 0 | 10.00 |

休息日加班示例：

| 上下班时间 | 工时申报 | 加班 | 有效加班 |
| --- | ---: | ---: | ---: |
| 07:46-18:00 | 8.23 | 9.23 | 9.00 |
| 07:46-17:50 | 8.07 | 9.07 | 9.00 |
| 09:00-18:00 | 8.00 | 8.00 | 8.00 |
| 09:00-18:30 | 8.50 | 8.00 | 8.00 |
| 09:00-19:00 | 10.00 | 8.00 | 8.00 |
| 10:21-18:26 | 7.08 | 6.65 | 6.50 |
| 14:00-18:00 | 3.00 | 4.00 | 4.00 |

换调休示例：`09:00-18:00` 调休额度 8.00；`09:00-19:00` 调休额度 9.00；`09:00-20:00` 调休额度 10.00；`14:00-18:00` 调休额度 4.00。

### 浏览器扩展

扩展仍固定 `legacy-ten-hour` 算申报小时，极简 JSON 仅 `day` / `startTime` / `endTime`。CSV 含类型与调休额度列；App 侧栏可看周/月调休合计。

## 路线图

| 版本 | 规则 id | 说明 |
| --- | --- | --- |
| 当前默认 | `legacy-ten-hour` | 含三类上班分账逻辑 |
| 后续 | `dinner-break-v2` | 晚饭语义扣减 |
| v2.x | 脚本 / 导出同步 | App 与浏览器扩展共享规则 |

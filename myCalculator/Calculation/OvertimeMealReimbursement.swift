import Foundation

enum OvertimeMealReimbursement {
    static let allowancePerDay = 30

    struct DateRange: Equatable {
        let start: Date
        let end: Date
    }

    /// 默认取“有记录的最近一个月”的月初到月末；没有任何记录时退回当前月。
    static func defaultDateRange(
        schedules: [Date: WorkSchedule],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> DateRange {
        let latestDay = schedules.keys.map { calendar.startOfDay(for: $0) }.max() ?? calendar.startOfDay(for: now)
        return monthRange(containing: latestDay, calendar: calendar)
    }

    static func monthRange(containing date: Date, calendar: Calendar = .current) -> DateRange {
        let day = calendar.startOfDay(for: date)
        let start = calendar.date(from: calendar.dateComponents([.year, .month], from: day)) ?? day
        let nextMonth = calendar.date(byAdding: .month, value: 1, to: start) ?? start
        let end = calendar.date(byAdding: .day, value: -1, to: nextMonth) ?? start
        return DateRange(start: start, end: end)
    }

    private static let lastExportStartKey = "overtimeMealLastExportStart"
    private static let lastExportEndKey = "overtimeMealLastExportEnd"

    /// 读取上一次确认导出的起止日期；从未导出过则返回 nil。
    static func lastExportRange(calendar: Calendar = .current) -> DateRange? {
        let defaults = UserDefaults.standard
        guard
            let startKey = defaults.string(forKey: lastExportStartKey),
            let endKey = defaults.string(forKey: lastExportEndKey),
            let start = date(fromDayKey: startKey, calendar: calendar),
            let end = date(fromDayKey: endKey, calendar: calendar)
        else {
            return nil
        }
        return DateRange(start: min(start, end), end: max(start, end))
    }

    static func saveLastExportRange(start: Date, end: Date, calendar: Calendar = .current) {
        let startDay = calendar.startOfDay(for: min(start, end))
        let endDay = calendar.startOfDay(for: max(start, end))
        let defaults = UserDefaults.standard
        defaults.set(dayKey(for: startDay, calendar: calendar), forKey: lastExportStartKey)
        defaults.set(dayKey(for: endDay, calendar: calendar), forKey: lastExportEndKey)
    }

    static func displayDay(_ date: Date, calendar: Calendar = .current) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy.MM.dd"
        return formatter.string(from: date)
    }

    private static func dayKey(for date: Date, calendar: Calendar) -> String {
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    private static func date(fromDayKey key: String, calendar: Calendar) -> Date? {
        let parts = key.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2])
        else {
            return nil
        }
        return calendar.date(from: DateComponents(year: year, month: month, day: day))
            .map { calendar.startOfDay(for: $0) }
    }

    /// 报销日：正常工作日或法定补班日，当天有加班，且下班时间不早于 21:00。
    static func qualifyingDates(
        schedules: [Date: WorkSchedule],
        start: Date,
        end: Date,
        ruleID: String,
        calendar: Calendar = .current
    ) -> [Date] {
        let startDay = calendar.startOfDay(for: min(start, end))
        let endDay = calendar.startOfDay(for: max(start, end))
        let mealCutoffMinutes = 21 * 60

        return schedules
            .map { (day: calendar.startOfDay(for: $0.key), schedule: $0.value) }
            .filter { $0.day >= startDay && $0.day <= endDay }
            .sorted { $0.day < $1.day }
            .compactMap { entry in
                guard entry.schedule.isWorkLog else { return nil }
                guard !RestDayCalendar.isRestDay(entry.day, calendar: calendar) else { return nil }
                let endMinutes = entry.schedule.endHour * 60 + entry.schedule.endMinute
                guard endMinutes >= mealCutoffMinutes else { return nil }
                let metrics = WorkCalculationEngine.metrics(date: entry.day, schedule: entry.schedule, ruleID: ruleID)
                return metrics.overtimeHours > 0 ? entry.day : nil
            }
    }

    /// 按组内最大天数顺序切分。例如上限 5、共 8 天时，第一组 5 天，第二组 3 天。
    static func groupedDates(_ dates: [Date], maxDaysPerGroup: Int) -> [[Date]] {
        let pageSize = max(1, maxDaysPerGroup)
        guard !dates.isEmpty else {
            return [dates]
        }

        var groups: [[Date]] = []
        var index = 0
        while index < dates.count {
            let nextIndex = min(index + pageSize, dates.count)
            groups.append(Array(dates[index..<nextIndex]))
            index = nextIndex
        }
        return groups
    }

    static func render(groups: [[Date]], calendar: Calendar = .current) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy.MM.dd"

        let totalDays = groups.reduce(0) { $0 + $1.count }
        var lines = [
            "共\(totalDays)天，报销 \(totalDays * allowancePerDay) 元",
            ""
        ]

        for (index, dates) in groups.enumerated() {
            if index > 0 {
                lines.append("")
            }
            lines.append("日期(\(dates.count)天)")
            lines.append(contentsOf: dates.map { formatter.string(from: $0) })
        }
        return lines.joined(separator: "\n")
    }
}

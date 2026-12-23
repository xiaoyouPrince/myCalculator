import Foundation

/// 休息日判定：周六日 + 法定节假日；国务院安排的周末补班日按工作日。
enum RestDayCalendar {
    nonisolated static func isRestDay(_ date: Date, calendar: Calendar = .current) -> Bool {
        let key = dayKey(for: date, calendar: calendar)
        if makeupWorkdays.contains(key) {
            return false
        }
        if publicHolidays.contains(key) {
            return true
        }
        let weekday = calendar.component(.weekday, from: date)
        return weekday == 1 || weekday == 7
    }

    nonisolated private static func dayKey(for date: Date, calendar: Calendar) -> String {
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    /// 国务院放假调休日（含连休中的周末）。
    nonisolated private static let publicHolidays: Set<String> = {
        var days: Set<String> = []
        // 2025
        days.formUnion(range("2025-01-01", "2025-01-01"))
        days.formUnion(range("2025-01-28", "2025-02-04"))
        days.formUnion(range("2025-04-04", "2025-04-06"))
        days.formUnion(range("2025-05-01", "2025-05-05"))
        days.formUnion(range("2025-05-31", "2025-06-02"))
        days.formUnion(range("2025-10-01", "2025-10-08"))
        // 2026
        days.formUnion(range("2026-01-01", "2026-01-03"))
        days.formUnion(range("2026-02-15", "2026-02-23"))
        days.formUnion(range("2026-04-04", "2026-04-06"))
        days.formUnion(range("2026-05-01", "2026-05-05"))
        days.formUnion(range("2026-06-19", "2026-06-21"))
        days.formUnion(range("2026-09-25", "2026-09-27"))
        days.formUnion(range("2026-10-01", "2026-10-07"))
        // 2027
        days.formUnion(range("2027-01-01", "2027-01-03"))
        days.formUnion(range("2027-02-05", "2027-02-13"))
        days.formUnion(range("2027-04-03", "2027-04-05"))
        days.formUnion(range("2027-05-01", "2027-05-05"))
        days.formUnion(range("2027-06-09", "2027-06-09"))
        days.formUnion(range("2027-09-15", "2027-09-15"))
        days.formUnion(range("2027-10-01", "2027-10-07"))
        return days
    }()

    /// 国务院安排的周末上班日。
    nonisolated private static let makeupWorkdays: Set<String> = [
        "2025-01-26", "2025-02-08", "2025-04-27", "2025-09-28", "2025-10-11",
        "2026-01-04", "2026-02-14", "2026-02-28", "2026-05-09", "2026-09-20", "2026-10-10",
        "2027-01-31", "2027-02-14", "2027-05-08", "2027-09-26", "2027-10-09"
    ]

    nonisolated private static func range(_ start: String, _ end: String) -> Set<String> {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        guard var date = formatter.date(from: start), let endDate = formatter.date(from: end) else {
            return []
        }

        var result: Set<String> = []
        let calendar = formatter.calendar!
        while date <= endDate {
            result.insert(formatter.string(from: date))
            guard let next = calendar.date(byAdding: .day, value: 1, to: date) else { break }
            date = next
        }
        return result
    }
}

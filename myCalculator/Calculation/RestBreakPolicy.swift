import Foundation

/// 休息日休息时段。加班工资扣除午休和晚休；换调休只扣除午休。
enum RestBreakPolicy {
    /// 午休 12:00–13:00
    nonisolated static let lunchStartMinutes = 12 * 60
    nonisolated static let lunchEndMinutes = 13 * 60

    /// 晚休两档：17:30–18:30 或 18:00–19:00。只扣 1 小时，并按对用户更有利的一档计算。
    nonisolated static let dinnerEarlyStartMinutes = 17 * 60 + 30
    nonisolated static let dinnerEarlyEndMinutes = 18 * 60 + 30
    nonisolated static let dinnerLateStartMinutes = 18 * 60
    nonisolated static let dinnerLateEndMinutes = 19 * 60

    nonisolated static func restMinutes(startMinutes: Int, endMinutes: Int) -> Int {
        overlapMinutes(startMinutes, endMinutes, lunchStartMinutes, lunchEndMinutes)
            + dinnerRestMinutes(startMinutes: startMinutes, endMinutes: endMinutes)
    }

    /// 两档都完全覆盖时扣满 1 小时；否则取重叠更少、加班更多的那一档。
    nonisolated static func dinnerRestMinutes(startMinutes: Int, endMinutes: Int) -> Int {
        let early = overlapMinutes(startMinutes, endMinutes, dinnerEarlyStartMinutes, dinnerEarlyEndMinutes)
        let late = overlapMinutes(startMinutes, endMinutes, dinnerLateStartMinutes, dinnerLateEndMinutes)
        return min(early, late)
    }

    nonisolated static func payableHours(startMinutes: Int, endMinutes: Int) -> Double {
        let workMinutes = max(0, endMinutes - startMinutes)
        let payableMinutes = max(0, workMinutes - restMinutes(startMinutes: startMinutes, endMinutes: endMinutes))
        return Double(payableMinutes) / 60.0
    }

    nonisolated static func payableHours(for schedule: WorkSchedule) -> Double {
        payableHours(
            startMinutes: schedule.startHour * 60 + schedule.startMinute,
            endMinutes: schedule.endHour * 60 + schedule.endMinute
        )
    }

    /// 换调休额度：出勤只扣除与午休 `12:00–13:00` 重叠的时间。
    nonisolated static func compensatoryHours(startMinutes: Int, endMinutes: Int) -> Double {
        let workMinutes = max(0, endMinutes - startMinutes)
        let lunchMinutes = overlapMinutes(startMinutes, endMinutes, lunchStartMinutes, lunchEndMinutes)
        return Double(max(0, workMinutes - lunchMinutes)) / 60.0
    }

    nonisolated static func compensatoryHours(for schedule: WorkSchedule) -> Double {
        compensatoryHours(
            startMinutes: schedule.startHour * 60 + schedule.startMinute,
            endMinutes: schedule.endHour * 60 + schedule.endMinute
        )
    }

    nonisolated static func effectiveHours(from payableHours: Double) -> Double {
        payableHours < 1.0 ? 0.0 : floor(payableHours * 2.0) / 2.0
    }

    nonisolated private static func overlapMinutes(
        _ startMinutes: Int,
        _ endMinutes: Int,
        _ restStart: Int,
        _ restEnd: Int
    ) -> Int {
        max(0, min(endMinutes, restEnd) - max(startMinutes, restStart))
    }
}

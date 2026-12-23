import SwiftUI

struct DayView: View {
    @Binding var date: Date
    @Binding var daySchedules: [Date: WorkSchedule]
    @Binding var emphasizesEffectiveOvertime: Bool
    @Environment(\.workCalculationRuleID) private var workCalculationRuleID
    @State private var showEditPanel = false
    @State private var showDeleteConfirm = false
    @State private var selectedKind: WorkLogKind = .work
    @State private var workStartTime: Date = DayView.makeTime(hour: 9, minute: 0)
    @State private var workEndTime: Date = DayView.makeTime(hour: 18, minute: 0)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("日视图")
                    .font(.title2.bold())
                Spacer()
                if selectedDaySummary != nil {
                    Button("删除", role: .destructive) {
                        showDeleteConfirm = true
                    }
                }
                Button("编辑") {
                    prepareEditor()
                    showEditPanel = true
                }
                .buttonStyle(.borderedProminent)
            }

            Text(date.formatted(date: .complete, time: .omitted))
                .foregroundStyle(.secondary)
            Divider()

            if let summary = selectedDaySummary {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(summary.lines, id: \.self) { line in
                        WorkSummaryLineText(line: line, emphasizesEffectiveOvertime: emphasizesEffectiveOvertime)
                    }
                }
                .font(.body)
            } else {
                Text("当日暂无记录，点击右上角“编辑”填写。")
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(20)
        .sheet(isPresented: $showEditPanel) {
            WorkTimeInputPanel(
                targetDate: normalizedDay(date),
                selectedKind: $selectedKind,
                workStartTime: $workStartTime,
                workEndTime: $workEndTime,
                onSave: {
                    let key = normalizedDay(date)
                    daySchedules[key] = makeScheduleFromEditor()
                    WorkScheduleStore.save(daySchedules)
                    showEditPanel = false
                },
                onCancel: {
                    showEditPanel = false
                },
                onDelete: daySchedules[normalizedDay(date)] == nil ? nil : {
                    deleteCurrentDay()
                    showEditPanel = false
                }
            )
            .frame(width: 380, height: 320)
        }
        .confirmationDialog("删除当天记录？", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("删除记录", role: .destructive) {
                deleteCurrentDay()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("删除后当天恢复为未记录状态，可重新录入。")
        }
    }

    private func deleteCurrentDay() {
        let key = normalizedDay(date)
        daySchedules.removeValue(forKey: key)
        WorkScheduleStore.save(daySchedules)
    }

    private var selectedDaySummary: MonthScheduleSummary? {
        let key = normalizedDay(date)
        guard let schedule = daySchedules[key] else { return nil }
        return WorkCalculationEngine.daySummary(date: key, schedule: schedule, ruleID: workCalculationRuleID)
    }

    private func prepareEditor() {
        let key = normalizedDay(date)
        if let schedule = daySchedules[key] {
            selectedKind = schedule.kind
            if schedule.isWorkLog {
                workStartTime = DayView.makeTime(hour: schedule.startHour, minute: schedule.startMinute)
                workEndTime = DayView.makeTime(hour: schedule.endHour, minute: schedule.endMinute)
            } else {
                workStartTime = DayView.makeTime(hour: 9, minute: 0)
                workEndTime = DayView.makeTime(hour: 18, minute: 0)
            }
        } else {
            selectedKind = WorkLogKind.defaultKind(for: key)
            workStartTime = DayView.makeTime(hour: 9, minute: 0)
            workEndTime = DayView.makeTime(hour: 18, minute: 0)
        }
    }

    private func normalizedDay(_ input: Date) -> Date {
        Calendar.current.startOfDay(for: input)
    }

    private static func makeTime(hour: Int, minute: Int) -> Date {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components) ?? Date()
    }

    private func makeScheduleFromEditor() -> WorkSchedule {
        if selectedKind.isWorkLog {
            return WorkSchedule(
                startHour: Calendar.current.component(.hour, from: workStartTime),
                startMinute: Calendar.current.component(.minute, from: workStartTime),
                endHour: Calendar.current.component(.hour, from: workEndTime),
                endMinute: Calendar.current.component(.minute, from: workEndTime),
                kind: selectedKind
            )
        }
        return WorkSchedule(kind: .off)
    }
}

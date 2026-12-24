import SwiftUI
import AppKit

struct OvertimeMealExportSheet: View {
    let daySchedules: [Date: WorkSchedule]
    let ruleID: String
    let onClose: () -> Void

    @State private var startDate: Date
    @State private var endDate: Date
    @State private var maxDaysPerGroupText = "5"
    @State private var outputText = ""
    @State private var validationMessage: String?
    @State private var lastExportRange: OvertimeMealReimbursement.DateRange?

    init(daySchedules: [Date: WorkSchedule], ruleID: String, onClose: @escaping () -> Void) {
        self.daySchedules = daySchedules
        self.ruleID = ruleID
        self.onClose = onClose
        let range = OvertimeMealReimbursement.defaultDateRange(schedules: daySchedules)
        _startDate = State(initialValue: range.start)
        _endDate = State(initialValue: range.end)
        _lastExportRange = State(initialValue: OvertimeMealReimbursement.lastExportRange())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("导出加班餐费报销日期")
                .font(.title3.bold())

            Text("仅统计正常工作日和法定补班日：当天有加班且下班不早于 21:00，每天报销 \(OvertimeMealReimbursement.allowancePerDay) 元。")
                .font(.caption)
                .foregroundStyle(.secondary)

            if let lastExportRange {
                Text("上次导出：\(OvertimeMealReimbursement.displayDay(lastExportRange.start)) 至 \(OvertimeMealReimbursement.displayDay(lastExportRange.end))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            DatePicker("开始日期", selection: $startDate, displayedComponents: .date)
            DatePicker("结束日期", selection: $endDate, displayedComponents: .date)

            HStack {
                Text("每组最多天数")
                TextField("5", text: $maxDaysPerGroupText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 80)
                Spacer()
            }

            if let validationMessage {
                Text(validationMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            HStack {
                Button("取消", action: onClose)
                Spacer()
                if !outputText.isEmpty {
                    Button("复制") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(outputText, forType: .string)
                    }
                }
                Button("确认") {
                    generateOutput()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
            }

            Divider()

            Text("报销日期")
                .font(.headline)

            ScrollView {
                Text(outputText.isEmpty ? "确认后将在这里打印报销日期。" : outputText)
                    .font(.body.monospaced())
                    .foregroundStyle(outputText.isEmpty ? .secondary : .primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            .frame(minHeight: 180)
        }
        .padding(20)
        .frame(width: 460, height: 560)
    }

    private func generateOutput() {
        guard let maxDaysPerGroup = Int(maxDaysPerGroupText.trimmingCharacters(in: .whitespacesAndNewlines)), maxDaysPerGroup >= 1 else {
            validationMessage = "每组最多天数请输入大于等于 1 的整数。"
            return
        }

        validationMessage = nil
        OvertimeMealReimbursement.saveLastExportRange(start: startDate, end: endDate)
        lastExportRange = OvertimeMealReimbursement.lastExportRange()
        let dates = OvertimeMealReimbursement.qualifyingDates(
            schedules: daySchedules,
            start: startDate,
            end: endDate,
            ruleID: ruleID
        )
        let groups = OvertimeMealReimbursement.groupedDates(dates, maxDaysPerGroup: maxDaysPerGroup)
        outputText = OvertimeMealReimbursement.render(groups: groups)
    }
}

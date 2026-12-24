import SwiftUI

struct WorkTimeInputPanel: View {
    let targetDate: Date
    @Binding var selectedKind: WorkLogKind
    @Binding var workStartTime: Date
    @Binding var workEndTime: Date
    let onSave: () -> Void
    let onCancel: () -> Void
    var onDelete: (() -> Void)? = nil

    @State private var showStartPicker = false
    @State private var showEndPicker = false
    @State private var showDeleteConfirm = false

    private var dateTitle: String {
        targetDate.formatted(.dateTime.year().month().day().weekday(.abbreviated))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("设置记录")
                .font(.title3.bold())
            Text(dateTitle)
                .foregroundStyle(.secondary)

            Picker("出勤", selection: $selectedKind) {
                ForEach(pickerKinds) { kind in
                    Text(kind.title).tag(kind)
                }
            }
            .pickerStyle(.menu)

            if selectedKind.isWorkLog {
                TimeInputRow(title: "上班时间", value: $workStartTime, isPresented: $showStartPicker)
                TimeInputRow(title: "下班时间", value: $workEndTime, isPresented: $showEndPicker)

                Text(kindHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("不上班：不记录时间与工时（周末和法定节假日默认休息）")
                    .font(.body.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack {
                if onDelete != nil {
                    Button("删除", role: .destructive) {
                        showDeleteConfirm = true
                    }
                }
                Spacer()
                Button("取消", action: onCancel)
                Button("保存", action: onSave)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .confirmationDialog("删除当天记录？", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("删除记录", role: .destructive) {
                onDelete?()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("删除后当天恢复为未记录状态，可重新录入。")
        }
    }

    private var pickerKinds: [WorkLogKind] {
        var kinds = WorkLogKind.pickerCases(for: targetDate)
        // 已有记录若不在当日默认选项里（例如工作日记了加班），仍保留当前选中项以便编辑。
        if !kinds.contains(selectedKind) {
            kinds.insert(selectedKind, at: 0)
        }
        return kinds
    }

    private var kindHint: String {
        switch selectedKind {
        case .work:
            return "工时申报与加班按正常工作日规则统计"
        case .makeupWork:
            return "补班：按正常工作日规则统计（与正常上班相同）"
        case .weekendOvertime:
            return "休息日加班：扣除午休 12:00–13:00；晚休按 17:30–18:30 或 18:00–19:00 中更有利的一档扣；有效加班满 1 小时起算"
        case .weekendCompensatory:
            return "换调休：不计加班工资；调休额度=出勤扣除午休 12:00–13:00 重叠时间"
        case .off:
            return ""
        }
    }
}

struct WorkDetailPanel: View {
    let targetDate: Date
    let kind: WorkLogKind
    let summary: MonthScheduleSummary
    let emphasizesEffectiveOvertime: Bool
    let onEdit: () -> Void
    let onClose: () -> Void
    var onDelete: (() -> Void)? = nil

    @State private var showDeleteConfirm = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("当日详情")
                .font(.title3.bold())
            Text(targetDate.formatted(.dateTime.year().month().day().weekday(.abbreviated)))
                .foregroundStyle(.secondary)
            Text(kind.title)
                .foregroundStyle(.secondary)

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                ForEach(summary.lines, id: \.self) { line in
                    WorkSummaryLineText(
                        line: line,
                        emphasizesEffectiveOvertime: emphasizesEffectiveOvertime
                    )
                }
            }
            .font(.body)

            Spacer()

            HStack {
                Button("关闭", action: onClose)
                Spacer()
                if onDelete != nil {
                    Button("删除", role: .destructive) {
                        showDeleteConfirm = true
                    }
                }
                Button("编辑", action: onEdit)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .confirmationDialog("删除当天记录？", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("删除记录", role: .destructive) {
                onDelete?()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("删除后当天恢复为未记录状态，可重新录入。")
        }
    }
}

struct TimeInputRow: View {
    let title: String
    @Binding var value: Date
    @Binding var isPresented: Bool
    @State private var selectedHour: Int = 0
    @State private var selectedMinute: Int = 0

    private var timeText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: value)
    }

    var body: some View {
        HStack(spacing: 12) {
            Text(title)
                .frame(width: 72, alignment: .leading)

            Button {
                isPresented.toggle()
            } label: {
                HStack {
                    Text(timeText)
                        .monospacedDigit()
                    Spacer()
                    Image(systemName: "clock")
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.gray.opacity(0.35))
                )
            }
            .buttonStyle(.plain)
            .popover(isPresented: $isPresented, arrowEdge: .bottom) {
                VStack(spacing: 12) {
                    HStack(spacing: 8) {
                        Picker("小时", selection: $selectedHour) {
                            ForEach(0..<24, id: \.self) { hour in
                                Text(String(format: "%02d", hour)).tag(hour)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 70)
                        .pickerStyle(.menu)

                        Text(":")
                            .font(.title3.monospacedDigit())

                        Picker("分钟", selection: $selectedMinute) {
                            ForEach(0..<60, id: \.self) { minute in
                                Text(String(format: "%02d", minute)).tag(minute)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 70)
                        .pickerStyle(.menu)
                    }
                    .frame(height: 44)

                    Button("完成") {
                        applySelectedTimeToBinding()
                        isPresented = false
                    }
                    .keyboardShortcut(.defaultAction)
                }
                .padding(12)
                .frame(width: 200)
                .onAppear {
                    syncStateFromBinding()
                }
                .onChange(of: selectedHour) {
                    applySelectedTimeToBinding()
                }
                .onChange(of: selectedMinute) {
                    applySelectedTimeToBinding()
                }
            }
        }
    }

    private func syncStateFromBinding() {
        let calendar = Calendar.current
        selectedHour = calendar.component(.hour, from: value)
        selectedMinute = calendar.component(.minute, from: value)
    }

    private func applySelectedTimeToBinding() {
        let calendar = Calendar.current
        let dayParts = calendar.dateComponents([.year, .month, .day], from: value)
        var components = DateComponents()
        components.year = dayParts.year
        components.month = dayParts.month
        components.day = dayParts.day
        components.hour = selectedHour
        components.minute = selectedMinute
        if let newDate = calendar.date(from: components) {
            value = newDate
        }
    }
}

import SwiftUI

struct CalculationRulesSheet: View {
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("当前计算规则")
                    .font(.title3.bold())
                Spacer()
                Button("关闭", action: onClose)
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 12)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("加班工资和调休额度分开计算。凡上班都先算出勤和工时申报，再按出勤类型分别入账。")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    ruleSection(
                        title: "出勤类型",
                        points: [
                            "工作日、调休补班日：正常上班 / 不上班，默认正常上班。",
                            "周末、法定节假日：补班 / 加班 / 换调休 / 不上班，默认不上班。",
                            "补班按正常工作日规则统计；加班走休息日加班工资；换调休不计加班工资，只记调休额度。"
                        ],
                        examples: [
                            ExampleRow(time: "工作日 09:00-18:00", result: "按正常上班统计"),
                            ExampleRow(time: "周六选择加班", result: "按休息日加班统计"),
                            ExampleRow(time: "周六选择换调休", result: "加班为 0，只记调休额度")
                        ]
                    )

                    ruleSection(
                        title: "出勤与工时申报",
                        points: [
                            "出勤小时 H = 下班时间 − 上班时间。",
                            "H < 10：申报 max(0, H − 1)，扣午饭 1 小时。",
                            "H = 10：申报等于 H，不扣。",
                            "H > 10：申报 max(0, H − 2)，扣午饭和晚饭共 2 小时。",
                            "不上班时，出勤、申报、加班、调休都为 0。"
                        ],
                        examples: [
                            ExampleRow(time: "09:00-18:00", result: "H = 9.00，工时申报 8.00"),
                            ExampleRow(time: "09:00-19:00", result: "H = 10.00，工时申报 10.00"),
                            ExampleRow(time: "09:00-20:00", result: "H = 11.00，工时申报 9.00")
                        ]
                    )

                    ruleSection(
                        title: "正常上班 / 补班",
                        points: [
                            "从工作时间超过 10 小时开始算加班。这 10 小时已包含中午和晚上各 1 小时休息。",
                            "加班时长 = max(0, H − 10)。",
                            "有效加班：不足 1 小时记 0；满 1 小时后按 0.5 小时向下取整。",
                            "调休额度为 0。"
                        ],
                        examples: [
                            ExampleRow(time: "09:00-18:00", result: "申报 8.00，加班 0.00，有效加班 0.00"),
                            ExampleRow(time: "09:00-20:00", result: "申报 9.00，加班 1.00，有效加班 1.00"),
                            ExampleRow(time: "09:00-20:56", result: "申报 9.93，加班 1.93，有效加班 1.50"),
                            ExampleRow(time: "09:00-21:00", result: "申报 10.00，加班 2.00，有效加班 2.00")
                        ]
                    )

                    ruleSection(
                        title: "休息日加班",
                        points: [
                            "出勤扣除午休、晚休后，剩余时间全部计入加班。",
                            "午休 12:00-13:00，与上下班重叠的时间不计入加班。",
                            "晚休为 17:30-18:30 或 18:00-19:00，只扣 1 小时；按重叠更少、对用户更有利的一档计算。",
                            "有效加班同样满 1 小时起算，再按 0.5 小时向下取整。",
                            "工时申报仍按上面的公共规则，与加班账分开。"
                        ],
                        examples: [
                            ExampleRow(time: "09:00-18:00", result: "扣午休 1.00，加班 8.00，有效加班 8.00"),
                            ExampleRow(time: "09:00-19:00", result: "扣午休 + 晚休 2.00，加班 8.00，有效加班 8.00"),
                            ExampleRow(time: "07:46-18:00", result: "扣午休 1.00，晚休取 18:00 档重叠 0，加班 9.23，有效加班 9.00"),
                            ExampleRow(time: "14:00-18:00", result: "未经过休息时段，加班 4.00，有效加班 4.00")
                        ]
                    )

                    ruleSection(
                        title: "换调休",
                        points: [
                            "不计加班工资，加班时长和有效加班固定为 0。",
                            "调休额度只扣除中午吃饭时间：出勤与午休 12:00-13:00 重叠的部分不计入。",
                            "晚休不扣。",
                            "工时申报仍按公共规则。"
                        ],
                        examples: [
                            ExampleRow(time: "09:00-18:00", result: "申报 8.00，加班 0.00，调休额度 8.00"),
                            ExampleRow(time: "09:00-19:00", result: "申报 10.00，加班 0.00，调休额度 9.00"),
                            ExampleRow(time: "09:00-20:00", result: "申报 9.00，加班 0.00，调休额度 10.00"),
                            ExampleRow(time: "14:00-18:00", result: "未经过午休，调休额度 4.00")
                        ]
                    )

                    ruleSection(
                        title: "同一组时间对照",
                        points: [
                            "同样是 09:00-20:00，三种上班类型的账不同。"
                        ],
                        examples: [
                            ExampleRow(time: "正常上班 / 补班", result: "申报 9.00，加班 1.00，有效加班 1.00，调休 0.00"),
                            ExampleRow(time: "休息日加班", result: "申报 9.00，加班 9.00，有效加班 9.00，调休 0.00"),
                            ExampleRow(time: "换调休", result: "申报 9.00，加班 0.00，有效加班 0.00，调休 10.00")
                        ]
                    )
                }
                .padding(20)
            }
        }
        .frame(width: 640, height: 680)
    }

    private func ruleSection(title: String, points: [String], examples: [ExampleRow]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)

            VStack(alignment: .leading, spacing: 6) {
                ForEach(points, id: \.self) { point in
                    HStack(alignment: .top, spacing: 8) {
                        Text("•")
                            .foregroundStyle(.secondary)
                        Text(point)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .font(.callout)

            VStack(alignment: .leading, spacing: 6) {
                Text("示例")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                ForEach(examples) { example in
                    HStack(alignment: .top, spacing: 12) {
                        Text(example.time)
                            .font(.callout.monospaced())
                            .frame(width: 168, alignment: .leading)
                        Text(example.result)
                            .font(.callout)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                }
            }
            .padding(10)
            .background(Color(nsColor: .controlBackgroundColor).opacity(0.7))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}

private struct ExampleRow: Identifiable {
    let time: String
    let result: String

    var id: String { time + result }
}

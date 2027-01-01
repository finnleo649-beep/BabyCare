import Foundation
import SwiftData
import SwiftUI

struct AddFeedingView: View {
    let profile: BabyProfile

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var type: FeedingType = .breast
    @State private var date: Date = .now
    @State private var durationText = ""
    @State private var milkText = ""
    @State private var solidText = ""
    @State private var note = ""
    @State private var errorMessage: String?
    @FocusState private var isInputFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("喂养类型", selection: $type) {
                        ForEach(FeedingType.allCases) { feedingType in
                            Text(feedingType.shortName).tag(feedingType)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("喂养类型")
                }

                Section {
                    DatePicker(
                        "喂养时间",
                        selection: $date,
                        in: ...Date(),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                } header: {
                    Text("喂养时间")
                } footer: {
                    Text("记录时间不能晚于当前时间，也不能早于宝宝出生日期。")
                }

                Section {
                    amountRow
                } header: {
                    Text("喂养详情")
                } footer: {
                    Text(detailHint)
                }

                Section {
                    TextField("喂养时的备注（可选）", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                        .focused($isInputFocused)
                } header: {
                    Text("备注")
                } footer: {
                    Text("备注最多 200 个字符。")
                }
            }
            .tint(AppTheme.roseDeep)
            .scrollContentBackground(.hidden)
            .background(ScreenBackground())
            .navigationTitle("添加喂养记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        save()
                    }
                    .fontWeight(.semibold)
                }

                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完成") {
                        isInputFocused = false
                    }
                }
            }
            .errorAlert($errorMessage, title: "无法保存")
        }
    }

    @ViewBuilder
    private var amountRow: some View {
        switch type {
        case .breast:
            numericRow(
                title: "喂养时长",
                unit: "分钟",
                placeholder: "例如 15",
                text: $durationText,
                integerOnly: true
            )
        case .formula:
            numericRow(
                title: "奶量",
                unit: "ml",
                placeholder: "例如 120",
                text: $milkText,
                integerOnly: false
            )
        case .solid:
            numericRow(
                title: "辅食量",
                unit: "g",
                placeholder: "例如 40",
                text: $solidText,
                integerOnly: false
            )
        }
    }

    private var detailHint: String {
        switch type {
        case .breast:
            return "填写 1–240 分钟的整数时长。"
        case .formula:
            return "填写 1–1000 ml 的奶量。"
        case .solid:
            return "填写 1–1000 g 的辅食量。"
        }
    }

    private func numericRow(
        title: String,
        unit: String,
        placeholder: String,
        text: Binding<String>,
        integerOnly: Bool
    ) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .foregroundStyle(AppTheme.textPrimary)

            Spacer(minLength: 8)

            TextField(placeholder, text: text)
                .keyboardType(integerOnly ? .numberPad : .decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 130)
                .focused($isInputFocused)
                .accessibilityLabel("\(title)（\(unit)）")
                .accessibilityIdentifier("feeding.amountField")

            Text(unit)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .frame(width: 40, alignment: .leading)
        }
    }

    private func save() {
        var duration: Int?
        var milk: Double?
        var solid: Double?

        switch type {
        case .breast:
            let trimmed = durationText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                guard let value = NumberInput.parseInteger(trimmed) else {
                    errorMessage = ValidationError.invalidNumber("喂养时长").errorDescription
                    return
                }
                duration = value
            }
        case .formula:
            let trimmed = milkText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                guard let value = NumberInput.parseDouble(trimmed) else {
                    errorMessage = ValidationError.invalidNumber("奶量").errorDescription
                    return
                }
                milk = value
            }
        case .solid:
            let trimmed = solidText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                guard let value = NumberInput.parseDouble(trimmed) else {
                    errorMessage = ValidationError.invalidNumber("辅食量").errorDescription
                    return
                }
                solid = value
            }
        }

        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if let error = RecordValidator.validateFeeding(
            type: type,
            date: date,
            durationMinutes: duration,
            milkAmountML: milk,
            solidAmountGrams: solid,
            note: trimmedNote,
            birthDate: DateOnly.localDate(fromCanonical: profile.birthDate),
            now: .now
        ) {
            errorMessage = error.errorDescription
            return
        }

        let record = FeedingRecord(
            babyID: profile.id,
            type: type,
            date: date,
            durationMinutes: duration,
            milkAmountML: milk,
            solidAmountGrams: solid,
            note: trimmedNote,
            isSample: false
        )
        modelContext.insert(record)

        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            errorMessage = "保存失败：\(error.localizedDescription)"
        }
    }
}

import Foundation
import SwiftData
import SwiftUI

struct AddGrowthView: View {
    let profile: BabyProfile

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var date: Date = .now
    @State private var heightText = ""
    @State private var weightText = ""
    @State private var headText = ""
    @State private var note = ""
    @State private var errorMessage: String?
    @FocusState private var isInputFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker(
                        "记录日期",
                        selection: $date,
                        in: ...Date(),
                        displayedComponents: .date
                    )
                } header: {
                    Text("日期")
                } footer: {
                    Text("记录日期不能早于宝宝出生日期（\(DateText.fullDate(DateOnly.localDate(fromCanonical: profile.birthDate)))）。")
                }

                Section {
                    measurementRow(
                        title: "身高",
                        unit: "cm",
                        placeholder: "例如 63.2",
                        text: $heightText,
                        identifier: "growth.heightField"
                    )
                    measurementRow(
                        title: "体重",
                        unit: "kg",
                        placeholder: "例如 6.8",
                        text: $weightText,
                        identifier: "growth.weightField"
                    )
                    measurementRow(
                        title: "头围",
                        unit: "cm",
                        placeholder: "例如 41.0",
                        text: $headText,
                        identifier: "growth.headField"
                    )
                } header: {
                    Text("测量数据（至少填写一项）")
                } footer: {
                    Text("留空的项目不会保存；成长数据仅用于记录和展示。")
                }

                Section {
                    TextField("记录当时的情况（可选）", text: $note, axis: .vertical)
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
            .navigationTitle("添加成长记录")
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

    private func measurementRow(
        title: String,
        unit: String,
        placeholder: String,
        text: Binding<String>,
        identifier: String
    ) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .foregroundStyle(AppTheme.textPrimary)

            Spacer(minLength: 8)

            TextField(placeholder, text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 130)
                .focused($isInputFocused)
                .accessibilityLabel("\(title)（\(unit)）")
                .accessibilityIdentifier(identifier)

            Text(unit)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .frame(width: 32, alignment: .leading)
        }
    }

    private func save() {
        var heightValue: Double?
        let trimmedHeight = heightText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedHeight.isEmpty {
            guard let parsed = NumberInput.parseDouble(trimmedHeight) else {
                errorMessage = ValidationError.invalidNumber("身高").errorDescription
                return
            }
            heightValue = parsed
        }

        var weightValue: Double?
        let trimmedWeight = weightText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedWeight.isEmpty {
            guard let parsed = NumberInput.parseDouble(trimmedWeight) else {
                errorMessage = ValidationError.invalidNumber("体重").errorDescription
                return
            }
            weightValue = parsed
        }

        var headValue: Double?
        let trimmedHead = headText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedHead.isEmpty {
            guard let parsed = NumberInput.parseDouble(trimmedHead) else {
                errorMessage = ValidationError.invalidNumber("头围").errorDescription
                return
            }
            headValue = parsed
        }

        let calendar = Calendar.current
        let selectedDay = calendar.startOfDay(for: date)
        let birthDateLocal = DateOnly.localDate(fromCanonical: profile.birthDate)
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)

        if let error = RecordValidator.validateGrowth(
            date: selectedDay,
            heightCM: heightValue,
            weightKG: weightValue,
            headCircumferenceCM: headValue,
            note: trimmedNote,
            birthDate: birthDateLocal,
            now: .now,
            calendar: calendar
        ) {
            errorMessage = error.errorDescription
            return
        }

        let recordDate = DateOnly.canonical(fromLocalDate: selectedDay, localCalendar: calendar)
        let record = GrowthRecord(
            babyID: profile.id,
            date: recordDate,
            heightCM: heightValue,
            weightKG: weightValue,
            headCircumferenceCM: headValue,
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

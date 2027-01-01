import Foundation
import SwiftData
import SwiftUI

struct EditProfileView: View {
    let profile: BabyProfile

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var gender: BabyGender
    @State private var birthDate: Date
    @State private var birthHeightText: String
    @State private var birthWeightText: String
    @State private var errorMessage: String?
    @State private var showSampleConversionConfirmation = false
    @FocusState private var isInputFocused: Bool

    init(profile: BabyProfile) {
        self.profile = profile
        _name = State(initialValue: profile.name)
        _gender = State(initialValue: profile.gender)
        _birthDate = State(initialValue: DateOnly.localDate(fromCanonical: profile.birthDate))
        _birthHeightText = State(initialValue: MeasurementText.number(profile.birthHeightCM))
        _birthWeightText = State(initialValue: MeasurementText.number(profile.birthWeightKG))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("宝宝姓名", text: $name)
                        .focused($isInputFocused)
                        .submitLabel(.done)
                        .onSubmit {
                            isInputFocused = false
                        }

                    Picker("性别", selection: $gender) {
                        ForEach(BabyGender.selectableCases) { option in
                            Text(option.displayName).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)

                    DatePicker(
                        "出生日期",
                        selection: $birthDate,
                        in: ...Date(),
                        displayedComponents: .date
                    )
                } header: {
                    Text("基本资料")
                } footer: {
                    Text("姓名不能为空且最多 20 个字符；出生日期不能晚于今天。保存模拟资料前会再次确认；修改出生日期不会自动调整已有记录，如有模拟记录可先在「我的」页清除。")
                }

                Section {
                    measurementRow(
                        title: "出生身高",
                        unit: "cm",
                        text: $birthHeightText
                    )
                    measurementRow(
                        title: "出生体重",
                        unit: "kg",
                        text: $birthWeightText
                    )
                } header: {
                    Text("出生数据")
                } footer: {
                    Text("出生数据仅用于资料记录与展示，不作为健康评估依据。")
                }
            }
            .tint(AppTheme.roseDeep)
            .scrollContentBackground(.hidden)
            .background(ScreenBackground())
            .navigationTitle("编辑宝宝资料")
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
            .confirmationDialog(
                "保存为真实宝宝资料？",
                isPresented: $showSampleConversionConfirmation,
                titleVisibility: .visible
            ) {
                Button("确认保存") {
                    save(confirmingSampleConversion: true)
                }
                Button("再检查", role: .cancel) {}
            } message: {
                Text("保存后资料卡将不再带“模拟数据”标记。请确认姓名、出生日期、出生身高、出生体重等已是宝宝的真实资料；不再需要的模拟记录可在「我的」页清除。")
            }
        }
    }

    private func measurementRow(
        title: String,
        unit: String,
        text: Binding<String>
    ) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .foregroundStyle(AppTheme.textPrimary)

            Spacer(minLength: 8)

            TextField("请输入", text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 140)
                .focused($isInputFocused)
                .accessibilityLabel("\(title)（\(unit)）")

            Text(unit)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .frame(width: 32, alignment: .leading)
        }
    }

    private func save(confirmingSampleConversion: Bool = false) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)

        let trimmedHeight = birthHeightText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedHeight.isEmpty {
            errorMessage = ValidationError.invalidBirthHeight.errorDescription
            return
        }
        guard let birthHeight = NumberInput.parseDouble(trimmedHeight) else {
            errorMessage = ValidationError.invalidNumber("出生身高").errorDescription
            return
        }

        let trimmedWeight = birthWeightText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedWeight.isEmpty {
            errorMessage = ValidationError.invalidBirthWeight.errorDescription
            return
        }
        guard let birthWeight = NumberInput.parseDouble(trimmedWeight) else {
            errorMessage = ValidationError.invalidNumber("出生体重").errorDescription
            return
        }

        let calendar = Calendar.current
        let selectedBirthDay = calendar.startOfDay(for: birthDate)
        let normalizedBirthDate = DateOnly.canonical(fromLocalDate: birthDate, localCalendar: calendar)

        if let error = RecordValidator.validateProfile(
            name: trimmedName,
            birthDate: selectedBirthDay,
            birthHeightCM: birthHeight,
            birthWeightKG: birthWeight,
            now: .now,
            calendar: calendar
        ) {
            errorMessage = error.errorDescription
            return
        }

        if profile.isSample && !confirmingSampleConversion {
            showSampleConversionConfirmation = true
            return
        }

        profile.name = trimmedName
        profile.gender = gender
        profile.birthDate = normalizedBirthDate
        profile.birthHeightCM = birthHeight
        profile.birthWeightKG = birthWeight
        profile.isSample = false

        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            errorMessage = "保存失败：\(error.localizedDescription)"
        }
    }
}

import SwiftUI

/// Android PracticeRemindersEntry and item_practice_reminders.xml (1d6f312, the owner's spec of 2026-12-23): the
/// Parent Area's "Practice reminders" switch with its one-line hint, and the reminder's time while they are on, under
/// the other switches. The Parent Area opened after the grown-up check and turning the switch on is the parent's own
/// choice, so here the app may ask: the system's prompt while iOS still shows it, otherwise the app's notification
/// settings. Off removes every pending reminder. Minik Plus and Minik Plus English only (ParentAreaView).
struct PracticeRemindersEntry: View {
    @ObservedObject var controller: PracticeReminderController
    let metrics: LanguageParentDialogMetrics
    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    @Environment(\.scenePhase) private var scenePhase
    @State private var timeSheetIsPresented = false
    @State private var working = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Toggle(isOn: Binding(
                get: { controller.switchIsOn },
                set: { switched($0) }
            )) {
                VStack(alignment: .leading, spacing: metrics.switchTitleToHint) {
                    Text(verbatim: interfaceLocaleID.text("practiceReminders.title"))
                        .font(MinikPretty.titleFont(metrics.captionSize))
                        .foregroundStyle(MinikPretty.navy)
                    Text(verbatim: interfaceLocaleID.text("practiceReminders.hint"))
                        .font(.system(size: metrics.hintSize))
                        .foregroundStyle(MinikPretty.softInk)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .toggleStyle(LanguageParentSwitchStyle())
            .disabled(working)

            if controller.switchIsOn {
                timeRow
                    .padding(.top, 10)
            }
        }
        .task {
            await controller.refresh()
            if PracticeReminders.capturesTimePicker { timeSheetIsPresented = true }
        }
        .onChange(of: scenePhase) { _, phase in
            // Back from the app's notification settings: the switch as iOS allows it now.
            if phase == .active {
                Task { await controller.refresh() }
            }
        }
        .sheet(isPresented: $timeSheetIsPresented) {
            PracticeReminderTimeSheet(
                minutes: controller.chosenMinutes,
                locale: interfaceLocaleID,
                onSave: { minutes in
                    timeSheetIsPresented = false
                    Task { await controller.setChosenMinutes(minutes) }
                },
                onCancel: { timeSheetIsPresented = false }
            )
        }
    }

    /// Android practiceRemindersTimeRow: the label, and the time in a field like the language fields above it; a tap
    /// opens the time picker.
    private var timeRow: some View {
        let caption = interfaceLocaleID.text("practiceReminders.time")
        let time = PracticeReminderTimeText.text(controller.chosenMinutes, locale: interfaceLocaleID)
        return HStack(spacing: 10) {
            Text(verbatim: caption)
                .font(.system(size: metrics.spinnerTextSize))
                .foregroundStyle(LanguageParentPalette.onSurface)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                // The field reads the caption as its own label.
                .accessibilityHidden(true)
            Button {
                timeSheetIsPresented = true
            } label: {
                LanguageParentDropdownLabel(
                    title: time,
                    fontSize: metrics.spinnerTextSize,
                    minHeight: max(44, metrics.dropdownHeight)
                )
                .frame(minWidth: 120)
                .fixedSize()
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: caption))
            .accessibilityValue(Text(verbatim: time))
        }
    }

    private func switched(_ on: Bool) {
        working = true
        Task {
            if on {
                await controller.switchedOn()
            } else {
                await controller.switchedOff()
            }
            working = false
        }
    }
}

/// Android PracticeRemindersEntry.pickTime: hours and minutes from 08:00 to 19:30 only (the owner, 2026-12-23), in the
/// phone's 12- or 24-hour clock, hours before minutes in every language; Save and Cancel.
private struct PracticeReminderTimeSheet: View {
    let locale: InterfaceLocaleID
    let onSave: (Int) -> Void
    let onCancel: () -> Void
    @State private var time: Date

    init(minutes: Int, locale: InterfaceLocaleID, onSave: @escaping (Int) -> Void, onCancel: @escaping () -> Void) {
        self.locale = locale
        self.onSave = onSave
        self.onCancel = onCancel
        _time = State(initialValue: PracticeReminderTimeText.date(minutes: minutes))
    }

    var body: some View {
        VStack(spacing: 18) {
            Text(verbatim: locale.text("practiceReminders.time"))
                .font(MinikPretty.titleFont(22))
                .foregroundStyle(MinikPretty.navy)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            DatePicker(selection: $time, in: PracticeReminderTimeText.range(), displayedComponents: .hourAndMinute) {
                Text(verbatim: locale.text("practiceReminders.time"))
            }
            .datePickerStyle(.wheel)
            .labelsHidden()
            .environment(\.locale, PracticeReminderTimeText.pickerLocale(locale))
            .environment(\.layoutDirection, .leftToRight)

            HStack(spacing: 14) {
                sheetButton(locale.text("Cancel"), look: MinikPretty.PillLook.white, action: onCancel)
                sheetButton(locale.text("Save"), look: MinikPretty.PillLook.purple) {
                    onSave(PracticeReminderTimeText.minutes(of: time))
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 28)
        .padding(.bottom, 20)
        .frame(maxWidth: 460)
        .environment(\.interfaceLocaleID, locale)
        .environment(\.layoutDirection, locale.layoutDirection)
        .presentationDetents([.height(420)])
        .presentationDragIndicator(.visible)
        // A plain white sheet like Android's time dialog: iOS's default glass let the Parent Area's purple and blue
        // buttons show through as blurs behind the wheel and the buttons (Run Check, iPhone and iPad, 2026-12-23).
        .presentationBackground(Color.white)
        // The Parent Area's light design.
        .preferredColorScheme(.light)
    }

    private func sheetButton(_ title: String, look: MinikPretty.PillLook, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            MinikInkCenteredText(title, fontSize: 17)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(MinikPretty.HeroButtonStyle(look: look, fontSize: 17, minHeight: 52))
    }
}

/// The reminder's time on screen and in the picker (Android PracticeRemindersEntry.timeText): in the app's language,
/// with the phone's 12- or 24-hour clock (Android DateFormat.is24HourFormat).
enum PracticeReminderTimeText {
    /// The phone's own clock setting (Settings > General > Date & Time > 24-Hour Time).
    static func uses24Hour(_ phone: Locale = .autoupdatingCurrent) -> Bool {
        !(DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: phone) ?? "H").contains("a")
    }

    static func text(_ minutes: Int, locale: InterfaceLocaleID, twentyFourHour: Bool = uses24Hour()) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale.locale
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = DateFormatter.dateFormat(
            fromTemplate: twentyFourHour ? "HHmm" : "hmma", options: 0, locale: locale.locale
        ) ?? "HH:mm"
        let time = PracticeReminderRules.clampMinutes(minutes)
        return formatter.string(from: Date(timeIntervalSince1970: TimeInterval(time * 60)))
    }

    /// The app's language with the phone's 12- or 24-hour clock, for the wheel.
    static func pickerLocale(_ locale: InterfaceLocaleID, twentyFourHour: Bool = uses24Hour()) -> Locale {
        Locale(identifier: locale.rawValue.replacingOccurrences(of: "-", with: "_") + (twentyFourHour ? "@hours=h23" : "@hours=h12"))
    }

    static func date(minutes: Int, calendar: Calendar = .current, on day: Date = Date()) -> Date {
        let time = PracticeReminderRules.clampMinutes(minutes)
        return calendar.date(bySettingHour: time / 60, minute: time % 60, second: 0, of: day) ?? day
    }

    /// 08:00 to 19:30 today, for the wheel.
    static func range(calendar: Calendar = .current, on day: Date = Date()) -> ClosedRange<Date> {
        let start = date(minutes: PracticeReminderRules.earliestMinutes, calendar: calendar, on: day)
        let end = date(minutes: PracticeReminderRules.latestMinutes, calendar: calendar, on: day)
        return start...max(start, end)
    }

    static func minutes(of date: Date, calendar: Calendar = .current) -> Int {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return PracticeReminderRules.clampMinutes((c.hour ?? 16) * 60 + (c.minute ?? 0))
    }
}

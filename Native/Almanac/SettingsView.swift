import SwiftUI
import UIKit
import AlmanacCore

@MainActor
struct SettingsView: View {
    @ObservedObject var model: HydrationModel
    @ObservedObject var labModel: LaboratoryModel
    @ObservedObject var healthModel: HealthModel
    @ObservedObject var trackingModel: TrackingCalendarModel
    @ObservedObject var notificationModel: NotificationModel
    @State private var dailyGoal: Double = 2000
    @State private var remindersEnabled = false
    @State private var reminderIntervalMinutes = 60
    @State private var reminderStartHour = 7
    @State private var reminderEndHour = 22
    @State private var bodyMeasurementTrackSides = false
    @State private var didLoadSettings = false
    @State private var healthKitStatus: String?
    @State private var error: String?
    @State private var privacyNoticeChanged = false
    @AppStorage("almanac.appearance") private var appearanceRaw = AlmanacAppearance.system.rawValue
    @Environment(\.openURL) private var openURL

    var body: some View {
        Form {
            if privacyNoticeChanged {
                Section {
                    NavigationLink {
                        PrivacyNoticeView()
                    } label: {
                        Label("The privacy notice has changed", systemImage: "hand.raised")
                    }
                    .accessibilityIdentifier("settings-privacy-changed")
                }
            }
            // First, because Profile left the Journal index when Settings
            // became a tab; it is pushed on this tab's stack as a route, so a
            // link from anywhere else lands here too.
            Section("Profile") {
                NavigationLink(value: AppRoute.profile) {
                    Label("Profile", systemImage: AlmanacIcon.profile)
                }
                .accessibilityIdentifier("settings-profile")
                if let db = labModel.db {
                    NavigationLink {
                        GoalAndDietView(db: db)
                    } label: {
                        Label("Goal and diet", systemImage: AlmanacIcon.nutrition)
                    }
                    .accessibilityIdentifier("settings-goal-diet")
                    NavigationLink {
                        NutritionRingLimitsView(db: db)
                    } label: {
                        Label("Nutrition ring", systemImage: "circle.circle")
                    }
                    .accessibilityIdentifier("settings-nutrition-ring")
                }
            }
            Section("Appearance") {
                Picker("Appearance", selection: $appearanceRaw) {
                    ForEach(AlmanacAppearance.allCases) { option in
                        Text(option.title).tag(option.rawValue)
                    }
                }
                .pickerStyle(.segmented)
            }
            // iOS's own per-app Language page (#4): Almanac keeps no language
            // setting of its own, so this row only opens that page.
            Section {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                } label: {
                    LabeledContent("Language", value: currentLanguageName)
                }
                .accessibilityIdentifier("settings-language")
            } header: {
                Text("Language")
            } footer: {
                Text("Almanac follows the language chosen for it in iOS Settings. Changing it restarts the app.")
            }
            Section("Daily goal") {
                Stepper("\(Int(saturating: dailyGoal)) mL", value: $dailyGoal, in: 500...5000, step: 250)
                    .onChange(of: dailyGoal) { _, newValue in
                        do { try model.saveDailyGoal(milliliters: newValue) }
                        catch { self.error = String(describing: error) }
                    }
            }
            Section("HealthKit") {
                // One feature at a time (BRD §5.5), or everything in one sheet.
                // HealthKit's sheet lists only what has not been asked before.
                Button("Connect all to Health") { connectHealthKit(HealthKitProvider.readableDomains) }
                    .accessibilityIdentifier("health-connect-all")
                ForEach(HealthPermissionGroup.allCases, id: \.self) { group in
                    Button(Self.connectTitle(group)) { connectHealthKit(group.domains) }
                        .accessibilityIdentifier("health-connect-\(group.rawValue)")
                }
                if let healthKitStatus {
                    Text(healthKitStatus).font(.caption).foregroundStyle(.secondary)
                }
                NavigationLink("Which source wins") {
                    SyncSourcePreferenceView(db: labModel.db)
                }
                .accessibilityIdentifier("sync-source-preference-link")
            }
            Section("Reminders") {
                Toggle("Remind me to drink water", isOn: applyingSchedule($remindersEnabled))
                if remindersEnabled {
                    Stepper("Every \(reminderIntervalMinutes) min",
                            value: applyingSchedule($reminderIntervalMinutes), in: 15...240, step: 15)
                    Stepper("From \(reminderStartHour):00", value: applyingSchedule($reminderStartHour), in: 0...23)
                    Stepper("Until \(reminderEndHour):00", value: applyingSchedule($reminderEndHour), in: 0...23)
                }
                NavigationLink {
                    NotificationSettingsView(model: notificationModel)
                } label: {
                    Label("All reminders", systemImage: "bell")
                }
                .accessibilityIdentifier("notification-settings-link")
            }
            Section {
                NavigationLink("Data Sources & Licenses") {
                    AttributionsView(db: labModel.db)
                }
                NavigationLink("Privacy") {
                    PrivacyNoticeView()
                }
                .accessibilityIdentifier("settings-privacy")
            } header: {
                Text("About")
            } footer: {
                Text("Almanac, by Madar Studio")
                    .accessibilityIdentifier("settings-studio-credit")
            }
            Section("Health") {
                Toggle("Track left/right arms, forearms and thighs", isOn: Binding(
                    get: { bodyMeasurementTrackSides },
                    set: { enabled in
                        do {
                            guard let db = labModel.db else { throw EditorFailure(message: String(localized: "The database is unavailable.")) }
                            try ProfileStore(db: db).updateBodyMeasurementTrackSides(enabled)
                            bodyMeasurementTrackSides = enabled
                        } catch { self.error = error.localizedDescription }
                    }
                ))
                Text("Applies to new entries. Existing left/right measurements are kept while their treatment is awaiting a decision.")
                    .font(.caption)
                NavigationLink("Health data") {
                    HealthView(model: healthModel)
                }
                if model.hydrationSettings != nil || labModel.db != nil {
                    Text("Sleep, heart rate, steps and body composition sync from Apple Health.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Section("Data") {
                if let db = labModel.db {
                    NavigationLink("Backup & restore") {
                        BackupView(db: db)
                    }
                }
                DataRightsRows(db: labModel.db)
            }
        }
        .scrollContentBackground(.hidden)
        .background(AlmanacPalette.canvas)
        .navigationTitle("Settings")
        .toolbarBackground(AlmanacPalette.canvas, for: .navigationBar)
        .editorError($error)
        .onAppear { privacyNoticeChanged = PrivacyNotice.hasChanged() }
        .task {
            guard !didLoadSettings else { return }
            didLoadSettings = true
            dailyGoal = model.hydrationSettings?.dailyGoalMilliliters ?? 2000
            if let db = labModel.db {
                do { bodyMeasurementTrackSides = try ProfileStore(db: db).profile().bodyMeasurementTrackSides }
                catch { self.error = error.localizedDescription }
            }
            if let settings = model.hydrationSettings {
                remindersEnabled = settings.remindersEnabled
                reminderIntervalMinutes = settings.reminderIntervalMinutes
                reminderStartHour = settings.reminderStartHour
                reminderEndHour = settings.reminderEndHour
            }
        }
    }

    /// The language the app is actually running in, named in that language.
    private var currentLanguageName: String {
        let code = Bundle.main.preferredLocalizations.first ?? "en"
        return Locale.current.localizedString(forLanguageCode: code) ?? code
    }


    private static func connectTitle(_ group: HealthPermissionGroup) -> LocalizedStringKey {
        switch group {
        case .water: return "Connect water"
        case .sleep: return "Connect sleep"
        case .activity: return "Connect workouts and activity"
        case .heart: return "Connect heart rate and HRV"
        case .body: return "Connect body measurements"
        }
    }

    /// iOS shows its permission sheet once per kind of data, so after a refusal
    /// tapping Connect again cannot help; only iOS Settings can.
    private static func statusText(_ status: HealthConnectionStatus) -> String {
        switch status {
        case .connected:
            return String(localized: "Connected.")
        case .refused:
            return String(localized: "Some Health access is off. To turn it on, open iOS Settings → Privacy & Security → Health → Almanac.")
        case .unknown:
            return String(localized: "Almanac asked for access. If nothing appears from Health, check iOS Settings → Privacy & Security → Health → Almanac.")
        }
    }

    private func connectHealthKit(_ domains: [HealthDomain]) {
        Task {
            do {
                // One provider: the same concrete object serves the hydration
                // read/write pair and the read-only domains. Syncing a domain
                // that was never granted reads nothing, so every sync runs.
                let provider = HealthKitProvider()
                model.configureHealthKit(provider: provider, writer: provider)
                healthModel.configure(provider: provider)
                try await provider.requestAuthorisation(for: domains)
                UserDefaults.standard.set(true, forKey: HealthKitProvider.connectedKey)
                // Water's own sync and write-back stay with HydrationModel.
                await model.syncInbound()
                await model.drainOutbound()
                await healthModel.syncNow()
                healthKitStatus = Self.statusText(HealthConnectionStatus(
                    writeAccess: domains.filter(HealthKitProvider.writableDomains.contains).map(provider.canWrite)))
            } catch {
                self.error = String(describing: error)
            }
        }
    }

    /// Persists the reminder fields to `hydration_settings` (the store
    /// `HydrationReminderService` reads), then runs §14.1's scheduling pass.
    ///
    /// **The fire times are no longer computed here.** This used to expand the
    /// interval/window pair into `DateComponents` and hand them to a scheduler
    /// that repeated them forever, which meant the reminders ignored shift
    /// schedule, religious fasts and every other rule in §14 — and could not be
    /// unscheduled individually. `NotificationPlanner` now derives the water
    /// window from the day's own shift occurrence, applies Appendix B, and the
    /// scheduler reconciles the OS against the result. The interval below still
    /// sets the cadence, because that is a user preference rather than a rule.
    private func applyReminderSchedule() async {
        do {
            try model.saveReminderSettings(enabled: remindersEnabled, intervalMinutes: reminderIntervalMinutes,
                                            startHour: reminderStartHour, endHour: reminderEndHour)
        } catch {
            self.error = String(describing: error)
            return
        }

        guard remindersEnabled else {
            // Turning the water toggle off has to reach the notification rule
            // too, or the next pass would schedule water again from the §5.25
            // default. The planner requires *both* switches on for that reason.
            do {
                try notificationModel.setEnabled(false, for: .water)
            } catch {
                self.error = String(describing: error)
            }
            await notificationModel.reconcileNotifications()
            return
        }

        do {
            try notificationModel.setEnabled(true, for: .water)
            guard try await notificationModel.requestAuthorizationAndSchedule() else {
                // Refused: run the off path, which saves the setting, turns the
                // water rule off and reschedules. This used to happen as a side
                // effect of `.onChange` re-firing on the assignment below.
                remindersEnabled = false
                await applyReminderSchedule()
                return
            }
        } catch {
            remindersEnabled = false
            self.error = String(describing: error)
            await applyReminderSchedule()
        }
    }

    /// A binding that writes the value and then applies the reminder schedule.
    ///
    /// Not `.onChange`: `.task` loads these four values from the database, and
    /// `.onChange` fires for that load as well as for a tap. With water reminders
    /// saved as on, merely opening Settings re-saved them and asked for
    /// notification permission, with nobody touching a control. A binding's
    /// setter runs only when the control itself changes the value.
    private func applyingSchedule<Value>(_ binding: Binding<Value>) -> Binding<Value> {
        Binding(
            get: { binding.wrappedValue },
            set: { newValue in
                binding.wrappedValue = newValue
                Task { await applyReminderSchedule() }
            }
        )
    }
}

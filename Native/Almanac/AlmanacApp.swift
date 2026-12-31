import SwiftUI
import AlmanacCore

@main
@MainActor
struct AlmanacApp: App {
    @StateObject private var model = LaboratoryModel()
    @StateObject private var readinessModel = ReadinessModel()
    @StateObject private var hydrationModel = HydrationModel()
    @StateObject private var nutritionModel = NutritionModel()
    @StateObject private var trainingModel = TrainingModel()
    @StateObject private var programModel = ProgramModel()
    @StateObject private var healthModel = HealthModel()
    @StateObject private var prayerModel = PrayerModel()
    @StateObject private var fastingModel = FastingModel()
    @StateObject private var trackingModel = TrackingCalendarModel()
    @StateObject private var notificationModel = NotificationModel()
    /// Owned here, above the bar, because it is the one piece of state that has
    /// to be shared by all four tabs: which tab is showing, and how deep each
    /// tab's stack is. Everything else in the app is per-feature.
    @StateObject private var tabs = TabCoordinator()
    @State private var quickLogging = false
    @State private var isKeyboardUp = false
    @AppStorage("almanac.appearance") private var appearanceRaw = AlmanacAppearance.system.rawValue
    @Environment(\.scenePhase) private var scenePhase

    private var appearance: AlmanacAppearance {
        AlmanacAppearance(rawValue: appearanceRaw) ?? .system
    }

    init() {
        PrivacyNotice.recordFirstLaunch()
        AlmanacFontRegistration.registerBundledFonts()
        #if DEBUG
        if !AlmanacFontRegistration.hasDisplayFont() {
            print("Almanac design warning: bundled Fraunces did not register; display text will use the system fallback.")
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if model.store != nil {
                    appShell
                } else {
                    ContentUnavailableView {
                        Label("Almanac could not open", systemImage: "externaldrive.badge.exclamationmark")
                    } description: {
                        Text(model.startupError ?? String(localized: "Opening your records…"))
                    } actions: {
                        Button("Try again") { model.open() }
                    }
                    .almanacScreen()
                }
            }
            .preferredColorScheme(appearance.colorScheme)
            // Date pickers and chart axes read the calendar from here; text
            // goes through `almanacFormatted` (#4, decision 3).
            .environment(\.calendar, .almanacDisplay)
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    prayerModel.ensureCache()
                    fastingModel.ensureToday()
                    prayerModel.refreshLocationIfAutomatic()
                    // §2.5's import outcomes. Synchronous and one query when
                    // there is nothing stale, so it belongs with the other
                    // `ensure…` passes rather than in the async block below —
                    // putting it after the awaits would let the import history
                    // screen read a count from before the pass that fixes it.
                    model.reconcileImportJobs()
                    // Await both syncs before refreshing: sleep, vitals and water
                    // all feed the homepage, and a fire-and-forget hydration
                    // sync would leave the tracking calendar one refresh behind.
                    // Both syncs are no-ops until HealthKit is connected. A person
                    // who connected in an earlier session is reconnected here,
                    // with no sheet: HealthKit says truthfully whether Almanac
                    // may write water, and only that answer is taken as "connected".
                    // Access is asked per feature, so the read domains reconnect
                    // for anyone who connected any of them, water or not; a
                    // feature never connected reads nothing rather than failing.
                    if !hydrationModel.isHealthKitConfigured {
                        let provider = HealthKitProvider()
                        if provider.canWrite(.water) {
                            hydrationModel.configureHealthKit(provider: provider, writer: provider)
                        }
                        if provider.canWrite(.water) || UserDefaults.standard.bool(forKey: HealthKitProvider.connectedKey) {
                            healthModel.configure(provider: provider)
                        }
                    }
                    Task {
                        await hydrationModel.syncOnForeground()
                        await healthModel.syncNow()
                        // Water imported from Apple Health is intake like any
                        // other: a dry fast it broke is re-derived now, before
                        // the reminders that depend on the fast are planned.
                        fastingModel.ensureToday()
                        // A saved shift pattern runs on a week or month at a
                        // time: bring its shifts up to date before readiness
                        // and the reminders read today's shift. Idempotent, so
                        // a pass that fails is repaired by the next foreground.
                        if let db = model.db {
                            let shiftTime = TimeModel(timeZone: .current)
                            try? SavedShiftPatternStore(db: db, timeModel: shiftTime)
                                .refresh(today: shiftTime.logicalDay(Date()))
                        }
                        readinessModel.refresh()
                        trackingModel.refresh()
                        // §14.1's scheduling pass, after prayer times and today's
                        // fast are current — suhoor and iftar triggers are derived
                        // from exactly those. Awaiting it here rather than letting
                        // it race the fast/pass it depends on.
                        await notificationModel.reconcileNotifications()
                        await notificationModel.deliverSnackSuggestionIfWarranted()
                    }
                } else if phase == .background {
                    prayerModel.pauseLocation()
                }
            }
        }
    }

    /// Whether a sheet covers the shell. Its keyboard is not the shell's: with
    /// the bar taken away under it, a scrolled list came back a bar's height
    /// lower, and the training day just added was out of sight. An alert is no
    /// sheet: the keyboard returns to the field under it while it is closing.
    private var isUnderSheet: Bool {
        let windows = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }
        return windows.contains { window in
            guard let top = window.rootViewController?.presentedViewController else { return false }
            return !(top is UIAlertController)
        }
    }

    private var appShell: some View {
        // The bar is laid out in flow rather than attached with
        // `safeAreaInset`: a navigation stack swallows that inset, so every
        // scroll view kept the full screen height and its last row stayed
        // trapped behind the bar — Settings could not be scrolled to.
        VStack(spacing: 0) {
            selectedDestination
            // In flow, the bar would ride up on the keyboard: with Done above
            // the number keyboard as well, the field being typed in was hidden
            // behind it once a message had closed (Profile's height, 2026-12-30).
            if !isKeyboardUp {
                AlmanacNavigationBar(selection: tabs.selected, select: tabs.tap, quickLog: { quickLogging = true })
            }
        }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                isKeyboardUp = !isUnderSheet
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                isKeyboardUp = false
            }
            .environment(\.tabCoordinator, tabs)
            .modifier(UnsavedChangesQuestion(tabs: tabs))
            .sheet(isPresented: $quickLogging, onDismiss: {
                // Anything logged there can have broken a fast or changed what
                // the reminders should mute.
                fastingModel.refresh()
                Task { await notificationModel.reconcileNotifications() }
            }) {
                QuickLogView(
                    db: model.db,
                    hydrationModel: hydrationModel,
                    nutritionModel: nutritionModel,
                    trainingModel: trainingModel,
                    trackingModel: trackingModel
                )
            }
            .onChange(of: tabs.selected) { _, tab in
                if tab == .today { trackingModel.refresh() }
            }
            // The database is opened synchronously in LaboratoryModel.open(),
            // so `model.db` is ready before this branch first renders. Keeping
            // configuration here preserves the app's one shared connection.
            .onAppear {
                readinessModel.configure(db: model.db)
                hydrationModel.configure(db: model.db)
                #if DEBUG
                // A UI test runs the widget's own water intent, as a tap on the
                // widget would, then reads the glass on Hydration (BRD §6.21).
                // `WidgetIntents.swift` is compiled into the app for this.
                if ProcessInfo.processInfo.arguments.contains("-AlmanacRunLogWaterIntent") {
                    Task {
                        do { _ = try await LogWaterIntent().perform() } catch { print("LogWaterIntent failed: \(error)") }
                        hydrationModel.refresh()
                    }
                }
                // The fasting widget's two buttons, the same way: `start` or `end`.
                let arguments = ProcessInfo.processInfo.arguments
                if let flag = arguments.firstIndex(of: "-AlmanacRunFastIntent"), flag + 1 < arguments.count {
                    let which = arguments[flag + 1]
                    Task {
                        do {
                            switch which {
                            case "start": _ = try await StartFastIntent().perform()
                            case "end": _ = try await EndFastIntent().perform()
                            default: print("-AlmanacRunFastIntent takes start or end, not \(which)")
                            }
                        } catch { print("Fast intent \(which) failed: \(error)") }
                        fastingModel.refresh()
                    }
                }
                #endif
                nutritionModel.configure(db: model.db)
                trainingModel.configure(db: model.db)
                programModel.configure(db: model.db)
                healthModel.configure(db: model.db)
                trackingModel.configure(db: model.db)
                // The fast and the reminders are derived from prayer times, so
                // a change there (a new city, a method, an offset, travel)
                // re-derives both at once rather than at the next foreground.
                prayerModel.onPrayerTimesChanged = { [fastingModel, notificationModel] in
                    fastingModel.ensureToday()
                    Task { await notificationModel.reconcileNotifications() }
                }
                fastingModel.onStateChanged = { [notificationModel] in
                    Task { await notificationModel.reconcileNotifications() }
                }
                prayerModel.configure(db: model.db)
                fastingModel.configure(db: model.db)
                notificationModel.configure(db: model.db)
            }
            .background(AlmanacPalette.canvas.ignoresSafeArea())
    }

    /// The selected tab's root, rebuilt when its tab is tapped again.
    ///
    /// The coordinator's paths only hold the routes it pushed. A screen pushed
    /// by a plain `NavigationLink { … }` — Settings → All reminders, a trend's
    /// detail — is not in any path, so clearing the path alone would leave it
    /// on screen. A new identity is the one thing that pops those too.
    @ViewBuilder
    private var selectedDestination: some View {
        // Prototype-only branch: a launch argument names one of the three Today
        // directions under review. An ordinary launch returns nil here and the
        // line below is exactly what shipped. See `Prototypes/`.
        if let direction = PrototypeTodayHost.requestedDirection() {
            PrototypeTodayHost(
                direction: direction,
                readiness: readinessModel,
                hydration: hydrationModel,
                nutrition: nutritionModel,
                training: trainingModel
            )
        } else {
            tabRoot.id(tabs.rootIdentity(for: tabs.selected))
        }
    }

    @ViewBuilder
    private var tabRoot: some View {
        switch tabs.selected {
        case .today:
            ReadinessDashboardView(
                model: readinessModel,
                trainingModel: trainingModel,
                hydrationModel: hydrationModel,
                nutritionModel: nutritionModel,
                trackingModel: trackingModel,
                fastingModel: fastingModel
            )
        case .trends:
            // Deliberately *not* wrapped in the coordinator's stack. Trends brings
            // its own `NavigationStack` and pushes its own links inside it, and
            // nesting a second one inside the first is a back button that pops
            // the wrong stack. It is also the only tab with nothing outside to
            // reach it — a cross-tab link names a feature, and Trends is a
            // feature only the bar links to. If a route ever needs to push
            // *into* Trends, that is the change where Trends adopts the
            // coordinator's path, not a wrapper added here.
            TrendsView(db: model.db)
        case .journal:
            // `appShell` only renders when the store opened, and `db` is
            // assigned just before it, so this unwrap cannot fail in practice.
            // The `else` is there because "cannot fail in practice" is not the
            // same as "cannot fail", and a menu that silently vanishes is worse
            // than one that says why.
            if let db = model.db {
                JournalView(
                    db: db,
                labModel: model,
                hydrationModel: hydrationModel,
                nutritionModel: nutritionModel,
                trainingModel: trainingModel,
                programModel: programModel,
                healthModel: healthModel,
                readinessModel: readinessModel,
                trackingModel: trackingModel,
                prayerModel: prayerModel,
                fastingModel: fastingModel,
                    notificationModel: notificationModel
                )
            } else {
                ContentUnavailableView("Journal unavailable",
                                       systemImage: AlmanacIcon.journal,
                                       description: Text("Almanac’s database is not open. Restart the app to try again."))
            }
        case .settings:
            // On the coordinator's path, like Journal, so a route the
            // Settings tab owns — Profile — can be pushed from anywhere.
            NavigationStack(path: tabs.path(for: .settings)) {
                SettingsView(
                    model: hydrationModel,
                    labModel: model,
                    healthModel: healthModel,
                    trackingModel: trackingModel,
                    notificationModel: notificationModel
                )
                .navigationDestination(for: AppRoute.self) { route in
                    settingsDestination(for: route)
                }
            }
        }
    }

    /// The screens the Settings tab's stack can push. A route lands on the
    /// stack of the tab it names, so only `.settings` routes arrive here:
    /// Profile, and the rows Profile pushes on top of itself
    /// (`AppRoute.profileRows`). The rest are Journal's and are drawn by
    /// `JournalView`.
    @ViewBuilder
    private func settingsDestination(for route: AppRoute) -> some View {
        switch route {
        case .profile:
            if let db = model.db {
                ProfileView(db: db, readinessModel: readinessModel)
            }
        case .circadian:
            if let db = model.db {
                CircadianView(db: db, notificationModel: notificationModel)
            }
        case .bodyCircumference:
            if let db = model.db {
                BodyCircumferenceView(db: db, healthModel: healthModel, notificationModel: notificationModel)
            }
        case .bodyComposition:
            MeasurementsView(db: model.db, trackingModel: trackingModel)
        case .bodyLog:
            QuickBodyLogView(db: model.db, trackingModel: trackingModel, isFastDay: fastingModel.isFastDay)
        default:
            EmptyView()
        }
    }
}


private struct AlmanacNavigationBar: View {
    let selection: AppTab
    /// Every tap, including one on the tab already showing — that one pops
    /// the tab to its root, so the bar reports it rather than swallowing it
    /// as a no-op assignment.
    let select: (AppTab) -> Void
    let quickLog: () -> Void

    /// A destination's icon well, the gap under it, and the one caption line
    /// below that. These three are the tab row's vertical geometry, and both
    /// the destination buttons and the quick-log action are placed from them,
    /// so the action's centreline is derived rather than eyeballed.
    private static let iconWell: CGFloat = 28
    private static let iconGap: CGFloat = 3
    private static let captionLine: CGFloat = 15

    var body: some View {
        // Five equal columns from `AppBar.slots`: four destinations and the
        // action third, on the bar's centreline. Equal columns are the whole
        // layout — the old two-halves-and-a-fixed-column arithmetic is what
        // spaced the targets unevenly.
        HStack(spacing: 0) {
            ForEach(AppBar.slots) { slot in
                switch slot {
                case .destination(let tab): destinationButton(tab)
                case .quickAdd: quickLogButton
                }
            }
        }
        // On an iPad the columns would otherwise spread across the whole
        // width. Capped at the content column's width and centred, so the bar
        // lines up with the screen above it; the surface still runs edge to
        // edge.
        .frame(maxWidth: AlmanacMetrics.contentWidth)
        .frame(height: 66)
        .padding(.horizontal, 8)
        .padding(.top, 6)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity)
        .background(AlmanacPalette.surface)
        .overlay(alignment: .top) {
            AlmanacRule()
        }
        // The bar now sits in the layout flow, so the surface is extended past
        // the safe area to keep the home indicator on the bar's own colour.
        .background(AlmanacPalette.surface.ignoresSafeArea(edges: .bottom))
        .accessibilityElement(children: .contain)
        // The UI tests' `isRevealed` reads the bar's top edge from this.
        .accessibilityIdentifier("almanac-tab-bar")
    }

    /// The quick-log action, in the bar's own flow rather than floated above
    /// it. It used to be an overlay offset upward out of the bar, which put
    /// the top of a 52pt target over the scrolling content underneath — a tap
    /// there went to quick log instead of the row that owned it. In the flow
    /// it has a column of its own, so no destination can sit under it. The
    /// shadow replaces the overlap as the thing that lifts the action off the
    /// bar.
    private var quickLogButton: some View {
        Button(action: quickLog) {
            Image(systemName: AlmanacIcon.quickAdd)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(AlmanacPalette.onAccent)
                .frame(width: 52, height: 52)
                .background(AlmanacPalette.accent)
                .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
                .shadow(color: AlmanacPalette.accent.opacity(0.28), radius: 10, y: 4)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        // Lifted to sit on the tab icons' line. A destination column is
        // `iconWell + iconGap + captionLine` tall and centred in the row,
        // which leaves its icon well high in that column; the action is full
        // height, so it is raised by half of everything below the icon well
        // rather than hanging low against its neighbours.
        .alignmentGuide(VerticalAlignment.center) { dim in
            dim.height / 2 + (Self.iconGap + Self.captionLine) / 2
        }
        .accessibilityLabel("Add a record")
        .accessibilityHint("Choose water, food, training, or digestion")
        .accessibilityIdentifier("quick-log")
    }

    private func destinationButton(_ tab: AppTab) -> some View {
        Button {
            select(tab)
        } label: {
            VStack(spacing: Self.iconGap) {
                Image(systemName: tab.icon)
                    .font(.system(size: 18, weight: selection == tab ? .semibold : .regular))
                    .frame(width: 36, height: Self.iconWell)
                    .background(selection == tab ? AlmanacPalette.surfaceMuted : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                Text(tab.title)
                    .font(AlmanacTypography.font(.caption))
                    // Five captions in one row: at xLarge, "Settings" is ~62pt
                    // in a ~75pt slot, so a larger size truncates it. The
                    // clamp is on the caption only; VoiceOver reads the label.
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
            }
            .foregroundStyle(selection == tab ? AlmanacPalette.accent : AlmanacPalette.textSecondary)
            .frame(maxWidth: .infinity, minHeight: AlmanacMetrics.minimumControl)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(selection == tab ? [.isSelected, .isButton] : .isButton)
        // The bar is hand-built rather than a `TabView`, which means it does not
        // inherit the system's handle on its own items — and a custom bar with
        // no identifier is ambiguous to every test the moment a screen is
        // pushed. "Journal" then names two buttons at once: this tab and the
        // navigation bar's back button, which is labelled with the screen it
        // came from. That is not a test-only problem; it is the same collision a
        // screen reader user hits, so the identifier is part of the bar rather
        // than a testing convenience bolted on.
        .accessibilityIdentifier(Self.identifier(for: tab))
    }

    static func identifier(for tab: AppTab) -> String { "tab-\(tab.rawValue)" }
}

/// All access to this connection stays on the main actor. The core owns SQL,
/// migrations and revisions; views only submit explicit editing requests.
@MainActor
final class LaboratoryModel: ObservableObject {
    @Published private(set) var store: LabStore?
    @Published private(set) var catalog: LabCatalogStore?
    /// Exposed so other models (`HydrationModel`) can share this connection
    /// instead of opening a second one to the same SQLite file.
    @Published private(set) var db: Database?
    @Published private(set) var generation = 0
    @Published private(set) var startupError: String?
    /// Where imports are recorded. Exposed so the import screen records
    /// through the same handle rather than building a second store over the
    /// same file — and it is optional only because `db` is: it exists exactly
    /// when the database does.
    @Published private(set) var importJobs: LabImportJobStore?

    init() { open() }

    func open() {
        do {
            // The database lives in the App Group container so the widgets can
            // open the same file; `AppGroupDatabase` adopts a pre-App-Group
            // install's Application Support copy on first launch.
            try AppGroupDatabase.adoptLegacyData()
            let db = try AppGroupDatabase.open()
            // Restore rehearses this same call on a backup before swapping it
            // in, so a step that can fail on stored data goes inside it.
            try LaunchContent.load(into: db)
            // Checked here as well as in the test suite: shipping an uncredited
            // source must not reach a user's device.
            try AttributionAudit.assertAttributed(AttributionCatalog.bundledSourceIds)
            self.catalog = LabCatalogStore(db: db)
            self.db = db
            // A Backups folder an earlier version made must also stay out of
            // iCloud and computer backups. Never a reason not to open.
            try? BackupService.prepareFolder(at: BackupView.backupsDirectory)
            let store = LabStore(db: db)
            self.store = store
            self.importJobs = LabImportJobStore(db: db)
            #if DEBUG
            try LabReportFixture.seedIfNeeded(into: store)
            // The only way anything is ever planted here is a launch argument
            // naming it; `fromLaunchArguments` returns nil for every ordinary
            // launch, and `VitalsSeedPlanTests` pins that. The `#if DEBUG` is a
            // second gate, not the first.
            //
            // It does **not** keep `VitalsSeedPlan` out of a Release binary —
            // checked: the type and the argument string are both present there,
            // because AlmanacCore is compiled whole into the app. What the gate
            // removes is the only call site, so a Release build cannot reach
            // `apply` at all. Reachability, not absence, is the claim.
            //
            // It runs here rather than in a view because a UI test relaunches the
            // app and then drives it: the readings have to be in place before the
            // first screen reads them. See `VitalsSeedPlan` for why the editor's
            // own date picker could not be driven instead.
            if let plan = VitalsSeedPlan.fromLaunchArguments(ProcessInfo.processInfo.arguments) {
                try plan.apply(into: VitalsRecordStore(db: db))
            }
            // Same two gates, for the same reason: no screen creates a recipe,
            // so a Kitchen UI test has nothing to find without one. See
            // `KitchenSeedPlan`.
            if let plan = KitchenSeedPlan.fromLaunchArguments(ProcessInfo.processInfo.arguments) {
                try plan.apply(into: db)
            }
            // And for readiness history: the app scores only today, so a chart
            // with past days needs them planted. See `ReadinessHistorySeedPlan`.
            if let plan = ReadinessHistorySeedPlan.fromLaunchArguments(ProcessInfo.processInfo.arguments) {
                try plan.apply(into: db)
            }
            // Same two gates. The shift editor persists and the simulator's
            // database is shared across runs, so a UI test names the schedule
            // it starts from. See `ShiftSeedPlan`.
            if let plan = ShiftSeedPlan.fromLaunchArguments(ProcessInfo.processInfo.arguments) {
                try plan.apply(into: db, now: Date(), timeModel: TimeModel(timeZone: .current))
            }
            // Same two gates, for the body figure. See `FigureSeedPlan`.
            if let plan = FigureSeedPlan.fromLaunchArguments(ProcessInfo.processInfo.arguments) {
                try plan.apply(into: db, now: Date(), timeModel: TimeModel(timeZone: .current))
            }
            // Same two gates, for an exercise no longer in the library. See
            // `HiddenExerciseSeedPlan`.
            if let plan = HiddenExerciseSeedPlan.fromLaunchArguments(ProcessInfo.processInfo.arguments) {
                try plan.apply(into: db, now: Date(), timeModel: TimeModel(timeZone: .current))
            }
            // Same two gates, for a person rather than a test: months of
            // history across every module, so the app can be looked at as it
            // is after long use. See `DemoHistorySeedPlan`.
            if let plan = DemoHistorySeedPlan.fromLaunchArguments(ProcessInfo.processInfo.arguments) {
                try plan.apply(into: db)
            }
            // Same two gates: a UI test asks to see "Which fasts do you keep?"
            // again, whatever an earlier run answered.
            if ProcessInfo.processInfo.arguments.contains(FastingCoordinator.askFastsAgainArgument) {
                try FastingCoordinator(db: db).forgetFastsQuestionAnswer()
            }
            #endif
            startupError = nil
        } catch {
            // Never reset or replace a database after a failed migration/open.
            startupError = String(describing: error)
        }
    }

    func changed() { generation += 1 }

    /// Pull-based reconciliation: works out how past imports went and links the
    /// rows the catalog can now resolve.
    ///
    /// Called on foreground alongside the other `ensure…` passes, and **not**
    /// from the import button. Whether a row matched is a property of the file
    /// *and the catalog*, and the catalog gains aliases long after any given
    /// import — so deciding it at the import would freeze the wrong answer into
    /// the record. One query when there is nothing to do, and only the stale
    /// jobs are examined after that, which is what keeps this off the critical
    /// path: ask what varies within a pass and read the rest once
    /// (the rule `NotificationPlannerCostTests` pins for the planner).
    ///
    /// Returns how many jobs it closed, so a caller can tell "nothing to do"
    /// from "ran and found nothing".
    @discardableResult
    func reconcileImportJobs() -> Int {
        guard let db else { return 0 }
        do {
            let closed = try LabImportJobReconciler(db: db).reconcile()
            if closed > 0 { changed() }
            return closed
        } catch {
            // A stale count is the cost of missing this call, not a reason to
            // put an alert in front of someone about their own laboratory data.
            return 0
        }
    }
}

/// Asks before a tab tap or Back drops what was typed in the open form.
///
/// On the shell and not on the form: a tab can be tapped from a screen the form
/// pushed, where the form itself can show nothing.
private struct UnsavedChangesQuestion: ViewModifier {
    @ObservedObject var tabs: TabCoordinator
    @State private var error: String?

    func body(content: Content) -> some View {
        content
            .alert("Save your changes?", isPresented: Binding(
                get: { tabs.heldMove != nil },
                set: { if !$0 { tabs.heldMove = nil } }
            ), presenting: tabs.heldMove) { move in
                Button("Save") {
                    do {
                        try tabs.form?.save()
                        move()
                    } catch { self.error = String(describing: error) }
                }
                Button("Discard changes", role: .destructive) {
                    tabs.form?.discard()
                    move()
                }
                Button("Keep editing", role: .cancel) {}
            } message: { _ in
                Text("What you changed in Profile is not saved yet.")
            }
            .background { Color.clear.editorError($error) }
    }
}

struct EditorFailure: Error, LocalizedError, CustomStringConvertible {
    let message: String
    var errorDescription: String? { message }
    /// Many editors show `String(describing: error)`, which would otherwise
    /// read `EditorFailure(message: "…")`.
    var description: String { message }
}

func optionalText(_ text: String) -> String? { text.isEmpty ? nil : text }
func dateLabel(_ date: PartialDateTime) -> String {
    date.isKnown ? date.text : String(localized: "Date unknown")
}
func readable(_ raw: String) -> String { raw.replacingOccurrences(of: "_", with: " ").capitalized }
/// An exercise's type in the app's language, from its stored English value.
func prescriptionTypeName(_ raw: String) -> String {
    PrescriptionKind(rawValue: raw)?.displayName ?? readable(raw)
}

/// One bout's numbers in the words its prescription type calls for, or nil when
/// it records none of them: a timed hold has no load in it.
func performanceLabel(_ kind: PrescriptionKind, _ values: BoutActuals) -> String? {
    var parts: [String] = []
    if let sets = values.sets { parts.append(String(localized: "\(sets)×")) }
    if kind.recordsReps, let reps = values.reps { parts.append(NumberDisplay.localized(String(reps))) }
    if kind.recordsRounds, let rounds = values.rounds { parts.append(String(localized: "\(rounds) rounds")) }
    if kind.recordsLoad, let load = values.loadKg {
        parts.append(String(localized: "\(AlmanacNumber.compact(load)) kg"))
    }
    if kind.recordsDuration, let seconds = values.durationSeconds {
        let total = Int(saturating: seconds.rounded())
        let minutes = total / 60, rest = total % 60
        parts.append(total < 60 ? String(localized: "\(total)s")
            : rest == 0 ? String(localized: "\(minutes) min") : String(localized: "\(minutes)m \(rest)s"))
    }
    if kind.recordsDistance, let meters = values.distanceMeters {
        parts.append(String(localized: "\(AlmanacNumber.compact(meters)) m"))
    }
    return parts.isEmpty ? nil : parts.joined(separator: " ")
}

extension View {
    /// One error surface for every editor. The alert used to be titled "Could
    /// not complete the action" for everything — a bad number, a duplicate
    /// measurement, a failed import — which is the most default string in the
    /// app and told the reader nothing. The title is the specific failure the
    /// store raised, so it names what happened; the body stays the store's
    /// own wording, which already says how to fix it.
    func editorError(_ message: Binding<String?>) -> some View {
        alert(errorTitle(message.wrappedValue), isPresented: Binding(
            get: { message.wrappedValue != nil },
            set: { if !$0 { message.wrappedValue = nil } }
        )) {
            Button("OK", role: .cancel) { message.wrappedValue = nil }
        } message: { Text(message.wrappedValue ?? "") }
    }

    private func errorTitle(_ message: String?) -> String {
        guard let message, !message.isEmpty else { return String(localized: "Something went wrong") }
        // A message that already begins with what went wrong is its own title.
        let sentence = message.split(separator: "\n").first.map(String.init) ?? message
        if let first = sentence.split(separator: ".").first, first.count > 12 {
            return String(first).trimmingCharacters(in: .whitespaces)
        }
        return sentence
    }
}

/// How exactly the date is known, then a list for each part that needs. Nothing
/// is filled in: a DatePicker would invent the parts a report leaves out.
@MainActor
struct PartialDateFields: View {
    @Binding private var text: String
    @Binding private var precision: TimePrecision
    @State private var parts: DateParts
    /// What was stored. Put back when the person returns to it, so opening the
    /// lists and changing nothing is not a correction.
    private let stored: (text: String, precision: TimePrecision)

    init(text: Binding<String>, precision: Binding<TimePrecision>, stored: PartialDateTime) {
        _text = text
        _precision = precision
        _parts = State(initialValue: DateParts(text: stored.text) ?? DateParts())
        self.stored = (stored.text, stored.precision)
    }

    var body: some View {
        Group {
            Picker("Precision", selection: $precision) {
                ForEach(TimePrecision.allCases, id: \.self) { Text(readable($0.rawValue)).tag($0) }
            }
            .accessibilityIdentifier("lab-date-precision")
            if precision == .unknown {
                Text("Date unknown").foregroundStyle(.secondary)
            } else {
                DatePartPickers(parts: $parts, precision: precision, id: "lab-date")
                if precision.rank >= TimePrecision.hour.rank {
                    Text("Choose a time zone only if the report states one.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .onChange(of: parts) { _, _ in write() }
        .onChange(of: precision) { _, _ in write() }
    }

    private func write() {
        let unchanged = precision == stored.precision && parts.isUnchanged(from: stored.text)
        text = unchanged ? stored.text : parts.text(precision) ?? ""
    }
}

func editedDate(text: String, precision: TimePrecision, original: PartialDateTime = .unknown) throws -> PartialDateTime {
    if precision == .unknown { return .unknown }
    if text == original.text && precision == original.precision { return original }
    guard let date = PartialDateTime(storedText: text, precision: precision, zone: original.zone), date.span != nil else {
        throw EditorFailure(message: String(localized: "Choose every part of the date, or set the precision to Unknown."))
    }
    return date
}

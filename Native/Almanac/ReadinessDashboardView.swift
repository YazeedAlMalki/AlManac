import SwiftUI
import AlmanacCore

@MainActor
struct ReadinessDashboardView: View {
    @ObservedObject var model: ReadinessModel
    @ObservedObject var trainingModel: TrainingModel
    @ObservedObject var hydrationModel: HydrationModel
    @ObservedObject var nutritionModel: NutritionModel
    @ObservedObject var trackingModel: TrackingCalendarModel
    @ObservedObject var fastingModel: FastingModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.tabCoordinator) private var tabs
    @State private var checkingIn = false
    @State private var recoveryDayError: String?

    /// The action for a row that opens a feature.
    ///
    /// Returns `nil` rather than a no-op closure when there is no coordinator,
    /// because `AlmanacMetricRow` treats `nil` as "this row is a reading" and
    /// would draw a button that does nothing. A dead button is a lie about what
    /// is tappable; a plain row is just a row.
    private func goTo(_ route: AppRoute) -> (() -> Void)? {
        guard let tabs else { return nil }
        return { tabs.go(to: route) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: AlmanacMetrics.sectionGap) {
                    masthead
                    if fastingModel.needsFastsQuestion {
                        FastsQuestionCard(model: fastingModel)
                    }
                    readinessCard
                    recommendation
                    recoveryDay

                    Button {
                        checkingIn = true
                    } label: {
                        Label(
                            model.outcome?.state == .final ? String(localized: "Edit mood & soreness") : String(localized: "Complete today’s check-in"),
                            systemImage: model.outcome?.state == .final ? AlmanacIcon.edit : AlmanacIcon.check
                        )
                    }
                    .buttonStyle(AlmanacPrimaryButtonStyle())

                    dailyRecord
                    inputs

                    VStack(alignment: .leading, spacing: 14) {
                        AlmanacSectionHeader(title: String(localized: "Rhythm"), detail: String(localized: "Month to date"))
                        EditorialRhythmCalendarView(model: trackingModel)
                    }

                    if trainingModel.todaysSummary != nil {
                        trainingDetailCard
                    }

                    FeedbackPromptView(model: model)
                }
                .frame(maxWidth: AlmanacMetrics.contentWidth, alignment: .leading)
                .padding(.horizontal, AlmanacMetrics.screenInset)
                .padding(.top, 22)
                .padding(.bottom, 36)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .refreshable { refresh() }
            .task { refresh() }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $checkingIn) {
                MoodSorenessCheckInView(model: model) {
                    trackingModel.refresh()
                }
            }
            .editorError($recoveryDayError)
            .almanacScreen()
        }
    }

    private var masthead: some View {
        VStack(alignment: .leading, spacing: 8) {
            AlmanacEyebrow(text: Date.now.formatted(.almanacDateTime.weekday(.wide).day().month(.wide)))
            Text("Today")
                .font(AlmanacTypography.font(.screenTitle))
                .foregroundStyle(AlmanacPalette.textPrimary)
            Text(greeting)
                .font(AlmanacTypography.font(.body))
                .foregroundStyle(AlmanacPalette.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    /// The one object Today is about, so it is the one panel with a filled
    /// surface; everything below it is a ruled area of the page.
    private var readinessCard: some View {
        let outcome = model.outcome
        let isFinal = outcome?.state == .final

        return AlmanacCard(prominent: true) {
            VStack(alignment: .leading, spacing: 18) {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 12) {
                        AlmanacEyebrow(text: String(localized: "Readiness"))
                        readinessValue(outcome)
                        if let confidence = outcome?.confidence {
                            AlmanacStatusMark(
                                text: AlmanacReadinessPresentation.confidenceLabel(confidence),
                                tone: AlmanacReadinessPresentation.confidenceTone(confidence)
                            )
                        }
                    }
                } else {
                    HStack(alignment: .top, spacing: 18) {
                        VStack(alignment: .leading, spacing: 4) {
                            AlmanacEyebrow(text: readinessStateLabel(outcome))
                            readinessValue(outcome)
                        }

                        Spacer(minLength: 12)

                        if let confidence = outcome?.confidence {
                            AlmanacStatusMark(
                                text: AlmanacReadinessPresentation.confidenceLabel(confidence),
                                tone: AlmanacReadinessPresentation.confidenceTone(confidence)
                            )
                            .multilineTextAlignment(.trailing)
                        }
                    }
                }

                AlmanacRule()

                VStack(alignment: .leading, spacing: 8) {
                    Text(readinessHeadline(outcome))
                        .font(AlmanacTypography.font(.sectionTitle))
                        .foregroundStyle(AlmanacPalette.textPrimary)
                    Text(readinessDetail(outcome))
                        .font(AlmanacTypography.font(.body))
                        .foregroundStyle(AlmanacPalette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    // A failed read belongs here rather than below the card,
                    // because the detail line above gives *advice* — "connect
                    // Apple Health or log your check-in" — that is worse than
                    // useless when the actual problem is that the read failed.
                    if let problem = model.readProblem {
                        AlmanacProblemNote(text: problem)
                    }
                    if let problem = model.saveProblem {
                        AlmanacProblemNote(text: problem)
                    }
                    // §9.8's "limited comparable shift data" / "Ramadan
                    // context — calibrating". Below the problem notes because
                    // it is a caveat about the number above, not a fault, and a
                    // user should read the caveat *after* the reading.
                    if let notice = model.baselineNotice {
                        Text(notice.text)
                            .font(AlmanacTypography.font(.caption))
                            .foregroundStyle(AlmanacPalette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("readiness-baseline-notice")
                    }
                    // §13.2's "circadian context as a filter": the same fact the
                    // correlations narrow on, shown where the day's own context
                    // is already being explained. With no shift schedule this is
                    // nil and the line does not appear at all.
                    if let circadian = model.circadianLine {
                        Text(circadian)
                            .font(AlmanacTypography.font(.caption))
                            .foregroundStyle(AlmanacPalette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("readiness-circadian-line")
                    }
                }

                if let outcome {
                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: 8) {
                            AlmanacStatusMark(text: isFinal ? String(localized: "Final") : String(localized: "Provisional"), tone: isFinal ? .good : .neutral)
                            if let day = model.calibrationDay {
                                AlmanacStatusMark(text: String(localized: "Preliminary · day \(day) of 21"), tone: .neutral)
                            }
                            if !outcome.missingInputs.isEmpty {
                                Text("\(outcome.missingInputs.count) inputs missing")
                                    .font(AlmanacTypography.font(.caption))
                                    .foregroundStyle(AlmanacPalette.textSecondary)
                            }
                        }
                    } else {
                        HStack(spacing: 10) {
                            AlmanacStatusMark(text: isFinal ? String(localized: "Final") : String(localized: "Provisional"), tone: isFinal ? .good : .neutral)
                            if let day = model.calibrationDay {
                                AlmanacStatusMark(text: String(localized: "Day \(day) of 21"), tone: .neutral)
                            }
                            if !outcome.missingInputs.isEmpty {
                                Text("\(outcome.missingInputs.count) inputs missing")
                                    .font(AlmanacTypography.font(.caption))
                                    .foregroundStyle(AlmanacPalette.textSecondary)
                            }
                        }
                    }
                }
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.45), value: model.outcome?.score)
    }

    @ViewBuilder
    private var recommendation: some View {
        if let recommendation = model.outcome?.recommendation, !recommendation.isEmpty {
            AlmanacCard {
                VStack(alignment: .leading, spacing: 10) {
                    AlmanacSectionHeader(title: String(localized: "For this cycle"))
                    Text(ReadinessText.display(recommendation))
                        .font(AlmanacTypography.font(.body))
                        .foregroundStyle(AlmanacPalette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("readiness-recommendation")
                }
            }
        }
    }

    /// §9.6's "manually selected recovery day (user set via UI)".
    ///
    /// A switch that writes the moment it moves, not a choice confirmed with
    /// Save, so it stays changeable for as long as the screen is open — the
    /// readiness switch on a training session behaves the same way. It sits
    /// right under the recommendation because that is the only thing it
    /// changes; the score above is untouched by it.
    ///
    /// Worded as the person's own call. §9.6 keeps a recovery day apart from a
    /// planned rest day by who planned it, so this never says "rest day".
    private var recoveryDay: some View {
        AlmanacCard {
            Toggle(isOn: Binding(
                get: { model.isRecoveryDay },
                set: { declared in
                    do { try model.setRecoveryDay(declared) } catch {
                        recoveryDayError = String(describing: error)
                    }
                }
            )) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Recovery day")
                        .font(AlmanacTypography.font(.bodyMedium))
                        .foregroundStyle(AlmanacPalette.textPrimary)
                    Text("Your own call for today. It changes the advice, not the score.")
                        .font(AlmanacTypography.font(.caption))
                        .foregroundStyle(AlmanacPalette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(AlmanacPalette.accent)
            .accessibilityIdentifier("recovery-day-toggle")
        }
    }

    private var dailyRecord: some View {
        VStack(alignment: .leading, spacing: 14) {
            AlmanacSectionHeader(title: String(localized: "Today’s record"))
            AlmanacCard(padding: 0) {
                VStack(spacing: 0) {
                    AlmanacMetricRow(
                        icon: AlmanacIcon.sleep,
                        title: String(localized: "Sleep"),
                        value: model.sleepDurationMinutes.map(durationLabel) ?? "—",
                        detail: model.sleepDurationMinutes == nil ? String(localized: "No primary sleep episode available") : String(localized: "Primary sleep"),
                        tone: model.sleepDurationMinutes == nil ? .neutral : nil
                    )
                    AlmanacRule(inset: AlmanacRule.metricTextInset)
                    AlmanacMetricRow(
                        icon: AlmanacIcon.hydration,
                        title: String(localized: "Hydration"),
                        value: String(localized: "\(AlmanacNumber.compact(hydrationModel.todayTotal.value)) mL"),
                        detail: String(localized: "of \(AlmanacNumber.compact(hydrationGoal)) mL"),
                        tone: hydrationTone,
                        // A reading is a door. Each of these rows is the name of
                        // a feature, and Today is where someone first wonders
                        // *where* hydration is logged — so tapping the row takes
                        // them there, switching to Journal if it has to. Sleep
                        // has no row above it on purpose: it is read from Apple
                        // Health and nothing in Almanac writes it, so it is a
                        // reading, not a door, and a button that goes nowhere is
                        // worse than no button.
                        action: goTo(.hydration)
                    )
                    AlmanacRule(inset: AlmanacRule.metricTextInset)
                    AlmanacMetricRow(
                        icon: AlmanacIcon.nutrition,
                        title: String(localized: "Nutrition"),
                        value: nutritionValue,
                        detail: nutritionDetail,
                        // Keyed on the day's energy, not on `todaysTotals`: a
                        // drinks-only day has no food totals, and keying on
                        // those put a "minus.circle" nothing-here badge beside
                        // a real calorie figure.
                        tone: todaysEnergy == nil ? .neutral : nil,
                        action: goTo(.nutrition)
                    )
                    AlmanacRule(inset: AlmanacRule.metricTextInset)
                    AlmanacMetricRow(
                        icon: AlmanacIcon.training,
                        title: String(localized: "Training"),
                        value: trainingValue,
                        detail: trainingDetailText,
                        tone: trainingModel.todaysSummary == nil ? .neutral : nil,
                        action: goTo(.training)
                    )
                }
            }
        }
    }

    private var inputs: some View {
        AlmanacCard(padding: 20) {
            DisclosureGroup {
                VStack(spacing: 0) {
                    inputRows
                }
                .padding(.top, 14)
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Inputs used")
                            .font(AlmanacTypography.font(.bodyMedium))
                            .foregroundStyle(AlmanacPalette.textPrimary)
                        Text("What shaped today’s estimate")
                            .font(AlmanacTypography.font(.caption))
                            .foregroundStyle(AlmanacPalette.textSecondary)
                    }
                    Spacer()
                }
            }
            .font(AlmanacTypography.font(.body))
            .tint(AlmanacPalette.accent)
        }
    }

    private var inputRows: some View {
        VStack(spacing: 0) {
            inputRow(String(localized: "Sleep"), value: model.sleepDurationMinutes.map(durationLabel), missingValue: String(localized: "Not available"))
            AlmanacRule()
            // The two rows that were dead ends until §6.7's manual fallback
            // existed. They are doors now, and only because they became doors
            // honestly: tapping "Not available" used to do nothing at all, which
            // is the worst state to be in for a number the score is waiting on.
            // They lead to the editor rather than to a sync toggle, because a
            // person reading "Not available" here is someone with nothing
            // syncing them — asking them to go and fix a permission is a
            // different conversation from asking for the number they measured.
            metricDoor(String(localized: "Resting heart rate"), value: model.latestRHR.map { String(localized: "\(AlmanacNumber.compact($0)) bpm") },
                       missingValue: String(localized: "Not available"), identifier: "readiness-input-rhr")
            AlmanacRule()
            metricDoor(String(localized: "HRV"), value: model.latestHRV.map { String(localized: "\(AlmanacNumber.compact($0)) ms") },
                       missingValue: String(localized: "Not available"), identifier: "readiness-input-hrv")
            AlmanacRule()
            inputRow(String(localized: "Mood"), value: model.todayMood.map { String(localized: "\($0.score)/\(10)") }, missingValue: String(localized: "Not logged"))
            if let expected = model.expectedMood {
                expectedMoodLine(expected)
            }
            AlmanacRule()
            inputRow(String(localized: "Soreness"), value: model.todaySoreness.map { String(localized: "\($0.overallScore)/\(10)") }, missingValue: String(localized: "Not logged"))
        }
    }

    private var trainingDetailCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            AlmanacSectionHeader(title: String(localized: "Training detail"))
            AlmanacCard(padding: 0) {
                VStack(spacing: 0) {
                    if let summary = trainingModel.todaysSummary {
                        if let tonnage = summary.totalTonnageKg {
                            inputRow(String(localized: "Tonnage"), value: String(localized: "\(AlmanacNumber.compact(tonnage)) kg"), missingValue: nil)
                        }
                        if let distance = summary.totalDistanceMeters {
                            AlmanacRule()
                            inputRow(String(localized: "Distance"), value: String(localized: "\(AlmanacNumber.compact(distance)) m"), missingValue: nil)
                        }
                        if let duration = summary.totalDurationSeconds {
                            AlmanacRule()
                            inputRow(String(localized: "Time"), value: durationLabel(Int(saturating: duration.rounded())), missingValue: nil)
                        }
                        if let reps = summary.totalReps {
                            AlmanacRule()
                            inputRow(String(localized: "Reps"), value: NumberDisplay.localized(String(reps)), missingValue: nil)
                        }
                        if let rounds = summary.totalRounds {
                            AlmanacRule()
                            inputRow(String(localized: "Rounds"), value: NumberDisplay.localized(String(rounds)), missingValue: nil)
                        }
                        if let rpe = summary.averageRPE {
                            AlmanacRule()
                            inputRow(String(localized: "Average RPE"), value: NumberDisplay.localized(String(format: "%.1f/10", rpe)), missingValue: nil)
                        }
                    }
                }
            }
        }
    }

    /// The mood usually logged on today's shift, and how today's compares. The
    /// logged mood above is the person's and is never changed by this.
    private func expectedMoodLine(_ expected: ExpectedMood) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Usual on this shift: \(AlmanacNumber.compact(expected.average))/\(10)")
            if let logged = model.todayMood?.score {
                switch ShiftMoodExpectation.compare(logged: logged, with: expected) {
                case .higher: Text("Today is higher than usual.")
                case .asExpected: Text("Today is as usual.")
                case .lower: Text("Today is lower than usual.")
                }
            }
        }
        .font(AlmanacTypography.font(.caption))
        .foregroundStyle(AlmanacPalette.textSecondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 8)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("readiness-expected-mood")
    }

    private func inputRow(_ label: String, value: String?, missingValue: String?) -> some View {
        HStack {
            Text(label)
                .font(AlmanacTypography.font(.body))
                .foregroundStyle(AlmanacPalette.textPrimary)
            Spacer(minLength: 12)
            Text(value ?? missingValue ?? "—")
                .font(AlmanacTypography.font(.body).monospacedDigit())
                .foregroundStyle(value == nil ? AlmanacPalette.textSecondary : AlmanacPalette.textPrimary)
        }
        .padding(.vertical, 10)
    }

    /// `inputRow` as a door, keeping the row's own type and spacing.
    ///
    /// A plain `Button` with `.buttonStyle(.plain)` rather than
    /// `AlmanacMetricRowStyle`, because this row has no icon well and sits in a
    /// ruled stack rather than a card; what it borrows from `inputRow` is the
    /// reading's own typography and the 50pt target, so a door and a reading in
    /// the same column are the same size and do not shift when one becomes the
    /// other.
    private func metricDoor(_ label: String, value: String?, missingValue: String?,
                            identifier: String) -> some View {
        Button(action: goTo(.vitals) ?? {}) {
            inputRow(label, value: value, missingValue: missingValue)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(minHeight: AlmanacMetrics.minimumControl)
        .accessibilityHint(Text("Opens Vitals"))
        .accessibilityIdentifier(identifier)
    }

    private var hydrationGoal: Double {
        hydrationModel.hydrationSettings?.dailyGoalMilliliters ?? 2_000
    }

    private var hydrationTone: AlmanacStatusTone {
        guard hydrationModel.todayTotal.value >= hydrationGoal else { return .neutral }
        return .good
    }

    /// Food and drinks as one figure, or nil when neither was logged.
    ///
    /// Guarded on the combined total rather than on `mealsCounted > 0`, because
    /// a day of nothing but a logged drink is a real reading: keeping the food
    /// guard here would render an em dash and discard it.
    private var todaysEnergy: DayEnergy? {
        DayEnergy.total(food: nutritionModel.todaysTotals,
                        drinks: hydrationModel.todaysDrinkEnergy)
    }

    private var nutritionValue: String {
        guard let energy = todaysEnergy else { return "—" }
        return String(localized: "\(AlmanacNumber.compact(energy.kcal)) kcal")
    }

    private var nutritionDetail: String {
        todaysEnergy?.summary ?? String(localized: "No nutrition logged yet")
    }

    private var trainingValue: String {
        guard let summary = trainingModel.todaysSummary else { return "—" }
        if let duration = summary.totalDurationSeconds { return durationLabel(Int(saturating: duration.rounded())) }
        if let rounds = summary.totalRounds { return "\(rounds) rounds" }
        if let tonnage = summary.totalTonnageKg { return String(localized: "\(AlmanacNumber.compact(tonnage)) kg") }
        if let distance = summary.totalDistanceMeters { return "\(AlmanacNumber.compact(distance)) m" }
        return String(localized: "Logged")
    }

    private var trainingDetailText: String? {
        guard trainingModel.todaysSummary != nil else { return String(localized: "No session logged yet") }
        return String(localized: "Session recorded today")
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let name = model.displayName
        switch hour {
        case 5..<12: return String(localized: "Good morning, \(name)")
        case 12..<17: return String(localized: "Good afternoon, \(name)")
        default: return String(localized: "Good evening, \(name)")
        }
    }

    private func refresh() {
        model.refresh()
        trainingModel.refresh()
        hydrationModel.refresh()
        nutritionModel.refresh()
        trackingModel.refresh()
    }

    @ViewBuilder
    private func readinessValue(_ outcome: ReadinessOutcome?) -> some View {
        // The display face is reserved for a real reading. With no score there
        // is nothing to give it to, and the state is already stated by the
        // eyebrow above and the headline below, so the value slot stays empty
        // rather than repeating it in grey.
        if let score = outcome?.score {
            Text("\(score)")
                .font(AlmanacTypography.font(.display).monospacedDigit())
                .foregroundStyle(AlmanacPalette.textPrimary)
                .contentTransition(.numericText(value: Double(score)))
                .accessibilityIdentifier("readiness-score")
        }
    }

    /// The state of the reading, in words. Joining two words with a middle dot
    /// is a meta-string tic; the state is simply stated, and the card already
    /// says "Readiness" directly above it.
    private func readinessStateLabel(_ outcome: ReadinessOutcome?) -> String {
        guard let outcome, outcome.score != nil else { return String(localized: "Waiting on signals") }
        return outcome.state == .final ? String(localized: "Final") : String(localized: "Provisional")
    }

    private func readinessHeadline(_ outcome: ReadinessOutcome?) -> String {
        guard let outcome else { return String(localized: "Readiness is waiting") }
        if outcome.score == nil { return String(localized: "More signals are needed") }
        return outcome.textDescription.map(ReadinessText.display) ?? String(localized: "Today’s readiness assessment")
    }

    private func readinessDetail(_ outcome: ReadinessOutcome?) -> String {
        // A read failure produces no outcome, so without this the user is told
        // to connect Health or log a check-in — advice for a different problem,
        // given because a failed read and a missing baseline look identical from
        // here. The note below carries the real reason; this line stops giving
        // instructions that cannot help.
        if model.readProblem != nil {
            return String(localized: "The signals below could not be read just now.")
        }
        guard let outcome else {
            return String(localized: "Connect Apple Health or log today’s check-in. Almanac will not replace missing readings with zero.")
        }
        if outcome.score == nil {
            let missing = missingInputNames(outcome.missingInputs)
            return missing.isEmpty
                ? String(localized: "Almanac could not produce a defensible score from the available signals.")
                : String(localized: "Still needed: \(missing.formatted(.list(type: .and))).")
        }
        return String(localized: "This assessment combines the signals below. It describes today; it does not diagnose or prescribe.")
    }

    private func missingInputNames(_ inputs: [ReadinessInputKind]) -> [String] {
        inputs.map {
            switch $0 {
            case .sleep: return String(localized: "sleep")
            case .sleepQuality: return String(localized: "sleep quality")
            case .rhr: return String(localized: "resting heart rate")
            case .hrv: return String(localized: "HRV")
            case .mood: return String(localized: "mood")
            case .soreness: return String(localized: "soreness")
            }
        }
    }

    private func durationLabel(_ minutes: Int) -> String {
        let hours = minutes / 60
        let mins = minutes % 60
        return hours > 0 ? String(localized: "\(hours)h \(mins)m") : String(localized: "\(mins)m")
    }
}

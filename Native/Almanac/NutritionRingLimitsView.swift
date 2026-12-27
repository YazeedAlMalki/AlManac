import AlmanacCore
import SwiftUI

/// Settings → Nutrition ring: how far from a target still counts. Both fields
/// start empty and Almanac proposes nothing, because a filled-in number would
/// read as advice (owner, 2026-12-27).
@MainActor
struct NutritionRingLimitsView: View {
    let db: Database

    @State private var hit = ""
    @State private var off = ""
    @State private var calories: DayTarget?
    @State private var hasGoal = true
    @State private var saved = false
    @State private var error: String?

    private var typed: RingLimits? {
        guard let hit = Double(userInput: hit), let off = Double(userInput: off) else { return nil }
        return RingLimits(hitPercent: hit, offPercent: off)
    }

    var body: some View {
        Form {
            Section {
                field("Hit: up to", text: $hit, id: "ring-hit")
                field("Off: up to", text: $off, id: "ring-off")
                Button("Save", action: save).disabled(typed == nil).accessibilityIdentifier("ring-save")
                if saved { Text("Saved. It counts from today on.").accessibilityIdentifier("ring-saved") }
            } header: {
                Text("How far from a target still counts")
            } footer: {
                Text("A percentage of each target, from 0 to 100, with off larger than hit. Anything further away is well outside. The furthest value decides the ring, and past days keep the limits they had.")
            }
            if let calories, let typed {
                Section("With your calories") {
                    LabeledContent("Target", value: TargetRow.text(calories, of: .calories))
                    LabeledContent("Hit", value: range(calories, typed.hitPercent))
                    LabeledContent("Off", value: range(calories, typed.offPercent))
                }
            }
            if !hasGoal {
                Section {
                    Text("The ring also needs a goal, so there is something to judge by.")
                    NavigationLink("Goal and diet") { GoalAndDietView(db: db) }
                }
            }
        }
        .navigationTitle("Nutrition ring")
        .almanacModuleSurface()
        .onAppear(perform: load)
        .onChange(of: hit) { saved = false }
        .onChange(of: off) { saved = false }
        .editorError($error)
    }

    private func field(_ title: LocalizedStringKey, text: Binding<String>, id: String) -> some View {
        LabeledContent(title) {
            HStack(spacing: 4) {
                TextField("0", text: text)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .accessibilityIdentifier(id)
                Text(verbatim: "%")
            }
        }
    }

    /// The calories that would still count, on the sides that do.
    private func range(_ target: DayTarget, _ percent: Double) -> String {
        let slack = target.value * percent / 100
        let low = TargetRow.amount(target.value - slack, of: .calories)
        let high = TargetRow.amount(target.value + slack, of: .calories)
        switch target.direction {
        case .cap: return String(localized: "up to \(high)")
        case .floor: return String(localized: "from \(low)")
        case .band: return String(localized: "\(low) to \(high)")
        }
    }

    private func load() {
        do {
            let reader = TargetReader(db: db), today = try reader.today()
            calories = try reader.targets(on: today)?[.calories]
            hasGoal = calories != nil
            guard hit.isEmpty, off.isEmpty, let limits = try RingLimitsStore(db: db).limits(on: today) else { return }
            hit = AlmanacNumber.compact(limits.hitPercent)
            off = AlmanacNumber.compact(limits.offPercent)
        } catch { self.error = error.localizedDescription }
    }

    private func save() {
        guard let typed else { return }
        do {
            try RingLimitsStore(db: db).save(typed, from: TargetReader(db: db).today())
            saved = true
        } catch { self.error = error.localizedDescription }
    }
}

extension NutritionRingValue.Verdict {
    var title: String {
        switch self {
        case .hit: return String(localized: "Within target")
        case .off: return String(localized: "Outside target")
        case .mess: return String(localized: "Well outside target")
        case .stillOpen: return String(localized: "Day still open")
        case .notEnoughData: return String(localized: "Not enough data")
        }
    }

    /// A shape of its own for each, so none of them rests on color.
    var icon: String {
        switch self {
        case .hit: return "checkmark.circle.fill"
        case .off: return "exclamationmark.circle"
        case .mess: return "xmark.circle.fill"
        case .stillOpen: return "circle.dashed"
        case .notEnoughData: return "questionmark.circle"
        }
    }
}

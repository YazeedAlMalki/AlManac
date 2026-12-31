import SwiftUI
import AlmanacCore

/// The person's own details, and the choices that change what the app advises.
///
/// ## Why most of this is a picker and not a text field
///
/// `biologicalSex` was a free-text `TextField` until this was rewritten, and the
/// damage was real and silent: `BiologicalSex.parse` was case-sensitive, so the
/// `"Female"` a person typed became *not set*, which disabled calorie-target
/// generation with no error anywhere. A picker cannot be typed wrong, and a
/// parser that folds case is now a second line of defence rather than the only
/// one. The same applies to training experience, blood type and the unit basis —
/// each is a closed set that the column already enforces, and a text field is a
/// way to write a value the column does not accept.
///
/// Date of birth and sports are lists and height has limits and − / + for the
/// same reason (owner, 2026-12-30): a birthday typed "12/03/1990" was saved, and
/// quietly switched the calorie target off. Only the name and the e-mail
/// address are typed.
///
/// ## What is not here
///
/// No calorie target, no macro split, no generated anything. The goal screen owns
/// targets and this screen owns facts about the person; a target derived from a
/// fact is derived in one place.
struct ProfileView: View {
    let db: Database?
    @ObservedObject var readinessModel: ReadinessModel

    /// What is being typed. An object, so the shell can ask about it before the
    /// person is taken to another tab.
    @StateObject private var form = ProfileForm()
    @Environment(\.tabCoordinator) private var tabs
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            // Rows, each pushing its own screen onto the Settings stack this
            // screen is on. Built from `AppRoute.profileRows`, the same way the
            // Journal index is built from `AppRoute.menu`.
            Section {
                ForEach(AppRoute.profileRows) { route in
                    NavigationLink(value: route) {
                        Label(route.title, systemImage: route.icon)
                    }
                }
            }

            Section("Profile") {
                TextField("Display name", text: $form.draft.displayName)
                    .textContentType(.name)
                NumberField(String(localized: "Height (cm)"), text: $form.draft.height, entry: .height, id: "profile-height")
            }

            Section {
                DatePartPickers(parts: $form.draft.birthday, id: "birthday")
            } header: {
                Text("Date of birth")
            } footer: {
                if let storedBirthday = form.saved?.dateOfBirth, form.draft.birthday.isEmpty,
                   form.draft.birthday.isUnchanged(from: storedBirthday) {
                    Text("The saved date of birth, “\(storedBirthday)”, cannot be read. Choose it again.")
                        .accessibilityIdentifier("birthday-unreadable")
                }
            }

            Section("Sports") { SportsPicker(sports: $form.draft.sports) }

            Section {
                TextField("Email", text: $form.draft.email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("profile-email")
            } header: {
                Text("Email")
            } footer: {
                Text("Creating a backup needs a valid email address. It stays on this phone and is not sent anywhere.")
            }

            // Split from "Profile" because these three change *what the app
            // advises*, and a person looking for them should not have to read
            // past their own name to find out the app does not know their sex.
            Section {
                Picker("Biological sex", selection: $form.draft.biologicalSex) {
                    ForEach(BiologicalSex.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                Picker("Training experience", selection: $form.draft.trainingExperience) {
                    ForEach(TrainingExperience.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                Picker("Blood type", selection: $form.draft.bloodType) {
                    // The "not recorded" row is explicit. A `Picker` bound to an
                    // optional needs a tag matching `nil`, and without it the
                    // control opens on the first real option with nothing
                    // selected — which reads as "you are A+" to somebody who
                    // never touched it.
                    Text("Not recorded").tag(BloodType?.none)
                    ForEach(BloodType.allCases) { option in
                        Text(option.title).tag(BloodType?.some(option))
                    }
                }
            } header: {
                Text("Used to tailor advice")
            } footer: {
                Text(form.draft.trainingExperience.explanation)
            }

            // A `Picker` rather than a toggle: two states would have been simpler
            // and would have lost the thing people actually need to know, which is
            // that the numbers are stored in kilograms and pounds are a display
            // choice. Storing one and displaying two is why the same reading can
            // be formatted two ways, and why `BodyCompositionProgress` carries
            // its basis instead of reading a store.
            Section {
                Picker("Units", selection: $form.draft.unitBasis) {
                    ForEach(UnitBasis.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
            } header: {
                Text("Units")
            } footer: {
                Text("Weights are stored once. Switching this changes how they are shown, not what was recorded.")
            }

            Section {
                ForEach(FoodAllergen.allCases) { allergen in
                    // A toggle per allergen rather than a multi-select list: this is
                    // the operation a person performs most often, which is *removing*
                    // one, and "remove" wants a control you can hit without a
                    // confirmation step.
                    Toggle(isOn: binding(for: allergen)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(allergen.title)
                            Text(allergen.guidance)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    // The identifier, because the label is the title *and* the
                    // guidance sentence joined: `Toggle` combines its label's
                    // children, so a query by title matches nothing and a query by
                    // index breaks the day someone reorders the list. This is the
                    // same reasoning as `tab-<rawValue>` on the bottom bar.
                    .accessibilityIdentifier("allergen-\(allergen.rawValue)")
                }
            } header: {
                Text("Food allergies")
            } footer: {
                Text("Almanac hides foods whose name mentions one of these. It has no ingredient lists, so it cannot tell you a food is safe — read the label.")
            }
        }
        .navigationTitle("Profile")
        .almanacModuleSurface()
        // The system's Back cannot be stopped once it is tapped, nor can the
        // swipe, so with something to lose this one takes its place.
        .navigationBarBackButtonHidden(form.hasUnsavedChanges)
        .toolbar {
            if form.hasUnsavedChanges {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        if let tabs { tabs.leave { dismiss() } } else { dismiss() }
                    } label: {
                        Label("Settings", systemImage: "chevron.backward")
                    }
                    .accessibilityIdentifier("profile-back")
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                // "Profile saved" was a row at the end of the form, out of sight
                // from the fields.
                Button(form.wasSaved && !form.hasUnsavedChanges ? String(localized: "Saved") : String(localized: "Save"),
                       action: save)
                    .disabled(!form.hasUnsavedChanges)
            }
        }
        .task {
            // Again each time the screen comes back from one of its rows, so it
            // keeps what was typed.
            guard let db else { return }
            form.onSaved = readinessModel.refresh
            form.open(db)
            tabs?.form = form
        }
        .editorError($form.error)
    }

    /// A toggle that adds and removes, rather than binding to a mutable set.
    ///
    /// `Binding(get:set:)` because `Set` has no `subscript` setter that means
    /// "add or remove this one member" — the alternative is a `ForEach` over the
    /// set with an index, which breaks the moment two members sort together.
    private func binding(for allergen: FoodAllergen) -> Binding<Bool> {
        Binding(
            get: { form.draft.allergens.contains(allergen) },
            set: { isOn in
                if isOn { form.draft.allergens.insert(allergen) } else { form.draft.allergens.remove(allergen) }
            })
    }

    private func save() {
        do { try form.save() } catch { form.error = String(describing: error) }
    }
}

/// Profile's fields between opening and Save.
@MainActor
final class ProfileForm: ObservableObject, UnsavedForm {
    @Published var draft = ProfileDraft()
    @Published var error: String?
    /// Whether Save was tapped since the screen opened.
    @Published private(set) var wasSaved = false
    /// The record as stored. An old value the new limits refuse, such as a
    /// birthday typed as "1990", is kept until another is chosen.
    @Published private(set) var saved: UserProfile?
    @Published private var opened = ProfileDraft()
    /// Run after each save.
    var onSaved: () -> Void = {}
    private var db: Database?

    var hasUnsavedChanges: Bool { draft != opened }

    func open(_ db: Database) {
        self.db = db
        do {
            let store = ProfileStore(db: db)
            let profile = try store.profile()
            let stored = ProfileDraft(profile, allergens: try store.allergenSet())
            draft = draft.keepingEdits(since: opened, over: stored)
            (opened, saved) = (stored, profile)
        } catch {
            self.error = String(describing: error)
        }
    }

    func discard() { draft = opened }

    func save() throws {
        guard let db else { return }
        let name = draft.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            throw EditorFailure(message: String(localized: "Enter a display name."))
        }

        // What was saved and is left alone stays as it is, so an old value the
        // new limits refuse does not stop the rest of Profile being saved.
        let height = draft.height == opened.height ? saved?.heightCm
            : try NumberEntry.height.number(in: draft.height, named: String(localized: "Height (cm)"))

        let today = TimeModel(timeZone: .current).logicalDay(Date()).value
        let sameBirthday = draft.birthday.isUnchanged(from: saved?.dateOfBirth)
        switch sameBirthday ? nil : draft.birthday.birthdayProblem(today: today) {
        case .incomplete:
            throw EditorFailure(message: String(localized: "Choose the year, month and day of birth, or none of them."))
        case .afterToday:
            throw EditorFailure(message: String(localized: "The date of birth is in the future."))
        case nil: break
        }

        let email = draft.email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard email.isEmpty || ProfileEmail.isValid(email) else {
            throw EditorFailure(message: String(localized: "Enter a valid email address, like name@example.com."))
        }

        let store = ProfileStore(db: db)
        try store.updateDisplayName(name)
        try store.updateDateOfBirth(sameBirthday ? saved?.dateOfBirth : draft.birthday.text(.day))
        // Written through `parse`, never the raw text. `.notSet` round-trips
        // to `nil` — the column stores an absence as NULL, and writing the
        // literal string "not_set" would be a value the parser and the column
        // both have to special-case.
        try store.updateBiologicalSex(draft.biologicalSex.isSet ? draft.biologicalSex.rawValue : nil)
        try store.updateHeight(height)
        try store.updateSports(draft.sports)
        try store.updateFirstName(optionalText(draft.firstName.trimmingCharacters(in: .whitespacesAndNewlines)))
        try store.updateLastName(optionalText(draft.lastName.trimmingCharacters(in: .whitespacesAndNewlines)))
        try store.updateEmail(email)
        try store.updateUnitBasis(draft.unitBasis)
        try store.updateTrainingExperience(draft.trainingExperience)
        try store.updateBloodType(draft.bloodType)
        try store.setAllergens(draft.allergens)

        opened = draft
        open(db)
        wasSaved = true
        onSaved()
    }
}

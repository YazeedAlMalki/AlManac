import Testing
@testable import AlmanacCore

@Suite("The list of sports")
struct SportListTests {
    @Test("It has the common ones, once each, and nothing that is not a sport")
    func theList() {
        for sport in ["Soccer", "Running", "Swimming", "Padel", "Tennis", "Traditional Strength Training"] {
            #expect(SportList.all.contains(sport), "\(sport)")
        }
        for other in ["Other", "Transition", "Cooldown", "Play", "Preparation and Recovery"] {
            #expect(!SportList.all.contains(other), "\(other)")
        }
        #expect(Set(SportList.all).count == SportList.all.count)
    }

    @Test("Text typed before the list is matched to it, whatever its case")
    func typedText() {
        #expect(SportList.tidied(["running", " TENNIS ", "table tennis"]) == ["Running", "Tennis", "Table Tennis"])
    }

    @Test("A sport the list does not know is kept as it was typed")
    func unknownIsKept() {
        #expect(SportList.tidied(["Camel racing", "", "  ", "camel racing"]) == ["Camel racing"])
        #expect(SportList.title(of: "Camel racing") == "Camel racing")
    }

    @Test("A sport already chosen is not offered again")
    func choices() {
        let choices = SportList.choices(besides: ["Running", "Camel racing"])
        #expect(!choices.contains("Running"))
        #expect(choices.count == SportList.all.count - 1)
    }

    @Test("A sport Apple Health names is called what a synced workout is called")
    func sameNamesAsWorkouts() {
        #expect(SportList.title(of: "Track and Field") == WorkoutActivity.displayName(forStored: "Track and Field"))
    }
}

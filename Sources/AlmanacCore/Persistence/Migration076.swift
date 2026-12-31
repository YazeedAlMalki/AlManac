import Foundation

/// Migration 076: free-exercise-db's photos leave the app.
///
/// Their first publisher has said since August 2020 that they were taken from
/// the internet, so none carries a licence the owner allows (2026-12-31). The
/// 138 exercises with an approved drawing take it. The other 645 are hidden,
/// because every visible exercise must have a picture and the app does not open
/// otherwise (`ExerciseGraphicAudit`).
///
/// Hidden, never erased, as in Migration 035: the row, its id and its name stay,
/// so a set logged against it still resolves. One a person already deleted keeps
/// its own date. On a new phone the table is empty and this does nothing.
///
/// The seed cannot make these changes: it stops early once the source rows are
/// in. The list is written out here, not read from the bundled library, so a
/// later change to the library cannot change what this migration did.
public enum Migration076_ExercisePictures: Migration {
    public static let version = 76
    public static let name = "exercise_pictures"

    public static func up(_ db: Database) throws {
        for line in drawings.split(separator: "\n") {
            let parts = line.split(separator: "|").map(String.init)
            try db.run("""
            UPDATE exerciseCatalog SET graphicPath = ?, updatedAt = ?
            WHERE sourceId = 'free-exercise-db' AND exerciseId = ?;
            """, [.text(parts[1]), .text(iso), .text(parts[0])])
        }
        // Whatever still names a photo has no replacement.
        try db.run("""
        UPDATE exerciseCatalog SET deletedAt = COALESCE(deletedAt, ?), graphicPath = NULL, updatedAt = ?
        WHERE graphicPath LIKE 'free-exercise-db/%';
        """, [.text(iso), .text(iso)])
    }

    private static var iso: String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f.string(from: Date())
    }

    /// `exerciseId|picture`: the matches that passed the check by eye
    /// (`tools/exercises/picture-matches.json`).
    private static let drawings = """
        Air_Bike|everkinetic/0284-tension.png
        Ankle_Circles|everkinetic/0270-tension.png
        Band_Pull_Apart|open-exercise-art/band-pull-apart.png
        Barbell_Ab_Rollout_-_On_Knees|everkinetic/0286-tension.png
        Barbell_Ab_Rollout|everkinetic/0285-tension.png
        Barbell_Curls_Lying_Against_An_Incline|everkinetic/0215-tension.png
        Barbell_Hack_Squat|everkinetic/0125-tension.png
        Barbell_Lunge|everkinetic/0114-tension.png
        Barbell_Rear_Delt_Row|open-exercise-art/barbell-rear-delt-row.png
        Barbell_Seated_Calf_Raise|everkinetic/0272-tension.png
        Barbell_Squat_To_A_Bench|everkinetic/0133-tension.png
        Barbell_Step_Ups|everkinetic/0134-tension.png
        Bent-Arm_Barbell_Pullover|everkinetic/0045-tension.png
        Bent-Arm_Dumbbell_Pullover|everkinetic/0046-tension.png
        Bent-Knee_Hip_Raise|everkinetic/0287-tension.png
        Cable_Crossover|everkinetic/0048-tension.png
        Cable_Hip_Adduction|everkinetic/0135-tension.png
        Cable_Incline_Pushdown|everkinetic/0163-tension.png
        Cable_Incline_Triceps_Extension|everkinetic/0164-tension.png
        Cable_Internal_Rotation|everkinetic/0034-tension.png
        Cable_Lying_Triceps_Extension|everkinetic/0165-tension.png
        Cable_One_Arm_Tricep_Extension|everkinetic/0166-tension.png
        Cable_Preacher_Curl|everkinetic/0217-tension.png
        Cable_Shrugs|open-exercise-art/cable-shrug.png
        Chin-Up|open-exercise-art/chin-up.png
        Close-Grip_EZ_Bar_Curl|everkinetic/0218-tension.png
        Cross-Body_Crunch|everkinetic/0289-tension.png
        Cross_Body_Hammer_Curl|everkinetic/0221-tension.png
        Crunch_-_Legs_On_Exercise_Ball|open-exercise-art/legs-on-ball-crunch.png
        Cuban_Press|everkinetic/cuban-dumbbell-press-3.png
        Decline_Close-Grip_Bench_To_Skull_Crusher|everkinetic/0168-tension.png
        Decline_Crunch|everkinetic/0292-tension.png
        Decline_Dumbbell_Bench_Press|everkinetic/0052-tension.png
        Decline_Dumbbell_Flyes|open-exercise-art/decline-dumbbell-fly.png
        Decline_Dumbbell_Triceps_Extension|everkinetic/0169-tension.png
        Decline_EZ_Bar_Triceps_Extension|everkinetic/0170-tension.png
        Decline_Oblique_Crunch|everkinetic/0293-tension.png
        Dumbbell_Lunges|everkinetic/0115-tension.png
        Dumbbell_Lying_One-Arm_Rear_Lateral_Raise|everkinetic/0037-tension.png
        Dumbbell_Lying_Rear_Lateral_Raise|everkinetic/0023-tension.png
        Dumbbell_One-Arm_Shoulder_Press|everkinetic/0038-tension.png
        Dumbbell_One-Arm_Triceps_Extension|everkinetic/0173-tension.png
        Dumbbell_One-Arm_Upright_Row|everkinetic/0039-tension.png
        Dumbbell_Prone_Incline_Curl|open-exercise-art/prone-incline-dumbbell-curl.png
        Dumbbell_Rear_Lunge|everkinetic/0129-tension.png
        Dumbbell_Seated_One-Leg_Calf_Raise|everkinetic/0276-tension.png
        Dumbbell_Shoulder_Press|open-exercise-art/dumbbell-shoulder-press.png
        Dumbbell_Squat_To_A_Bench|open-exercise-art/dumbbell-squat-to-bench.png
        Dumbbell_Squat|open-exercise-art/dumbbell-squat.png
        EZ-Bar_Curl|open-exercise-art/ez-bar-curl.png
        Exercise_Ball_Pull-In|everkinetic/0296-tension.png
        Face_Pull|open-exercise-art/face-pull.png
        Flat_Bench_Cable_Flyes|everkinetic/0057-tension.png
        Flexor_Incline_Dumbbell_Curls|everkinetic/0228-tension.png
        Flutter_Kicks|everkinetic/0116-tension.png
        Front_Barbell_Squat_To_A_Bench|everkinetic/0139-tension.png
        Front_Raise_And_Pullover|everkinetic/0058-tension.png
        Hammer_Grip_Incline_DB_Bench_Press|everkinetic/0059-tension.png
        High_Cable_Curls|everkinetic/0229-tension.png
        Incline_Barbell_Triceps_Extension|everkinetic/0174-tension.png
        Incline_Dumbbell_Flyes_-_With_A_Twist|open-exercise-art/incline-dumbbell-fly-with-twist.png
        Incline_Dumbbell_Flyes|open-exercise-art/incline-dumbbell-fly.png
        Incline_Inner_Biceps_Curl|everkinetic/0231-tension.png
        Iron_Cross|everkinetic/0140-tension.png
        JM_Press|everkinetic/0175-tension.png
        Jefferson_Squats|everkinetic/0141-tension.png
        Knee_Circles|everkinetic/0277-tension.png
        Kneeling_Cable_Triceps_Extension|everkinetic/0177-tension.png
        Leverage_Decline_Chest_Press|everkinetic/0085-tension.png
        Low_Cable_Triceps_Extension|everkinetic/0178-tension.png
        Lying_Close-Grip_Barbell_Triceps_Extension_Behind_The_Head|everkinetic/0179-tension.png
        Lying_Dumbbell_Tricep_Extension|everkinetic/0181-tension.png
        Lying_Machine_Squat|everkinetic/0144-tension.png
        Machine_Bench_Press|everkinetic/0066-tension.png
        Machine_Bicep_Curl|everkinetic/0253-tension.png
        Machine_Triceps_Extension|everkinetic/0210-tension.png
        Mountain_Climbers|open-exercise-art/mountain-climber.png
        Narrow_Stance_Hack_Squats|everkinetic/0145-tension.png
        Narrow_Stance_Leg_Press|everkinetic/0143-tension.png
        Narrow_Stance_Squats|everkinetic/0146-tension.png
        Neck_Press|everkinetic/0067-tension.png
        One-Arm_Flat_Bench_Dumbbell_Flye|everkinetic/0071-tension.png
        One-Arm_Side_Deadlift|open-exercise-art/one-arm-side-deadlift.png
        One-Legged_Cable_Kickback|everkinetic/0112-tension.png
        One_Arm_Dumbbell_Bench_Press|everkinetic/0068-tension.png
        One_Arm_Dumbbell_Preacher_Curl|everkinetic/0237-tension.png
        One_Arm_Floor_Press|everkinetic/0070-tension.png
        One_Arm_Pronated_Dumbbell_Triceps_Extension|open-exercise-art/pronated-one-arm-dumbbell-triceps-extension.png
        One_Arm_Supinated_Dumbbell_Triceps_Extension|open-exercise-art/supinated-one-arm-dumbbell-triceps-extension.png
        One_Leg_Barbell_Squat|everkinetic/0147-tension.png
        Overhead_Cable_Curl|everkinetic/0238-tension.png
        Overhead_Squat|everkinetic/0151-tension.png
        Parallel_Bar_Dip|open-exercise-art/dip.png
        Preacher_Curl|everkinetic/0239-tension.png
        Preacher_Hammer_Dumbbell_Curl|everkinetic/0240-tension.png
        Push-Ups_-_Close_Triceps_Position|everkinetic/0188-tension.png
        Reverse_Grip_Bent-Over_Rows|everkinetic/0026-tension.png
        Reverse_Grip_Triceps_Pushdown|everkinetic/0189-tension.png
        Reverse_Plate_Curls|open-exercise-art/reverse-plate-curl.png
        Reverse_Triceps_Bench_Press|everkinetic/0190-tension.png
        Ring_Dips|open-exercise-art/ring-dip.png
        Rocking_Standing_Calf_Raise|everkinetic/0278-tension.png
        Seated_Barbell_Military_Press|everkinetic/0004-tension.png
        Seated_Close-Grip_Concentration_Barbell_Curl|everkinetic/0242-tension.png
        Seated_Dumbbell_Curl|open-exercise-art/seated-dumbbell-curl.png
        Seated_Dumbbell_Inner_Biceps_Curl|everkinetic/0244-tension.png
        Seated_Triceps_Press|everkinetic/0194-tension.png
        Smith_Machine_Close-Grip_Bench_Press|everkinetic/0195-tension.png
        Smith_Machine_Incline_Bench_Press|everkinetic/0081-tension.png
        Smith_Machine_Reverse_Calf_Raises|everkinetic/0280-tension.png
        Smith_Machine_Upright_Row|everkinetic/0013-tension.png
        Speed_Squats|everkinetic/0154-tension.png
        Squats_-_With_Bands|everkinetic/0155-tension.png
        Standing_Barbell_Calf_Raise|everkinetic/0281-tension.png
        Standing_Biceps_Cable_Curl|everkinetic/0212-tension.png
        Standing_Dumbbell_Triceps_Extension|everkinetic/0198-tension.png
        Standing_Inner-Biceps_Curl|everkinetic/0246-tension.png
        Standing_Leg_Curl|everkinetic/0120-tension.png
        Standing_One-Arm_Dumbbell_Curl_Over_Incline_Bench|everkinetic/0248-tension.png
        Standing_Overhead_Barbell_Triceps_Extension|everkinetic/0201-tension.png
        Standing_Towel_Triceps_Extension|everkinetic/0202-tension.png
        Straight-Arm_Dumbbell_Pullover|everkinetic/0079-tension.png
        T-Bar_Row_with_Handle|everkinetic/0029-tension.png
        Tate_Press|everkinetic/0203-tension.png
        Thigh_Abductor|everkinetic/0156-tension.png
        Thigh_Adductor|everkinetic/0157-tension.png
        Triceps_Pushdown_-_V-Bar_Attachment|everkinetic/0207-tension.png
        Two-Arm_Dumbbell_Preacher_Curl|everkinetic/0249-tension.png
        Upright_Cable_Row|everkinetic/0015-tension.png
        Weighted_Ball_Side_Bend|everkinetic/0208-tension.png
        Weighted_Sissy_Squat|open-exercise-art/weighted-sissy-squat.png
        Wide-Grip_Barbell_Bench_Press|everkinetic/0082-tension.png
        Wide-Grip_Decline_Barbell_Bench_Press|everkinetic/0083-tension.png
        Wide-Grip_Decline_Barbell_Pullover|everkinetic/0064-tension.png
        Wide_Stance_Barbell_Squat|everkinetic/0160-tension.png
        Zercher_Squats|open-exercise-art/zercher-squat.png
        Zottman_Curl|open-exercise-art/zottman-curl.png
        Zottman_Preacher_Curl|everkinetic/0252-tension.png
        """
}

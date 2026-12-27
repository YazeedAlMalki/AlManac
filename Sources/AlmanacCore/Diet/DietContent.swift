import Foundation

/// A question about a diet and its answer. Read, never asked: nothing here is
/// screened, gated or stored.
public struct DietQuestion: Sendable, Hashable, Identifiable {
    public let question: String
    public let answer: String
    /// Says who should see a doctor, so a screen can make it stand out.
    public let isSafety: Bool

    public var id: String { question }

    init(_ question: String, _ answer: String, isSafety: Bool = false) {
        self.question = question
        self.answer = answer
        self.isSafety = isSafety
    }
}

/// The words of `docs/features/diet-profile.md` §5. **Not yet reviewed by a
/// clinician**, and every screen that shows them says so. Arabic is a draft.
extension DietID {
    /// The diet's name.
    public var title: String {
        switch self {
        case .balanced: return localized("Balanced")
        case .highProtein: return localized("High-Protein")
        case .mediterranean: return localized("Mediterranean")
        case .dash: return localized("DASH")
        case .lowCarb: return localized("Low-Carb")
        case .keto: return localized("Ketogenic (Keto)")
        case .carnivore: return localized("Carnivore")
        case .zone: return localized("Zone")
        case .paleo: return localized("Paleo")
        case .plantBased: return localized("Plant-based / Vegetarian")
        case .lowFat: return localized("Low-Fat")
        case .carbPeriodized: return localized("Carb-Periodized")
        }
    }

    /// One line for the list.
    public var whoItSuits: String {
        switch self {
        case .balanced: return localized("Anyone who wants a sustainable default. A good starting point.")
        case .highProtein: return localized("Losing weight while keeping muscle, and body recomposition.")
        case .mediterranean: return localized("Heart and metabolic health, and long-term sustainability.")
        case .dash: return localized("High blood pressure, or a raised risk of it.")
        case .lowCarb: return localized("Appetite and blood-sugar control without going into ketosis.")
        case .keto: return localized("Fat loss and blood-sugar control for people who prefer strict carb limits. Not well suited to high-intensity or explosive sport.")
        case .carnivore: return localized("People who want an elimination approach and accept limited evidence. Current reviews do not recommend it long-term.")
        case .zone: return localized("People who want a fixed, easy-to-remember split.")
        case .paleo: return localized("People who prefer whole, unprocessed food and are fine giving up grains, legumes and dairy.")
        case .plantBased: return localized("Ethical, environmental or heart-health reasons.")
        case .lowFat: return localized("Heart-disease prevention, and some blood-fat conditions under medical guidance.")
        case .carbPeriodized: return localized("Athletes training about an hour or more most days. Not suited to people whose main aim is losing weight: the targets swing a lot from day to day.")
        }
    }

    /// How it is meant to work.
    public var whatItDoes: String {
        switch self {
        case .balanced: return localized("Keeps every macro inside the ranges linked to the lowest risk of chronic disease. There is no single mechanism; the point is getting enough of everything, with room to choose.")
        case .highProtein: return localized("Higher protein helps keep lean mass during a calorie deficit, is the most filling macro, and costs the body the most energy to digest.")
        case .mediterranean: return localized("Shifts fat toward unsaturated fats (olive oil, nuts, fish) and carbs toward legumes, vegetables and whole grains. The benefit is thought to come from the quality of the fat, fiber and plant compounds, not from any macro ratio.")
        case .dash: return localized("Raises potassium, magnesium, calcium and fiber (fruit, vegetables, low-fat dairy, legumes) and limits sodium and saturated fat, which lowers blood pressure.")
        case .lowCarb: return localized("Fewer carbs lower insulin demand and swings in blood sugar, which many people find reduces appetite. Staying above ketogenic levels leaves more food to choose from.")
        case .keto: return localized("Below roughly 20–50 g of carbs a day, the liver makes ketone bodies that replace glucose as the main fuel for most tissues, including the brain.")
        case .carnivore: return localized("Removes all plant foods. Carbs fall to near zero, so it behaves like a very-low-carb, high-fat diet and may produce ketosis.")
        case .zone: return localized("A moderate-carb, higher-protein balance at every meal. In practice it works as a structured balanced diet.")
        case .paleo: return localized("Cutting out processed food, refined sugar, grains, legumes and dairy tends to raise protein and fiber. Most of the effect likely comes from dropping ultra-processed food.")
        case .plantBased: return localized("Removes meat (vegetarian) or all animal foods (vegan). This raises fiber and lowers saturated fat. Protein comes from legumes, soy, grains and, for vegetarians, dairy and eggs.")
        case .lowFat: return localized("Lowers fat, especially saturated fat, and fills the calories with carbohydrate, ideally high-fiber whole foods.")
        case .carbPeriodized: return localized("Matches carbohydrate to the day's training: more on heavy days to fuel and restore the muscles, less on light days. Fat moves the other way.")
        }
    }

    /// Where it comes from.
    public var origin: String {
        switch self {
        case .balanced: return localized("US Institute of Medicine, Acceptable Macronutrient Distribution Ranges (2002). The idea is that no food group is the enemy.")
        case .highProtein: return localized("International Society of Sports Nutrition position stands (Jäger et al. 2017; Aragon et al. 2017): 1.4–2.0 g/kg a day for people who exercise, and more while eating less.")
        case .mediterranean: return localized("Ancel Keys and the Seven Countries Study (1950s–60s), which linked the traditional diets of Crete and southern Italy to low heart-disease mortality. The PREDIMED trial (2013) later tested it directly. It's an eating pattern, not a formula.")
        case .dash: return localized("US National Heart, Lung, and Blood Institute; the DASH trial was published in 1997. It is built on servings of food groups rather than rules about single nutrients.")
        case .lowCarb: return localized("A moderate descendant of Dr. Atkins' Diet Revolution (1972). The limit follows Fine & Feinman: under about 100 g a day is low-carb without significant ketosis.")
        case .keto: return localized("Russell Wilder, Mayo Clinic, 1921, who used it to treat epilepsy. The modern weight-loss version is a very-low-carb variant.")
        case .carnivore: return localized("Vilhjalmur Stefansson's all-meat accounts (early 20th century); made popular by Shawn Baker (The Carnivore Diet, 2018). It claims plants aren't necessary; the evidence is limited to case reports and surveys.")
        case .zone: return localized("Barry Sears, The Zone (1995). He claimed the 40/30/30 ratio balances insulin and glucagon and controls inflammation; those claims are unproven.")
        case .paleo: return localized("Walter Voegtlin (1975); Eaton & Konner (1985); made popular by Loren Cordain (The Paleo Diet, 2002). The idea is to eat what human biology evolved on. Genetic and archaeological evidence challenges parts of it.")
        case .plantBased: return localized("Many traditions, no single inventor. Current evidence: the Academy of Nutrition and Dietetics position paper (2016), which finds a well-planned plant-based diet adequate at every life stage.")
        case .lowFat: return localized("Nathan Pritikin (1970s) and Dean Ornish (Lifestyle Heart Trial, 1990), whose very-low-fat programs were used for heart disease. Almanac uses a moderate limit of 20 percent, not their 10 percent, which is meant for supervised programs.")
        case .carbPeriodized: return localized("Joint position of the American College of Sports Medicine, the Academy of Nutrition and Dietetics and Dietitians of Canada (Thomas, Erdman & Burke 2016). Fuel for the work required.")
        }
    }

    /// Three to six for each diet.
    public var questions: [DietQuestion] {
        switch self {
        case .balanced: return [
            DietQuestion(localized("Will I lose weight on Balanced?"),
                         localized("Your goal sets calories. Balanced only decides how those calories are split, so weight change comes from the goal, not the diet.")),
            DietQuestion(localized("How strict are these numbers?"),
                         localized("Carbs and fat are targets to land near. Protein and fiber are minimums; going over is fine.")),
            DietQuestion(localized("I train hard. Is this enough?"),
                         localized("It works for most training. If you train an hour or more most days and want carbs to follow your training, look at Carb-Periodized.")),
            DietQuestion(localized("Why is protein based on my goal weight?"),
                         localized("It keeps protein realistic if your current weight is far from your goal. If you haven't set a goal weight, your current weight is used.")),
        ]
        case .highProtein: return [
            DietQuestion(localized("Why more protein when cutting?"),
                         localized("In a calorie deficit, extra protein helps you lose fat rather than muscle, and it keeps you fuller.")),
            DietQuestion(localized("Is 2 g/kg safe?"),
                         localized("In people with healthy kidneys, research at this level has not shown harm. If you have kidney disease or reduced kidney function, talk to your doctor before choosing this diet."), isSafety: true),
            DietQuestion(localized("Do I need protein powder?"),
                         localized("No. It's a convenience, not a requirement.")),
            DietQuestion(localized("How is my protein number calculated?"),
                         localized("2.0 g for each kilogram of your goal weight, or of your current weight if no goal weight is set.")),
        ]
        case .mediterranean: return [
            DietQuestion(localized("Is it a weight-loss diet?"),
                         localized("It's the eating pattern with the strongest evidence for heart health. Weight change still comes from your goal's calories.")),
            DietQuestion(localized("Why is fat higher than Balanced?"),
                         localized("Most of it is meant to come from olive oil, nuts and fish, which are unsaturated fats.")),
            DietQuestion(localized("Does Almanac check food quality?"),
                         localized("No. Almanac tracks the macro split. Choosing olive oil over butter is up to you.")),
            DietQuestion(localized("Does it work with local food?"),
                         localized("Yes. Olive oil, legumes, fish, vegetables and whole grains are all part of it.")),
        ]
        case .dash: return [
            DietQuestion(localized("Who is DASH for?"),
                         localized("It was designed and tested to lower blood pressure. It's also a solid general heart-health pattern.")),
            DietQuestion(localized("Does Almanac track sodium?"),
                         localized("Not in food: the food tables it uses don't carry sodium yet. DASH's own limit is 2,300 mg a day, or 1,500 mg for extra benefit, so check labels.")),
            DietQuestion(localized("Should I talk to a doctor before DASH?"),
                         localized("If you take blood-pressure medication, tell your doctor. DASH can lower blood pressure further. If you have kidney disease, ask about potassium before increasing fruit, vegetables and dairy."), isSafety: true),
            DietQuestion(localized("Why are the targets percentages?"),
                         localized("DASH's published nutrient goals are shares of calories. Almanac uses them directly.")),
        ]
        case .lowCarb: return [
            DietQuestion(localized("How is this different from Keto?"),
                         localized("Low-Carb keeps carbs under about 100 g. Keto goes much lower (about 30 g) to put your body into ketosis.")),
            DietQuestion(localized("Net or total carbs?"),
                         localized("By default Almanac counts net carbs (total minus fiber) against the limit. You can switch to total under Goal and diet.")),
            DietQuestion(localized("What happens in the first weeks?"),
                         localized("A quick early drop on the scale is mostly water. Some people feel tired for a few days.")),
            DietQuestion(localized("Should I talk to a doctor before Low-Carb?"),
                         localized("Yes, if you take insulin or sulfonylureas (risk of low blood sugar) or an SGLT2 inhibitor (for example empagliflozin or dapagliflozin). The dose may need adjusting."), isSafety: true),
        ]
        case .keto: return [
            DietQuestion(localized("What is ketosis?"),
                         localized("When carbs are very low, your body makes ketones from fat and uses them for fuel instead of sugar.")),
            DietQuestion(localized("What is \"keto flu\"?"),
                         localized("In the first days to weeks some people get headache, tiredness, nausea, dizziness or constipation. It usually passes. Fluids and salt help.")),
            DietQuestion(localized("Who should not start keto without a doctor?"),
                         localized("Talk to your doctor first if you are pregnant or breastfeeding, take an SGLT2 inhibitor, insulin or sulfonylureas, or have pancreatitis, liver disease, kidney disease or kidney stones, a fat-metabolism disorder, or a history of eating disorders."), isSafety: true),
            DietQuestion(localized("Will my training suffer?"),
                         localized("Short, high-intensity efforts often feel worse, especially early on. Steady endurance work usually adapts over several weeks.")),
            DietQuestion(localized("What changes in Ramadan?"),
                         localized("Your carb limit rises to 50 g for the month to go easier on hydration during dry fasting.")),
            DietQuestion(localized("Does fiber count toward the keto limit?"),
                         localized("Not by default: Almanac counts net carbs, total minus fiber. You can change this under Goal and diet.")),
        ]
        case .carnivore: return [
            DietQuestion(localized("What do I eat?"),
                         localized("Only animal foods: meat, organ meats, fish, eggs, animal fat, and sometimes dairy.")),
            DietQuestion(localized("What does the evidence say?"),
                         localized("Very little. Mostly surveys and case reports, with no long-term controlled trials. Reviews do not recommend it long-term.")),
            DietQuestion(localized("Who should talk to a doctor before Carnivore?"),
                         localized("Anyone with high LDL cholesterol or heart disease, kidney disease or gout, or who is pregnant or breastfeeding."), isSafety: true),
            DietQuestion(localized("Why is there no fiber target?"),
                         localized("Plant foods are the only source of fiber, so this diet doesn't include it. Almanac still shows your fiber intake.")),
            DietQuestion(localized("What nutrients might run short?"),
                         localized("Vitamin C, vitamin D, calcium, magnesium and iodine are commonly low.")),
            DietQuestion(localized("Anything for Ramadan?"),
                         localized("Drink steadily from iftar to suhoor and don't neglect salt. Very-low-carb eating increases fluid and sodium loss.")),
        ]
        case .zone: return [
            DietQuestion(localized("What does 40/30/30 mean?"),
                         localized("40 percent of your calories from carbs, 30 percent from protein and 30 percent from fat.")),
            DietQuestion(localized("Does it really control insulin and inflammation?"),
                         localized("Those claims haven't been proven. The split itself is a reasonable, balanced one.")),
            DietQuestion(localized("What about Zone \"blocks\"?"),
                         localized("Almanac uses the percentages directly. You don't need to count blocks.")),
        ]
        case .paleo: return [
            DietQuestion(localized("What's excluded?"),
                         localized("Grains, legumes, dairy, refined sugar, processed oils and processed food.")),
            DietQuestion(localized("Where do the numbers come from?"),
                         localized("Estimates of hunter-gatherer diets (Cordain et al., 2000). Almanac uses the middle of those ranges.")),
            DietQuestion(localized("Anything to watch?"),
                         localized("Without dairy, calcium and vitamin D can run low.")),
            DietQuestion(localized("Is it proven?"),
                         localized("Paleo shows some weight-loss and body-composition benefit compared with typical Western diets. The evolutionary argument behind it is disputed.")),
        ]
        case .plantBased: return [
            DietQuestion(localized("Will I get enough protein?"),
                         localized("Yes, if you eat legumes, soy, dairy or eggs regularly. Almanac sets your protein a bit higher to make up for plant protein being less digestible.")),
            DietQuestion(localized("What do I need to supplement?"),
                         localized("Vitamin B12 is required on a vegan diet. Iron, zinc, iodine, calcium and omega-3 also need attention."), isSafety: true),
            DietQuestion(localized("Can athletes do this?"),
                         localized("Yes. Professional nutrition bodies consider well-planned plant-based diets appropriate for athletes.")),
            DietQuestion(localized("Vegetarian or vegan?"),
                         localized("This diet covers both. The targets are the same; food choices differ.")),
        ]
        case .lowFat: return [
            DietQuestion(localized("How low is \"low-fat\" here?"),
                         localized("No more than 20 percent of your calories. Very-low-fat programs (around 10 percent) are medical programs and aren't offered here.")),
            DietQuestion(localized("Is low-fat still recommended?"),
                         localized("Current guidance focuses more on the quality of fat than the amount. Low-fat works best when the carbs come from whole foods rather than refined ones.")),
            DietQuestion(localized("Should I talk to a doctor before Low-Fat?"),
                         localized("Yes, if you have very high triglycerides. That needs a medical plan, not a general diet."), isSafety: true),
        ]
        case .carbPeriodized: return [
            DietQuestion(localized("How do my carbs change day to day?"),
                         localized("They follow how long and how hard you train: 4 g/kg on rest or light days, up to 10 g/kg on very long training days.")),
            DietQuestion(localized("What if I don't plan my workouts?"),
                         localized("The day starts as a rest day, and your carb target goes up when you log training.")),
            DietQuestion(localized("Why do my fat and calories change on heavy days?"),
                         localized("More carbs leaves less room for fat. Fat stops at 0.6 g/kg, and if the day still doesn't fit, Almanac raises that day's calories just enough to hold it.")),
            DietQuestion(localized("Is this for me?"),
                         localized("It's built for people who train about an hour or more on most days. If losing weight is your main aim, raised days slow it down; Balanced or High-Protein may suit you better.")),
            DietQuestion(localized("Training in Ramadan?"),
                         localized("Your targets apply from iftar to suhoor. Put most of your carbs at iftar and in the meal before training.")),
        ]
        }
    }
}

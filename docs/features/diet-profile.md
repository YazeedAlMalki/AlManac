# Almanac — Diet Profile Addendum

**Product:** Almanac (body-monitor app)
**Addendum to:** BRD v1.5, §6.1 Nutrition and §6.10 Goals & Targets
**Version:** 1.1 | **Date:** 2026-09-25, amended 2026-12-27 | **Owner:** Yazeed | **Status:** Approved by the owner with changes, 2026-12-27. Built. The figures and safety wording still need a clinician (OI-1)
**Unblocks:** Activity Rings Calendar addendum (`activity-tracking-calendar-addendum.md`), Nutrition ring threshold inputs
**Scope source:** Structured interview with Yazeed, 2026-09-25 (decisions D1–D20 below)

---

> **Changed on 2026-12-27 by the owner's answers.** Each change is marked
> "(2026-12-27)" where it applies: calorie direction follows the goal (§4.2),
> a diet is never refused for low calories (§4.5), training level uses effort
> as well as time and a day that does not fit is raised (§5.12), and targets
> follow every weigh-in without a goal weight (§8.1). Where the build differs
> from the draft in a smaller way, §15 lists it. How it is built is in
> `Sources/AlmanacCore/Diet/`, and the choices behind it are in `CONTEXT.md`,
> "Building the Diet Profile".

## 1. Purpose

The Nutrition ring in the Activity Rings Calendar addendum judges each day as hit, off or mess against "the user's active Diet Profile." This addendum defines the Diet Profile:

- which diets exist
- what each diet tells the user before they commit
- how committing to a diet produces the five nutrition targets (calories, carbs, protein, fat, fiber)
- how a diet switch fits with §6.10 target versioning

It does **not** redefine ring logic. The hit/off/mess tolerance widths and worst-case-wins aggregation stay in the Rings addendum. This spec supplies only each target's **value** and **direction**.

## 2. Target audience for diet content

Diet content (descriptions, FAQ, safety wording) is written for two groups at once. This follows the BRD Target Users update in §12:

- **Users managing weight at higher body weights.** They are more likely to have conditions such as diabetes medication, hypertension or reduced kidney function, where some diets carry real risk. Safety wording is plain and specific, not buried.
- **Competitive and professional athletes.** They need macro precision, per-kg protein, and carbs matched to training load.

Neither group gets a separate diet list. All 12 diets are available to everyone. Each diet's "Who it suits" line says which group it fits.

## 3. Decision record (interview 2026-09-25)

| # | Decision | Answer |
|---|---|---|
| D1 | Diet vs. Goal | **Separate layers.** Goal (§6.10) alone sets calories. Diet only sets the split of those calories. Switching diet never changes calories. |
| D2 | Macro units | **Each diet uses its own natural units:** fixed gram caps, g/kg, % of calories, or "the remainder." |
| D3 | Per-kg reference weight | **Goal weight.** Falls back to current weight when no goal weight is set. |
| D4 | Diet list | **All 12** (§5). |
| D5 | Naming | Diet #12 is called **Carb-Periodized** so it doesn't clash with the §6.10 "Performance" goal. |
| D6 | Carb-Periodized conflict with D1 | **Fat absorbs, down to a floor.** Carbs follow training load; fat moves the other way down to 0.6 g/kg, then carbs are capped. |
| D7 | Carb-Periodized load source | **Planned, then logged.** Starts from the planned session and is recalculated from the logged session. |
| D8 | Fiber | **Per-diet value.** Carnivore has no fiber target. |
| D9 | Pre-commit Q&A type | **Educational FAQ only.** No screening questions, nothing gated, no health answers stored. |
| D10 | Safety content | **FAQ item only.** "Talk to a doctor first" content lives inside the FAQ. No acknowledgement tick. |
| D11 | FAQ shape | **Free per diet, 3–6 items**, no fixed template. |
| D12 | Switch confirmation | **Committing after the FAQ is the confirmation.** No preview step. |
| D13 | Effective timing | **User picks** "Start today" or "Start tomorrow" at commit. |
| D14 | Existing manual overrides on switch | **Ask first and record it.** The commit step lists each override with Keep / Drop, and the choice is stored in the snapshot. |
| D15 | State before any diet | **"No diet" state.** Calorie target only, no macro targets. |
| D16 | Religious fasting | **Per-diet Ramadan rule.** |
| D17 | Scope of D16 | **Ramadan only.** Mon/Thu and White Days use the normal targets over the night window. |
| D18 | Target direction | **Each diet declares cap / floor / band** for each target it sets. |
| D19 | Tolerance widths | **Owned by the Rings addendum.** Not set here. |
| D20 | Net vs. total carbs | **User setting.** Net carbs by default; the user can switch to total. |
| D21 | BRD Target Users | **Update BRD now** (§12). |

## 4. Concepts

### 4.1 Target directions

| Direction | Meaning | Ring input |
|---|---|---|
| **Cap** | Stay at or under the value | Only going over counts against the day |
| **Floor** | Reach at least the value | Only coming in under counts against the day |
| **Band** | Land near the value | Deviation in either direction counts |
| **Not targeted** | No target for this macro under this diet | Excluded from the ring; intake still shown as info |

The Rings addendum applies its own hit/off/mess widths to the gap on the side(s) the direction allows.

### 4.2 Calories

Calories come from the Goal layer (§6.10: Mifflin-St Jeor × activity multiplier + goal adjustment) and are identical across all diets. **Calorie direction is a Goal-layer property, not a diet property**, and it follows the goal (OI-2, 2026-12-27):

| Goal | Direction | What counts against the day |
|---|---|---|
| Cut | cap | only going over |
| Bulk | floor | only going under |
| Maintain, Performance | band | both |

### 4.3 Reference weight (D3)

`refWeight = goalWeight ?? currentWeight`

- **Goal weight** is the snapshot's `target_body_weight_kg`, which §6.10's table already had (2026-12-27: no second field). It is optional, in kg, and editable at any time. A change creates a new target snapshot (§8).
- **Current weight** is the latest body-weight record (§6.6), from any source.
- If neither exists, per-kg diets cannot commit. The commit sheet asks for a weight first.

### 4.4 Carb counting mode (D20)

- **Net** (default) = total carbohydrate − fiber. **Total** = carbohydrate including fiber.
- It's a single user setting in Diet settings and applies to every carb **cap** (Keto, Low-Carb, Carnivore). Band-type carb targets always use total carbs.
- Changing the mode creates a new target snapshot (§8).
- **Engineering dependency:** food sources define carbohydrate differently. USDA FDC reports "carbohydrate by difference" (fiber included); CIQUAL and CoFID report "available carbohydrate" (fiber excluded). Every nutrition record must carry its carb basis so both net and total can be derived. Where fiber is missing (`N`), net carbs cannot be derived and the record contributes total carbs only, flagged in the day view. This belongs to the nutrition processing layer (`processing-design-v0.1.md`), not the ring.

### 4.5 Computation order

For each diet, targets resolve in this order:

1. Calories (from Goal).
2. Fixed targets in the diet's natural units (g/kg × refWeight, fixed grams, or % × calories).
3. The **remainder** macro = (calories − kcal of the fixed macros) ÷ kcal per gram. Protein and carbs are 4 kcal/g, fat 9 kcal/g. Caps use their own value as the planned intake when computing the remainder.
4. Fiber per the diet's rule.
5. **Feasibility guard:** if the remainder macro comes out below 10% of calories, it is clamped to 10%. A protein floor is never reduced. Any other fixed macro gives way by the shortfall. The commit sheet shows a one-line notice: *"Your calorie target is too low for this diet's full split. Carbs/fat adjusted."* A diet is never refused for this (OI-3, 2026-12-27). Carb-Periodized does not use this guard; its own fat floor (D6, §5.12) handles the same case.

## 5. Diet catalog

Every diet entry has: **name, who it suits, what it does (mechanism), origin & philosophy, targets (value + direction), fiber rule, Ramadan rule, FAQ (3–6).** Figures are taken from the sources in §13. All figures, safety wording and Ramadan rules are **subject to clinician review before App Store release**, the same requirement as §6.3.

Abbreviations: `W` = refWeight (kg), `E` = calorie target (kcal).

### 5.1 Balanced (Standard)

- **Who it suits:** Anyone who wants a sustainable default. A starting point for both groups.
- **What it does:** Keeps every macro inside the ranges linked to lowest chronic-disease risk. There's no single mechanism; the point is adequacy and flexibility.
- **Origin & philosophy:** US Institute of Medicine, *Acceptable Macronutrient Distribution Ranges* (2002): carbs 45–65%, fat 20–35%, protein 10–35% of energy. The idea is that no food group is the enemy; balance within ranges.
- **Targets:** Protein 1.2 g/kg W, floor · Fat 30% E, band · Carbs = remainder, band.
- **Fiber:** 14 g per 1,000 kcal, floor.
- **Ramadan rule:** Unchanged, measured over the night window.
- **FAQ:**
  1. *Will I lose weight on Balanced?* Your Goal sets calories. Balanced only decides how those calories are split, so weight change comes from the Goal, not the diet.
  2. *How strict are these numbers?* Carbs and fat are targets to land near. Protein and fiber are minimums; going over is fine.
  3. *I train hard. Is this enough?* It works for most training. If you train an hour or more most days and want carbs to follow your training, look at Carb-Periodized.
  4. *Why is protein based on my goal weight?* It keeps protein realistic if your current weight is far from your goal, and it equals your current weight if you haven't set a goal.

### 5.2 High-Protein

- **Who it suits:** Cutting while keeping muscle, and body recomposition. Both groups.
- **What it does:** Higher protein helps preserve lean mass during a calorie deficit, is the most filling macro, and has the highest thermic effect.
- **Origin & philosophy:** International Society of Sports Nutrition position stands (Jäger et al. 2017; Aragon et al. 2017): 1.4–2.0 g/kg/day for exercising people, and higher during energy restriction. Protect muscle first and let fat loss follow.
- **Targets:** Protein 2.0 g/kg W, floor · Fat 25% E, band · Carbs = remainder, band.
- **Fiber:** 14 g per 1,000 kcal, floor.
- **Ramadan rule:** Unchanged. The protein floor is measured over the night window.
- **FAQ:**
  1. *Why more protein when cutting?* In a calorie deficit, extra protein helps you lose fat rather than muscle, and it keeps you fuller.
  2. *Is 2 g/kg safe?* In people with healthy kidneys, research at this level has not shown harm. **If you have kidney disease or reduced kidney function, talk to your doctor before choosing this diet.**
  3. *Do I need protein powder?* No. It's a convenience, not a requirement.
  4. *How is my protein number calculated?* 2.0 × your goal weight (or current weight if no goal is set).

### 5.3 Mediterranean

- **Who it suits:** Heart and metabolic health, and long-term sustainability. Especially relevant to weight-management users.
- **What it does:** Shifts fat intake toward unsaturated fats (olive oil, nuts, fish) and carbs toward legumes, vegetables and whole grains. The benefit is thought to come from fat quality, fiber and polyphenols, not from any macro ratio.
- **Origin & philosophy:** Ancel Keys and the Seven Countries Study (1950s–60s), which linked the traditional diets of Crete and southern Italy to low heart-disease mortality. The PREDIMED trial (2013) later tested it directly. It's an eating *pattern*, not a formula.
- **Targets:** Protein 1.2 g/kg W, floor · Fat 37% E, band · Carbs = remainder, band.
- **Fiber:** 14 g per 1,000 kcal, floor.
- **Ramadan rule:** Unchanged.
- **FAQ:**
  1. *Is it a weight-loss diet?* It's the eating pattern with the strongest evidence for heart health. Weight change still comes from your Goal's calories.
  2. *Why is fat higher than Balanced?* Most of it is meant to come from olive oil, nuts and fish, which are unsaturated fats.
  3. *Does Almanac check food quality?* No. Almanac tracks the macro split. Choosing olive oil over butter is up to you.
  4. *Does it work with local food?* Yes. Olive oil, legumes, fish, vegetables and whole grains are all part of it.

### 5.4 DASH

- **Who it suits:** High blood pressure or elevated risk of it. Mainly weight-management users.
- **What it does:** Raises potassium, magnesium, calcium and fiber (fruit, vegetables, low-fat dairy, legumes) and limits sodium and saturated fat, which lowers blood pressure.
- **Origin & philosophy:** US National Heart, Lung, and Blood Institute (NHLBI); DASH trial published 1997 (NEJM). Food-based: servings per food group rather than rules about single nutrients.
- **Targets:** Protein 18% E, band · Fat 27% E, band · Carbs = remainder (≈55%), band.
- **Fiber:** 14 g per 1,000 kcal, floor.
- **Sodium:** DASH's 2,300 mg limit (1,500 mg for extra benefit) is **stated in the FAQ only**, because food sodium is not in the data (2026-12-27). It is not a ring target.
- **Ramadan rule:** Unchanged.
- **FAQ:**
  1. *Who is DASH for?* It was designed and tested to lower blood pressure. It's also a solid general heart-health pattern.
  2. *Does Almanac track sodium?* Not in food: the food tables it uses don't carry sodium yet. DASH's own limit is 2,300 mg a day, or 1,500 mg for extra benefit, so check labels. (2026-12-27: the draft said yes, which is not true of the food data)
  3. *Should I talk to a doctor first?* **If you take blood-pressure medication, tell your doctor. DASH can lower blood pressure further. If you have kidney disease, ask about potassium before increasing fruit, vegetables and dairy.**
  4. *Why are the targets percentages?* DASH's published nutrient goals are expressed as percentages of calories. Almanac uses them directly.

### 5.5 Low-Carb (non-keto)

- **Who it suits:** Appetite and blood-sugar control without going into ketosis. Mainly weight-management users; some athletes in low-intensity phases.
- **What it does:** Reducing carbs lowers insulin demand and swings in blood sugar, which many people find reduces appetite. Staying above ketogenic levels keeps more food flexibility.
- **Origin & philosophy:** Descends from Robert Atkins (*Dr. Atkins' Diet Revolution*, 1972) in a moderate form. The thresholds follow Fine & Feinman: under ~100 g/day is low-carb without significant ketosis. Carbs are the lever, not calories.
- **Targets:** Carbs ≤ 100 g (net or total per §4.4), cap · Protein 1.5 g/kg W, floor · Fat = remainder, band.
- **Fiber:** 20 g/day, floor.
- **Ramadan rule:** Unchanged.
- **FAQ:**
  1. *How is this different from Keto?* Low-Carb keeps carbs under about 100 g. Keto goes much lower (about 30 g) to put your body into ketosis.
  2. *Net or total carbs?* By default Almanac counts net carbs (total minus fiber). You can switch to total in Diet settings.
  3. *What happens in the first weeks?* A quick early drop on the scale is mostly water. Some people feel tired for a few days.
  4. *Should I talk to a doctor first?* **Yes, if you take insulin or sulfonylureas (risk of low blood sugar) or an SGLT2 inhibitor (e.g. empagliflozin, dapagliflozin). The dose may need adjusting.**

### 5.6 Ketogenic (Keto)

- **Who it suits:** Fat loss and blood-sugar control for people who prefer strict carb limits. Weight-management users (with the safety content below); some endurance athletes. Not well suited to high-intensity or explosive sport.
- **What it does:** Below roughly 20–50 g of carbs a day, the liver produces ketone bodies (β-hydroxybutyrate, acetoacetate) that replace glucose as the main fuel for most tissues, including the brain.
- **Origin & philosophy:** Russell Wilder, Mayo Clinic, 1921. He coined the term and used it to treat epilepsy. The modern weight-loss version is a very-low-carb variant. Change the body's fuel source rather than count calories.
- **Targets:** Carbs ≤ 30 g (net or total per §4.4), cap · Protein 1.5 g/kg W, band · Fat = remainder, band.
  - Protein is a **band**, not a floor, because keto guidance keeps protein moderate.
- **Fiber:** 15 g/day, floor.
- **Ramadan rule:** Carb cap raised to **50 g** during Ramadan (still within the ketogenic range) to reduce the combined strain of dry fasting and ketosis on hydration and electrolytes. *Clinician review required.*
- **FAQ:**
  1. *What is ketosis?* When carbs are very low, your body makes ketones from fat and uses them for fuel instead of sugar.
  2. *What is "keto flu"?* In the first days to weeks some people get headache, tiredness, nausea, dizziness or constipation. It usually passes. Fluids and salt help.
  3. *Who should not start keto without a doctor?* **Talk to your doctor first if you are pregnant or breastfeeding, take an SGLT2 inhibitor, insulin or sulfonylureas, or have pancreatitis, liver disease, kidney disease or kidney stones, a fat-metabolism disorder, or a history of eating disorders.**
  4. *Will my training suffer?* Short, high-intensity efforts often feel worse, especially early on. Steady endurance work usually adapts over several weeks.
  5. *What changes in Ramadan?* Your carb limit rises to 50 g for the month to go easier on hydration during dry fasting.
  6. *Net or total carbs?* Net by default (total minus fiber). You can change this in Diet settings.

### 5.7 Carnivore

- **Who it suits:** People who want an elimination approach and are willing to accept limited evidence. Not recommended long-term by current reviews. Available because users will ask for it.
- **What it does:** Removes all plant foods. Carbs fall to near zero, so it behaves like a very-low-carb, high-fat diet and may produce ketosis.
- **Origin & philosophy:** Explorer Vilhjalmur Stefansson's all-meat accounts (early 20th century); popularized by Shawn Baker (*The Carnivore Diet*, 2018). The claim is that plants aren't necessary; the evidence for that is limited to case reports and surveys.
- **Targets:** Carbs ≤ 20 g (net or total per §4.4), cap · Protein 2.0 g/kg W, band · Fat = remainder, band.
- **Fiber:** **Not targeted** (D8). Intake is shown as info only.
- **Ramadan rule:** Unchanged. The FAQ covers night-window hydration and electrolytes.
- **FAQ:**
  1. *What do I eat?* Only animal foods: meat, organ meats, fish, eggs, animal fat, and sometimes dairy.
  2. *What does the evidence say?* Very little. Mostly surveys and case reports, with no long-term controlled trials. Reviews do not recommend it long-term.
  3. *Who should talk to a doctor first?* **Anyone with high LDL cholesterol or heart disease, kidney disease, gout, or who is pregnant or breastfeeding.**
  4. *Why is there no fiber target?* Plant foods are the only source of fiber, so this diet doesn't include it. Almanac still shows your fiber intake.
  5. *What nutrients might run short?* Vitamin C, vitamin D, calcium, magnesium and iodine are commonly low.
  6. *Anything for Ramadan?* Drink steadily from iftar to suhoor and don't neglect salt. Very-low-carb eating increases fluid and sodium loss.

### 5.8 Zone

- **Who it suits:** People who want a fixed, easy-to-remember split. Both groups.
- **What it does:** A moderate-carb, higher-protein balance at every meal. In practice it works as a structured balanced diet.
- **Origin & philosophy:** Barry Sears, *The Zone* (1995). Sears claimed the 40/30/30 ratio balances insulin and glucagon and controls inflammation; those mechanism claims are unproven.
- **Targets:** Carbs 40% E, band · Protein 30% E, band · Fat 30% E, band.
- **Fiber:** 14 g per 1,000 kcal, floor.
- **Ramadan rule:** Unchanged.
- **FAQ:**
  1. *What does 40/30/30 mean?* 40% of your calories from carbs, 30% from protein and 30% from fat.
  2. *Does it really control insulin and inflammation?* Those claims haven't been proven. The split itself is a reasonable, balanced one.
  3. *What about Zone "blocks"?* Almanac uses the percentages directly. You don't need to count blocks.

### 5.9 Paleo

- **Who it suits:** People who prefer whole, unprocessed food and are fine giving up grains, legumes and dairy. Both groups.
- **What it does:** Cutting out processed food, refined sugar, grains, legumes and dairy tends to raise protein and fiber from fruit and vegetables. Most of the effect likely comes from dropping ultra-processed food.
- **Origin & philosophy:** Walter Voegtlin (*The Stone Age Diet*, 1975); Eaton & Konner's "discordance hypothesis" (1985); popularized by Loren Cordain (*The Paleo Diet*, 2002). The idea: eat what human biology evolved on. Genetic and archaeological evidence challenges parts of this.
- **Targets:** Protein 27% E, band · Carbs 31% E, band · Fat = remainder (≈42%), band. These are midpoints of Cordain et al. (2000): hunter-gatherer diets at 19–35% protein and 22–40% carbs.
- **Fiber:** 14 g per 1,000 kcal, floor.
- **Ramadan rule:** Unchanged.
- **FAQ:**
  1. *What's excluded?* Grains, legumes, dairy, refined sugar, processed oils and processed food.
  2. *Where do the numbers come from?* Estimates of hunter-gatherer diets (Cordain et al., 2000). Almanac uses the middle of those ranges.
  3. *Anything to watch?* Without dairy, calcium and vitamin D can run low.
  4. *Is it proven?* Paleo shows some weight-loss and body-composition benefit compared with typical Western diets. The evolutionary argument behind it is disputed.

### 5.10 Plant-based / Vegetarian

- **Who it suits:** Ethical, environmental or heart-health reasons. Both groups; appropriate for athletes per the Academy of Nutrition and Dietetics.
- **What it does:** Removes meat (vegetarian) or all animal foods (vegan). This raises fiber and lowers saturated fat. Protein comes from legumes, soy, grains and (for vegetarians) dairy and eggs.
- **Origin & philosophy:** Many traditions, no single inventor. Current evidence base: Academy of Nutrition and Dietetics position paper (2016). A well-planned plant-based diet is adequate at every life stage.
- **Targets:** Protein 1.4 g/kg W, floor (set slightly higher to account for plant-protein digestibility) · Fat 25% E, band · Carbs = remainder, band.
- **Fiber:** 14 g per 1,000 kcal, floor.
- **Ramadan rule:** Unchanged.
- **FAQ:**
  1. *Will I get enough protein?* Yes, if you eat legumes, soy, dairy or eggs regularly. Almanac sets your protein a bit higher to make up for plant protein being less digestible.
  2. *What do I need to supplement?* **Vitamin B12 is required on a vegan diet.** Iron, zinc, iodine, calcium and omega-3 also need attention.
  3. *Can athletes do this?* Yes. Professional nutrition bodies consider well-planned plant-based diets appropriate for athletes.
  4. *Vegetarian or vegan?* This profile covers both. The targets are the same; food choices differ.

### 5.11 Low-Fat

- **Who it suits:** Heart-disease prevention and some lipid conditions under medical guidance. Mainly weight-management users.
- **What it does:** Lowers fat, especially saturated fat, and fills the calories with carbohydrate, ideally high-fiber whole foods.
- **Origin & philosophy:** Nathan Pritikin (1970s) and Dean Ornish (Lifestyle Heart Trial, 1990), whose very-low-fat, mostly plant-based programs were used for heart disease. Almanac uses a **moderate** low-fat cap (20%), not Ornish's ~10%, which is intended for medically supervised programs.
- **Targets:** Fat ≤ 20% E, cap · Protein 1.2 g/kg W, floor · Carbs = remainder, band.
- **Fiber:** 14 g per 1,000 kcal, floor.
- **Ramadan rule:** Unchanged.
- **FAQ:**
  1. *How low is "low-fat" here?* No more than 20% of your calories. Very-low-fat programs (around 10%) are medical programs and aren't offered here.
  2. *Is low-fat still recommended?* Current guidance focuses more on fat *quality* than fat quantity. Low-fat works best when the carbs come from whole foods rather than refined ones.
  3. *Should I talk to a doctor first?* **Yes, if you have very high triglycerides. That needs a medical plan, not a general diet profile.**

### 5.12 Carb-Periodized

- **Who it suits:** Athletes training about an hour or more most days who want carbs matched to training. Not suited to weight-loss-first users, who would see large day-to-day swings.
- **What it does:** Matches carbohydrate to the day's training demand: more on heavy days to fuel and restore glycogen, less on light days. Fat moves the other way, and only when that is not enough do the day's calories go up (2026-12-27).
- **Origin & philosophy:** ACSM / Academy of Nutrition and Dietetics / Dietitians of Canada joint position (Thomas, Erdman & Burke 2016) and IOC sports-nutrition consensus. Fuel for the work required.
- **Targets:**
  - **Carbs:** g/kg W by the day's training tier, band:

    | Tier | Day's total session duration (default) | Carbs |
    |---|---|---|
    | Light / rest | No session, or < 45 min | 4 g/kg |
    | Moderate | 45 – < 90 min | 6 g/kg |
    | High | 90 min – < 4 h | 8 g/kg |
    | Very high | ≥ 4 h | 10 g/kg |

    Tier values are the midpoints of ACSM's ranges (3–5 / 5–7 / 6–10 / 8–12 g/kg). The duration cut-offs are defaults.

    **Effort counts too (OI-4, 2026-12-27; the formula is Claude's proposal, not confirmed by the owner):** load = minutes × effort (1 to 10), added up over the day. Under 225 is light, 225 to under 450 moderate, 450 to under 1,200 high, 1,200 or more very high. No effort logged counts as 5, which gives exactly the time limits above. Effort moves a day at most one level from what its minutes alone give.
  - **Protein:** 1.6 g/kg W, floor.
  - **Fat:** = remainder, band, with a **floor of 0.6 g/kg W** (D6). If the remainder would go below 0.6 g/kg, fat = 0.6 g/kg and **that day's calories are raised** just far enough to hold the full carbs, the protein and that fat (OI-8, 2026-12-27; an exception to D1 for this diet only). The day shows both numbers: the carbs the training calls for and the carbs the usual calories had room for. Calories are never lowered, and when the goal is losing weight the screen says a raised day slows it. Workout calories are not added on top.
- **Load source (D7):** The tier comes from the day's **planned** sessions (§6.5) when the day starts, and is **recalculated from logged sessions** as they're logged. Once the day closes, the logged sessions are what count. No plan and nothing logged = Light/rest.
- **Fiber:** 14 g per 1,000 kcal, floor.
- **Ramadan rule:** Unchanged tier logic, measured over the night window. The FAQ covers carb timing around iftar and suhoor.
- **FAQ:**
  1. *How do my carbs change day to day?* They follow your training: 4 g/kg on rest or light days, up to 10 g/kg on very long training days.
  2. *What if I don't plan my workouts?* The day starts as a rest day, and your carb target goes up when you log training.
  3. *Why do my fat and calories change on heavy days?* More carbs leaves less room for fat. Fat stops at 0.6 g/kg, and if the day still doesn't fit, Almanac raises that day's calories just enough to hold it. (2026-12-27)
  4. *Is this for me?* It's built for people who train about an hour or more on most days. If losing weight is your main aim, raised days slow it down; Balanced or High-Protein may suit you better. (2026-12-27)
  5. *Training in Ramadan?* Your targets apply from iftar to suhoor. Put most of your carbs at iftar and in the meal before training.

## 6. No-diet state (D15)

- The default before any diet is committed, and the state after the user removes their diet.
- Targets: **calories only** (Goal layer, in the goal's direction). Carbs, protein, fat and fiber are **not targeted**; intake is shown as info.
- The Nutrition ring evaluates calories only.
- Entering or leaving the No-diet state is a snapshot event (§8), the same as a switch.

## 7. Commit flow

```
Diet list ─▶ Diet detail ─▶ FAQ (3–6) ─▶ Commit sheet ─▶ Done
             (who it suits,               ├─ Start today / Start tomorrow   (D13)
              what it does,               ├─ Keep / Drop per existing override (D14, only if any exist)
              origin & philosophy,        └─ Weight prompt (only if no weight exists, §4.3)
              targets as they'd apply)
```

- **The diet list** shows each diet's name and "who it suits" line. There are no recommendations, rankings or badges.
- **The diet detail** shows the diet's targets calculated with the user's current calories and reference weight, so the user sees their own numbers before committing. This is the detail screen, not a separate preview step, which D12 ruled out.
- **The FAQ** is read-only (D9). It does not have to be scrolled through or read to completion before Commit.
- **Commit** is the confirmation (D12). There is no extra dialog.
- **Start today:** the new snapshot takes effect from the start of the current nutrition day. That is the logical day (04:00, BRD §4.1), or the night window on a religious-fast day (§6.13). Today is judged fully against the new diet, including food already logged.
- **Start tomorrow:** the new snapshot takes effect at the next nutrition-day boundary. Today stays on the previous diet (or No-diet).
- **Overrides (D14):** if any §6.10 manual overrides are active, the commit sheet lists each one (target, override value, and what the new diet would calculate) with **Keep** or **Drop**. The choices are stored in the new snapshot (§8). A kept override applies on top of the new diet's calculated value.

## 8. Target versioning (reconciles §6.10)

§6.10 already requires that historical days keep the targets in force at the time. This addendum extends the §6.10 snapshot rather than adding a parallel mechanism.

### 8.1 Snapshot events

A new target snapshot is written when any of these happen:

- A diet is committed (including switching to or from No-diet).
- The Goal is changed (existing §6.10 behavior).
- A manual override is added, edited or removed (existing §6.10 behavior).
- The goal weight is changed (§4.3).
- The carb counting mode is changed (§4.4).

Weight updates from §6.6 **do not** create a snapshot when a goal weight is set. When there is no goal weight, W = current weight, and a new weight record only changes the targets of days after the one it lands on (see OI-5).

### 8.2 Fields added to the §6.10 snapshot

| Field | Content |
|---|---|
| `dietId` | Diet key, or `none` |
| `dietDefinitionVersion` | Version of the diet catalog entry (figures can change after clinician review) |
| `effectiveFrom` | Start of the nutrition day chosen by D13 |
| `startChoice` | `today` / `tomorrow` |
| `refWeightBasis` / `refWeightKg` | `goal` or `current`, and the value used |
| `carbCountingMode` | `net` / `total` |
| `targetRules` | Per target: unit type, value, direction |
| `overrideDecisions` | Per override present at commit: target, value, `keep` / `drop`, timestamp |
| `ramadanRule` | The diet's Ramadan adjustment as in force at commit |

### 8.3 Rules

1. **No rewrite of the past.** A snapshot never changes the targets of any day before its `effectiveFrom`. "Start today" is the only case where a snapshot applies to a day already in progress, and only because the user chose it.
2. **Several switches in one day:** the latest snapshot whose `effectiveFrom` covers the day wins. Earlier same-day snapshots stay in history.
3. **A snapshot holds rules, not daily numbers.** Each day's resolved target values are derived from the snapshot in force plus that day's inputs (calories, W, training tier, Ramadan status). They are stored as a derived summary with the rule version (health-data-foundation §5: derived, droppable, rebuildable).
4. **Carb-Periodized recalculation within a day is not a snapshot event.** Changing from planned to logged load re-resolves that day's targets under the same snapshot. A later correction to a past day's logged workout (§6.17) re-resolves that day under the snapshot that was in force then.
5. **Ramadan resolution:** on a Ramadan day, the day's targets use the diet's Ramadan rule, measured over the night window. Mon/Thu and White Days use the normal rule over the night window (D17).

## 9. Nutrition ring interface

This spec gives the Rings addendum the following per nutrition day:

| Target | Supplied |
|---|---|
| Calories | value, direction (from the goal, per §4.2) |
| Carbs | value, direction, `countingMode` for caps |
| Protein | value, direction |
| Fat | value, direction |
| Fiber | value and direction, or `not targeted` |

- `not targeted` targets are excluded from worst-case-wins.
- In the No-diet state only calories are supplied.
- Tolerance widths, hit/off/mess classification and aggregation: see `activity-tracking-calendar-addendum.md` (D19).
- Manual overrides (kept per D14) replace the calculated value. The direction stays the diet's.

## 10. Acceptance criteria

- [ ] Committing any diet recalculates all five targets. Calories equal the Goal-layer value before and after the switch (D1).
- [ ] Per-kg targets use goal weight when set, otherwise current weight. Changing goal weight writes a snapshot.
- [ ] A per-kg diet cannot be committed with no weight on record; the commit sheet asks for one.
- [ ] "Start tomorrow" leaves today's targets and ring result unchanged. "Start today" re-evaluates today, including food already logged.
- [ ] No day before `effectiveFrom` changes its targets or ring result after any switch.
- [ ] With an active override, the commit sheet asks Keep/Drop, and the decision is visible in the snapshot history.
- [ ] Carnivore fiber is `not targeted` and excluded from the ring. No-diet supplies calories only.
- [ ] Keto carbs are a cap: 20 g against a 30 g cap is not a miss. Balanced carbs are a band: 20 g under target counts against the day.
- [ ] Switching carb counting mode changes cap evaluation from that snapshot onward only.
- [ ] Carb-Periodized: a planned 2 h session gives 8 g/kg in the morning. Logging only 30 min re-resolves to 4 g/kg. Fat never falls below 0.6 g/kg W.
- [ ] During Ramadan, Keto's carb cap is 50 g, measured Maghrib → Fajr. On a Monday fast outside Ramadan it's 30 g.
- [ ] A calorie target that makes a diet's split infeasible clamps the remainder macro to 10% of calories and shows the notice. The protein floor is unchanged.
- [ ] Each diet shows 3–6 FAQ items. No screening answers are collected or stored.

## 11. Open items

| # | Item | Owner |
|---|---|---|
| OI-1 | Clinician review of all figures, FAQ safety wording and the Keto Ramadan rule before App Store release (same gate as §6.3). | Yazeed (arrange) |
| OI-2 | Calorie direction per Goal (e.g. Cut = cap, Bulk = floor, Maintain = band?). Currently band for all. Belongs to §6.10. **Decided 2026-12-27:** cut = cap, bulk = floor, maintain = band. Performance = band is Claude's reading. | Yazeed (decide) |
| OI-3 | Feasibility guard (§4.5) — 10% minimum for the remainder macro and which macro gives way. I chose this; it wasn't discussed in the interview. **Confirmed 2026-12-27:** keep the adjustment, never refuse a diet, tell the user. | Yazeed (confirm) |
| OI-4 | Carb-Periodized tier cut-offs are by duration only. Should session RPE (§6.5 load = duration × RPE) move a day up or down a tier? **Decided 2026-12-27:** both, through a formula (§5.12, unconfirmed). | Yazeed (decide) |
| OI-5 | With no goal weight, should every new weight record move per-kg targets, or only weekly averages? Daily weigh-in noise would make targets jitter. **Decided 2026-12-27:** every weigh-in moves them, from the next day. | Yazeed (decide) |
| OI-7 | The diet detail screen shows the user's own calculated targets before commit (§7). This isn't the before/after comparison D12 ruled out, but it wasn't discussed in the interview. Not asked; the draft's version was kept. | Yazeed (confirm) |
| OI-8 | Under D1, Carb-Periodized's High and Very-high tiers are often capped by the fat floor at modest calorie targets. Example: 80 kg, 2,200 kcal, Very-high tier gives ~314 g carbs, not 800 g. Accept this, or revisit D1 for this diet? **Decided 2026-12-27:** show both numbers and raise that day's calories, for this diet only. | Yazeed (decide) |
| OI-6 | Food-record carb basis (§4.4): confirm the nutrition pipeline preserves "by difference" vs. "available" per source so net/total can be derived. **Verified 2026-12-27:** each value keeps its source's own carbohydrate id, and `GeneralAtwater.totalCarbohydrateGrams` turns either into total. | Claude (verify in repo) |

## 12. BRD impact

**Target Users (`brd-v1_5-executive.md`)**: per D21, updated in this session. Two Future-phase rows added: *users managing weight at higher body weights* and *competitive / professional athletes*. v1 is still Yazeed only, and the "multi-user" non-goal is unchanged for v1.

**§6.10 Goals & Targets**: needs these cross-references when this addendum is folded into the BRD:

- goal weight field (§4.3)
- snapshot fields (§8.2)
- carb counting mode (§4.4)
- "Diet" as the macro-split layer under Goal (D1)

**§6.1 Nutrition**: records must carry their carb basis (§4.4, OI-6).

## 13. Sources

- Institute of Medicine (2002/2005). *Dietary Reference Intakes: Energy, Carbohydrate, Fiber, Fat, Fatty Acids, Cholesterol, Protein, and Amino Acids* — AMDR; fiber 14 g/1,000 kcal. [NCBI Bookshelf: AMDR description](https://www.ncbi.nlm.nih.gov/books/NBK610333/)
- Jäger R. et al. (2017). ISSN Position Stand: protein and exercise. *JISSN* 14:20. [PubMed 28642676](https://pubmed.ncbi.nlm.nih.gov/28642676/)
- Aragon A. et al. (2017). ISSN Position Stand: diets and body composition. [PMC5470183](https://pmc.ncbi.nlm.nih.gov/articles/PMC5470183/)
- Thomas D.T., Erdman K.A., Burke L.M. (2016). ACSM Joint Position Statement: Nutrition and Athletic Performance. *Med Sci Sports Exerc* 48(3):543–68 — carbohydrate g/kg by training load (as tabulated in [Oregon OSFM guidance](https://www.oregon.gov/osfm/Documents/OFSHSC%20Tactical%20Athlete%20Nutrition%20Guidance_Carbohydrates.pdf)).
- StatPearls. *The Ketogenic Diet: Clinical Applications, Evidence-based Indications, and Implementation* — Wilder 1921, variants, contraindications, keto flu. [NBK499830](https://www.ncbi.nlm.nih.gov/books/NBK499830/)
- *The ketogenic diet is not for everyone: contraindications, side effects, and drug interactions* (2025). [PubMed 41486865](https://pubmed.ncbi.nlm.nih.gov/41486865/)
- Fine E.J., Feinman R.D. — carbohydrate-restriction definitions (via [Nutrition & Metabolism Society](https://www.nmsociety.org/blog/ketodefinitions)).
- NHLBI. *DASH Eating Plan*. [nhlbi.nih.gov](https://www.nhlbi.nih.gov/health/dash/following-dash); Harvard T.H. Chan, [Diet Review: DASH](https://nutritionsource.hsph.harvard.edu/healthy-weight/diet-reviews/dash-diet)
- Seven Countries Study. [Mediterranean dietary patterns in the 1960s](https://www.sevencountriesstudy.com/mediterranean-dietary-patterns/); [Ancel Keys, the Mediterranean Diet, and the Seven Countries Study: A Review](https://pubmed.ncbi.nlm.nih.gov/40278200/)
- StatPearls. *Low-Fat Diet* — definitions, Ornish/Pritikin. [NBK553097](https://www.ncbi.nlm.nih.gov/books/NBK553097/)
- Zone diet overview. [Wikipedia: Zone diet](https://en.wikipedia.org/wiki/Zone_diet)
- Cordain L. et al. (2000). Plant-animal subsistence ratios and macronutrient energy estimations in worldwide hunter-gatherer diets. *AJCN* 71(3):682–92. [PubMed 10702160](https://pubmed.ncbi.nlm.nih.gov/10702160/); Paleo history: [Wikipedia: Paleolithic diet](https://en.wikipedia.org/wiki/Paleolithic_diet)
- *Carnivore Diet: A Scoping Review of the Current Evidence, Potential Benefits and Risks* (2026). *Nutrients* 18(2):348. [mdpi.com](https://www.mdpi.com/2072-6643/18/2/348)
- Melina V., Craig W., Levin S. (2016). Position of the Academy of Nutrition and Dietetics: Vegetarian Diets. [PubMed 27886704](https://pubmed.ncbi.nlm.nih.gov/27886704)
- IDF-DAR (2016). *Diabetes and Ramadan: Practical Guidelines*, Ch. 7 Ramadan Nutrition Plan. [PDF](https://dar-safa-storage-bahrain.s3.me-south-1.amazonaws.com/IDF_DAR_Practical_Guidelines_15_April_2016_low_7_f12412a863.pdf)
- Trabelsi K. et al. (2025). Nutritional strategies for fasting athletes during Ramadan. [La Tunisie Médicale](https://latunisiemedicale.com/index.php/tunismed/article/view/5826)

## 14. Next steps

**Yazeed (personal):** arrange the clinician review (OI-1) before App Store release, and confirm the training-level formula (§5.12).

**Done 2026-12-27:** the snapshot fields (§8.2), the target calculator with tests against §10, the carb basis check (OI-6), and the list, detail, questions and commit screens. The Nutrition ring (§9) is its own change.

## 15. Where the build differs from the draft (2026-12-27)

| Draft | Built | Why |
|---|---|---|
| A `diet_definition` catalog table (§14) | The catalog is code (`DietCatalog.swift`, version 1), and each snapshot stores the rules it was made with | A table of 12 fixed rows that only an app update can change adds nothing; the stored rules are what keep the past fixed |
| Daily targets stored as a derived summary (§8.3) | Worked out when read | Nothing to rebuild when a workout or a weigh-in is corrected |
| `ramadanRule` as its own field (§8.2) | Part of the stored rules | Same content, one place |
| Planned load from §6.5 sessions (D7) | Minutes and an effort typed in for the day | The app plans programs, not a day's length, so there is nothing to read it from |
| Detail and FAQ as two steps (§7) | One screen, with the questions under the numbers | The FAQ never had to be opened to go on |
| Figures and advice | Each screen that shows them says they are drafts no clinician has reviewed | The owner's instruction |

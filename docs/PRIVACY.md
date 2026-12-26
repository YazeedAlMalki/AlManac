# Almanac privacy notice (draft)

> **Draft for legal review.** This describes what the app does today. It is not
> legal advice, has not been reviewed by a lawyer, and does not by itself make the
> app compliant with the Saudi PDPL, the GDPR or Apple's rules. Items in
> [square brackets] must be completed by the publisher before release. The short
> in-app version is Settings → About → Privacy (`Native/Almanac/PrivacyViews.swift`).
> Keep the two, `Native/Almanac/PrivacyInfo.xcprivacy` and the web page in step:
> after a change, raise `PrivacyNotice.version` and run `python3 tools/privacy_page.py`.

**Publisher / contact:** [name, address and contact for privacy questions]
**Last updated:** 2026-12-27

## In one paragraph

Almanac keeps everything you record on your phone. It has no account, no server,
no analytics, no advertising and no third-party SDK, and it makes no network
requests of its own. Nothing is sent to the publisher or to anyone else unless you
choose to share a backup or an export.

## What is stored, and why

All of it is stored in a database on your phone. Each item is stored because a
feature you use needs it.

| Data | Why it is needed |
|---|---|
| Meals, water, caffeine, supplements | Nutrition, hydration and reminders |
| Training sessions, programs, planned training, how hard a workout felt | Training, workout calories, and the targets of a diet that follows training |
| Goal, chosen diet, your own target numbers, Nutrition ring limits | The day's targets, the Nutrition ring and the badges |
| Body measurements, and the body type you may choose | Body tracking, and the body figure drawn from them. Almanac takes and stores no photos of you |
| Sleep, resting heart rate, heart-rate variability, steps, energy, workouts and the active calories recorded with them, weight, body fat, lean mass, waist, water (from Apple Health, if you connect it) | Readiness, trends, workout calories and the history screens |
| Laboratory reports and results | The laboratory feature |
| Mood, soreness, digestion and urination logs | Wellness tracking and advisories |
| Fasting sessions, religious-fast schedule, prayer settings and completion | Fasting and prayer features. This can reveal religious practice; it never leaves the phone |
| Location (latitude and longitude) | Prayer times and qibla direction. Taken only when you tap "Use current location" or, once you have allowed it, when you open the app in automatic mode. It is kept on the phone until you change the city or erase your data |
| Profile: name, date of birth, biological sex, height, blood type, allergens, sports, email | Calorie targets, workout calories, the body figure, allergen filtering and greetings. The email is only a gate for creating a backup (owner, 2026-10-20); it **is not sent anywhere** and stays on this phone |
| Shift schedules | Readiness and reminders around shift work |

Targets, workout calories, badges, trends and the body figure are worked out on
your phone from the records above. Workout calories and the body figure are
estimates.

Health and religious-practice data are sensitive categories under the GDPR
(Art. 9) and the PDPL. Almanac processes them only on your phone.

## Permissions

- **Apple Health** — read and write only the types you allow. Almanac writes
  water, waist circumference, weight, body fat and lean mass you log in Almanac.
  It does not use Health data for advertising or sell it.
- **Location (when in use)** — prayer times and qibla only.
- **Notifications** — reminders are scheduled on the phone. Their text can name
  prayers, fasts, supplements and body measuring, and may appear on the lock
  screen.
- **Home Screen widgets**, if you add them, show today's water or your current
  fast to anyone who can see the screen.

## What leaves your phone, and when

| Action | What leaves | Protection |
|---|---|---|
| You share a backup | An **encrypted** copy of the whole database and documents | ChaCha20-Poly1305; key from a passphrase you choose (PBKDF2-HMAC-SHA256, 600,000 rounds). Almanac cannot recover a lost passphrase |
| You export your data | A readable JSON copy of your own records | **Not encrypted.** Share it only with people and apps you trust |
| You tap a source or licence link | Your browser opens that website | The website's own policy applies |
| iCloud or computer backups of the phone | Almanac's data folder, but **not** its Backups folder | Apple's device-backup protections |

Backups kept in Almanac's own Backups folder are not encrypted by the app. They
are inside the app's private storage and are left out of iCloud and computer
backups.

## Your choices

- **Access and portability:** Settings → Data → *Export my data*.
- **Deletion:** Settings → Data → *Erase all data* deletes the database, backups,
  documents, settings and scheduled reminders on the phone and restarts the app.
  Deleting the app does the same. Data already in Apple Health stays in Apple
  Health until you remove it there. A backup or export you already gave to someone
  else is theirs.
- **Permissions:** change or withdraw them in iOS Settings → Almanac.
- **Correction:** edit any record in the app.

## Retention

Records stay until you delete them. There is no server-side copy to delete.

## Children

[Decide the minimum age and state it. The app has no age gate.]

## Third-party content

Food, exercise and laboratory reference data comes from public datasets and
projects credited, with their licences, under Settings → About → Data Sources &
Licenses.

## Changes

When this notice changes, the app says so: a note appears at the top of Settings
and stays until you open the notice. The date at the top of this page changes too.
Almanac will not start sending your data anywhere without changing this notice
first.

<!-- repo only -->
*Proposed wording, for the owner and a lawyer to confirm.* Any change that adds a
server, an SDK, analytics or a new data flow must update this notice, the in-app
screen and the privacy manifest before it ships.
<!-- /repo only -->

## Known limits (honest list)

- No app lock: anyone who can unlock the phone can open Almanac.
- The database is protected by iOS's default file protection, not an app-specific
  key.
- Stored coordinates are not rounded.
- Notification text can show on a locked screen.
- Almanac is not a medical device and its advisories are not clinician-reviewed.

<!-- repo only -->
See `SECURITY_PRIVACY_AUDIT.md` for the security and privacy audit behind this
notice.
<!-- /repo only -->

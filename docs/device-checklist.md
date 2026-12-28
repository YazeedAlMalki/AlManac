# Seven checks on your iPhone

For each check, write **pass** or **fail** and the time, and send a screenshot of
anything that looks wrong. These are the parts of the app a simulator cannot
prove, and they carry the last 34 points on the phone.

| Check | Points | When to do it |
|---|---:|---|
| 1. Water reaches Apple Health | 3 | Any time, first |
| 2. A reminder arrives on time | 2 | Any time |
| 3. A backup restores | 4 | Any time, after check 1 |
| 4. Water reminders pause during a dry fast | 5 | A fast day, around Maghrib |
| 5. Reminders over a full day, and refused | 5 | Any whole day |
| 6. Suhoor, iftar, the widget, your location | 4 | From the evening before a fast day |
| 7. A new phone, with nothing twice | 11 | When you have a second iPhone |

Checks 1 to 3 take about 20 minutes together. Checks 4 and 6 fit on the same fast
day.

## Before you start

1. **If Almanac opens on the phone now, make a backup first.** Add your email in
   **Settings** → **Profile** if it is empty: a backup cannot be made without
   one. Then **Settings** → **Data** → **Backup & restore** → **Create backup**,
   and **Share latest backup**. Choose a passphrase of at least 8 characters, tap
   **Encrypt**, then **Share encrypted backup** and save it to **Files**. Almanac
   does not keep the passphrase, so write it down.
2. If Almanac no longer opens, there is no way to make a backup. Say so and stop:
   the app must not be deleted, because that erases your data.
3. Plug the phone into the iMac and unlock it. The latest build is installed over
   the old one, and your data stays.
4. With a free Apple account the build stops opening after 7 days. Plugging in
   again fixes that.

## 1. Water reaches Apple Health (phase 3)

1. Almanac → **Settings** → **HealthKit** → **Connect all to Health**. Allow
   everything iOS asks for, Water included.
2. Open **Quick Log** → **Water** → tap **+250**. Note the time.
3. Open Apple's **Health** app → **Browse** → **Nutrition** → **Water** →
   **Show All Data**.
   **Pass:** a 250 mL entry at that time, with Almanac named as its source.
4. Back in Health, tap **Add Data**, enter 300 mL, **Add**. Open Almanac and
   look at today's water.
   **Pass:** the 300 mL shows once, not twice.
5. Close Almanac fully (swipe it away) and open it again. Do not open Settings.
   Log **+250** once more, then look in Health as in step 3.
   **Pass:** the new 250 mL is there, without tapping Connect again. An entry
   still on its way says "Not yet in Apple Health" under it in Almanac's
   Hydration screen, and the line goes once it arrives.

## 2. A reminder arrives on time (phase 11)

1. Almanac → **Settings** → **Reminders** → turn on **Remind me to drink water**.
   Allow notifications if iOS asks.
2. Set **Every 15 min**, **From** the current hour, **Until** an hour later.
3. **Settings** → **All reminders**. Note the **Queued now** number (it should
   be more than 0).
4. Lock the phone and wait for the next quarter hour (:00, :15, :30, :45).
   **Pass:** a water reminder appears on the lock screen within a minute of it.
5. Turn **Remind me to drink water** off again if you do not want it.

## 3. A backup restores (phase 12)

Use food for this check, not water: water also goes to Apple Health, so it can
come back from there after a restore.

1. Log one food you will recognise in **Quick Log** → **Food**, say "first".
2. Almanac → **Settings** → **Data** → **Backup & restore** → **Create backup**.
   A new line appears under **Backups on this device**.
   If the button is grey, add your email in **Settings** → **Profile** first.
3. Tap **Share latest backup**, choose a passphrase of at least 8 characters, tap
   **Encrypt**, then **Share encrypted backup** and save it to **Files** (On My
   iPhone).
4. Log a second, different food ("second").
5. Back in **Backup & restore**, tap **Restore** on the backup from step 2 →
   **Restore and restart**.
   **Pass:** the app restarts; the first food is there and the second is not.
6. Close Almanac fully (swipe it away), open it again, wait a minute, then look
   at today's water.
   **Pass:** each Health entry from check 1 appears once, not twice.

## 4. Water reminders pause during a dry fast (phase 3)

You do not have to fast for this. Log no food or drink in Almanac from Fajr until
the check is over, because anything logged after Fajr ends the fast.

1. Almanac → **Journal** → **Prayer**. If no location is set, tap **Use current
   location**.
2. **Journal** → **Fasting** → the religious side. On a day that is not a fast
   day, tap **Mark today as a fast day**.
3. **Settings** → **Reminders** → **Remind me to drink water** on, **Every 15
   min**, **From** the current hour, **Until 23:00**. Do this at least half an
   hour before Maghrib.
4. Leave the phone locked until Maghrib.
   **Pass:** no water reminder arrives, although at least two quarter hours went
   by.
5. Keep it locked for the first quarter hour after Maghrib.
   **Pass:** a water reminder arrives within a minute of it.
6. If you marked the day only for this check: **Journal** → **Fasting** → **Use
   the calendar for today**.

## 5. Reminders over a full day, and with permission refused (phase 11)

1. **Settings** → **Reminders** → **Remind me to drink water** on, every 60
   minutes, over the hours you are awake.
2. **All reminders** → turn on **Morning check-in** and **Bedtime**, with **Set a
   time** on for both, and any others you use. Note **Queued now**.
3. Use the phone as normal for one whole day. Write down each reminder and when
   it arrived.
   **Pass:** each one came within a minute of its time, none came twice, and none
   that was due is missing. The time you set for **Morning check-in** and
   **Bedtime** is used only on a day with no sleep or shift time to go by.
4. Now refuse permission: iPhone **Settings** → **Notifications** → **Almanac** →
   turn off **Allow Notifications**. Open Almanac → **Settings** → **All
   reminders**.
   **Pass:** it says Almanac has not been allowed to send notifications, and no
   reminder arrives at the next time one was due.
5. Turn **Allow Notifications** back on and open Almanac again.
   **Pass:** **Queued now** is more than 0, and the next reminder arrives.

## 6. Suhoor, iftar, the widget and your location (phase 6)

Start the evening before a fast day. A Monday or Thursday works with step 2.

1. **Journal** → **Prayer** → **Use current location**, and allow it.
   **Pass:** **Source** says **Current location**, the place is where you are,
   and Fajr and Maghrib are within 2 minutes of the timetable you normally use.
   If they are further out, check that **Calculation** has the same method.
2. **Journal** → **Fasting** → the religious side → **Mondays and Thursdays** on,
   if that is the fast day coming.
3. **Settings** → **All reminders** → **Suhoor** and **Iftar** on. Note **Minutes
   before Fajr** and **Minutes after Maghrib**.
4. Add the widget: touch and hold the Home Screen → **Edit** → **Add Widget** →
   **Almanac** → **Fasting**.
5. Next morning.
   **Pass:** the suhoor alert arrives within a minute of its time before Fajr.
6. During the day, look at the widget.
   **Pass:** it says **Iftar in** and counts down to the Maghrib time in Prayer.
7. At Maghrib.
   **Pass:** the iftar alert arrives within a minute of its time, and the widget
   stops counting.

## 7. A new phone, with nothing twice (phase 12)

Use a second iPhone. **Do not erase the phone you use every day for this check.**
It can wait until you next change phones.

1. The second iPhone must be signed in to the same Apple account, with **Health**
   on in iCloud, and must already show your workouts and sleep in Apple's Health
   app.
2. On your own phone, make and share an encrypted backup as in check 3, and get
   the file to the second phone (AirDrop or iCloud Drive).
3. Write down the workouts and the sleep Almanac shows for the last 7 days on
   your own phone.
4. Plug the second iPhone into the iMac to have Almanac installed on it.
5. On it: **Settings** → **Data** → **Backup & restore** → **Import backup…** →
   the file → your passphrase → **Unlock**, then **Restore** → **Restore and
   restart**.
   **Pass:** your records are there after the restart.
6. **Settings** → **HealthKit** → **Connect all to Health**, allow everything,
   and wait five minutes with the app open.
   **Pass:** the last 7 days show the same workouts and sleep as in step 3, each
   once.

If a step does not match what you see on screen (a button with another name, a
screen that is not there), stop and send a screenshot: that is a finding too.

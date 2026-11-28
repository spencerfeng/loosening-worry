# Loosening Worry — Context

Domain language for the app. The design source is the "Loosening Worry — App Mockup" canvas
(https://claude.ai/artifact/81JjjCPB1YC34BeB6NVA7V).

## Terms

- **Tool**: a short guided exercise someone can start any time worry shows up. Four exist: Get curious,
  Breathe, Note it and Be kind. Each tool is shown in one hue from the theme (see ADR 0001), but the
  hue is not the tool's identity. Get curious is spoken in steps on its own sage stage: a start screen (Short or Full,
  voice or silent), then one line at a time, each a clip and a pause, shown as a caption, then its finish screen (see
  ADR 0011).
- **Check-in**: a short record of how the person feels right now, started from Home's check-in card ("How are you right
  now?", under the Log banner), whose buttons for each level open it with that level picked, or from the reminder after
  the course. One sheet over Home, which never scrolls at standard text sizes: how it feels, on five levels (Awful, Bad,
  Okay, Good, Great); then, once a level is picked and both optional, six **words** for that level and any of the eight
  **check-in areas**; then Done. Picking another level clears the words, as each level offers its own, and keeps the
  areas. The words and areas are fixed: unlike options, they can't be added to, hidden or reworded. Nothing is written
  to Apple Health. It can be done any number of times a day; Home's card shows how the last one today felt and when. It
  never leads to the lesson. After Done the same sheet says "Checked in", with what was picked and a line about it. When
  the feeling is unpleasant it offers two tools, the one the words point to (worry words to Get curious, self-judgment
  to Be kind, heated words to Note it, drained to Breathe) and then Breathe, or Get curious when the first is Breathe,
  with Log a loop under them. Insights has a Check-ins side, beside Loops: how the check-ins felt (a mix, never a score
  or trend), the five words named most, and the areas picked most on unpleasant and on pleasant check-ins. It waits for
  five check-ins in the period.
- **Check-in area**: what a check-in is about, one of eight areas of life the same for everyone (Work, Money, Health,
  Family, Partner, Friends, Sleep, News; `CheckInArea`). Not options: the specifics, such as "Moving house", belong to
  a loop's triggers in the logger.
- **Reminder**: the daily notification, at a time the person picks during onboarding or in Settings
  (`ReminderSettings`, `ReminderScheduler`). Its message is chosen again on every foreground, by priority: a **parked
  worry** due ("You parked a worry on Wednesday", or "2 parked worries to check back on"), on its day and the day
  after; during the course the next lesson; then "How are you right now?", which opens the check-in. With the reminder
  off, parked worries get one notification at 6 pm on each day one is due, sent once. It's kept on each device, since
  each device asks for its own notification permission.
- **Parked worry**: a worry the person set down with Park it (`ParkedWorry`), in one sentence, either parked until
  Tomorrow, In 3 days or In a week, or turned into one small step (checked in 3 days, with no reminder). On its day the
  **check-back** asks how it turned out: turned out fine, hard but coped, as bad as feared, or too soon to tell (which
  sets a new day). Park it opens from Nice catch after a habit driven by a feared outcome (`StarterID.isFutureWorry`),
  or from Home's "Park a worry" tool. The Parked worries screen shows how they turned out from three answers, the next
  steps, what's waiting and what turned out; Home shows a card only when a check-back is due or a step is open, and
  Insights a Parked worries card once anything is parked. The worry's words never show on the lock screen.
- **Lock**: the optional cover that asks for Face ID, Touch ID, Optic ID or the passcode, whichever the device uses,
  before the app shows anything. It asks when the app opens and when it comes back after more than a minute away (the
  grace minute, `AppLockViewModel.grace`). While the app is away it shows only the icon, so the app switcher shows
  nothing private. It's kept on each device, and turns itself off if the device's passcode is removed.
- **Onboarding**: the five screens a device opens on until it has been through them once: what the app is for, what a
  loop is, how to use the app, what it isn't, then the reminder time. Teaching is left to the lessons.
- **Option**: one choice in the logger for a loop's trigger, behavior or result. Triggers and behaviors are ranked by
  the person's history (see **Ranking**), six at a time with More for the rest. For results the logger shows the
  starters (the core results, in a fixed order) first, then the person's own in the order they were added, so step 3
  never nudges the answer. A logged loop keeps each answer's id, which history counts by, and its text as it was, so
  later changes to an option never rewrite past loops. Removing one of the person's own hides it, keeping its id, so
  restoring it or typing its text again brings back the same history. From the Removed list they can also delete their
  own for good (starters can only be hidden). What was logged with it keeps its text, and adding that text again later
  brings the option back under its old ids, so its history counts with it again.
- **Starter**: an option that ships with the app, defined in code with a stable id (a `StarterID`, such as
  `trigger.news`) and a translated label. Starters are never stored, so a new or reworded starter reaches everyone
  with the next update. Once released, an id never changes: rewording changes only the label, because overrides
  are found by id and one under a changed id would be silently dropped. Before the first release ids were renamed
  freely.
- **Ranking**: the order of steps 1 and 2, worked out once when the step opens. The person's own options added in
  the last 7 days come first. Then triggers go by how often each was logged in the last 90 days; behaviors by how
  often each was logged with the trigger just picked, then by how often at all. Ties go to the person's own, then
  starter order. Loops under any id a choice shows count for it.
- **Starter pairs**: the behaviors offered first after each starter trigger (`starter-pairs.json`), until that
  trigger has three loops of the person's own in the last 90 days. A draft for the psychologist reviewer.
- **Override**: the person's change to a starter, stored under the starter's id. It hides or restores the starter;
  starters can't be renamed (to use other words, hide the starter and add your own). It keeps the starter's full
  text, so adding that text again brings the starter back. When devices disagree, the override edited last wins.

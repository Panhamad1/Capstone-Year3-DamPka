# Reminders Acceptance Review

Issue: #3 — Reminders: review two example screen scenarios
Reviewer: thysereythi-ship-it
Branch: `docs/reminders-acceptance`

Scope: document-only review. No source, ARB, asset, callback, routing or backend changes. The dedicated Reminders screen is not integrated yet, so nothing here claims that the app works.

## 1. Fixed assumptions

- Today is fixed at **2026-12-09**.
- The intervals below are user-chosen examples, not plant-care advice.
- Groups: **Overdue** (due before today), **Due today**, **Upcoming** (due after today).

## 2. Scenarios

| | Entry A | Entry B | Overdue | Today | Upcoming |
|---|---|---|---|---|---|
| **Case A** | 3-day check interval from Dec 6, due **Dec 9** | 3-day interval from Dec 8, due **Dec 11** | 0 | 1 | 1 |
| **Case B** | After a confirmed check observation on Dec 9, next check **Dec 12** | Still due **Dec 11** | 0 | 0 | 2 |

## 3. Which group/card each entry belongs to

**Case A**
- Entry A (due Dec 9) is in **Due today**, shown as a task card.
- Entry B (due Dec 11) is in **Upcoming**, shown as a task card.
- Overdue is empty (count 0).

**Case B**
- Entry A (next check Dec 12) moves to **Upcoming**.
- Entry B (due Dec 11) stays in **Upcoming**.
- Overdue and Due today are both empty (count 0).
- Nothing is due now, but both upcoming tasks must still be visible. "No tasks due now" does not mean "no upcoming tasks".

## 4. Action expectations (plain English)

1. **Record check** opens an editor. It does not save or complete the task immediately. The task is only completed after the person enters an observation/action and confirms the save.
2. **Care tracker** opens the tracker for the selected entry (the entry whose card was tapped).
3. **My Garden** returns to the My Garden tab.

Also: a watering record alone must **not** complete a check. Check observation and watering stay separate.

## 5. Review results

| Check | Result | What was actually reviewed |
|---|---|---|
| Case A counts (0 / 1 / 1) and group placement | PASS (document) | Compared against the supplied scenario in issue #3. Not tested in the app. |
| Case B counts (0 / 0 / 2), both upcoming visible | PASS (document) | Compared against the supplied scenario in issue #3. Not tested in the app. |
| Check observation and watering kept separate | PASS (document) | Stated in section 4. |
| Figma frame: task list (node 49-38) | PASS (partial) | Opened the frame. It is labelled "SAMPLE TASKS" and shows a summary "1 task needs attention" with 0 overdue, 1 due today, 0 upcoming. It has an Overdue group ("No overdue tasks") and a Due today group (1 task: Balcony Chili, Check soil moisture, "Personal check reminder, user-selected") with a Record check button. Differences from the scenarios: the sample shows 0 upcoming, while Case A expects 1 upcoming (Entry B); the Upcoming group and a Care tracker button are not visible in the part of the frame I could see. Not tested as a working app. |
| Figma frame: no due now (node 49-110) | PASS (partial) | Opened the frame ("FINAL 15b Reminders none due"). It shows the "No tasks due now" message, an "Upcoming care" card saying upcoming tasks are not cleared by an empty due list, a "Reminders use your care plan" note, a "Go to My Garden" button and the bottom tabs. It shows only explanatory text, not example upcoming task cards, so the two visible upcoming tasks of Case B are not drawn in this frame. Not tested as a working app. |
| Record check / Care tracker / My Garden buttons work | NOT RUN | Screen not integrated; a frame existing does not prove a button works. |

## 6. Notes for the lead

- Figma frames were opened and reviewed by the reviewer. Buttons were not tested because the screen is not integrated yet.

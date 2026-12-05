# Review — NeoAgent "03:07" (30.0 s, with sound)

Checked frames 1.2, 3.2, 3.9, 4.6, 5.3, 6.0, 6.7, 8.2, 9.85, 10.4, 11.0, 12.5, 13.8, 15.3, 16.0, 16.6, 17.5, 19.4, 21.0, 22.8, 24.0, 24.5, 25.4, 25.9, 26.3, 26.6, 27.0, 29.6, 29.75. `hyperframes check`: 0 errors, 0 warnings.

- Splash: unchanged NeoLabs splash, product line "NeoAgent".
- Reach: six worlds it watches (Gmail, Calendar, GitHub, Home Assistant, chat channels, its own computer), one beat each at 84 bpm, counts landing. The night clock (`LOCAL // 03:06:53`) runs in real seconds from here to the verdict, on a backing so it reads over content.
- Trigger: 42 cells with NeoAgent's real trigger names; at 03:07:00 "Gmail Message Received" fires, the camera dives into it and the email becomes readable.
- Desk: its own Linux desktop: rebooking browser with a seat map, the run log with the app's own strings (Run started, Memory injected, Running tool), the memory panel. "Flight cancelled." → seats vanish → "1 seat left." with brackets on 14C.
- Call: everything stops; "Incoming NeoAgent call"; the approval card in the app's layout and words (Approval required, Deny / Allow once, Allow session · Always allow); "It stops. It asks."; Allow once pressed. Gold only here, on the approved row and on the logo.
- Verdict: "Run completed", one Approved row and five Completed rows with sources, then "Next // Weather Event · Lisbon · 06:00", armed.
- Morning: the clock jumps to 07:00:00; one WhatsApp message; "You slept."
- Mark: the memory graph contracts into the logo's rings; the gold "approved" node becomes the logo's node; "NeoAgent", "Asks, then acts.", "The personal AI agent you host yourself · NeoLabs", held 2.6 s.

Fixes made after the first frame pass: clock backing; calendar events no longer overlap; the headline band no longer darkens the memory panel; morning chat window tightened and its message cut to 8 words (lint floor); memory graph starts as a two-ring layout (no crossing spaghetti, no duplicate labels).

Sound (tools/sound.py, measured, not listened to): 84 bpm; night ambience and a soft clock tick each second until 07:00; warm A-minor pad and e-piano arpeggio; a muted glitch per reach cut; a two-note chime when the trigger fires; heartbeat, log ticks and seat clicks on the desk; the call cuts everything to one hit, then a two-note ring trill twice in near silence (−34 dB between rings) with the clock still ticking; the approval click releases the verdict groove (kick, ducked bass, chord, a pop per row); the morning drops the drums for a major chord; the biggest hit lands on the logo. −14.1 LUFS integrated, true peak below −1 dBTP.

Invented (illustrative): the whole case: flight numbers 1351/1349/1355, FRA → LIS, times, seats, €212.40, the hotel, the alarm, all counts (1,284 messages, 312 events, 2,941 runs, 486 entities, 9,412 messages, 214 processes), "4 min 12 s · 5 tools", the inbox senders, calendar, repos and memory facts. No airline or real person is named. Real: trigger names, run and approval labels, the approval card layout, the incoming-call label, the logo, the tagline "The personal AI agent you host yourself."; "Asks, then acts." is condensed from the README's "Asks, then acts" feature heading.

Open: the "Allow once" button colour follows the film's gold rule rather than the app's accent; the desk scene's terminal starts mostly empty for its first second; lines on the desk (seat taken, log ticks) are sound-timed from the same formulas as the picture, so retiming one means retiming both.

# Review — v2 (28.6 s), after "confusing: too many elements, too much text"

Checked frames 3.3, 4.1, 4.9, 5.4, 5.9, 6.6, 7.3, 8.0, 9.4, 10.4, 11.6, 12.8, 14.2, 14.6, 15.5, 16.7, 17.2, 18.6, 19.8, 21.0, 22.6, 24.3, 25.0, 26.5, 28.3. `hyperframes check`: 0 errors, 0 warnings (line_unread passes).

What changed from v1:
- New shot right after the splash that says what it is: the agent working its own computer (three clicks, a check), "Its own computer." with "NeoAgent // your AI agent".
- Reach: 6 → 4 cuts, each one big readable object; one label for the whole reach.
- The 42-cell trigger grid is gone; the trigger is one image: the mail with 07:15 struck out, "Flight cancelled."
- Desk: three panels (seat map, run log, memory graph) → one big browser with a big seat map. No log text, no memory graph.
- Approval: phone + full card → one big card with one gold button. Run: six rows + next-trigger switch → three big rows.
- The persistent night clock is gone (time is in the labels: 03:07, 03:12, 07:00). Morning is one line.
- Mark: the memory-graph contraction is gone; the logo builds from its own parts.
- Every shot has one headline (2–4 words) and at most one mono label.
- Sound re-cued to the new shots, same identity (84 bpm, e-piano, ring motif twice in near silence, release on the approval); two-pass linear normalize.

Sound (measured, not listened to): −14.0 LUFS integrated, true peak −3.6 dBTP. Splash gap digital silence. Call: one hit, rings at 15.2 and 15.95, then −35 to −44 dB until the approval click at 17.0.

Invented: the case (flight times, seat 11C, €212.40, the hotel, "Mara", "Dinner on Friday?", "Landing at 10?", 03:12). Real: "Approval required", "Allow once", "Incoming NeoAgent call", "Run completed", Gmail/WhatsApp/Home Assistant as integrations, the logo geometry, "The personal AI agent you host yourself", "Asks, then acts" (README feature heading). The reach's fourth cut is the lights going off (Home Assistant) instead of the desktop, because the shot after the splash already shows its desktop.

Open: the morning shot is type only; the memory feature no longer appears (the brief allowed one node or line; dropped for clarity).

# Review — v3 (31.4 s), after "not animated enough, a bit boring; bring back the memory net → logo"

Checked snapshots at 3.3, 3.9, 4.4, 5.0, 5.6, 6.3, 7.0, 7.7, 8.5, 9.2, 10.4, 11.5, 12.3, 13.0, 13.4, 14.5, 15.6, 16.6, 17.3, 17.9, 18.7, 19.7, 20.1, 20.7, 21.8, 23.5, 24.5, 25.4, 27.2, 27.8, 28.6, 30.5, plus 10 frames pulled from the MP4. `hyperframes check`: 0 errors, 0 warnings (2 info: splash stage and done camera overflow, both intended).

What changed from v2:
- What it is: the agent fills a booking page (cursor, typing with a caret, spinner, a check that draws itself, "Table booked.").
- Reach: each cut animates (mail slides in and its dot pops, the calendar block drops, the bubble pops, the lamp dims) over a faint flashing trigger grid; the clock runs 03:06:57–59 on canvas.
- New memory shot: "It knows you.", where three facts light up around "You".
- Desk: the browser opens, seats blink out with pop outlines while the cursor hunts, then it glides to 11C and takes it (a drawn tick); the clock runs.
- Call: push and tilt, the button breathes, a thumb tap with a ripple. Done: drift, a drawn rule, rows slide in, circles punch, ticks draw. Morning: 06:59:58 → 59 → "07:00. You slept.", with the light rising.
- Mark: v1's memory-net collapse into the logo is restored, now breathing and pushing in before it collapses.
- Sound re-cued: typing ticks, reach arrivals, a ping per memory fact, the 11C click, clock ticks into 07:00, and v1's accelerating kicks into the logo.

Sound (measured, not listened to): −13.9 LUFS integrated, peak −1.4 dBFS. The call holds near silence between the rings.

Invented: the restaurant page (tasca-do-bairro.example), airline.example, the memory facts, 03:08 clock times, plus everything listed for v2.

# Review — final (33.0 s), after "07:00 has empty space; the cut into the memory map is bad"

Changes (v3 sources kept in `v3/`):
- Morning 2.4 → 3.4 s. After "07:00. You slept." lands, its morning message arrives on the right as one big bubble: "Morning. / You're on the 09:40. / Nothing to do." The headline is still the only one.
- Hand-off: the bubble turns cream and shrinks into a dot while the words slide out and the warm light and ground settle back to the night green. The dot glides to the centre and grows into "You", at the exact size, colour and label of the mark's first frame, so the cut is invisible.
- Mark 4.8 → 5.4 s: starts zoomed 1.6× on "You". The net grows out of it while the camera pulls back, then collapses into the logo as before (tile 1.9, word 2.4, tagline 2.65, sub line 2.85).
- Sound: a ping when the message arrives; the morning pad holds through the fold with a soft upward swell, then a rising e-piano shimmer as the net grows, then v1's riser and kicks into the impact when the tile lands. Across 26.6–28.6 the level stays at −17 to −23 dB RMS: no dead air.

Checked: snapshots at 24.5–32.5, frame by frame (every ~0.03 s) across the fold 26.93–27.62, plus 10 frames from the MP4. `check`: 0 errors, 0 warnings (info only: intended overflows and the call's white flash covering text). −13.9 LUFS integrated, peak −3.3 dBFS.

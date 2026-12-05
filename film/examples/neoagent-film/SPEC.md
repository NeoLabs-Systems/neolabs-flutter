# NeoAgent "03:07" v2 — spec

1920×1080, 30 fps, 28.6 s. v1 spec and sources: `v1/`. Palette and type as the playbook: ground #0E1511, panel #141C17, ink #E0F0E0 / #ECEFE5, secondary #AEB7A6, green #7DBF86, gold #E1B052 **only** on the approval card, its button, "first." and the logo node. Fraunces 560 / italic 420 headlines 132–150 px; one Geist Mono 500 label per shot, 32 px.

Rules for v2: one idea per shot; one headline (2–4 words) and at most one mono label per shot; no log text or small UI copy as texture; every non-reach shot ≥ 1.5 s; `line_unread` passes. No persistent clock: the time lives in the labels.

Grid: 84 bpm, BEAT = 0.714 s.

| Shot | Global s | Picture | Words |
|---|---|---|---|
| splash | 0–2.8 | NeoLabs splash, product line NeoAgent | — |
| what | 2.8–5.6 | one big browser window on the right; the agent clicks the search field (0.55), a result (1.25), the button (1.95); a green check (2.05). No text inside | label `NeoAgent // your AI agent`, headline "Its own computer." |
| reach | 5.6–8.46 | four cuts, one beat each, each one big readable object: a mail ("Dinner on Friday?"), a calendar event ("07:15 · Flight to Lisbon"), a WhatsApp bubble ("Landing at 10?"), a lamp ("Lights off.") | one label for all four: `Watching // all night` |
| mail | 8.46–10.7 | the mail card slams in; 07:15 is struck out (0.45–0.75); push and dive out | label `Gmail // 03:07`, headline "Flight cancelled." |
| desk | 10.7–14.9 | one browser window filling the frame; 18 × 6 seat map, 64 px seats; nine free seats are taken 0.5–2.3 s until 11C is left; brackets; push 1.0→1.12 | label `Its own browser // rebooking`, headline "1 seat left." at 2.35 |
| call | 14.9–17.4 | one big card: "Approval required", "€212.40", one gold button "Allow once"; gold rings at 0.3 and 1.05; press at 2.1; flash at 2.42 | label `Incoming NeoAgent call`, headline "It asks first." |
| done | 17.4–21.4 | three big rows with green checks, 0.5 s apart from 0.4 s: "Rebooked: 09:40, seat 11C", "Calendar moved", "Hotel told" | label `Run completed // 03:12` |
| morning | 21.4–24.0 | warmer ground | label `Nothing left for you`, headline "07:00. You slept." |
| mark | 24.0–28.6 | logo tile scales in, rings draw, core, gold node drops; "NeoAgent", "Asks, then acts.", "The personal AI agent you host yourself · NeoLabs" | — |

Sound: tools/sound.py (cue sheet in film seconds; desk seat clicks use the seat times from desk.html's seed 41) then `sh tools/normalize.sh` (two-pass linear loudnorm, −14 LUFS, −1 dBTP).


# NeoAgent "03:07" v3 — spec

1920×1080, 30 fps, 31.4 s. v2 sources: `v2/`. Same palette, type and gold rule as v2. Rules: v2's (one headline 2–4 words, at most one mono label, no small-UI texture, non-reach shots ≥ 1.5 s, `line_unread` passes) plus: nothing static; every shot has camera motion and something acting in it. Running clocks are drawn on canvas (reach, desk).

| Shot | Global s | Picture | Words |
|---|---|---|---|
| splash | 0–2.8 | NeoLabs splash, NeoAgent | — |
| what | 2.8–6.0 | browser opens (scale 0.9→1) on "tasca-do-bairro.example/book"; cursor clicks People (0.62), Day (1.08), Time (1.46), types "2 people", "Friday", "20:00"; clicks "Book table" (1.95), spinner, check draws, "Table booked." | label `NeoAgent // your AI agent`, headline "Its own computer." |
| reach | 6.0–8.86 | 4 cuts × 1 beat over a faint flashing trigger grid: mail slides in + unread dot pops; calendar block drops (07:15, Flight to Lisbon); WhatsApp bubble pops; lamp light dims ("Lights off.") | canvas label `WATCHING // 03:06:57…59` |
| mail | 8.86–11.1 | as v2 | `Gmail // 03:07`, "Flight cancelled." |
| memory | 11.1–13.1 | breathing memory net around "You", slow rotation; "aisle seat", "no red-eye", "Alfama hotel" light up 0.35/0.65/0.95 with pulses and edges | `Memory // before it acts`, "It knows you." |
| desk | 13.1–17.5 | browser opens; nine seats blink out (0.5–2.3) with pop outlines while the cursor hunts; brackets on 11C; push; cursor glides and clicks 11C (3.45), seat turns ink with a drawn tick | canvas label `REBOOKING // 03:08:41…`, headline "1 seat left." at 2.4 |
| call | 17.5–20.2 | card scales in; push and tilt; rings at 0.3 and 1.05 with shake; button breathes; thumb lands at 2.15, ripple; flash 2.62 | `Incoming NeoAgent call`, "It asks first." |
| done | 20.2–24.2 | camera drift; a green rule draws under the label; rows slide in 0.4/0.9/1.4, check circles punch, ticks draw | `Run completed // 03:12` |
| morning | 24.2–26.6 | canvas clock 06:59:58 → 59, then "07:00. You slept." lands at 0.9 with a scale settle; warm light rises | `Nothing left for you` |
| mark | 26.6–31.4 | v1's memory net (26 labelled facts, "You", gold "approved · 03:07") breathes and pushes in, collapses into the logo rings 0.5–1.55; tile 1.2–1.6; word, tagline, sub | "NeoAgent", "Asks, then acts.", sub line |

Sound: tools/sound.py v3 cue sheet (film seconds), then `sh tools/normalize.sh`.

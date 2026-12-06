# NeoLabs films

How NeoLabs product trailers are made: short, dark, fast, almost no text, with sound that carries the drama. This is the house playbook. The reference is the NeoEOS trailer "Signal Lost" in [`examples/neoeos-signal-lost`](examples/neoeos-signal-lost). Each product swaps the story, never the craft.

Films are [HyperFrames](https://hyperframes.heygen.com) projects: HTML, canvas and GSAP, rendered frame by frame, so every render is identical.

## The goal

One sentence decides the film. Write it before anything else:

> After 25 seconds, **⟨the buyer⟩** thinks **"⟨it does the hard part for me⟩"** and remembers **⟨product⟩**.

For NeoEOS: *a defence or OSINT analyst thinks "this sees everything and tells me what's true" and remembers NeoEOS.*

The film does not explain the product. It shows the product **doing the one hard thing** on one concrete case, faster and more surely than a person could. The viewer should feel capability, not read features.

## The story shape

Every film opens on the NeoLabs splash (beat 0, 2.8 s), then seven beats in about 25 s. Scale the times. Never drop the silence or the verdict.

| Beat | Time | Job | In "Signal Lost" |
|---|---|---|---|
| 0. Splash | 2.8 s | The NeoLabs splash: the brand signs the film before anything else | hairline "NeoLabs" inked in, gold read, "NEOEOS", hard cut to black |
| 1. Reach | 0–4 s | Hard cuts through everything the product sees, one world per cut, each with a live count | radar, ships, seismic, rail, fires, orbits, 20 frames each |
| 2. Converge | 4–7 s | All of it slams into one view, then **one question** in plain words | feeds hit the globe; *"Who went dark near Hormuz?"*; dive |
| 3. Escalate | 7–10 s | The case gets worse **twice**: two named findings, each bigger | lock on the tanker → *GPS jammed.* → *Signal lost.* |
| 4. Silence | ~1 s | Music cuts out. One hit, then near silence. The viewer leans in | the tanker's last position pulses |
| 5. Proof | 11–15 s | The product works it out on screen: rewinds, correlates, finds the evidence | archive rewinds; ghost track; rendezvous; SAR shows two hulls |
| 6. Verdict | 15–20 s | The product's **real** output with **real** labels, landing one row at a time. Then it keeps working | brief rows: Confirmed / Claimed / Unverified, cited; watch switch arms |
| 7. Mark | 20–25 s | Pull out to scale, then the main shape becomes the logo. Name and tagline hold for 2 s or more | globe → logo globe; "Ask the planet. Get evidence." |

Why it works:
- **Reach** buys belief.
- **One question** gives a spine anyone can follow.
- **Escalation and silence** make it drama instead of a demo.
- **The verdict** is the product promise made visible.

## The splash

Every NeoLabs film opens on the same 2.8 s: the app boot splash (`lib/src/boot_splash.dart`), timed and scored for film. It is the house signature, like a studio logo, so it never changes between products except for the product line. `kit/compositions/splash.html` is ready to mount at `data-start="0"`; the film starts at 2.8 s.

| Time | Picture | Sound |
|---|---|---|
| 0–0.22 s | ground only | a sub swell starts from nothing |
| 0.22 s | "NeoLabs" as a dim hairline (weight 120, `#707C71`), 230 px | |
| 0.51–1.03 s | the reading band inks each letter in (weight 420, ink) | a glass note per letter, D major pentatonic rising, panned left to right |
| 1.14 s | the word is whole; 2-frame flash | low hit: kick, sub boom, a burst of noise with reverb |
| 1.15–1.9 s | the band reads across once, lifting weight and light with gold | a shimmer that follows it |
| 1.55 s | the product line, Geist Mono 34 px, letters 35 ms apart | six tiny ticks |
| 1.9–2.62 s | slow push, then a fast push (×1.22) | a reversed swell and riser |
| 2.62–2.8 s | black | true silence; the reach's first kick lands at 2.8 s |

The motion is the app's: `ink = (t − 0.35) / 0.95 · 11 − 2`, each letter `inked = easeOut((ink − i + 0.5) / 1.6)`, the band a Gaussian of width 1.6 letters. The film version reads across once instead of looping and uses a stronger gold (0.55 instead of 0.35). The cues are the first block of `kit/sound.py`; it cuts the splash's tails at 2.62 s and sets `SHIFT` so the film cues are written in film seconds.

## Drama rules

1. **Hard cuts, never crossfades.** A 2-frame flash (ink at 35–85%) marks the big cuts. Impacts shake the camera 6 frames by up to 9 px.
2. **The camera always moves.** Slow pushes (1.0 → 1.3) while something happens, and fast dives at the hand-offs. Nothing sits still unless it is the silence.
3. **Escalate twice, then go quiet.** Two findings, each with a one-line headline (`GPS jammed.`, `Signal lost.`), then about a second of near silence before the proof.
4. **The machine finds it.** No cursor and no typing as the hook. The product locks on, rewinds, correlates. The viewer watches it think.
5. **Show the evidence chain.** Every finding has its source on screen: a feed label, a timestamp, a sensor. Capability without evidence reads as a toy.
6. **The verdict is real UI.** Use the product's real status names, chips and layout. You may invent the case, never the product.
7. **End on the product working without you.** The watch arms, the agent keeps checking, the sync keeps running. Then the mark.
8. **One accent, rationed.** Gold `#E1B052` only on the anomaly, the claim, the thing armed, and the logo dot. Everything else is ink and green.
9. **Few words, big.** Headlines in Fraunces at 110–132 px, two or three words, a period at the end. Mono labels in the `FEED // VALUE` form (from defence promos) carry the facts. Nothing under 28 px.
10. **Say what it is first.** Right after the splash, one shot explains the product in a single picture (many models → one endpoint; files from every device → your server; an agent clicking through its own browser) with at most one short line. If a stranger can't say what the app does after 7 s, the film has failed, however dramatic it is.
11. **One idea per shot.** One headline and at most one mono label. Real UI only as one big, cropped element (a button, a row, a field), never a full screen, never overlapping panels, never small UI text as texture. The first cuts of the agent, router and cloud films had too many elements and too much text, and viewers couldn't tell what the products did.

## Pacing

The first cut at 20 s was too fast to follow. 24.6 s felt right (27.4 s with the splash). Use these as the floor:

| Element | Hold |
|---|---|
| Splash | 2.8 s, black and silent for its last 0.18 s |
| Reach cut | 20 frames (one beat at 90 bpm) |
| Question | 1.3 s after its last word |
| Finding headline | 0.9–1.5 s |
| Silence | 0.9 s |
| Verdict row | 0.38 s apart; the whole verdict holds 1.5 s after the last row |
| Tagline | at least 2 s |

## Look

These are the shared tokens from `lib/src/palette.dart`, dark palette:

| Role | Value |
|---|---|
| Ground | `#0E1511`. Panels `#171F1A` / `#141C17`, border `rgba(224,240,224,.10–.14)` |
| Ink | `#ECEFE5` / `#E0F0E0`. Secondary `#AEB7A6`, muted `#838D7D` |
| Live / confirmed | green `#7DBF86` (accentAlt `#84BA87`) |
| Anomaly / claim / armed / logo dot | gold `#E1B052` |
| Display type | Fraunces 560, italic 420 for the gold accent word |
| Body type | Geist 500 |
| Labels | Geist Mono 500, uppercase, tracking +8–12% |
| Texture | animated grain (overlay, 55%), vignette 42% at the edges, one soft gold radial behind the verdict and the mark |

**Draw the product's own material.** For NeoEOS that is maps:
- a dot-matrix globe from Natural Earth
- real coastlines
- ship glyphs, tracks, hex cells
- SAR speckle

Other products have other materials: logs and traces, request flows, file trees, a timeline of memories. The frame is always filled. There is never a small widget floating in a void.

**Banned:**
- glow, bloom and lens flares
- floating particles
- purple or blue gradients
- glass cards
- three cards in a row
- fade-and-slide-up entrances
- a title over a dimmed screenshot
- a logo docked in a corner
- typing into a prompt as the opener
- things that move through places they can't go (ships over land, packets through walls). Mask them, and check routes and lanes against the real geometry with a clearance margin, not by eye: in "Signal Lost" a lane drawn under the land still read as a ship route coming out of the coast.

## Sound

The music is the clock, written to the picture. "Signal Lost" builds its score in code (`tools/sound.py`, numpy and scipy), so it needs no samples or accounts. A catalog track can replace the bed later, with the same cue sheet.

**Grid:** 90 bpm. One reach cut per beat.

**The cue sheet** (beat → sound):

| Beat | Sound |
|---|---|
| Splash | sub swell, a glass note per letter, a low hit when the word is whole, shimmer, reversed swell, then silence (see "The splash") |
| Reach | kick on every cut, a different data-glitch burst per feed, 16th hats, low drone, riser into the slam |
| Converge | big impact (kick, noise burst, sub boom, reverb); half-time pulse; soft ticks on each word of the question; riser into the dive, whoosh on the cut |
| Escalate | heartbeat pulse (kick and a ghost kick), darker drone; each finding gets its own texture (jamming = bit-crushed gated noise with a buzz) |
| Silence | everything stops on the frame. One short hit and a thin high ring, nothing else |
| Proof | reversed whoosh for the rewind, a forward scrub sweep, a thud when the evidence is found |
| Verdict | the music opens: impact, a 4-on-the-floor kick, an eighth-note bass ostinato ducked to the kick, a wider chord; a pop per row; a click when the switch arms |
| Mark | accelerating kicks and riser through the pull-out; the biggest impact of the film on the logo; the chord holds and fades |

**Levels:**
- −14 LUFS integrated, true peak −1 dBTP, normalized with `kit/normalize.sh` (two-pass, linear). Single-pass `loudnorm` is dynamic: it lifts quiet passages and filled one film's silence in to −24 dB.
- Hits sit 3–6 dB over the bed.
- Place each sound one frame after its picture.
- The splash hit and the logo hit are the two brand moments: give each its own clear space.
- No voice.

## Adapting to an audience

The craft stays the same. The case, the evidence and the verdict change.

| Audience | The case | The evidence | The verdict | Tone shift |
|---|---|---|---|---|
| Defence / intelligence | a vessel, convoy or aircraft behaving wrong | sensors, imagery, signals | confirmed vs claimed, cited | darkest; heartbeat pulse; gold = threat |
| Companies / ops | an outage, a fraud pattern, a supplier going quiet | logs, metrics, traces, invoices | root cause, impact, what to do | same pulse, slightly brighter verdict |
| Developers | a failing request, a slow route, a leak | request flows, diffs, traces | the fix, the PR, the green check | faster cuts, more mono labels |
| Privacy-minded people | "where did my data go?", "what happened that day?" | their own files, memories, sessions | the answer, kept on their own server | warmer; slower; the silence is gentler |

Keep in every film:
- the NeoLabs splash
- the reach barrage
- one question in plain words
- two escalations and a silence
- the product working it out
- real UI for the verdict
- the product keeps working
- the shape that becomes the logo

## Reveals

A reveal is the second film type: it is the trailer's teaser, not a second trailer. It builds tension for about 20 s, then shows the product in one hit. The reference is [`examples/neoeos-reveal`](examples/neoeos-reveal) ("Listening", 33 s). [`examples/neocloud-reveal`](examples/neocloud-reveal) ("Gravity") runs the same shape with different material: file tiles instead of signals, and an orbit instead of a globe.

**Shape**

| Beat | Time | What |
|---|---|---|
| Splash | 0–2.8 s | The NeoLabs splash, unchanged |
| Void | 2.8–5 s | Black and one element that belongs to the logo (NeoEOS: the gold dot), beating like a heart |
| Three lines | 5–16 s | Each line alone on screen, words fading up in place. Line 1 is a fact about the world, line 2 is concrete nouns, and each noun sets off a small visual of its kind. Line 3 names the loss |
| Build | 16–22 s | Small signals multiply on an accelerating curve until they draw the product's shape. The shape is never shown directly. A light finds its edge, the heartbeat speeds up, a riser climbs, and the last 0.6 s shudders |
| Dead cut | ~1 s | Black and digital silence, with two words ("Until now.") |
| Hit | ~4.5 s | Everything at once: a flash, a shake, a shock ring. The product turns, then shrinks into the logo's place |
| Mark | 5.5 s | The logo assembles around the element that was there from the start. The wordmark and tagline follow, then a 3 s hold |

**Rules**
- Withhold. Show no product UI and no logo before the hit, and no more than one line on screen at a time.
- Thread one logo element through the whole film. It starts the void, lights the build, and lands exactly where it sits in the logo.
- Sound:
  - Room tone, plus a lub-dub heartbeat that speeds from 1.5 s to 0.25 s apart.
  - One tick per visible signal, panned by position.
  - Duck the tension about 6 dB under the hit.
  - The riser cuts dead into 0.5–1.1 s of true silence, then a braam plus an impact lands.
  - A smaller hit lands on the mark, and the chord rings out.
- Share the signal schedule between picture and sound. `tools/blips.py` writes one seeded list that both the scene and `sound.py` read, so every tick lands on a blip.

## Honesty

A trailer can invent the **case**: the tanker, the counts and the times are illustrative. It never invents **product capability or UI**. Labels, statuses and flows are the real ones. Never show a real organization's data or a real incident as if NeoLabs found it. Note what is invented in the project's `REVIEW.md`.

## Making one

```bash
npx hyperframes init <name> --example blank --non-interactive
mkdir -p <name>/assets/fonts <name>/tools
cp film/kit/index.html <name>/                 # fonts, grain, vignette, splash host, score slot
mkdir -p <name>/compositions
cp film/kit/compositions/splash.html <name>/compositions/   # set the product letters
cp film/kit/lib.js <name>/assets/              # palette, seeded random, eases
cp film/kit/fonts/* <name>/assets/fonts/
cp film/kit/sound.py film/kit/normalize.sh <name>/tools/   # score engine, cue-sheet skeleton, loudness
cp examples/neoeos-signal-lost/assets/gsap.js <name>/assets/
```

1. **Goal.** Write the sentence above.
2. **Storylines.** Three different films in `STORYLINES.md` (device + form + first 2 s + beats + look + sound). Pick one. Mixing is fine.
3. **Spec.** `SPEC.md` turns every adjective into a number: hex, px, frames, eases. Frame ranges per shot, banned list, QA frames.
4. **Build.** One scene per file in `compositions/`. Canvas drawn from a GSAP proxy tween (`tl.to(P, { t: dur, onUpdate: () => draw(P.t) })`), so every frame is a pure function of time. Seeded random only.
5. **Look.** `npx hyperframes check --json`, then `npx hyperframes snapshot --at …` on every beat. Fix anything moving through land, off-screen labels and type under 28 px.
6. **Sound.** Write the cue sheet against the final timings, run `python3 tools/sound.py`, then `sh tools/normalize.sh`, then check the loudness contour: the silence must really be quiet (below −30 dB).
7. **Render.** `npx hyperframes render -q delivery -o renders/<name>.mp4`.

## In this folder

| Path | What |
|---|---|
| `kit/` | Starting files: `index.html` (fonts, grain, vignette, splash host, score slot), `compositions/splash.html` (the NeoLabs splash), `lib.js` (seeded random, eases, timing helpers), `sound.py` (instruments, the splash cues and a cue-sheet skeleton) |
| `examples/neoagent-film/`, `examples/neorouter-film/`, `examples/neocloud-film/` | Three more films on the same playbook, each with its own case, material and score: "03:07" (the agent works the night, rings for approval), "Unbroken" (a token stream that never stops while providers fail), "Midnight" (your own cloud storage, then a contract signed by three people through links before a deadline, sealed and saved next to the original). Each has STORYLINES, SPEC and REVIEW |
| `examples/neoeos-reveal/` | The NeoEOS reveal "Listening" (33 s): one gold dot in the dark, three lines, signals drawing the globe, a dead cut, the hit, the globe shrinking into the logo. `tools/blips.py` bakes the shared signal schedule |
| `examples/neocloud-reveal/` | The NeoCloud reveal "Gravity" (33 s): a lone gold file pings in the dark, files drift apart, then every file falls into orbit and draws the logo's rings; "Bring them home."; the orbit shrinks into the mark. `tools/files.py` bakes the shared tile schedule and the logo slots |
| `examples/neoeos-signal-lost/` | The full NeoEOS trailer source: scenes, map data baker, score generator, storylines, spec and review. Renders are not kept here; run `python3 tools/sound.py`, `loudnorm` and `npx hyperframes render` to rebuild. `tools/geo.cjs` bakes the map data from the NeoEOS repo's Natural Earth files; the baked `assets/*.js` are included |

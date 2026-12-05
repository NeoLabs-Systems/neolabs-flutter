# Review: NeoRouter "Unbroken" v1 (32.0 s, with sound)

v1 source: v1-source/. v1 render: renders/neorouter-film.mp4.

Checked frames 3.2 → 31.75 (see SPEC.md QA list) and the score's loudness.

- Splash: the shared NeoLabs splash, product line "NeoRouter".
- Reach: six distinct worlds (key check, catalog grid, traffic funnel, latency traces, quota bars, GPU cores), counters land, label sits on its own ground patch so it never fights the texture.
- Converge: providers fly in and funnel into `localhost:4600/v1`; "One request." and the request line; the answer pulse starts the stream band.
- Route: the 429 and the hang read as two separate, bigger failures; the hedge to Gemini lights quietly; the silence is a black frame with only the stream moving.
- Proof: lanes enlarged after the first pass to fill the frame; "Zero errors." above them. Privacy shield got 1 s more after the first pass (proof 4.2 → 5.2 s, film 31 → 32 s).
- Verdict: real NeoRouter labels; the next requests keep coming.
- Mark: packets wind into the logo's two rings; lockup re-centred after the first pass; tagline holds 3.8 s.
- Stream text trimmed to 58 characters so it never clips under the token counter.

Sound (tools/sound.py, normalized by tools/normalize.sh): 120 bpm, −13.8 LUFS integrated, true peak −3.6 dBFS. The silence (15.75–16.15 s) measures −37 dB RMS with only the token ticks. Two-pass linear loudnorm on purpose: single-pass loudnorm is dynamic and filled the silence in to −24 dB. Measured, not listened to.

Real (from NeoRouter's README, docs/routing.md and flutter_app strings): providers, `localhost:4600/v1`, `model: "auto"`, presets (`auto:fast`, `auto:cheap`, `auto:smart`), "Fallback trail", outcomes "was busy – skipped", "was slower – cancelled", "answered", hedging, penalties and cooldowns, "Privacy shield" with `[IBAN_1]` / `[EMAIL_1]` placeholders, "Tokens saved", "Cost to you", "Saved with free models", compression.
Invented (illustrative): every count and latency, the 30 s cooldown, the specific model ids per provider, the contract text in the stream, the IBAN (the standard DE89 example) and ops@example.com, the activity panel's layout (fields are real labels, arrangement is the film's), and the traffic in general.
Lint warnings left on purpose: fast lines under the reading floor (headlines, the `Next //` ticker, which is meant to blur past), and `container_overflow` on the stream text, which clips by design.
Honesty note: NeoRouter does not claim mid-stream failover, so the film shows failures and the hedge on one request before its first token, while the stream band is the app's output across many requests.


# Review: v2 (33.2 s), renders/neorouter-film-v2.mp4

Feedback on v1: the idea is good but it is confusing; too many elements and too much text to see what the app does.

Changes:
- A new shot right after the splash says what NeoRouter is in one picture: five providers → one endpoint (the NeoRouter tile, `localhost:4600/v1`) → your app; the green "best right now" route moves once. "Every model. One endpoint." opens here and closes the film.
- Reach: six dense textures → four cards with one big number and one word each (1 s per cut).
- Failure story: the 8-node ring → one simple graph with four big provider names and one request dot that you can follow: 429 at Groq, jump to Cerebras, hang, silence, hedge on Gemini, the answer streams back to your app. The bottom stream band is gone; the only counter is a token count inside "Your app".
- The fallback-trail table and the next-requests ticker are gone. The shield is one IBAN → `[IBAN_1]`, big. The verdict has three rows (Routed to, Fallbacks, Cost to you).
- Every shot has one headline and at most one mono label. Lint: 0 errors, 0 warnings (line_unread passes everywhere).

Checked frames 3.6, 4.6, 6.5, 7.5, 8.5, 9.5, 10.5, 11.8, 13.0, 15.0, 16.8, 17.9, 19.3, 20.9, 22.8, 24.4, 26.8, 29.0, 32.9.
Sound: −13.8 LUFS integrated, true peak −3.4 dBFS; silence (16.85–17.3 s, after the hit decays) −37.4 dB; the 429 hit −7.9 dB RMS; logo hit −8.7 dB. Measured, not listened to.
Real: the provider names, `localhost:4600/v1`, `auto`, rate-limit penalties and cooldowns, hedging of hanging providers, silent fallback, the privacy shield's `[IBAN_1]` placeholder, "Routed to" and "Cost to you" labels. "Fallbacks" is a short form of the app's "Fallback trail".
Invented: the counts (38, 2,417, 212 ms), the token count, which models answered, and the incident itself.


# Review: v3 (33.2 s), renders/neorouter-film-v3.mp4

Feedback on v2: good idea and content, but it looks boring and not animated enough; 0:16 is a visual bug (the stalled request dot sat on top of the Cerebras marker); mix both versions.

Changes:
- Nothing holds still. The what shot gets the converging packet cloud and heartbeat rings; reach cards count up over moving textures; the route graph fills the frame with traffic on every edge and a camera that follows the request; shield and verdict have flowing packet lanes; the mark keeps v1's packets winding into the logo rings.
- The token stream is back as a picture: a ribbon of glyph blocks along the bottom from 4.0 to 27.6 s, with no readable text.
- Each failure gets its own motion: 429 = jagged gold edge, shards and a camera jolt; hang = packets slow down and pile up in gold short of the node while a "no bytes" timer counts; hedge = a bright, fast trace, then dense green packets back to the app.
- The 0:16 bug: the request dot now always stops 110 px short of a node (Groq, Cerebras, Gemini). The camera focus was moved so "Your app" leaves the frame whole and Mistral stays above the ribbon.
- Text is v2's: one headline plus one mono label per shot. The route's mono label is now a live timer on the hang.

Checked frames: every beat at 5.0, 5.5, 6.5, 7.5, 8.5, 9.5, 10.5, 11.6, 12.9, 13.4, 14.0, 14.9, 15.6, 16.2, 16.8, 17.35, 17.55, 17.8, 18.6, 19.6, 20.4, 21.2, 22.6, 23.0, 24.0, 25.8, 27.0, 28.0, 29.0, 30.5 and 32.9, plus in-between route frames at 12.3, 12.6, 14.6 and 15.4 for dot/marker overlaps. None found.
Check: lint 0, runtime 0, layout 0 warnings (ribbon marked full-bleed); infos only (intentional overflow of the camera world and textures).
Sound: score.wav −13.8 LUFS integrated, true peak −3.4 dBFS; in the MP4 −13.9 LUFS, −3.1 dBFS; silence (16.85–17.3 s) −37.4 dB. Measured, not listened to. Frames pulled from the MP4 at 6.0, 12.55, 14.2, 16.0, 17.6, 18.2, 22.3 and 29.6 match the snapshots.
Real and invented: as in v2. The ribbon is a picture of tokens, not real output; the "no bytes" timer is illustrative (NeoRouter does hedge hanging providers, but the film's numbers are invented).


# Review: final (33.2 s), renders/neorouter-film-final.mp4

Feedback on v3: the rest is good, but two transitions felt arbitrary.
1. "Zero errors." → privacy shield. Now one motivated move: the camera dives into the NeoRouter tile (route 19.3–20.0, the push accelerates), through its rings and into its white centre dot. The shield opens on that white and is still pushing in (scale 1.4 → 1.0) while the IBAN, the request's text inside the router, gets masked. Audio: the drop's drone runs half a second into the shield and fades, the 16th ticks thin out, a riser and an up-whoosh land on the beat at 20.0 with a bright hit, the four-on-the-floor keeps the grid, and the bass carries on more quietly under the shield. Short-term level across the cut stays at −12…−16 dB, with no hole.
2. Verdict → logo. Now one continuous gesture: at 26.7 the panel's chrome fades, the rows' text breaks into particles (sampled from the rendered text, coloured like it: muted labels, gold "2, silent", green "$0.00"), and they spiral into the logo's two rings. The particle field is shared in assets/lib.js (NR.flock) and drawn by both scenes from one clock, so the cut at 27.6 lands in mid-flight with identical frames on both sides. The rings land at 28.9 with the tile and the logo hit. The verdict's closing flash is gone. Audio: one build from 26.7 to 28.85 (a long riser, 16 accelerating kicks, 24 glints climbing in pitch); the old downward whoosh and the restart at the cut are gone. Level climbs −16 → −11 → hit −9 dB.
Frame-by-frame checks: 19.0, 19.3, 19.5, 19.65, 19.8, 19.9, 19.97, 20.0, 20.05, 20.15, 20.3, 20.6 and 26.6, 26.75, 26.85, 27.0, 27.2, 27.4, 27.55, 27.6, 27.65, 27.8, 28.0, 28.2, 28.4, 28.6, 28.8, 28.9, 29.1, 29.6.
Check: lint 0, runtime 0, layout 0 warnings. Sound: −13.8 LUFS, true peak −3.5 dBFS, silence (16.85–17.3) −37.5 dB. Measured, not listened to.

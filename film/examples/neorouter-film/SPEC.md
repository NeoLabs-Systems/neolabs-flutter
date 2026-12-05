# NeoRouter film "Unbroken" final (v3 + transitions): spec

1920×1080, 30 fps, 33.2 s. v2's story and text rules (one headline of 2–4 words plus at most one mono label per shot; every non-reach shot ≥ 1.5 s), with v1's energy back: nothing is static. Continuous camera, packets on every live edge, particles and counters. Gold only on failures, the rerouted path, the placeholder and the logo dot. (Earlier specs: v1-source/SPEC.md, v2-source/SPEC.md.)

| Global s | Scene | What happens |
|---|---|---|
| 0–2.8 | splash | NeoLabs splash, product line "NeoRouter" |
| 2.8–7.0 | what | 64 faint providers fly in and funnel packets into the endpoint; Groq · Gemini · Mistral · Cerebras · OpenRouter (Geist 56) wire into the NeoRouter tile (`localhost:4600/v1`), packets stream on to "Your app". Best route green: Groq, then Gemini at 5.2 with a bright fast trace. Heartbeat rings every 0.5 s, slow push 1.0→1.07. "Every model. One endpoint." from 4.1 |
| 4.0–27.6 | ribbon | the token stream as a picture: two rows of glyph blocks flowing at 300 px/s along the bottom, across every cut and through the silence. No readable text |
| 7.0–11.0 | reach | four cuts of 1 s: 38 providers (sliding provider names) · 2,417 models (catalog grid filling) · 212 ms latency (live traces) · $0.00 free tier (quota bars draining, rolling cents). Numbers count up over 0.6 s, push 1.1→1.0, 2-frame flash |
| 11.0–20.0 | route | full-frame graph: Your app → tile → Groq / Cerebras / Gemini / Mistral (Geist 64), 12 faint extra providers and 3 apps, packets on every idle edge, camera follows the request. 429 at Groq 12.5: jagged gold edge, shards, camera jolt ±15 px. Reroute to Cerebras 13.0; hang 14.5: packets slow, pile up short of the node and turn gold, pulse ring every 0.5 s, live "no bytes X.X s" timer. Silence 16.4–17.3 (world at 25%). Hedge 17.3: bright fast trace to Gemini; answer 17.55, dense green packets back to the app, token counter. The request dot always stops 110 px short of a node. 19.3–20.0: the camera dives into the tile, through its rings and into the white centre dot |
| 20.0–23.6 | shield | opens on the dive's white, still pushing in (1.4→1.0); lanes of packets flowing; "Privacy shield //"; DE89 3704 0044 0532 0130 00 (mono 92), gold strike 21.75, scramble, `[IBAN_1]` (mono 150, gold) 22.0 with a flash; "Never leaves your server." 22.1 |
| 23.6–27.6 | verdict | 40 converging packet streams behind a panel (scale 1→1.04), "Activity // auto": Routed to gemini-2.5-flash · Fallbacks 2, silent (gold) · Cost to you $0.00. From 26.7 the rows' text breaks into particles that spiral toward the logo (NR.flock, shared with mark) |
| 27.6–33.2 | mark | the same particles, mid-flight at the cut, wind onto the logo's two rings (land 28.9), tile, gold dot, wordmark, "Every model. One endpoint.", holds |

Sound: 120 bpm, same engine as v2, re-cued: soft eighth-note token ticks under the ribbon (silent in the silence); a gold glitch burst with the 429 stutter and jolt; blips that slow and fall in pitch as packets pile up; the no-bytes pulse on the beat; a fast up-sweep for the hedge at 17.3; the drop at 17.55. Two-pass linear normalize (tools/normalize.sh).

Transitions in sound: the route→shield dive gets a riser and an up-whoosh landing on the beat at 20.0 with a bright hit; the drone overlaps the cut and the grid and bass continue. Verdict→logo is one build from 26.7 to the logo hit at 28.85 (riser, accelerating kicks, glints climbing in pitch).

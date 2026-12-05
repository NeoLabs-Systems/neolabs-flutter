# NeoRouter film: storylines

**Goal.** After 33 seconds, a developer or team running AI in production thinks "my app never sees a provider fail, and I pay nothing for it" and remembers NeoRouter.

## A. Unbroken (picked)
Device: one token stream (your app's output) runs along the bottom of the frame through every cut and never stops, while the world under it fails.
Beats: splash → reach (keys, catalog, traffic, latency, free-tier quota, local GPU) → everything funnels into `localhost:4600/v1`, "One request." → the routing graph: Groq answers 429, the route jumps to Cerebras, Cerebras hangs → silence: the graph goes black, only the stream and its ticks keep moving → proof: the fallback trail (busy – skipped, slower – cancelled, hedge +600 ms, answered), "Zero errors.", the privacy shield swapping an IBAN and an email for `[IBAN_1]` / `[EMAIL_1]` and back → verdict: the Activity record with real labels, $0.00 → the next requests keep spreading → packets wind into the logo's two rings.
Sound: 120 bpm, a tick per token, a crushed stutter on the 429, the drop when the answer starts and again when the proof lands.

## B. The bill
Device: a cost counter racing up at the top of the frame. Every request NeoRouter reroutes to a free tier knocks it back; at the end it reads $0.00 against a "would have cost" figure. Strong for buyers, weaker drama: money moving is less tense than failure.

## C. 3 a.m.
Device: an on-call pager. Providers fail one after another through the night, timestamps race, and nobody's phone rings because NeoRouter absorbed each one. Moody, but it needs a person on screen and slows the reach.

Picked A: it has a visible spine (the stream), two escalations that are real NeoRouter behaviour (rate limits, hanging providers), and a verdict that is the product's own Activity view.

## v2 (after feedback: "too many elements and too much text, you don't get what the app does")
Same spine, made instantly clear. One idea per shot, one headline, at most one mono label:
splash → **what it is** in one picture (five provider names → the NeoRouter tile at `localhost:4600/v1` → "Your app"; the green route moves from Groq to Gemini; "Every model. One endpoint.") → **reach**, four big cards (38 providers · 2,417 models · 212 ms latency · $0.00 free tier) → **one graph**: a request dot goes Your app → NeoRouter → Groq ("Rate limited."), jumps to Cerebras ("Provider down."), silence, the hedge on Gemini answers ("Zero errors.", a token counter in Your app) → **privacy shield**: one IBAN becomes `[IBAN_1]` ("Never leaves your server.") → **verdict**: Routed to · Fallbacks · Cost to you $0.00 → mark.
Dropped: the dense catalog/latency/quota textures, the stream band, the fallback-trail table, the email in the shield, the next-requests ticker.

## v3 (after feedback on v2: "good idea and content, but boring and not animated enough; 0:16 is a visual bug; mix both versions")
Same story and words as v2. v1's motion comes back: the converging packet cloud, the token stream as a band of glyphs (no text), packets winding into the logo rings. The routing graph fills the frame, with traffic on every edge and a camera that follows the request; each failure gets its own physical moment (429 = glitch and jolt, hang = packets pile up while a timer counts, hedge = a bright fast trace). The 0:16 bug (the stalled dot sitting on the Cerebras marker) is fixed: the dot always stops short of the node.

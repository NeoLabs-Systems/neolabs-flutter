# Review — draft 1 (silent)

Checked frames 0.3, 1.1, 2.0, 2.8, 3.9, 4.6, 5.7, 6.9, 8.3, 9.9, 10.4, 11.3, 13.6, 15.4, 16.7, 17.3, 19.5, 20.15.

- Barrage: six distinct feed worlds, hard cuts, counters land; 2-frame flash on each cut reads as a grey frame when paused (intended).
- Globe: traffic converges, question cuts in word by word, gold lock on Hormuz, dive + flash.
- Strait: real 10m coastline; lock, "Signal lost." with jolt; rewind finds the rendezvous (moved into open water after the first pass).
- SAR: strip writes top-down, two hulls boxed.
- Brief: real NeoEOS statuses (Confirmed / Claimed / Unverified) with cited sources; watch switch arms.
- Pull-out: watches ping across the globe, globe shrinks into the logo's position; end card lockup ~34% width, tagline held 2.25 s.

Open: no sound yet (needs HeyGen sign-in for the music catalog). Lint warnings left on purpose: fast lines under the reading floor (question 1.55 s, "Signal lost." 0.8 s) — the brief asked for fast.
Illustrative: all counts, the tanker, times and the SAR image are invented.

# Review — v2 (with sound, 24.6 s)

Changes from the user's notes:
- Slower: every scene about 20% longer (reach cuts 16 → 20 frames; total 20.4 → 24.6 s).
- Ships never cross land: strait ships are skipped within 8 px of land (a baked land mask), lanes draw under the land, and globe ships drift less and are culled on land cells.
- GPS jamming: a gold hex field of GNSS interference spreads over the strait, ships inside it jitter (spoofed positions), headline "GPS jammed." (GNSS // 41% of aircraft degraded) before "Signal lost."; a new Confirmed row in the brief (ADS-B source).
- Sound: score and effects written in tools/sound.py (90 bpm, cue sheet per beat), −14 LUFS, true peak −1 dBTP. The silence after "Signal lost." measures −34 dB. Measured, not listened to.

# Review — v3 (NeoLabs splash, 27.4 s)

Changes from the user's notes:
- Lanes no longer cross land: the inbound lane ran 50 px into the Iranian coast east of the strait (it looked like it came out of the land), and the outbound lane passed 14 px from it. Both were rerouted and checked against the land rings: every segment now keeps 25 px or more of water (ships ride at most 13 px off their lane).
- NeoLabs splash as a cold open, 0–2.8 s (compositions/splash.html): the app boot splash's motion (hairline "NeoLabs" inked in by a reading band, one gold read across, the product line) at film size, then a push and a hard cut to black at 2.62 s. Everything after moved 2.8 s later.
- Splash sound: a rising sub, a glass note per letter as it inks (D major pentatonic, panned left to right), a low hit with a 2-frame flash when the word is whole, a shimmer for the gold read, a reversed swell, then 0.18 s of true silence before the barrage's first kick. The hit measures −9 dB RMS; the gap is digital silence. Measured, not listened to.

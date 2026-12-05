# Review — NeoCloud v2 "Midnight" (30.6 s, with sound)

Render: `renders/neocloud-film-v2.mp4` (h264 + aac). The v1 film stays at `renders/neocloud-film.mp4`; its sources and review are in `v1/`.

Checked snapshots at 4.5, 6.5, 7.6, 8.7, 9.8, 11.2, 13.0, 15.0, 17.0, 19.0, 20.6, 22.4, 24.0, 26.0, 28.8, 30.35, and frames taken from the MP4 at 4.0, 18.5, 21.6, 26.0. `npx hyperframes check`: 0 issues.

| Global s | Beat | Headline · label |
|---|---|---|
| 0–2.8 | Splash | NeoLabs splash, NEOCLOUD |
| 2.8–5.8 | What | "Your own cloud." · ON YOUR SERVER: files fly from a laptop, a phone and a tablet into one server |
| 5.8–10.2 | Reach, 4 cuts | Photos · Documents · Videos · In sync, a count with each |
| 10.2–12.0 | Cipher | "Encrypted at rest." · AES-256-GCM: the server's tiles turn into ciphertext |
| 12.0–16.0 | Contract | "Three signatures." (one page, three fields) → "No account needed." · ONE AFTER ANOTHER: three links go to phones 1, 2, 3 |
| 16.0–18.0 | Escalation 1 | "Deadline: midnight." · OPEN UNTIL 00:00: signer 1 signs |
| 18.0–20.0 | Escalation 2 | "One left." · 23:58: two signed, the third waits for its turn and then gets it |
| 20.0–21.2 | Silence | 23:59: one big "Sign here" field, no music |
| 21.2–23.0 | Last signature | the pen alone, then "Everyone signed" |
| 23.0–25.0 | Seal | "Sealed." · AUDIT TRAIL INTACT: audit pages behind the page, gold seal |
| 25.0–27.2 | Copy | "Next to the original.": "Purchase agreement.pdf" and "Purchase agreement (signed).pdf" with a Signed badge |
| 27.2–30.6 | Mark | logo, "Your files. Your server. Encrypted." |

Every shot has one headline and at most one label. There are no paragraphs and no overlapping panels.

## Real (checked read-only against ~/NeoCloud)
- Self-hosted file storage on your own server, with photos, documents, video and device sync.
- AES-256-GCM encryption at rest in 64 KB segments.
- Signing (docs/signing.md):
  - Personal signing links that need no account.
  - Signing order "One after another".
  - The strings "Sign here", "Waiting for their turn" (shown as the hourglass) and "Everyone signed".
  - Finalizing adds audit pages and a digital seal, and saves "<name> (signed).pdf" next to the original. The app reports "The audit trail is intact".

## Invented
- The purchase agreement, the three signers, the midnight deadline and the clock times.
- The label "Open until 00:00" is a short form of the app's "Open until {date}".
- The counts in the reach cuts.
- Time is compressed: three people sign in about 6 seconds.

## Sound
- −14.1 LUFS integrated (two-pass loudnorm); true peak −3.5 dBFS.
- The gap after the splash is digital silence.
- Silence before the last signature: below −55 dB from 20.6 to 21.1 s.
- The pen plays alone from 21.2 to 21.8 s (≈ −22 dB), with the impact on "Everyone signed" at 21.95 s.

## Open issues
- The seal is shown as a gold ring. In the app it is an invisible PKCS#7 signature (self-signed), so this is a visual metaphor.
- The "What" shot keeps its small file tiles in flight. They have no text, but they are busy for a moment.

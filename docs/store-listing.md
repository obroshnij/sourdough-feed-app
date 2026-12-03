# App Store listing (draft)

Owner: `narrative-designer`. Status: Phase 5 draft, 2026-12-03. **Prepared only, never submitted (D-072).** There is no paid developer account, no App Store Connect record and no TestFlight in Phase 5.

Rules for this page:
- Everything here must be true of the build that ships. A line marked *(if shipped)* is true only once that feature is in the build.
- Same voice as the game ([`narrative.md`](narrative.md) §4): plain, warm, calm. No em dashes, no exclamation marks, no ALL CAPS. The game's banned words apply ("safe", "healthy" and the rest of narrative §4.4).
- **The game is not baking, food-safety or medical advice**, and this page never says it teaches safe fermentation or promises an outcome.
- Lines marked **(sci)** wait for `sourdough-scientist`'s check. `python3 -I tools/i18n/check_store.py .` checks the limits, the keywords and the word lists.

## 1. Fields

| Field | Text | Max |
|---|---|---|
| Name | Sourdough: Cozy Starter Pet | 30 |
| Subtitle | Feed, smell and watch it rise | 30 |
| Promotional text | A living sourdough starter in a glass jar. It rises, peaks and settles on the real clock. A few calm minutes a day keep it happy. | 170 |
| Keywords | bread,baking,levain,yeast,fermentation,virtual,kitchen,relaxing,calm,offline,simulator,dough,jar | 100 |

- **Name.** The game is "Sourdough", but App Store names must be unique, and a bare "Sourdough" may be taken. That can only be checked in App Store Connect. Fallbacks, all within 30: "Sourdough: A Living Jar", "Sourdough: Starter in a Jar". The words in the name and subtitle are searchable already, so the keywords don't repeat them.
- **Keywords.** Comma-separated with no spaces, ASCII only. "virtual" pairs with "Pet" in the name. No other game's name or trademark (App Review guideline 2.3.7).
- **Promotional text** can change any time without a new review. Use it for seasonal notes later.

## 2. Description

Short, and only what the game does. It has a 4,000-character limit.

```text
Sourdough is a calm game about keeping a sourdough starter in a glass jar.

A starter is flour and water, alive with wild yeast and bacteria. Yours rises after every feed, peaks, then slowly falls back, all on the real clock. Look in whenever it suits you.

What you do
• Turn the jar and look closer. The bubbles, the height and the surface all tell you something.
• Smell it. Fresh and yeasty, pleasantly tangy, or sharp like nail polish remover. Each smell means something.
• Feed it. Choose how much to keep, the flour and the ratio, and see when it should peak next.
• Find it a place: the counter, a warm spot, the window sill, a proofing box or the fridge. Warmth speeds it up. The fridge lets it wait for weeks.
• Keep the journal. It notes each feed, each peak and each small surprise.

Gentle by design
• A day away makes it hungry, not ruined. A feed or two brings it back.
• The only way to lose it is mold. In the game, that takes several days without food at room temperature, and it shows warning signs first.
• No streaks, no timers to beat, no in-app purchases.

As it grows
• New flours and places open up over time: whole wheat, rye and spelt, the window sill and a proofing box.
• In time it shows a character of its own.

Private and offline
• Works fully offline. No accounts, no ads, no analytics, no tracking.
• One optional alert if warning signs start while you're away. It's off unless you turn it on.
• Three text sizes and a reduce motion setting.

A game, not a guide
Sourdough is inspired by how real starters behave, simplified for play. It isn't baking, food-safety or medical advice. For a real starter, follow a trusted baking source.
```

Checks against the game:

| Line | True because | Flag |
|---|---|---|
| "rises after every feed, peaks, then slowly falls back, all on the real clock" | Vision pillars 1 and 3, the 1:1 clock | |
| "The bubbles, the height and the surface" | The P0 inspection kinds. `consistency` and `development` open later, so they aren't named | |
| "Fresh and yeasty, pleasantly tangy, or sharp like nail polish remover" | The `fresh_yeasty`, `pleasantly_tangy` and `acetone` descriptors (game-copy §5) | |
| "how much to keep, the flour and the ratio, and see when it should peak next" | The feed sheet and its forecast (game-copy §4, §7) | |
| "Warmth speeds it up. The fridge lets it wait for weeks." | Spec temperature response; `MEMORIAL_TIP` already says weeks | **(sci)** |
| "A day away makes it hungry, not ruined. A feed or two brings it back." | Vision's time and leniency principles | **(sci)** |
| "The only way to lose it is mold. In the game, that takes several days without food at room temperature, and it shows warning signs first." | Vision decision "Mold is the only loss", spec §10 (warning to mold is at least 60 h). "In the game" keeps it from reading as a real-world rule | **(sci)** |
| "no in-app purchases" | Vision: no monetization in the MVP. Whether the app is free or paid is still open, so the page never says "free" | |
| "New flours and places open up over time" | Progression §3. The skip path opens them at once, which "over time" still covers | |
| "In time it shows a character of its own" | Traits at `steady`, wording only (narrative §7) | |
| "Works fully offline. No accounts, no ads, no analytics, no tracking." | The code search in game-copy §3.5, and the privacy page | |
| "One optional alert ..." | D-025, D-057. *(if shipped)*: true once T1's Phase 5 plugin wiring is in the build. Cut the line if it isn't | |
| "Three text sizes and a reduce motion setting" | Settings (ux-design §14.3). No VoiceOver claim: there is no screen-reader work in the MVP (D-055) | |
| "inspired by how real starters behave, simplified for play" | Vision pillar 4 says "inspired by real fermentation". No claim that it teaches safe fermentation | **(sci)** |

## 3. Age rating questionnaire (draft answers)

The questions follow Apple's 2025 questionnaire as I understand it, **not checked against App Store Connect** (there is no account yet). The exact wording and the resulting rating must be checked there before anything is submitted. Draft answers:

| Question | Answer | Why |
|---|---|---|
| Parental controls | No | Nothing to control: no purchases, no chat, no web |
| Age assurance | No | No accounts, nothing gated by age |
| Unrestricted web access | No | The game never uses the internet (game-copy §3.5) |
| User-generated content | No | The only text a player types is the starter's name. It stays on the phone and is never shared |
| Messaging and chat | No | None |
| Advertising | No | Never ads (vision) |
| Profanity or crude humor | None | Banned words list, narrative §4.4 |
| Horror or fear themes | None | Mold is shown calmly and kindly (narrative §9), with no gore |
| Alcohol, tobacco or drug use or references | **Infrequent (open decision)** | See below |
| Mature or suggestive themes | None | None |
| Medical or treatment information | None | No health or medical claims (vision safety rules) |
| Health or wellness topics | None | Sourdough is food. No health claims |
| Sexuality or nudity | None | None |
| Cartoon or fantasy violence | None | None |
| Realistic violence | None | None |
| Prolonged, graphic or sadistic violence | None | None |
| Guns or other weapons | None | None |
| Simulated gambling | None | No betting, chance games or prizes of any kind |
| Contests | None | None |
| Loot boxes | No | None |
| Made for Kids | No | Written for adults (vision) |

**Alcohol.** Hooch and the `alcohol` smell are real fermentation by-products, explained as hunger signs. Three shipped smell lines compare it to drinks: "Boozy, like stale beer.", "A whiff of alcohol, like cheap wine." and "Beery and sharp, like the morning after a party." (`SMELL_ALCOHOL_1` to `_3`). Nobody drinks in the game, but these are references, so the honest answer is "Infrequent". That may raise the rating above 4+. Check the result in App Store Connect. The other choice: rewrite those three lines without drink names or the party (keeping the alcohol smell, which is science), then answer "None". That is the director's call. I have not changed the lines.

## 4. App privacy label

**Data Not Collected.**

- Apple counts data as collected when it leaves the device. Sourdough sends nothing anywhere. A search of every `.gd`, `.tscn` and `.tres` in the repo finds no `HTTPRequest`, `HTTPClient`, `StreamPeerTCP`, `PacketPeerUDP`, `WebSocket` or `shell_open` (2026-12-03, game-copy §3.5).
- It has no accounts, ads, analytics, crash reporting or third-party SDKs that collect data. The notification plugin (D-072) schedules local notifications only, and the director's review of its source found no network calls.
- Saves and settings stay in the app's own storage on the phone. The phone's own backups can copy them, which is the phone's doing, not the game's (privacy page, `PRIVACY_BODY_5`).

## 5. Open items before any submission

These are not Phase 5 work. They are listed so nothing is missed later.

| Item | Why | Owner |
|---|---|---|
| **A privacy policy URL** | App Store Connect requires one for every app, even one that collects nothing. The text can follow the in-app privacy page (game-copy §3.5), but it needs a public home. Where to host it is open. | director, then the user |
| A support URL | App Store Connect requires one | director, then the user |
| The privacy manifest | Apple's privacy manifest has to agree with "Data Not Collected" and declare any required-reason APIs that the engine and the plugin use. Check what Godot 4.7.2's iOS export writes, and whether the plugin needs its own | `t1-core` |
| A unique app name | Check "Sourdough: Cozy Starter Pet" and the fallbacks in App Store Connect | director |
| Price: free or paid | Decides whether the page may ever say "free". It never does now | director, then the user |
| A studio or seller name and the copyright line | Personal names stay out of this public repo unless the user asks | the user |
| Screenshots and an app preview | Required at upload | `art-director`, `ux-designer` |
| Category | Proposed: Games, with Simulation first and Casual second | director |
| The alcohol answer | §3 | director |

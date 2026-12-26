# App Store listing (draft)

Owner: `narrative-designer`. Status: Phase 5 draft, 2026-12-03. **Prepared only, never submitted (D-072).** There is no paid developer account, no App Store Connect record and no TestFlight in Phase 5.

Rules for this page:
- Everything here must be true of the build that ships. A line marked *(if shipped)* is true only once that feature is in the build.
- Same voice as the game ([`narrative.md`](narrative.md) §4): plain, warm, calm. No em dashes, no exclamation marks, no ALL CAPS. The game's banned words apply ("safe", "healthy" and the rest of narrative §4.4).
- **The game is not baking, food-safety or medical advice**, and this page never says it teaches safe fermentation or promises an outcome.
- `sourdough-scientist` checked every science line on 2026-12-03 ("sci ok" in §2). Two fixes were applied (D-075). `python3 -I tools/i18n/check_store.py .` checks the limits, the keywords and the word lists.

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

A starter is flour and water, alive with wild yeast and bacteria. Yours rises after a feed, peaks, then slowly falls back, all on the real clock. Look in whenever it suits you.

What you do
• Turn the jar and look closer. The bubbles, the height and the surface all tell you something.
• Smell it. Fresh and yeasty, pleasantly tangy, or sharp like nail polish remover. Each smell means something.
• Feed it. Choose how much to keep, the flour and the ratio, and see when it should peak next.
• Find it a place: the counter, a warm spot, the window sill, a proofing box or the fridge. Warmth speeds it up. The fridge lets it wait for weeks.
• Keep the journal. It notes each feed, each peak and each small surprise.

Gentle by design
• A day away makes it hungry, not ruined. A feed or two brings it back.
• In the game, the only way to lose it is mold. That takes several days without food outside the fridge, and it shows warning signs first.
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
| "rises after a feed, peaks, then slowly falls back, all on the real clock" | Vision pillars 1 and 3, the 1:1 clock. "A feed", not "every feed": fed in the fridge it barely rises (1.02x in 72 h, scientist's sim run, D-075) | sci ok |
| "The bubbles, the height and the surface" | The P0 inspection kinds. `consistency` and `development` open later, so they aren't named | |
| "Fresh and yeasty, pleasantly tangy, or sharp like nail polish remover" | The `fresh_yeasty`, `pleasantly_tangy` and `acetone` descriptors (game-copy §5). Acetone is a hunger sign (SCI §8) | sci ok |
| "how much to keep, the flour and the ratio, and see when it should peak next" | The feed sheet and its forecast (game-copy §4, §7) | |
| "Warmth speeds it up. The fridge lets it wait for weeks." | The warmest place (30 °C) is still below the yeast optimum, so warmer is faster across the game. After 14 days in the fridge, a feed or two brings it back (spec V13, §15). King Arthur reports starters coming back after 8 weeks (SCI §3) | sci ok |
| "A day away makes it hungry, not ruined. A feed or two brings it back." | Scientist's run: 24 h unfed after a 1:1:1 feed at the counter, warm spot or a 30 °C proofing box ends hungry, never in a mold stage. The first feed peaks at 2.03 to 2.13x | sci ok |
| "In the game, the only way to lose it is mold. That takes several days without food outside the fridge, and it shows warning signs first." | Vision decision "Mold is the only loss". It opens with "In the game", because in real life pink, orange or red streaks also mean discard (CLAUDE.md rule 5). "Outside the fridge", not "room temperature": a 30 °C proofing box molds at 6.2 days, the counter at 8.9. Warning signs come at least 76 h before mold everywhere (spec §15, D-075) | sci ok |
| "no in-app purchases" | Vision: no monetization in the MVP. Whether the app is free or paid is still open, so the page never says "free" | |
| "New flours and places open up over time" | Progression §3. The skip path opens them at once, which "over time" still covers | |
| "In time it shows a character of its own" | Traits at `steady`, wording only (narrative §7) | |
| "Works fully offline. No accounts, no ads, no analytics, no tracking." | The code search in game-copy §3.5, and the privacy page | |
| "One optional alert ..." | D-025, D-057. *(if shipped)*: true once T1's Phase 5 plugin wiring is in the build. Cut the line if it isn't | |
| "Three text sizes and a reduce motion setting" | Settings (ux-design §14.3). No VoiceOver claim: there is no screen-reader work in the MVP (D-055) | |
| "inspired by how real starters behave, simplified for play" | Vision pillar 4 says "inspired by real fermentation". No claim that it teaches safe fermentation | sci ok |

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
| Alcohol, tobacco or drug use or references | **Infrequent** (D-075). To confirm with the user before any submission | See below |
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

**Alcohol (D-075).** Hooch and the `alcohol` smell are real fermentation by-products, explained as hunger signs. Two shipped smell lines compare the smell to drinks: "Boozy, like stale beer." and "A whiff of alcohol, like cheap wine." (`SMELL_ALCOHOL_1` and `_2`). They stay, because beer and wine are real bakers' words for hooch. `SMELL_ALCOHOL_3` lost its "morning after a party" line and now reads "Sharp and boozy. Hard to miss." Nobody drinks in the game, but two references remain, so the honest answer is "Infrequent". That may put the rating above the lowest band. **The rating answers are the user's call, to confirm with them before any submission**, and the resulting rating must be checked in App Store Connect.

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
| The age-rating answers, the alcohol one above all | §3. Drafted as "Infrequent" (D-075). The user confirms them at submission | the user |

## 7. Screenshots and the preview video

Captions for `art-director` to shoot. This list is final unless the user changes it.

### 7.1 Six screenshots, in order

| # | Headline | The picture shows | True because |
|---|---|---|---|
| 1 | Meet your sourdough starter | The main screen by day, the jar at its peak | The player names one starter and keeps it |
| 2 | Feed it by hand | The counter, with flour pouring from a bag into the open jar | 6D: hold a bag or a jug to pour, stir with the spoon (D-115) |
| 3 | It rises in real time | The jar far above its rubber band | The sim runs on the phone's clock. The band marks the level after the last feed |
| 4 | Get close to every bubble | The jar picked up, at full zoom | 6B: a double tap lifts the jar, a pinch zooms to 3× (D-088) |
| 5 | Choose where it lives | Another place, in evening light | Five places, each with its own temperature. The sheet's title is "Where it lives" |
| 6 | Share its best days | The share card | The Share button makes a picture card (D-128) |

### 7.2 The preview video, about 25 s

| # | Caption | Small line under it | Footage |
|---|---|---|---|
| 1 | Meet your sourdough starter | | The jar turning on the counter |
| 2 | Feed it by hand | | Flour, water, a stir, the lid going back on |
| 3 | It rises in real time | Hours of rising, sped up here | The time-lapse of one rise. **Both lines stay up for the whole shot** |
| 4 | Pick it up, look closer | | The jar lifted, then the zoom on the bubbles |
| 5 | Choose where it lives | | Another place |
| 6 | Share its best days | | The share card, then the name "Sourdough Simulator" over the last footage |

### 7.3 Rules for both

- The name goes in its own layer, so a fallback name can replace it (§1).
- Only footage and pictures of the game itself, with captions over them. No title art on its own and no filmed hands (guidelines 2.3.3 and 2.3.4, and Apple's app previews page).
- Everything must suit the youngest rating (guideline 2.3.8): no mold, no warning signs, no boozy smell line.
- The starter's name in every shot is an invented one: "Bramble".
- No price words, no exclamation marks, no other product's name, no Android.
- Nothing may show a feature through a cut that the game doesn't have.

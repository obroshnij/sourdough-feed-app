# App Store listing (draft)

Owner: `narrative-designer`. Status: Phase 9 rewrite, 2026-12-26, for version 1.0.0 (D-139, D-140). **Prepared only. Nothing is uploaded, submitted or published without the user's yes to that step (D-139).**

Rules for this page:
- Everything here must be true of the build that ships. Every line was checked again on 2026-12-26 against the code and `src/i18n/en.csv`, because the last draft (2026-12-03) was older than Phases 6 to 8.
- Same voice as the game ([`narrative.md`](narrative.md) §4): plain, warm, calm. No em dashes, no exclamation marks, no ALL CAPS. The game's banned words apply (narrative §4.4).
- **It is a game.** "Simulator" in the name can sound like a baking tool, so the first sentence says "game", and the last block says it gives no baking, food-safety or medical advice.
- **No price words.** The game is free, with no ads and no purchases (D-140), and the store page shows the price by itself. Apple bars prices from names, subtitles, screenshots and previews (guideline 2.3.7), and asks for no specific prices in the description (its product page advice). "No in-app purchases" is a fact about the game, so it stays. `check_store.py` still stops the word "free".
- `python3 -I tools/i18n/check_store.py .` checks the limits, the keywords, the captions, the What's New text, the three pages in [`store/`](store/), the word lists, and that the contact address is on the support page only.
- **The science lines are checked.** `sourdough-scientist` checked §2, caption 3 and the support page on 2026-12-26, and every change is in (D-142). A new or changed science line gets "check" in §2 until it has been seen.

## 1. Fields

| Field | Text | Max |
|---|---|---|
| Name | Sourdough Simulator | 30 |
| Subtitle | A cozy pet that lives in a jar | 30 |
| Promotional text | Keep a sourdough starter in a glass jar. Feed it by hand, and it rises, peaks and settles on the real clock, even while you're away. | 170 |
| Keywords | starter,bread,baking,levain,yeast,fermentation,virtual,kitchen,relaxing,calm,offline,dough,flour | 100 |

- **Name.** The user's pick (D-140). The name under the icon and inside the game stays "Sourdough". App Store names must be unique, and only App Store Connect can say whether this one is taken. A web search on 2026-12-26 showed no app with this exact name, which proves nothing.
- **Fallbacks:** "Sourdough Starter Simulator" (27), then "Sourdough: Cozy Starter Pet" (27). With the first, drop `starter` from the keywords. With the second, drop it too, add `simulator`, and use the subtitle "Feed it, watch it rise" (22), because "cozy" and "pet" are then in the name. The name also appears in the description, on both pages in `store/` and at the end of the video (§7.2).
- **Subtitle.** It says "pet", so nobody takes the game for a baking tool.
- **Keywords.** Comma-separated with no spaces, ASCII only, each longer than 2 characters. Words in the name and subtitle are searchable already, so they aren't repeated. No other product's name (guideline 2.3.7).
- **Promotional text** can change any time without a new review.

## 2. Description

Only what the game does.

```text
Sourdough Simulator is a calm game about keeping a sourdough starter in a glass jar.

A starter is flour and water, alive with wild yeast and bacteria. Bakers use one to raise bread. Yours rises after a feed, peaks, then slowly falls back, all on the real clock. Look in whenever it suits you.

Thinking about a real one someday? This is a relaxed way to get a feel for it first. You'll see how a starter rises, falls, smells and gets hungry, with no flour on your counter.

What you do
• Feed it by hand. Pour in flour and water, stir, and put the lid back on. Any order, any amounts the jar will hold. There are buttons too, if you'd rather tap.
• Mix your flours: bread flour, whole wheat, rye and spelt.
• Turn the jar, or pick it up and look closely. The bubbles, the height and the surface all tell you something.
• Smell it. Fresh and yeasty, pleasantly tangy, or sharp like nail polish remover. Each smell means something.
• Find it a place: the counter, a warm spot, the window sill, a proofing box or the fridge. Warmth speeds it up. The fridge lets it wait for weeks.
• Keep the journal. It notes each feed, each peak and each small surprise.
• Share a card. It's a picture of your jar with its name, its day and its best rise. It goes only where you send it.

Gentle by design
• A day away usually leaves it hungry, not ruined. A good feed or two brings it back.
• Fill the jar too full and it may rise over the top and run down the glass. What runs out is lost. The rest carries on.
• In the game, the only way to lose it is mold. There, mold takes several days without a proper feed, far longer in the fridge, and warning signs come first.
• No streaks, no timers to beat, no ads, no in-app purchases.

As it grows
• New places and new things to look for open up over time.
• In time it shows a character of its own.
• Want a fresh start? Retire it and begin again. Its page stays in the journal.

Private and offline
• Works fully offline. No accounts, no analytics, no tracking.
• Two optional notifications: one alert if warning signs start while you're away, and a daily reminder to share your card. Neither comes unless you say yes.
• Text follows your iPhone's Text Size setting. You can turn on reduced motion in the game.

A game, not a guide
Sourdough Simulator is inspired by how real starters behave, simplified for play. It isn't baking, food-safety or medical advice, and it can't tell you how a real jar is doing. For a real starter, follow a trusted baking source.
```

Checks against the game on 2026-12-26. "Sim" is a run of the reference simulation (`tools/sim-reference/sim.py`) by me on that date.

| Line | True because | Science |
|---|---|---|
| "rises after a feed, peaks, then slowly falls back, all on the real clock" | The sim runs on the phone's clock and catches up on return. "A feed", not "every feed": in the fridge it barely rises (D-075) | ok, 2026-12-03 |
| "Bakers use one to raise bread" | What a starter is for (SCI) | ok, 2026-12-26 |
| "Pour in flour and water, stir, and put the lid back on. Any order, any amounts the jar will hold. There are buttons too" | Free feeding (D-115, D-116). `COUNTER_COACH_FIRST` says "Any order, any amounts, by hand or with the buttons. The lid going back on finishes it." Pouring stops only at the rim (D-128) | |
| "bread flour, whole wheat, rye and spelt" | All four stand on the counter from the first feed, and one feed can mix them. **The old line said they open up over time, which has been false since 6D** | |
| "Turn the jar, or pick it up and look closely" | A drag turns it 360° (Phase 8), a double tap lifts it, a pinch zooms to 3× (6B) | |
| "The bubbles, the height and the surface" | The three inspections open from the start. `consistency` and `development` open later, so they aren't named | |
| "Fresh and yeasty, pleasantly tangy, or sharp like nail polish remover" | The `fresh_yeasty`, `pleasantly_tangy` and `acetone` descriptors (game-copy §5). Acetone is a hunger sign (SCI §8) | ok, 2026-12-03 |
| "Warmth speeds it up. The fridge lets it wait for weeks." | The warmest place, 30 °C, is still below the yeast optimum. Sim: fed and put in the fridge, warning signs start after 39 days. Already hungry, after 32 | ok, 2026-12-03 |
| "It notes each feed, each peak and each small surprise" | The journal logs every feed, one peak per rise, and the events | |
| "a picture of your jar with its name, its day and its best rise. It goes only where you send it." | The share card (game-copy §3.9). Only the player's tap opens the iPhone's share sheet | |
| "A day away usually leaves it hungry, not ruined. A good feed or two brings it back." | "Usually" and "good" are new, because feeds are free now. Sim: 9 kinds of feed in 5 places, 45 runs. After 24 h, 39 were hungry, 5 too dry to rise and 1 sinking. None was at risk or moldy | ok, 2026-12-26 |
| "Fill the jar too full and it may rise over the top ... What runs out is lost. The rest carries on." | `rose_over_top` (D-128). It costs weight and nothing else. Sim: a jar filled to the rim, 776 g, kept 335 g a day later | ok, 2026-12-26 |
| "the only way to lose it is mold" | Vision: "Mold is the only loss". Start over is the player's choice, so it isn't a loss. "In the game" stays, because in real life pink, orange or red streaks also mean discard | ok, 2026-12-03 |
| "There, mold takes several days without a proper feed, far longer in the fridge, and warning signs come first" | The scientist's wording (D-142). "There" means in the game, and nothing here is said about a real jar. Sim: about 6 days in a 30 °C proofing box, 9 at the counter, 82 in the fridge. "Proper", because a pinch of flour hardly slows mold on a run-down jar. Warning signs came first in every run | ok, 2026-12-26 |
| "No streaks, no timers to beat, no ads, no in-app purchases" | Vision and D-140. No code for any of them | |
| "New places and new things to look for open up over time" | The window sill, the proofing box, and two inspections (`src/sim/unlocks.gd`). "I know starters" opens them at once | |
| "In time it shows a character of its own" | Traits at stage `steady`, wording only (narrative §7) | |
| "Retire it and begin again. Its page stays in the journal." | Start a new starter (game-copy §3.10) | |
| "Works fully offline. No accounts, no analytics, no tracking." | LINT-NET runs in the test gate, and a search of the code found no network class. Same words as the in-app privacy page | |
| "Two optional notifications ... Neither comes unless you say yes." | The warning alert is off until the player turns it on. The share reminder waits for a yes to its offer or its switch. iOS then asks too | |
| "Text follows your iPhone's Text Size setting. You can turn on reduced motion in the game." | D-128: the old three-size selector is gone. Settings has "Reduce motion". No VoiceOver claim (D-055) | |
| "Thinking about a real one someday? This is a relaxed way to get a feel for it first. You'll see how a starter rises, falls, smells and gets hungry" | New, the user's wish. The four things it names are states and smells the sim produces. It promises a feel for how a starter behaves, not a skill, a result or a safety lesson | ok, 2026-12-26 |
| "it can't tell you how a real jar is doing" | New, for the name "Simulator". The timings are tuned for play (SCI §9.2). It fits the line above: the game shows how starters behave in general and says nothing about the one on a player's counter | ok, 2026-12-26 |

## 3. Age rating questionnaire (draft answers)

Checked on 2026-12-26 against Apple's own pages (§8). App Store Connect shows the real questions and works out the rating, so confirm both there. **Every answer is the user's to confirm.**

| Question | Answer | Why |
|---|---|---|
| Parental controls | No | The game has none |
| Age assurance | No | No accounts, nothing gated by age |
| Unrestricted web access | No | The game never uses the internet |
| **User-generated content** | **No** | See below |
| Social media | No | No feed, no profiles, no way to see another player |
| Messaging and chat | No | Players can't reach each other in the game |
| Shared location | No | The game never asks for a location. "Lives in" on the card is a spot in the game's kitchen |
| Dating and relationships | No | None |
| Advertising | No | Never ads |
| Profanity or crude humor | None | Banned words list, narrative §4.4 |
| Horror or fear themes | None | Mold is shown calmly and kindly (narrative §9) |
| **Alcohol, tobacco or drug use or references** | **Infrequent** | The user's decision (D-143). See below |
| Mature or suggestive themes, sexuality or nudity | None | None |
| Medical or treatment information | None | No medical claims |
| Health or wellness topics | No | Sourdough is food. No such claims |
| Violence of any kind, guns or other weapons | None | None |
| Gambling, simulated gambling, loot boxes | None | No betting, chance games or prizes |
| Contests | None | Nobody competes with anybody |
| Made for Kids | No | Written for adults (vision). Apple says this choice can't be undone after approval |

**User-generated content: No.** The old draft said the starter's name "is never shared". That is false since Phase 8: the card shows the name, and the player can send the card to anyone.
- Apple's definition is about "the broad distribution of content created by users" as part of what the app is for. The game distributes nothing. It has no feed, no gallery and no server, and no player ever sees another player's card in it.
- It makes a picture and hands it to the iPhone's own share sheet when the player taps. Where it goes next is between the player and the app they pick.
- Content like this sits in Apple's 4+ tier, so the answer doesn't change the rating. A Yes would bring in guideline 1.2: filtering, reporting and blocking for a feature the game doesn't have.
- The honest part goes in the review notes: "The player can name the starter. The name appears on a picture the player can share through the iOS share sheet. The app has no server and shows no other player's content."

**Alcohol: Infrequent. The user kept the lines (D-143).** The game never shows anyone drinking. It does mention alcohol as part of fermentation (hooch, the boozy smell), and three smell lines compare it to a drink: "Boozy, like stale beer.", "A whiff of alcohol, like cheap wine." and the short note "beer" (`SMELL_ALCOHOL_1`, `_2` and `_NOTE`).

- **Likely rating: 13+.** Also A14 in Brazil, and 12+ in Korea and Vietnam. That is my reading of Apple's pages, and App Store Connect works out the real one.
- What it costs: families who limit apps by age won't see it for younger children. The game is written for adults.
- **Never answer None while those lines are in the game.** Guideline 2.3.6 asks for honest answers.
- The screenshots and the video still show nothing about alcohol (§7.3).

## 4. App privacy label

**Data Not Collected.**

- Apple counts data as collected when it leaves the device in a way the developer or a partner can read. The game sends nothing. LINT-NET in the test gate stops any network class, and a search on 2026-12-26 found none.
- It has no accounts, ads, analytics, crash reporting or third-party SDKs that collect data. The notification plugin schedules local notifications only.
- **The share card doesn't change this.** The player's tap opens the iPhone's share sheet, and the player sends the picture. The game learns only whether sharing finished, never the app or the person.
- **Photos:** Save Image adds one picture, after iOS asks. The game can't read the photo library.
- Saves stay in the game's own storage on the phone. The phone's backups can include them (`PRIVACY_BODY_5`).
- **The contact email doesn't change this**, as I read Apple's rules: the player writes it in their own mail app, outside the game. The privacy page says what happens to it.
- Apple says developers don't answer for data Apple collects itself, such as App Analytics. The privacy page mentions it anyway, so nobody is surprised.

## 5. Open items before submission

### 5.1 The list

| Item | State | Who |
|---|---|---|
| App name | "Sourdough Simulator" (D-140). Availability shows only in App Store Connect. Fallbacks in §1 | the user, when the record is made |
| App id | Done: `io.github.obroshnij.sourdough` (D-145). It can't change after the first upload | |
| Price | Done: free, no ads, no purchases (D-140) | |
| Countries | Done: every App Store country and region except Russia, Belarus, mainland China, Hong Kong and Macau (D-141). South Korea is open there, because Apple may ask for a business number | the user, at submission |
| Seller name | Done: the user's own legal name, which an individual account shows. It stays out of this repo | |
| Copyright line | Apple's format is the year and the owner, so it needs the same name. Type it in App Store Connect only, never here | the user |
| The web pages | Written: [`store/index.md`](store/index.md), a short page that links to [`store/privacy-policy.md`](store/privacy-policy.md) and [`store/support.md`](store/support.md). The scientist's changes are in (D-142). Not published | the user's OK, then the director |
| How players reach the developer | Done: a contact email first, then GitHub issues (D-146). The email address is on the support page and nowhere else, and `check_store.py` stops it anywhere else | |
| **EU trader status** | App Store Connect asks every developer. A trader's address, phone and email are shown on the store page in the EU. Apple says a hobbyist who doesn't mean to earn from an app is unlikely to be one. It's the user's own legal statement | the user |
| Policy and contact inside the app | Words done: `PRIVACY_BODY_7` gives the address of the index page as plain text (guidelines 5.1.1(i) and 1.5, D-142). The Privacy page doesn't show it yet | `t2-p9` |
| Publishing the pages | Decided: from a separate `gh-pages` branch with only the two pages and a short index (D-142). GitHub Pages can't publish `docs/store/` alone, and publishing `docs/` would make every design doc a web page. Not tested yet | the user's yes, then the director |
| Privacy manifest | It must agree with "Data Not Collected" and name the required-reason APIs in use | `tech-architect` |
| Screenshots and the video | Captions done (§7). Being shot | `art-director` |
| Category | Proposed: Games, with Simulation first and Casual second | the user |
| Age rating | Alcohol is settled: Infrequent (D-143). The other answers in §3 are drafts, content made by users among them | the user, in App Store Connect |
| Science lines | Done, 2026-12-26: §2, caption 3, `store/support.md`, `MEMORIAL_CAUSE_UNFED` and `NOTIF_WARNING_BODY` (D-142) | |
| Tests | No full run before the release, at the user's request (D-144). The changed parts run by `--filter`, with the 7 lints and `check_release.py`. Last full pass: a9ec0af, before Phase 9's code changes | the director |

**Does a page need the developer's name?** Not by the Apple rules I read. The guidelines ask for a way to make contact, not a name, and the store page shows the seller by itself. **One open point since players can email (D-146), the user's to settle:** European privacy law (GDPR article 13) asks for the identity and contact details of whoever collects personal data. The game collects none, but an email someone sends us holds some. The pages still say "the developer of Sourdough" and give no name. This is my reading, not legal advice.

### 5.2 In-app lines found in the release check

| Key | Text now | Problem | State |
|---|---|---|---|
| `MEMORIAL_CAUSE_UNFED` | It went a while without a proper feed, and mold took hold. | It said "about {days} days without a feed at room temperature", which could be "about 0 days" after a tiny feed or a long fridge stay | **Changed** (D-142), narrative §9.3 |
| `REASON_MASS` | That's more than the jar can hold. | It said "Try one of the ratios", and there are none since 6D | **Changed**, game-copy §3.1 |
| `NOTIF_WARNING_BODY` | Away? That's OK. {name} shows warning signs. Check for mold. If none, feed it. | It said "A feed soon turns it around" and skipped the look that comes first | **Changed** (D-142), game-copy §15 |
| `CREDITS_NOTIF_PLUGIN_LINE` | Schedules the warning alert on iPhone. MIT License. | True but incomplete. It schedules the share reminder too | Listed |
| `UNLOCK_RYE_*`, `UNLOCK_SPELT_*`, `UNLOCK_WHOLE_WHEAT_*`, `UNLOCK_HYDRATION_*` | "New in the pantry" and the like | Only old saves can still show them | Leave |

## 6. What's New, version 1.0.0

**Apple doesn't show this field for an app's first version.** It's required from the second one on. Keep the text for TestFlight notes.

```text
The first release.

Name your starter, feed it by hand, and see it rise on the real clock. Turn the jar, pick it up, smell it, and find it a place in the kitchen. When it looks its best, share a card.

Thank you for giving it a home.
```

## 7. Screenshots and the preview video

Captions for `art-director` to shoot. This list is final unless the user changes it.

### 7.1 Seven screenshots, in order

| # | Headline | The picture shows | True because |
|---|---|---|---|
| 1 | Meet your sourdough starter | The main screen by day, the jar at its peak | The player names one starter and keeps it |
| 2 | Feed it by hand | The counter, with flour pouring from a bag into the open jar | 6D: hold a bag or a jug to pour, stir with the spoon (D-115) |
| 3 | New to sourdough? Play first | A real smell or inspect result, with the jar in view. A yeasty or tangy smell, never the boozy one | The game shows how a starter smells and looks, and what each sign means. "Play" keeps it a game, not a course |
| 4 | It rises in real time | The same jar twice, side by side, with one label under each: "Just fed" and "6 hours later". The second stands far above its rubber band | The sim runs on the phone's clock. The band marks the level after the last feed. Both are captures of one simulated day, 6 h 10 min apart (`art-director`). A new gap needs a new label |
| 5 | Get close to every bubble | The jar picked up, at full zoom | 6B: a double tap lifts the jar, a pinch zooms to 3× (D-088) |
| 6 | Choose where it lives | Another place, in evening light | Five places, each with its own temperature. The sheet's title is "Where it lives" |
| 7 | Share its best days | The share card | The Share button makes a picture card (D-128) |

- **Third by the user's choice.** The headline has to make sense beside 1 and 2 alone, so it names sourdough again.
- **Search results.** Apple says the first one to three screenshots show there "when no app preview is available". The video always comes before the screenshots, so with a video, 3 may not show in search. Check it in App Store Connect.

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

### 7.4 Sizes

- **Screenshots:** 1 to 10, .png or .jpg, no transparency. Apple requires the medium Dynamic Island size, 1206 × 2622 or 1179 × 2556. Shoot 1320 × 2868 for the large phones as well, and check the list again on upload day.
- **Later:** from April 2027 Apple also requires iPhone Duo screenshots for apps built with the iOS 27.1 SDK or later.
- **Video:** 15 to 30 s, at most 30 frames a second, 886 × 1920 in portrait, 500 MB at most. The default poster frame is at 5 s.

## 8. Apple's pages, read 2026-12-26

| Page | Used for |
|---|---|
| [Age ratings values and definitions](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/) | §3: the questions, the definitions and the tiers |
| [Set an app age rating](https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating/) | §3: Made for Kids |
| News of [July 9](https://developer.apple.com/news/?id=tlur8uvi) and [November 2, 2026](https://developer.apple.com/news/?id=yxkh08us) | §3: the newer social media, location and dating questions |
| [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) | 1.2, 1.5, 2.3.3, 2.3.4, 2.3.6, 2.3.7, 2.3.8 and 5.1.1(i) |
| [Creating your product page](https://developer.apple.com/app-store/product-page/) | Price words, the first sentence |
| [App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/) and [platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/) | §1 limits, the Support URL, What's New, the copyright line |
| [App privacy details](https://developer.apple.com/app-store/app-privacy-details/) | §4 |
| [EU trader requirements](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/) and [program enrollment](https://developer.apple.com/help/account/membership/program-enrollment/) | §5.1 |
| [App previews](https://developer.apple.com/app-store/app-previews/), [preview specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications/) and [screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) | §7 |

# Release checklist: version 1.0.0

Owner: the director. Started 2026-12-26, when the user said "skip full test run. Start preparing release" (D-144).

Nothing is uploaded, submitted or published without the user's yes to that step. The user does every Apple sign-in. No name, team id, device id or email address goes in this file, because the repo is public.

## 1. The build (the studio, on the Mac)

| Step | State |
|---|---|
| Release build with no development tools inside, version 1.0.0 | Merged (286d80e). Built unsigned |
| An archive Xcode can upload: `tools/build/export_ios_device.sh --release --archive --build=1` | Merged (2827b03). Proven unsigned. The signed one waits for the phone session |
| The first-Share freeze | Merged (e263b6b). Not yet seen on the phone |
| `{temp} °C` in the Place menu, and the cut-off text on the share card | Merged (bdfb7db) |
| Safety wording in the notification, the journal and the support page | Merged (6d9a4d5) |
| The help address on the game's Privacy page | Merged (32c037c, 1f3db4b) |
| The time-lapse's Skip button, half off the left edge since Phase 3 | Fixed, with a test that measures its place on 3 phone sizes |
| `python3 -I tools/build/check_release.py` after the last merge | PASS after the Skip fix. Again after any later change |
| Tests for the changed parts, by `--filter`, and the 7 lints | With each merge |
| Full test run | **Skipped at the user's request (D-144).** Last full pass: a9ec0af, 2026-12-26, before this phase's code changes |

## 2. The store page (the studio drafts, the user approves)

| Step | State |
|---|---|
| Name, subtitle, description, keywords | Drafted, [`docs/store-listing.md`](../docs/store-listing.md) |
| 7 screenshots and the preview video | First version done. Pictures 2 and 3 are being retaken and the video recut, `art-p9`. The user picks |
| Privacy page, support page and a short home page | Published with the user's yes on 2026-12-26 at `https://obroshnij.github.io/sourdough-feed-app/`, from the `gh-pages` branch (c676614). All links checked. To change a page: edit `docs/store/`, then copy it to `gh-pages`. The seller's name isn't on the policy: the user's call |
| Age rating | Alcohol "Infrequent" (D-143). The other answers are drafted in store-listing §3 |
| Privacy label | "Data Not Collected" (store-listing §4) |
| Countries | Everywhere except Russia, Belarus, mainland China, Hong Kong and Macau (D-141) |

## 3. What the user decides

| Decision | Why it matters |
|---|---|
| ~~The app id~~: `io.github.obroshnij.sourdough` (D-145) | Done. It can't change after the first upload |
| ~~A contact email~~ | Done (D-146). It goes only on the support page |
| Yes to publishing the privacy and support pages | The store page needs both addresses |
| The EU trader statement | A legal statement, so only the user can make it |

## 4. On the iPhone, before the upload

One short session on the release build. Each check but the last takes under a minute.

| Check | Pass when |
|---|---|
| Install the signed release build | It sits beside the development app. This registers the app id with Apple (D-145) |
| Open the app | It starts and keeps running, with no developer panel |
| Share, first time after opening | No visible freeze |
| Place, proofing box | The Warmth row shows a temperature |
| Share card | The middle fact is whole |
| Come back after more than an hour | The time-lapse plays, and Skip is whole and centered |
| Larger text in iOS Settings, then back | The game follows it, nothing is cut off |
| Start a new starter | The old one is in the journal |
| 15 minutes of play | The phone stays comfortable to hold, and the battery drop is written down (OD-52) |

## 5. With the user's Apple account

Read from Apple's help pages on 2026-12-26, mostly as summaries. Confirm each one on screen.

1. ~~In App Store Connect, under Business, accept the latest agreement if it asks.~~ Done, the user says (2026-12-26).
2. Add the app: platform iOS, the name "Sourdough Simulator", English (U.S.), the app id, and a SKU (any private code). This is also where we learn whether the name is taken.
3. Open the archive in Xcode's Organizer and upload it.
4. TestFlight: try the build on at least two other iPhone models. A build can be tested for 90 days. The first build for outside testers goes through Apple's review.
5. Fill in the store page from section 2. South Korea may ask for a business number. If it does, Korea waits (D-141).
6. Export compliance: the app says it uses no encryption that needs an answer (`ITSAppUsesNonExemptEncryption` is false). The user confirms it.
7. Choose the release option. Suggested: "Manually release this version", so the user picks the day.
8. Submit for review. The user presses the button.

Not confirmed yet: which fields Apple requires before the first submission, whether the app id has to be registered first, and whether an individual account can add internal testers. The pages we read didn't say it clearly.

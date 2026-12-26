# Release checklist: version 1.0.0

Owner: the director. Started 2026-12-26, when the user said "skip full test run. Start preparing release" (D-144).

Nothing is uploaded, submitted or published without the user's yes to that step. The user does every Apple sign-in. No name, team id, device id or email address goes in this file, because the repo is public.

## 1. The build (the studio, on the Mac)

| Step | State |
|---|---|
| Release build with no development tools inside, version 1.0.0 | Merged (286d80e). Built unsigned |
| An archive Xcode can upload: `tools/build/export_ios_device.sh --release --archive --build=1` | Done: signed build 1 of 1.0.0 from 2391c9d, `RELEASE_CHECK archive PASS`, uploaded and processed by Apple on 2026-12-26 |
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
| 7 screenshots and the preview video | Done and in App Store Connect (D-148) |
| Privacy page, support page and a short home page | Published with the user's yes on 2026-12-26 at `https://obroshnij.github.io/sourdough-feed-app/`, from the `gh-pages` branch (c676614). All links checked. To change a page: edit `docs/store/`, then copy it to `gh-pages`. The seller's name isn't on the policy: the user's call |
| Age rating | Done: 4+, alcohol "None" (D-148) |
| Privacy label | Done: "Data Not Collected", published 2026-12-26 |
| Countries | Done: 170 countries and regions, everywhere except Russia, Belarus, mainland China, Hong Kong and Macau (D-141). Korea didn't ask for a business number |

## 3. What the user decides

| Decision | Why it matters |
|---|---|
| ~~The app id~~: `io.github.obroshnij.sourdough` (D-145) | Done. It can't change after the first upload |
| ~~A contact email~~ | Done (D-146). It goes only on the support page |
| ~~Publishing the privacy and support pages~~ | Done (D-147) |
| ~~The EU trader statement~~ | Done: not a trader (D-148) |
| ~~The final yes~~: publish the privacy label and submit for review | Done, 2026-12-26 |
| When to release, after approval | The release is manual, so nothing goes public until the user presses the button |

## 4. On the iPhone

**Skipped before the submission at the user's request (D-148).** The list stays for a TestFlight try during the review, before the release button is pressed. Each check but the last takes under a minute.

| Check | Pass when |
|---|---|
| Install build 1 from TestFlight | It sits beside the development app |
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
2. ~~Add the app.~~ Done, the name was free. The app id had to be registered first, by hand.
3. ~~Upload the archive.~~ Done with `xcodebuild -exportArchive` (method `app-store-connect`, destination `upload`).
4. TestFlight: try the build on at least two other iPhone models. A build can be tested for 90 days. The first build for outside testers goes through Apple's review.
5. ~~Fill in the store page.~~ Done.
6. ~~Export compliance.~~ Apple took the build's own answer (`ITSAppUsesNonExemptEncryption` is false) and asked nothing.
7. ~~Release option.~~ "Manually release this version".
8. ~~Submit for review.~~ Submitted 2026-12-26, status "Waiting for Review". Apple says it can take up to 48 hours and sends an email.
9. After approval, the user presses the release button.

Not confirmed yet: whether an individual account can add internal testers. The pages we read didn't say it clearly.

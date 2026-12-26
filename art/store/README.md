# App Store pictures and preview video

Seven screenshots (1320 x 2868) and one preview video (886 x 1920, 30 fps), made from the real game.

```bash
art/store/build.sh            # everything: saves, captures, pictures, takes, video
art/store/build.sh posters    # after a change to a headline or a layout: pictures only, about 20 s
art/store/build.sh video      # after a change to a caption or the edit: video only
```

Finished files: `build/promo/store/` (gitignored). Import the project first after a fresh clone (see `CLAUDE.md`).

| File | What |
|---|---|
| `store.json` | All text, colors, layout numbers and the video's edit list. Wording belongs to narrative-designer (`docs/store-listing.md` §7). The app's name is the `name` key, once. |
| `compose.py` | Lays out the pictures and the contact sheet |
| `take.sh` | Records video takes with Godot's movie maker |
| `cut.py` | Cuts the takes into the video, with captions, and makes the one-frame-per-second sheet |
| `build.sh` | Runs the steps in order |
| `tests/promo/make_saves.gd` | Plays a starter named Bramble through three weeks of real actions and keeps saves at chosen moments |
| `tests/promo/promo_capture.gd` | Opens a save in the real game, plays it with real touches, and captures it |

## Rules

- Every picture is the real game on a save the simulation made. No look, light, color or layout is set by hand.
- The game's picture is cropped or scaled down, never retouched or enlarged.
- Only the quality goes up: 3x pixels, a 3D scale of 1.5 (2.0 for video) and 4x MSAA. The driver also loads the
  iPhone's own texture files, because the Mac's versions show a dot pattern on the wall that the phone never does.
- In the video the game runs on a shorter screen (440 x 790 pt), so the caption gets its own block above it and
  never covers the game.
- "6 hours later" in picture 4 and "Hours of rising, sped up here" in the video must match the saves. If a save's
  time changes, check the words.

## Notes

- Uses what this Mac has: Godot, Google Chrome (headless, with a temporary profile, for the type), ffmpeg and Python.
  Nothing is downloaded.
- Windowed: one Godot window at a time. When several agents share the Mac, set `GODOT_LOCK` to the shared lock folder.
- A take's raw frames are deleted as soon as it is packed. `take.sh` stops when less than 1.5 GB is free.
- The scripts pass the game's own `--ignore-focus-loss`. Without it, clicking another window counts as leaving the app
  and stops a pour halfway.
- `take.sh` writes `override.cfg` in the project root while it records, because the movie maker reads its frame size
  from the project settings, and removes it afterward. Never commit that file.
- The return time-lapse stops after 12 real seconds, and recording runs slower than real time. The driver stretches
  that limit for the take, so the whole rise plays as it does on a phone. The rise itself is untouched.
- These pictures show the look on a Mac. They are not measurements of a phone.

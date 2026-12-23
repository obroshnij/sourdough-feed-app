# Art direction

Owner: art-director. Status: Phase 6. New in Phase 6 (§24): the screw lid and its threaded neck, the held-jar close-up audit with the wrap-around bubble mask, the 6C fill range and hooch band, and the 6C hand-feed props, built and verified (§24.4). Phase 5 added the app icon and the launch screen (§23). Look-dev jar v0 is built and verified (§12). Phase 2 added the real-time starter look for T2, with masks and a reference board (§16, D-037), and the production icons (§11, D-034). Phase 3 added the curved kitchen wall that holds over the whole orbit, the night look, and the `bubbles` camera height (§18). New in Phase 4: the `window_sill` and `proofing_box` places with T2's hand-off (§19), the four flour looks (§20), what may change on the iPhone 13 Pro (§21), and the numbers for AC-02.1 and AC-02.3 (§22).

Source of truth for the jar: `art/blender/scripts/build_jar.py`. Change a parameter, re-run, and the .blend, GLB and previews all follow. Never hand-edit `jar_v0.blend` or the GLB.

## 1. Mood

**A quiet, sunlit corner of a home kitchen at mid-afternoon.** A premium product photo you could live inside.

- Warm window light from the left, soft shadows, nothing harsh.
- The glass is the hero: clean, thick-based, with long vertical highlights like a studio softbox.
- The starter looks like whipped cream or soft dough: creamy, glossy, a little translucent at the edges. Never gray sludge, never hyper-real or slimy.
- Calm surroundings: pale oak butcher block, sage glazed tiles, all soft-focus. The jar is the only sharp thing in frame.
- References, in words: Scandinavian kitchen photography (natural light, matte wood, linen), ceramic studio product shots (soft gradients, warm whites), and the calm still-life framing of cozy games like *Unpacking* and *A Little to the Left*, but in realistic 3D.
- Anti-references: glossy toy plastic, saturated cartoon colors, dark moody "food porn", lab or medical looks.

## 2. Palette

### 2.1 Scene (sRGB hex, as authored in `build_jar.py` `C{}`)

| Role | Hex | Notes |
|---|---|---|
| Starter, white_bread | `#F5EBD6` | Warm ivory. The anchor color of the game. This is the value the signed-off look runs on (`SimCatalog.TINTS`, the shader's `TINT_WHITE`); the Phase 1 `#F0E3C9` only ever lived in the Blender previews |
| Starter, whole_wheat | `#D8BD98` | Oatmeal tan, plus bran flakes `#7E5E3E` (§20) |
| Starter, rye | `#AA9379` | Warm taupe, gray-brown leaning. Never gray, never pinkish (§20) |
| Starter, spelt | `#EFDCAC` | Golden cream (§20) |
| Bubble pocket | `#D3BF9E` | Inside a bubble seen through glass. Only a little darker than the starter |
| Hooch | `#8A7860` | Gray-brown, glossy |
| Hooch, long-sitting | `#5A5045` | `unhealthy` and dark hooch |
| Dry skin or crust | `#CDBB98` | Dull, matte |
| Glass tint | `#FAFDFB` | Per surface. Compounds to a faint green over four crossings |
| Lid wood (oiled oak) | `#AD9670` / `#6E5B3F` | Kept low-chroma on purpose, see 2.3 |
| Enamel cap | `#EFE7D8` | Cream |
| Linen | `#E6DCCA` with stripe `#8E9F86` | Oatmeal linen, sage stripes |
| Twine | `#B79C74` | |
| Rubber band | `#7A9271` | Sage. Was `#5F7458`; T2 lifted it because it read near-black in real time. Accepted in Phase 2 sign-off |
| Counter oak | `#D2C09E` / `#B19B76` | Pale butcher block |
| Tiles | `#A3B69F` / `#97AB91`, grout `#DCD4C4` | Sage glaze, out of focus. Authored greener because warm light pulls it toward khaki |
| World ambient | `#F3E8D8` top, `#5A554E` bottom | Near-neutral floor. A brown floor turned the starter's shadow side caramel |
| Mold, halo / ring / core / spores | `#F4F4EE` / `#8FB0A2` / `#2F7465` / `#1F2A27` | `moldy` only |
| `window_sill`: frames / sill paint | `#ECE7DD` / `#D3CABB`, `#C2B8A6` | Warm white paint. The sill is the counter recolored (§19.2) |
| `window_sill`: curtain / garden / sky | linen `#E6DCCA` with the sage stripe, foliage `#9AA887`, sky `#DCE5EB` | Baked into `place_window_sill.png`, soft focus |
| `proofing_box`: outside / inside / floor / heat pad | `#A6B59E` / `#CDBEA4` / `#D2C6B1` / `#C4BEB3` | Muted sage shell, warm tan inside, so the cream paste reads against it. Baked into `place_proofing_box.png` |

### 2.2 UI (agreed with ux-designer, ratios in `ux-design.md` §16.1)

| Role | Hex |
|---|---|
| surface | `#FBF6EC` |
| surface_night | `#EDE3D2` (HUD plate at alpha 0.94) |
| surface_alt | `#F1E7D6` |
| ink / ink_muted | `#33241A` / `#6A5444` |
| accent / on_accent | `#4F6B47` / `#FFFCF5` (deep sibling of the scene sage) |
| outline / disabled | `#8A7461` / `#8F7D6E` |
| Status tones | good `#4F7A45`, rest `#4E6A80`, watch `#8A6414`, care `#6E4F12`, stop `#8E2B22` |
| launch_bg | `#C2B79E`. The iOS launch screen, Godot's boot splash and the "Erase all data" cover (§23.2) |

Type: Figtree for all UI (measured 0.427 to 0.440 em). Fraunces only for the starter's name and journal titles, if it measures under 0.47 em. Both SIL OFL 1.1, and the license text ships with the app.

### 2.3 Reserved hues (hard rule)

**Pink, orange and red never appear in or on the jar, except as mold.** In real life they mean discard (`vision.md` safety rules). So:
- No terracotta bands, no orange wood, no warm-red rim lights.
- Woods are desaturated toward yellow-brown. AgX pushes warm wood toward peach, so check every wood change in a render.
- UI: stop (red) is used only for `moldy` (ux-designer agreed).
- Status is never color alone. The pill always has an icon and a word.

## 3. Lighting

| Light | Blender v0 (`setup_lights_camera`) | Godot (Mobile) | Compatibility |
|---|---|---|---|
| Key | Area 0.30 x 0.80 m, front-left high, 3.8 W, `#FFEAD6`, spread 75 degrees | DirectionalLight3D, 60 degrees left and 50 degrees up, `#FFF6EE` (T2, accepted: puts the shadow side in its row). Shadows on (1 split, max distance 1.5 m, soft PCF) | No shadow maps (a shadowed light lit about 5x too hard). Analytic drop shadow in the counter shader. Filmic plus a grade, since Compatibility has no AgX |
| Fill | Area 0.9 m, front-right, 16% of key, `#F2F2F2` | Ambient from the sky or cubemap, energy 0.35 | Same |
| Rim | Strip 0.10 x 0.55 m behind-right, 85% of key, `#FFEEDD` | DirectionalLight3D from behind-right, no shadow, `#FFEEDD` (T2, accepted: no falloff to tune, and one light type on both renderers). It draws the glass edge highlight | Same |
| Top | Area 0.4 m overhead, 15% of key | Folded into ambient | Same |
| Environment | Gradient world, strength 0.30 | One baked 128 px cubemap of the kitchen (reflections on glass and starter). Tonemap and exposure: T2's choice, signed off against the reference look below | Cubemap only. Tonemap and exposure: T2, against the same reference look |
| Contact shadow | Real | Baked soft AO decal under the jar (64 px texture) | Same |

**Reference look (the target for every renderer).** Per the director's ruling, Compatibility tonemap and exposure parity belongs to the Phase 2 view track (T2), with art-director sign-off. This section gives T2 the target, not the engine settings.

Measured from `art/previews/` at the preview pose (§7). Values are 31 px patch means, sRGB 8-bit, HSV.

| Sample (preview pixel) | Target | Hue | Saturation | Value | Tolerance for Godot |
|---|---|---|---|---|---|
| Starter, lit front-left, mid-height (290, 850 at_peak) | `#DDD3C4` | 36 | 11% | 87% | Value ±6 points, saturation 8 to 16%, max channel 0.92 or less (never clipped) |
| Starter, shadow side front-right (450, 830 at_peak) | `#8A7253` | 34 | 40% | 54% | Value 50 to 62%, saturation 45% or less |
| Starter, lit, all 8 states | `#D8CEBE` to `#DCD1C2` | 35 to 37 | 11 to 12% | 85 to 86% | Same as the first row |
| Counter, front right (600, 1150) | `#E3D7C9` | 32 | 11% | 89% | Saturation 15% or less, never clipped |
| Tile wall, top center (360, 150) | `#A7A183` | 50 | 22% | 65% | Hue 45 to 70 (reads sage, not khaki or gray) |
| Lid top (330, 350) | `#C9AE91` | 31 | 28% | 79% | Saturation 35% or less |

**Rules behind the numbers:**
- **Lit cream is nearly neutral.** The form reads through a lit-to-shadow value ratio of about 1.6 : 1, not through saturation.
- **Starter hue stays 30 to 40 degrees in every state.** Below 25 degrees at saturation over 50% is orange territory, which is reserved for mold (§2.3).
- **Nothing in the frame clips.**

godot-developer's spike readings, at the spike's own pose and lighting, are open with T2:
- Mobile lit starter: 21% HSV saturation, over the 8 to 16% target (reads a little too yellow).
- Compatibility: 3%, washed out.

Likely Mobile fix: desaturate the view's `starter_color` a few points. Keep the palette hex as the authoring reference. A match is signed off against this table at the preview pose.

**Key-to-fill about 4:1.** The right side of the jar stays a little darker, and the rim brings the edge back. Flat front light makes glass look cheap.

**Time of day.** Three presets cross-fade on the device's local clock over about 20 minutes:

| Preset | When | Key | Ambient | Backdrop |
|---|---|---|---|---|
| morning | 06 to 11 | Neutral `#FFF1E2`, higher angle | Slightly cool | Tiles brighter |
| afternoon (default, the previews) | 11 to 17 | `#FFEAD6`, low left | Warm | As built |
| evening and night | 17 to 06 | Under-cabinet lamp `#FFD7A8` close above-left, window dark | Low, warm | Darkest about `#1A1310` |

The HUD plate cross-fades from surface to surface_night on the same blend factor as the evening preset. The jar is always well lit; night never hides the starter.

**Phase 3 (§18.6):** the slice runs two looks, day and night, on the one shared night factor (D-043). The night values and sign-off rows are in §18.6. Dropping `morning` for the slice is an open item (§15).

**Locations:** §19. The jar never moves. Each place is a light preset plus, for `window_sill` and `proofing_box`, a set around the jar. §19.5 has the preset table for all five places.

## 4. Materials, Blender to Godot

Every GLB material is a placeholder. Godot assigns shader materials by node and surface. "Tier B" is the Mobile renderer, "Tier A" is Compatibility (D-008, D-009).

| Material (GLB name) | Look | Blender look-dev build | Godot Tier B (Mobile) | Godot Tier A fallback |
|---|---|---|---|---|
| `M_Glass` (surface 0), `M_Glass_Inner` (surface 1) | Clear, thick base, long highlights, faint green at grazing edges, a whisper of smudge | Principled, transmission 1, IOR 1.5, roughness 0.008 to 0.045 from noise. Shadow rays see a transparent BSDF (light shadows). No volume absorption: with two surfaces, Cycles floods the cavity | Two passes on one node: `cull_front` then `cull_back`, `blend_mix`, `depth_draw_never`. Alpha and reflection from fresnel (Schlick, F0 0.04). Cubemap reflection. Screen-texture refraction (`hint_screen_texture`, mip blur 1 to 2) offset by the view-space normal times 0.02. Edge tint `#CFE3D6` weighted by fresnel stands in for thick-edge absorption. `fog` uniform for fridge condensation | Same two passes without the screen texture: fresnel alpha, cubemap reflection, edge tint |
| `M_Starter` | Creamy, glossy, soft, alive | Principled with subsurface 0.22 (scale 1.8 mm, 0.08 inside bubble pockets), coat by state. Voronoi bubbles (domain-warped, size per cell), crackle for dryness, flecks, hooch band by height, mold colonies | One opaque spatial shader (D-010). Vertex: the formula in §5. Fragment: the side-bubble and top-pit masks (§16.3), plus a small noise for tone and crackle. No 3D noise at runtime. Warm `BACKLIGHT` instead of SSS, glossy cap from `sheen` (§16.5). Hooch band from the vertex height against `u_level` | Same masks and math. The cavity shading is baked from two extra mask taps, so Tier A loses nothing but the optional normal tilt |
| `M_Starter_Liner` | Cream residue ring at `peak_line`, streaks down to the surface; aged streaks dry and break up; mold colonies on the glass for `moldy` | Mix of transparent and Principled by a streak mask from UV v | Residue from the liner mask anchored at the peak line (§16.5g). Alpha scissor (threshold 0.5) with blue-noise dither for soft edges, `cull_disabled`. Stays in the opaque pass, so no sorting with the glass | Same |
| `M_Lid_Wood` | Oiled oak screw lid (Phase 6, §24.1), horizontal growth rings, cathedral grain on top | Wave bands along Z, noise-warped | `lid_oak_detail.png` (256 px, gray, tiles), triplanar in object space, mixing T2's oak colors (§17) | Same |
| `M_Lid_Enamel` | Cream enamel, clearcoat, knurled skirt | Principled + coat, knurl from a radial-angle sine bump | StandardMaterial3D, clearcoat 0.6. Knurl from `sin(atan(z,x) * 120)` in a tiny shader, skirt only | StandardMaterial3D, no knurl |
| `M_Cloth_Linen`, `M_Twine` | Oatmeal linen with sage tea-towel stripes, fine weave | Stripes from UV, weave from two wave textures, sheen 0.6 | 512 px tileable linen albedo + normal, stripes from UV in shader, rim (sheen) 0.4, `cull_disabled` | Same |
| `M_Rubber_Band` | Deep sage rubber, soft matte | Principled, roughness 0.55 | StandardMaterial3D | Same |
| `M_Counter_Wood` | Pale oak butcher block, fine grain | Brick-strip planks multiplied by wave grain | `counter_oak_detail.png` (512 px, gray, tiles) on world XZ, mixing T2's oak colors (§17) | Same |
| `M_Kitchen_Wall` (`kitchen_wall.glb`) | Sage zellige, out of focus, curved around the orbit, plus the base-cabinet front | Brick texture tiles, glossy glaze bump, real DOF (render-only `Kitchen_Wall_preview`). Baked in Cycles for Godot, see §18 | `kitchen_wall.png` (1024 x 640) plus `kitchen_wall_night.png` (512 x 320): unshaded, with the time-of-day tint and the night path (§18.3) | Same |
| `M_Mold_Fuzz_preview` | Render-only hair, not in the GLB | GN curves | See §6, `moldy` | |

## 5. Starter shader contract

Uniform names follow `VisualParams` (`data-models.md` §7). Values below are as Godot reads them.

```glsl
// Constants: art scale, tuned in look-dev. Mirror them in jar_geometry.gd.
const float AUTHORED_H  = 0.030;  // extras starter_authored_height_m (= fed level)
const float DOME_MAX_M  = 0.010;  // dome = 1 -> +10 mm at the center
const float LUMPS_MAX_M = 0.003;
const float HOOCH_MAX_M = 0.010;  // hooch_depth = 1 -> 1 cm (scientist). 0.014 from 6C, see the hooch bullet

// Vertex
float w   = UV2.y;                       // stretch weight: 0 at and below the foot, 1 on rim and cap
float cap = w * (1.0 - UV2.x * UV2.x);   // 0 on side, floor, foot; 1 at the center
float u_level = level_m * rise;
VERTEX.y += w * (u_level - AUTHORED_H)
          + cap * (dome * DOME_MAX_M + lumps * LUMPS_MAX_M * (noise(VERTEX * 70.0) - 0.5) + breath);
```

- `breath = activity * 0.0006 * sin(TIME * 0.9 + phase)`. See §8.
- Mold cushions (only when `mold > 0`): `+ cap * mold * 0.0047 * colony_mask`, where colony_mask comes from the same noise channel the fragment uses for colonies.
- **glTF V flip:** Blender stores `1 - v` for the two data channels (`UV2_Shape` and the liner's UV), so Godot reads the values above directly. `verify_glb.py` checks it. Image-style UV0 maps use the normal convention.
- Hooch band: fragment uses `VERTEX.y_local > u_level - hooch_th`. Until 6C, `hooch_th = hooch_depth * HOOCH_MAX_M`. **From 6C** (fills of 50 to 200 g, §24.3; agreed with sourdough-scientist and tech-architect, `data-models.md` §7): `hooch_th = min(max(hooch_depth * level_m / 3.0, 0.0008 * smoothstep(0.05, 0.10, hooch_depth)), HOOCH_MAX_M)` with `HOOCH_MAX_M = 0.014`. It uses the fed `level_m`, not `u_level`. Color goes from 45% hooch at the starter side to 100% at the top, roughness 0.04, no back-scatter. Hooch color = `mix(#8A7860, #5A5045, dullness)`, darker with whole grain via `tint`.
- Web strands at peak: bubble cells squash vertically by `1 - 0.7 * stretch`, where `stretch = bubble_size * smoothstep(1.5, 2.3, rise)`. Derived in the shader, no new field.
- Residue aging: liner streaks dry with `surface_dryness`. Derived, no new field.
- **6D (D-116, §24.7):** two new fields, `crumb` (the dry crumb, 1 - dry_f) and `liquid` (the wet end), and two shape terms without a field: low fills under 30 g clamp to a corner fillet, and a batter climbs the glass. Formulas and constants in §24.7.4, proven in `art/godot/starter_6d_proto.gdshader`.

## 6. The starter in each state

Values are look-dev targets for `VisualMapper`. Previews exist for the eight states marked R. The scientist's spec decides when each state applies.

| State | rise | dome | lumps | bubble_density | bubble_size | peak_line | streak_amount | hooch_depth | surface_dryness | sheen | dullness | mold | activity | What the player sees |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `freshly_fed` R | 1.0 | 0.1 | 0.85 | 0.1 | 0.1 | 0 | 0 | 0 | 0 | 0.35 | 0 | 0 | 0.15 | Surface at the band. Lumpy from stirring, satin, a few pinholes |
| `developing` | 1.2 | 0.25 | 0.5 | 0.35 | 0.15 | 0 | 0 | 0 | 0 | 0.45 | 0 | 0 | 0.4 | First small bubbles at the glass. Just above the band |
| `active` R | 1.7 | 0.45 | 0.45 | 0.7 | 0.35 | 0 | 0 | 0 | 0 | 0.55 | 0 | 0 | 0.8 | Many small and medium bubbles, convex top, steady rise |
| `near_peak` | 2.1 | 0.65 | 0.4 | 0.75 | 0.55 | 0 | 0 | 0 | 0 | 0.6 | 0 | 0 | 0.7 | Dome forming, bigger bubbles near the top |
| `at_peak` R | 2.3 | 0.8 | 0.5 | 0.65 | 0.8 | 0 | 0 | 0 | 0 | 0.65 | 0 | 0 | 0.5 | Tallest, clear dome, big irregular bubbles at the top, stretched pockets through the glass |
| `collapsing` R | 1.9 | -0.4 | 0.45 | 0.4 | 0.75 | 2.3 | 0.8 | 0 | 0 | 0.7 | 0 | 0 | 0.3 | Center sinks below the rim. Cream ring at the peak line, streaks down to the surface |
| `hungry` R | 1.25 | -0.1 | 0.15 | 0.2 | 0.85 | 2.3 | 0.5 | 0.35 | 0.1 | 0.7 | 0 | 0 | 0.1 | Lower and loose, few big holes, thin gray-brown hooch band, old dried ring above |
| `dormant` R | 1.0 | 0 | 0.2 | 0.05 | 0.2 | as stored | as stored | 0.5 | 0.1 | 0.5 | 0 | 0 | 0.02 | Flat and still, hooch layer, no visible breathing |
| `recovering` | 1.1 to 1.5 | 0.2 | 0.4 | 0.25 | 0.3 | as stored | as stored | 0 | 0 | 0.45 | 0 | 0 | 0.3 | Like developing, lower and slower |
| `unhealthy` R | 0.95 | -0.05 | 0.35 | 0.03 | 0.2 | as stored | 0.6 | 0.4 | 0.85 | 0.1 | 1.0 | 0 | 0.05 | Dull dry skin with fine crackle, thick dark hooch, flat, almost no bubbles. **Never fuzz, never pink, orange or red** |
| `moldy` R | 0.95 | -0.05 | 0.4 | 0.02 | 0.2 | as stored | 0.6 | 0 | 0.7 | 0.1 | 1.0 | 0.75 | 0 | Fuzzy colonies: frayed white halo, gray-green ring, blue-green core, dark spores. Raised on the surface and on the glass up to about 2 cm above it. The only state with any colony or fuzz |

Flour: §20 (tint, bran, dome, firmness and rye's cracks). The values above are white_bread at 100% hydration.

**Consistency (6D, D-116, spec v1.3 §22.9).** Two looks sit on top of any state, from the jar's hydration:

| Consistency key | Field | What the player sees |
|---|---|---|
| `dry_crumb` (dry_f < 0.5, h_eff under 30) | `crumb` 0.5 to 1 | A pile of matte, floury lumps of 2 to 6 mm instead of a paste. No dome, no sheen, no bubbles, no breathing. Shadowed gaps between the lumps when damp, loose flour in them when floury. The flour's own tint. Rows and values: §24.7 |
| `watery` (h_eff 250 and up) | `liquid` 1 | A flat, glossy batter: no lumps, no dome, more small pinholes on top, few pockets at the glass, and the edge climbs the glass. §24.7 |

**Empty jar (D-059, agreed with ux-designer).** A clean, washed, empty jar with the lid on, in its current place. No starter, no liner residue (`streak_amount` 0), no rubber band. T2 hides `Starter_Body`, `Starter_Liner` and `Rubber_Band`. No new asset.

**Mold in Godot.** `moldy` is terminal and rare, so it may cost more:
- Tier B: 6 shells of the top cap, offset 0.4 mm apart along the normal, alpha scissor on a hair-noise channel. Plus colonies in the liner shader, face-on behind the glass.
- Tier A: no shells. Colonies, sheen and raised bump in both shaders.
- When the state enters `moldy`, colonies fade in over 2 s.

## 7. Reference renders (for QA)

Files: `art/previews/jar_v0_<state>.png` for `freshly_fed`, `active`, `at_peak`, `collapsing`, `hungry`, `dormant`, `unhealthy`, `moldy`. 720 x 1280, Cycles 64 samples with denoising, about 13 s each on an Apple M4.

Phase 6 adds four lid shots (§24.1): `jar_v0_lid_off_home.png` (the lid resting on `Spot_Lid`, home framing), `jar_v0_thread_closeup.png` (the neck thread), `jar_v0_unscrewing.png` (half a turn out) and `jar_v0_lid_seated_closeup.png`. Plus a Godot capture sheet, `jar_v0_side_mask_wrap_check.png` (§24.2).

**Preview pose, in Godot terms:**

| Field | Value |
|---|---|
| Target | (0, 0.105, 0) m |
| Distance | 0.58 m |
| Yaw | 0 degrees (camera on +Z, looking toward -Z) |
| Pitch | -15 degrees |
| Camera position | (0, 0.2551, 0.5602) m |
| Vertical FOV | 33.4 degrees (`keep_aspect = KEEP_HEIGHT`) |
| Near | 0.01 m |
| DOF | Focus 0.556 m, about f/2.4 at 60 mm on full frame. Optional in captures |
| Framing check | Jar and lid between 23% and 82% of frame height. HUD keeps out of the top 22% and bottom 18% |

**Tells to check per state.** Match the tells, not the pixels. Blender is Cycles, Godot is real time.
- `freshly_fed`: surface level with the band (within 1 mm). No ring on the glass. Bubbles fewer than `active`.
- `active`: surface clearly above the band (about 1.7x). Convex top. Many small bubbles visible at the glass.
- `at_peak`: highest surface of the set (about 2.3x). Dome visible in silhouette. Bubbles larger than `active`. No streaks.
- `collapsing`: surface below the peak. Center lower than the rim (concave). Cream ring and streaks above the surface. No pink, orange or red.
- `hungry`: surface lower than collapsing. Gray-brown liquid band on top. Faint dried ring above.
- `dormant`: surface near the band. Hooch band. No streak ring. No motion over 10 s.
- `unhealthy`: dull, matte top with crackle. Dark hooch. No colonies, no fuzz, no pink, orange or red anywhere.
- `moldy`: at least 3 blue-green colonies with white halos visible from the preview pose, readable at 25% scale (180 px wide jar). The status pill shows the moldy icon and word.

## 8. Animation

The jar is alive at all times, but calm. Nothing snaps except the band.

| Motion | Spec |
|---|---|
| Breathing | Cap swell, amplitude `activity * 0.6 mm`, period 6 to 9 s, phase noise per cycle. Zero for `dormant` and `moldy` |
| Bubble life | Side bubbles grow over 3 to 8 s and drift up 1 to 3 mm. Top pops at `activity * 0.4` per second, each a 0.25 s ring ripple in the starter shader. No particles inside the glass (D-009) |
| Real rise | 1:1 clock, effectively invisible. Fine |
| Catch-up on return | Time-lapse from `snapshots`, 1.5 to 3 s total, ease-in-out cubic |
| Feed | Follows ux-design §8's beats and the sound-designer's files (audio-direction §3, §6). Level drops for the discard (0.6 s ease-in), then flour and water: level rises with a damped wobble (spring, 0.8 s, 2 oscillations, max 1.5 mm), lumps jump to the fed value |
| Lid during a feed (Phase 4) | Lifts at the first beat that reaches into the jar: `hooch` when there is hooch, otherwise `discard` (was `scoop`). Same motion as a cover change. Lowers at `settle` |
| Discard ceremony (Phase 4, matches `mold_discard.wav`, 2.3 s) | 0 to 0.62 s the spoon scrapes and the level drops (ease-in). 0.72 s the jar is empty (the drop sound). 1.0 to 2.25 s the rinse clears the glass: residue and any colonies fade out. 2.3 s it rests on the clean empty jar (§6). Reduce motion: a 0.4 s cross-fade to the clean jar, sounds kept |
| Place change (Phase 4) | The jar lifts 18 mm and sets down while the set cross-fades behind it, 1.3 s. Timing in §19.4 |
| Band snap | After a feed, the band moves to the new `level_m` in 0.35 s, ease-out back, 6% overshoot, with a soft rubber "tick" sound |
| Cover change | Lid lifts 8 mm and rotates 10 degrees, 0.5 s ease-in-out. Cloth fades and scales 0.97 to 1.0 in 0.4 s. **Phase 6:** the oak lid screws on (§24.1). Without a turn it must lift at least 13 mm to clear the thread and the neck |
| Screw lid (Phase 6, §24.1) | Unscrew: 1.0 turn counterclockwise seen from above (+ about Godot +Y), rising 4.2 mm, then a straight lift of 8.75 mm (`lift_clear_m`), then it moves to `Spot_Lid`. Screwing on is the reverse and stops a quarter turn short of snug |
| Camera | Rotate and zoom with inertia, damping 6 per second, zoom 0.35 to 0.8 m |
| Reduced motion | Breathing and drift off. State visuals unchanged |
| Dry crumb (6D, §24.7) | Still. No breathing, no pops (`activity` and `bubble_density` scale by `1 - smoothstep(0.35, 0.5, crumb)`). Water poured on it in the hand feed blends it back to a paste through the feed's own animation |
| Batter (6D, §24.7) | Breathing as any state. The flat top makes it read calmer |

**Easing:** never linear. UI 150 to 400 ms, scene 0.6 to 3 s.

**Largest change per 60 s sim step that doesn't read as a pop** (QA PROP-10). The view also smooths every field with a 1.5 s critically damped follow. Feeds and state entry into `moldy` are animated events and exempt.

| Field | max_delta / 60 s | Field | max_delta / 60 s |
|---|---|---|---|
| `rise` | 0.02 | `streak_amount` | 0.05 |
| `dome` | 0.03 | `hooch_depth` | 0.02 |
| `lumps` | 0.03 | `surface_dryness` | 0.02 |
| `bubble_density` | 0.03 | `sheen` | 0.03 |
| `bubble_size` | 0.02 | `dullness` | 0.02 |
| `activity` | 0.05 | `tint` (per channel) | 0.02 |
| `peak_line` | never decreases within a cycle | `mold` | 0 except the latched fade-in |
| `crumb` (6D) | 0.02 | `liquid` (6D) | 0.02 |

## 9. VFX (mobile-cheap)

Budget: at most 64 particles on screen, 2 systems at once, 2 overdraw layers. Everything drawn after the glass, outside the jar. CPUParticles3D on Compatibility.

| Effect | Spec |
|---|---|
| Smell wisps | 2 or 3 soft ribbon quads (128 x 256 gradient sprite) rise from the mouth when the cover is off. 2.5 s. Tint by family: warm cream (yeasty, fruity, yogurt), pale straw (tangy, acidic, alcohol), pale cool gray (acetone), gray-green (musty). Never red, orange or pink |
| Bubble pops | In the starter shader, not particles (see §8) |
| Flour dust | 20 to 40 quads, 2 to 4 mm, falling and fading over 1.2 s. **Starts when the flour lands: `scoop` + 0.45 s** (ux §8 beat 3, `feed_scoop.wav`), not at `pour`, which is water. Tint by the flour fed (the dry flour, not the starter): white_bread `#F4EFE6`, whole_wheat `#D9C6A6`, rye `#C8B9A5`, spelt `#EDE1C6`. A mix uses the weighted average |
| Steam (warm_spot) | P1, 8 quads |

## 10. Environment

v0: a kitchen corner. Oak butcher-block counter, sage tile wall, soft focus. The window is off-screen left as the key light.

- Godot: the Counter (2.20 m wide since Phase 3) plus `Kitchen_Wall`, a curved wall that wraps the jar from the back to the counter's front corners, with a base-cabinet front under the counter edge (§18). The wall shows the baked, pre-blurred tiles (§17, §18). No real DOF needed on mobile. It fills every frame over the whole orbit: yaw ±70 degrees, pitch -5 to +35 degrees, zoom 1 to 2.2x, and the focus presets. The old card, `Backdrop_placeholder`, covered only about ±15 degrees of yaw and was removed in Phase 3 (§18.5).
- Props (P1, soft-focus only, never competing with the jar): a flour canister, a folded linen towel, a small herb pot.
- 6C hand-feed props (scale, discard bowl, flour canister and scoop, water jug) come in only for the hand feed: §24.4.

## 11. Icons (style for ux-designer's set)

- Rounded line icons, 24 pt grid, 2 pt stroke, round caps and joins, 2 pt corner radius. Filled variant for selected.
- Motifs are drawn from the jar world: jar silhouette, bubbles, wisps, band, wheat ear, spoon.
- Status icons are distinct shapes, readable in grayscale.
- No faces or eyes (the starter has none). Watch dot patterns: two level dots over a third read as a face.

**Production set (D-034): `assets/icons/`, 42 SVGs, plus 5 utility icons for T3** (`ui_settings`, `ui_close`, `ui_back`, `ui_check`, `ui_chevron_right`, one variant each, same grid and stroke), **plus 2 info-line icons (6A, D-091):** `info_warming` and `info_cooling`, a thermometer with an up or down arrow beside it, **plus 6 hold-bar icons (6B, ux-design §23.2 and §23.4):**
- `hold_turn_left` and `hold_turn_right`: the jar on a flat turntable ellipse. Unlike `inspect_development`'s round orbit, the arrowhead rides the front of the ellipse, low on the side the jar turns toward. Both buttons share the label "Turn", so that side is the only difference, and it reads at 28 pt.
- `hold_closer` and `hold_farther`: a magnifier with + or −.
- `hold_put_back`: an arrow down onto a line.
- `hold_pick_up`: an open hand.

**Plus 8 icons for the 6D counter (ux-design §25.6 and §25.14), one variant each, requested by T3:**
- `counter_pour_out`: the house jar with its lid off, tipped 120 degrees toward the lower right, a drop leaving the low lip. No bowl: an empty bowl is `status_hungry`.
- `counter_water`: the water jug (`Prop_Water_Jug`), spout left, loop handle right, a wave inside.
- `counter_stir`: the round spoon (§24.6.2), its bowl seen at an angle, with a flat ellipse and an arrowhead in front of it. The same "it goes around" language as `hold_turn_*`, with the spoon in place of the jar.
- `bag_white_bread`, `bag_whole_wheat`, `bag_rye`, `bag_spelt` (vision.md's flour ids): the Flour button shows the current bag, and the tray's chips show each bag at 24 pt. Each follows its prop (§24.6.3) by shape and print, never only by print (hard rule 7). `white_bread` is tall with one wide band, `whole_wheat` is shorter with a label, `rye` is short and wide with two thin bands, and `spelt` is a round sack with a gathered, tied top and three stripes. The paper bags get a crimped top edge in place of the props' rolled tops.
- `ui_chevron_up`: `ui_chevron_right` turned a quarter turn up, for the counter's 16 pt handle.

Redrawn in the first pass (rsvg-convert at 24 and 96 px, checked again through Godot's own SVG loader at scale 4): a rolled top drawn as a strip read as a jar lid when wider than the bag and as a bottle cap when narrower, so the bags would have looked like the jar. Pleat lines under the roll made a face, which §11 rules out. An even crimp on the wide rye bag read as a crown, so rye's crimp is uneven. A round stir arrow around the spoon read as "refresh".

63 files in all. Every icon imports at `svg/scale` 4 with mipmaps (96 px for 24 pt). `make_icons.py` writes that `.import` for any new icon, so none falls back to Godot's 1x default. The 10 pt dot badge is drawn by T3. Generated by `python3 -I art/icons/make_icons.py`; add `--check` to re-render the 24 px sheet `art/previews/icons_check_24px.png` (needs `rsvg-convert` and `magick`).

- **Names:** `<group>_<canonical id>_<outline|filled>.svg`. Groups are `status`, `action` and `inspect`. Example: `status_at_peak_filled.svg`.
- **Color:** pure white `#FFFFFF` on transparent. Godot tints with `modulate` (white x tone = tone), so one file serves ink, tone, on_accent and the cream-on-stop `moldy` pill.
- **Safe for ThorVG:** no masks, filters, text or `currentColor`. Filled variants cut details out with `fill-rule="evenodd"` only.
- **Pill states (ux-design §17):** normal uses outline. `unhealthy` (care) and `moldy` (stop) use filled. Action bar "open" uses filled.

| Group | Icon (id: shape) |
|---|---|
| status | `freshly_fed`: spoon. `developing`: two bubbles. `active`: three rising bubbles. `near_peak`: dome + up chevron. `at_peak`: dome + sparkle. `collapsing`: sagging dome + down chevron. `hungry`: empty bowl. `dormant`: crescent moon. `recovering`: half sun with rays. `unhealthy`: wilted sprout. `moldy`: octagon with ! |
| action | `feed`: wheat ear. `smell`: two wisps over a nose in profile. `inspect`: magnifier with a bubble in the lens. `environment`: house ("Place", "Where it lives"). `journal`: book with spine and ribbon |
| inspect | `height`: double arrow between the band and a top line. `bubbles`: jar with bubbles at the glass. `surface`: the top seen at an angle, scattered pinholes. `consistency`: a strand pulled from the spoon, ending in a drop. `development`: a circular arrow around a small jar (the slow orbit) |

**24 px render check (rsvg-convert, 1x, magnified 4x with nearest-neighbor):**
- All 11 status shapes stay distinct in grayscale, in outline and filled, and in their real tones on their real pill fills. The closest pairs are `developing` and `active` (2 vs 3 bubbles), and `near_peak`, `at_peak` and `collapsing` (same dome family). They are told apart by count, by chevron direction and by the sag, never by tone.
- Three icons failed the first pass and were redrawn: `surface` read as a face, `development` read as a top hat, and the `smell` nose read as a hook.
- Weakest now: `smell` filled. The nose wedge is clear only with its label. It is fine in the action bar, which always shows the label.

## 12. Mesh contract (`assets/3d/jar_v0.glb`)

Agreed with tech-architect and godot-developer. **The node names are an interface.** Later containers are separate GLBs with the same names.

**Conventions:**
- Meters, real scale. Godot +Y up (Blender +Z). The jar front faces Godot +Z.
- Flat hierarchy. Rotation and scale are identity; nodes carry translation only.
- No cameras or lights.
- Materials are placeholders with stable names.
- Smooth normals. Inner glass surfaces face the jar axis.

| Node | Origin (Godot) | Built as | Tris | Notes |
|---|---|---|---|---|
| `Jar_Glass` | (0, 0, 0) base center | Closed solid shell. Outer D 84 mm, H 170 mm, wall 3.5 mm, base 8 mm. Inner r 38.5 mm, inner corner r 4 mm, neck r 37.5 mm. Phase 6: a 1.25-turn neck thread joins surface 0 (§24.1) | 4848 | Surface 0 = outer, lip, base and thread. Surface 1 = inner wall and floor. Extras: inner_radius_m, outer_radius_m, height_m, wall_m, floor_y_m, thread_pitch_m, thread_turns |
| `Starter_Body` | (0, 0.008, 0) inner floor | Closed cylinder, r 38.0 mm, authored 30 mm (= fed level). Rounded foot concentric with the glass inner corner, foot top 4 mm. 48 segments, 10 side rings, 16 cap rings | 3360 | UV0 = non-overlapping atlas (side strip, cap disc, floor disc). UV2.x = radial 0..1, UV2.y = stretch weight (§5). Extras: starter_authored_height_m, starter_foot_top_m, starter_radius_m, inner_radius_m, floor_y_m |
| `Starter_Liner` | (0, 0.008, 0) | Open cylinder r 38.35 mm, from the foot top (4 mm) to 125 mm. 4 rings since Phase 6 (was 24): its vertex stage only passes the position on | 384 | UV v = height above floor / 0.125 (bottom 0.032). Double-sided. Extras: liner_height_m |
| `Jar_Lid_Loose` | (0, 0.170, 0) rim top | Turned oak screw lid with a skirt and a knob (§24.1). The closed pose is baked in: a quarter turn short of snug, its ceiling 1.05 mm above the lip. Bounds y -0.0110 to +0.0273 | 3072 | Cover `loose_lid`. Extras: thread_pitch_m, unscrew_turns, unscrew_dir, seat_gap_m, skirt_m, lift_clear_m, rest_spot |
| `Jar_Lid_Tight` | (0, 0.170, 0) | Enamel screw cap | 1536 | Cover `tight_lid` |
| `Cloth_Cover` | (0, 0.170, 0) | Draped 150 mm square linen with folds, short skirt that never hides the starter, plus twine (surface 1) | 3576 | Cover `cloth`. Single-sided, render double-sided |
| `Rubber_Band` | (0, 0.038, 0) its center | A band on the body with a rounded outer face: two arcs and the flat inner face, 8 points round the section (6D; was 12) | 768 | y = floor + `level_m`. Phase 8: extra `park_y_m` 0.135, so y = min(floor + `level_m`, 0.135) (§25.8.1) |
| `Counter` | (0, 0, 0) top surface | Slab 2.20 m wide (x ±1.10), z from -0.45 to +0.24 m, 35 mm thick, rounded front edge | 32 | Widened from 0.90 m in Phase 3 so it runs under the kitchen wall's ends (§18). At the preview pose this moved the `at_peak` preview by 0.21/255 on average, so the previews were not re-rendered |
| `StarterFloor` | (0, 0.008, 0) | Empty | | Fallback for extras |
| `StarterRim` | (0.0385, 0.133, 0) | Empty | | Inner radius, liner top |
| `Spot_Lid` | (0.095, 0.01095, -0.085) | Empty (Phase 6) | | Where `Jar_Lid_Loose`'s origin goes when the lid rests on the counter, with no yaw: its foot touches y 0. Same spot in every place (§24.1) |
| `Starter_Body_Brim` | (0, 0.008, 0) | Phase 8, **hidden** (`KHR_node_visibility`). Starter_Body with its 10 side rings moved to w 0.775 to 1.0, so they land in the shoulder at the brim | 3360 | Starter_Body's extras plus brim_h_m, shoulder_h_m, neck_inner_r_m, clamp_gap_m, side_w, inner_profile, t2_switch (§25.8.1) |
| `Starter_Liner_Brim` | (0, 0.008, 0) | Phase 8, **hidden**. Liner to h 0.16025, through the shoulder 0.12 to 0.28 mm inside the glass | 480 | UV v = height / 0.16025. Extras: liner_height_m, floor_y_m, gap_m, double_sided, uv, t2_switch |
| `Overflow_Smear` | (0, 0, 0) | Phase 8, **hidden**. Thin shell outside the glass, 3 runs from under the lid skirt to the counter | 408 | UV u = run and across, v = down by arc length. Extras: runs, run_dir_xz_godot, run_width_deg, length_m, uv, double_sided, t2_switch |

All variants: 17,576 tris (budget 30k). **Visible set** (base + one cover, `architecture.md` §11 budget 16k): loose lid 12,464, tight lid 10,928, cloth 12,968. With `Kitchen_Wall` (272 tris since D-078), the heaviest visible set is 13,240. **6D:** the band went from 1,152 to 768 tris so the feed set with the cloth fits the round spoon and the four bags (§24.6); at the home frame it reads the same (`jar_v0_at_peak.png`). Phase 6 numbers: the thread added 816 to the glass and the screw lid 480 to the loose lid, and the 4-ring liner took 1,920 off. The previews draw a render-only copy of the curved wall (`Kitchen_Wall_preview`, `Kitchen_Cabinet_preview`, not exported). Since D-078 that copy carries the side returns' tiled part and the cabinet to y -1.10; the §7 pose sees neither, so the jar previews were not re-rendered. Verify after every export: `python3 -I art/blender/scripts/verify_glb.py assets/3d/jar_v0.glb` (asserts both budgets, exits 1 on any break). The same script checks `kitchen_wall.glb` against §18.2, and checks that `Spot_Lid` puts the lid on the floor, at least 20 mm clear of the jar and inside the proofing box. Last run (2026-12-06, Phase 6 lid): PASS for the jar, the wall and `places.glb`. **Phase 8 wave 1:** all variants 21,824 with the three hidden brim nodes; the visible sets above are unchanged until T2 switches, then 12,968 / 11,432 / 13,472 with the smear (§25.8.1). The script also checks that exactly the three brim nodes are hidden, that the brim body keeps Starter_Body's extras and triangle count, and that the parked band stays under the outer shoulder.

## 13. Asset conventions and budgets

- **Naming:** contract nodes as above. Materials `M_*`. Temporary assets `*_placeholder`. Blender-only helpers `*_preview`.
- **Pipeline:** one script per asset in `art/blender/scripts/`, parameters at the top, headless:
  `/Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/build_jar.py [-- --no-render | --states a,b | --samples N | --scale P | --cover NAME | --out DIR | --phase6-only | --no-phase6]`.
  The full run takes about 140 s (build, export, .blend, 8 state renders and the 4 lid shots of §24.1; measured 137 s on 2026-12-06). The GLB is exported with `export_image_format="NONE"`: its materials are placeholders, and an embedded image made Godot extract stray PNGs next to the GLB. The .blend keeps a live Geometry Nodes modifier, `StarterShape` (Level, Dome, Lumps, Mold), that mirrors §5.
- **Polycount:** glass 5k or less, starter 4k or less. The rendered scene (base plus one cover) is 16k or less. The feed set is 19k or less since D-131, with frame time as the real gate (§25.8.2). All variants in the GLB are 30k or less. Lathed parts share 48 segments.
- **Textures:** 1024 px max, ASTC or ETC2, 8 MB VRAM for the whole scene. Prefer procedural shader detail over big maps. **One exception (Phase 6, agreed with tech-architect):** `starter_side_bubbles_wrap.png` is 2048 x 512, so the held jar never shows the same bubbles twice (§24.2). 2048 px is the largest texture size OpenGL ES 3.0 guarantees (spec, not run on a device).
- **Draw calls:** the jar is under 10 draw surfaces (`architecture.md` §11): glass 4 (2 surfaces x 2 passes), starter, liner, band, cover 1 or 2. The counter and the kitchen wall (one surface) are 2 more.
- **Kitchen set textures:** `kitchen_wall.png` about 0.63 MB (1024 x 640, ASTC 4x4), `kitchen_wall_night.png` 0.16 MB or less, counter 0.35 MB, lid 0.09 MB. About 1.2 MB in all.
- **Place textures (§19):** `place_window_sill.png` about 0.63 MB, its night map 0.16 MB or less, `place_proofing_box.png` 0.25 MB (512 x 512, ASTC 4x4). About 1.0 MB more. With the masks (1.75 MB) the scene stays near 4 MB, half the 8 MB budget. **Phase 6:** the wrap mask (2048 x 512 x 2 bytes, with mips 2.67 MiB) replaces the 0.67 MiB side mask, +2.0 MiB, so the scene is about 6 MB. The 6C props (§24.4) add no texture.
- **Import:** `jar_v0.glb.import` sets `meshes/generate_lods=false` (Phase 6, tech-architect's ask), so the displaced starter cap, the thin glass shell and the thread never swap to decimated meshes in a close-up.
- **Hand-feed props (§24.4, 6D in §24.6):** `kitchen_props.glb`, 2,594 tris (cap 2,600), 9 surfaces on one material, plus the scale's `Label3D`. Built by `build_props.py`, imported with `meshes/generate_lods=false`. The feed set with the cloth cover is 15,834 tris.
- **Places in the budgets:** `window_sill` adds no mesh and no draw call (it swaps the wall's textures). `proofing_box` adds one mesh, one surface, one draw call. The heaviest visible set (jar, cloth cover, wall, box) is checked by `verify_glb.py` against 16k.

## 14. Placeholders

| Asset | Why it's a placeholder | Replaced by |
|---|---|---|
| All GLB materials | By design | Godot shaders (§4) |
| `M_Proofing_Box` (`places.glb`) | By design | The unshaded box shader (§19.3) |
| `M_Mold_Fuzz_preview` | Blender-only hair | Godot shells (§6) |
| `M_Prop` (`kitchen_props.glb`) | By design: it ignores the vertex contract | T2's `props.gdshader` (§24.4) |
| `Scale_Digits_preview`, `JarTip_preview`, `M_Digits_preview` | Blender-only, in `kitchen_props.blend` | The `Label3D` and T2's tip animation |
| `InspectSpoon` meshes (`src/view/inspect_spoon.gd`, T2) | Primitive sphere and cylinders, the same strand for every state | P-1 to P-3 and the state strand (§24.8), or `Prop_Spoon` if the director picks oak |

## 15. Open items

- **Icon import check (T3):** import one filled file with holes (`status_moldy_filled.svg`) through Godot's SVG importer at 2x and 3x, and confirm the evenodd holes survive. rsvg-convert renders them correctly; ThorVG was not run here.
- **`surface` inspection pitch (ux-designer, T2):** at the 60 degree preset (D-036, ux-design §10), the line of sight to the cap center crosses the shoulder glass whenever the cap is lower than 111 mm above the jar base, which is every state (`at_peak` center is about 85 mm). At 76 degrees it passes through the open mouth at every level. **Agreed with ux-designer: 76 degrees** (ux-design §10). At 76 degrees the cap must sit at least 33.6 mm above the jar base. The lowest cap of any state is about 36 mm (`unhealthy` and `moldy`: 8 mm floor + 0.95 x 30 mm, dome -0.5 mm). `freshly_fed` is 39 mm. 72 degrees would fail below 65 mm. The reference board uses 76 degrees (§16.2).
- **Backdrop beyond ±15 degrees of yaw:** answered by `Kitchen_Wall` (§18). Since D-078 no ray misses the set within the orbit limits or in its rubber bands, at the default framing and in every jar band. D-023 and D-036 hold yaw at ±70 degrees "until the set works all the way round": it now works over ±70 degrees, not 360 degrees. A wider orbit would need a new set.
- **`morning` preset (§3):** recommend cutting it for the slice. The shared night factor (D-043) is one axis, day to night, and a third look doubles the tuning and the capture matrix. Owner: game-designer and ux-designer, with the director.
- **The camera dips under the counter in the pitch band:** resolved. D-049 holds the camera 20 mm above the counter top, and both §18.1 sweeps model that clearance.
- **Wall shape (for the user's review):** the wall is a gentle curve, like a photo studio sweep (§18.1). From yaw ±50 degrees and beyond, the foot of the wall reads as a curve, not a straight backsplash. If the user wants a straight backsplash with side walls instead, art can rebuild it with the same pipeline.
- **Mask import (T2):** confirm on first import that a gray + alpha PNG samples as (L, L, L, A) in 4.7.2 on both renderers (§16.3).
- Pink or orange mold tint: not in v0. sourdough-scientist agrees this is the conservative choice for safety: text already teaches "fuzz, pink or orange means discard". A visual variant can come later as an optional P1 item. Either way, the hard rule stays: never pink, orange or red outside `moldy`.
- `moldy` from the default pose relies on glass colonies. Consider an automatic `surface` close-up on entering `moldy` (game-designer and ux-designer).
- **Phase 4 (§19 to §21):**
  - `warm_spot` and `fridge` are light-only, as designed in Phase 1. With the place sets of §19, a fridge shelf or a soft-focus kettle in a third wall atlas would read more clearly. Not built: scope is the director's call.
  - Onboarding B1 note under the band (ux-designer): about 50 tris, one draw call, no texture. It can carry pencil scribbles but no readable words, because every player-facing string goes through `tr()`. It needs a slot in the jar GLB contract. Not built.
  - Place card illustrations: the place sheet's option cards have an illustration slot (ux §13). Art can draw 5 `place_<id>` icons in the §11 style if ux-designer wants them.
  - The `bubbles` band is taller now that the HUD tucks away when a sheet opens (ux §3). The frustum shift keeps the target centered. One T2 capture at `at_peak` and at maximum rise confirms it (§19.7, row X1).
- **Phase 6:** see §24.5.

## 16. The real-time starter look (D-037, for T2)

The target is Godot captures that hold up next to `art/previews/reference/`. Those renders apply the **same three masks with the same math as this section**, so they show what the masks can do in a renderer. They are not a separate procedural look. Values below are starting points. The rows in §16.6 are what gets signed off.

### 16.1 What the spike gets wrong, measured

Side close-ups at `at_peak`: spike `spikes/jar-spike/screenshots/*_tierA_at_peak_side_closeup.png` against `art/previews/reference/ref_at_peak_side.png`. "Pockets" are paste pixels more than 10 value points under the 80th-percentile value.

| | Spike Mobile | Spike Compatibility | Reference |
|---|---|---|---|
| Paste, lit | `#E3D1B9`, S 19%, V 89% | `#E8E7E4`, S 2%, V 91% | `#DDD3C5`, S 11%, V 87% |
| Bubble pockets, mean | `#977D63`, S 35%, V 59% | `#8B7055`, S 39%, V 54% | `#B4A48A`, S 23%, V 71% |
| Darkest 5% | `#75593F`, S 46%, V 46% | `#593F25`, S 58%, V 35% | `#A18E71`, S 30%, V 63% |

- **Swiss cheese.** The holes are round, evenly spread, one size family, brown, and hard-edged. Bubbles pressed against glass are irregular, clustered and varied: many tiny voids, some medium, a few big ones, often taller than wide, with teardrops and merged lobes. Their pockets are only a little darker than the paste.
- **No translucency.** The shadow side goes flat. Cream should stay warm and a little lifted into its shadow.
- **Weak dome.** The spike makes the cap rougher as bubbles increase (`mix(0.38, 0.6, bubble_density)`), so at peak no highlight shows the curve. Invert that: the peak is the glossiest moment.
- **Compatibility washes the paste to 2% saturation.** T2's tonemap fix (D-037). The rows in §16.6 apply in both renderers.
- **Streaks read as torn paper**: a hard, ragged band. Real residue is a lacy film, a negative print of the bubbles that touched the glass, with a creamy ring at the top and a few soft drips.

### 16.2 Reference board

Rebuild (about 2 minutes on an M4, never touches the GLB, the .blend or the §7 previews):
`/Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/render_starter_reference.py`

| File | What it is |
|---|---|
| `art/previews/reference/board_starter.png` | Contact sheet. One row per state: side close-up, then surface close-up |
| `ref_<state>_side.png` | Bubbles through the glass: the inspect `bubbles` framing. 640 x 800 |
| `ref_<state>_top.png` | Into the mouth, lid lifted: the inspect `surface` framing. 640 x 800 |
| `ref_<state>_pose.png` (`at_peak`, `collapsing`, `hungry`, `unhealthy`) | The §7 preview pose, 720 x 1280, to compare with Godot captures |

States: `freshly_fed`, `active`, `at_peak`, `collapsing`, `hungry` and `unhealthy`, with the §6 VisualParams. Pose shots exist for `at_peak`, `collapsing`, `hungry` and `unhealthy`.

| State | Side, through the glass | Surface from above |
|---|---|---|
| `freshly_fed` | Smooth satin paste, a light scatter of tiny pinholes | Smooth, a handful of pinholes |
| `active` | Many small and medium bubbles in clusters, some taller than wide, clouds of tiny voids | An even sprinkle of small pits |
| `at_peak` | Big irregular bubbles with teardrops and merged lobes, bigger higher up, plus many small ones | Many pits, a few open craters |
| `collapsing` | Big bubbles, fewer small ones. Above the surface: a creamy ring at the peak line, a lacy film with bubble-shaped gaps, short drips | Sunken and pocked with craters, the ring visible on the glass |
| `hungry` | Few, big, loose holes. A gray-brown hooch band on top. Old residue thinned to soft pale patches | Hooch pooled over the top: a flat, glossy gray-brown disc |
| `unhealthy` | Smooth, dull paste with almost no bubbles. Old residue as pale streaky patches. No specks of any color | Thick dark hooch over the top: a flat, dull gray-brown disc |

**Close-up cameras in Godot terms** (meters, jar base at the origin, `level = rise x 0.030`), so T2 captures the same frames:

| View | Camera position | Looks at | FOV |
|---|---|---|---|
| side | (-0.0737, y + 0.012, 0.1386), with y = 0.008 + 0.55 x level | (0, y, 0) | vertical 33.4 degrees, 640 x 800 |
| top | (0, y + 0.194, 0.0484), with y = 0.008 + level + 0.6 x max(dome x 0.010, 0) | (0, y, -0.004) | same |

The top view is pitched 76 degrees, not 60: see the open item in §15.

**Mold close-up (D-023, D-079).** `OrbitCamera` frames the colonies from yaw -20 degrees, pitch 38 degrees, 0.17 m from (0, top + 0.006, 0), where top is the paste top. The jar stays closed at mold (D-079), so when the line from the camera to the top's center crosses the lid, the pitch drops 1 degree at a time, down to 10.

| Paste top | Pitch | How it reads (Mac estimate, scrubber `--focus=mold`, iPhone SE inspect band) |
|---|---|---|
| Below about 0.128 m (captured at 0.050 m, the fullest moldy jar) | 38 | The look to keep. The whole top with its colonies, the colonies on the glass above it, and the rubber band. No lid in the band |
| 0.136 m (rise 3.0 at the 0.042 m level, flat top) | 30 | Colonies read. The lid's underside fills the top 38% of the band |
| 0.146 m (the highest paste, dome 1.0) | 19 | Colonies read: white halos, blue-green cores. The lid's underside and rim fill the top 49% of the band, and the top is foreshortened to about a third |

A moldy starter never gets near the drop. Mold risk only builds after 24 weighted starved hours (spec §10, `MOLD_ONSET_H`), and by the time it latches the rise has leaked back to 1.0. The reference sim (`tools/sim-reference/sim.py`) confirms it: in 48 worst-case runs (18 to 40 °C, 20% and 80% humidity, big feeds, mold risk carried in at 0 and 0.99), every one latched at rise 1.00, and the highest paste top was 0.050 m (0.053 m with lumps and breathing). So players always see 38 degrees, and the drop is a safety net.

**Phase 8: a moldy jar can stand near the brim (D-133, ruling B).** With pouring to the brim (162 mm), the level alone can put a moldy top under the lid. When the 10 degree search still hits the lid (from about a 142 mm surface), the close-up lifts the lid for the view only, as D-079's lift: no twist animation, no open or close sound, the lid comes back as the camera releases, and a cancel puts it straight back. The camera then keeps 38 degrees on the real top. The player gets no spoon, smell or lid gestures, feeding stays blocked, and the discard flow is unchanged. It shows only the sim's mold on the real top: no extra colonies, none on the side. Colonies under the surface (option A) stay rejected: nothing in the science shows visible mold under the surface. Review of T2's captures in §25.9.5.

### 16.3 Runtime masks and UV mapping

Generator: `python3 -I art/textures/make_starter_masks.py` (numpy only, about 1.5 s, seeded; reruns are byte-identical, checked with md5).

| File | Size | Channels | Tiles | Texel | Covers |
|---|---|---|---|---|---|
| `assets/textures/starter_side_bubbles_wrap.png` (6B, §24.2) | 2048 x 512 | L = F, A = P | u and v | 0.117 mm | 238.8 x 59.7 mm, once around the starter. It replaces the 512 x 512 `starter_side_bubbles.png` (4 tiles around), retired in 6B. The generator still draws the old tile, without writing it, so the other two masks stay byte-identical |
| `assets/textures/starter_top_pits.png` | 512 x 512 | L = F, A = P | u and v | 0.094 mm | 48 mm square, planar on the cap |
| `assets/textures/starter_liner_streaks.png` | 512 x 256 | L = E, A = D | u only | 0.235 mm | 120.5 x 60.2 mm, 2 tiles around the liner |

- **F, feature field:** 1 - rho inside a bubble or pit (rho is 0 at its center and 1 at its full-size outline), 0 outside. Thresholding F at 1 - s shows every feature scaled by s about its own center, so irregular outlines stay irregular at every size.
- **P, presence rank:** the rank of the nearest feature (Voronoi cells, so mip blending only happens in the gaps between features). 0.02 to 0.90; 1.0 means far from any feature. Big and clustered features rank low, so they appear first. That is what makes `hungry` (density 0.2, size 0.85) a few big holes and `freshly_fed` (0.1, 0.1) a few pinholes.
- **E, residue onset:** residue shows where E > 1 - `streak_amount`. The ring at the peak line appears first, then the film and drips, then a faint haze. How far E is above the threshold is the film's thickness.
- **D, drying breakup:** dried residue is removed where D < 0.55 x age. Fine cells (about 2 x 3 mm) crack at their edges first, so old film breaks into flecks, never strips.
- **Why two channels:** `bubble_density` and `bubble_size` are separate VisualParams. One channel can't give both "few and big" and "many and small".

**Import:** these are data, not color. Sampler uniforms without `source_color`, with `filter_linear_mipmap, repeat_enable` (the liner too: its first and last rows are zero, and v is clamped in code). **Use VRAM Uncompressed** (`compress/mode=3`). T2 measured that VRAM Compressed stores gray + alpha as DXT5, which puts F in 5:6:5 color endpoints: max error 0.20, and feathery pocket edges. P in alpha stayed exact. Uncompressed is 0.7 MB per 512 x 512 mask with mips. Since 6B the side mask is the 2048 x 512 wrap (2.67 MiB with mips), so the three masks come to about 3.75 MB, inside the 8 MB scene budget (§24.2). A gray + alpha PNG should sample as (L, L, L, A): read `.r` and `.a`, and confirm it on first import (§15). The settled `.import` files (mode 3, mipmaps on) come from T2's Godot import. Art runs no Godot.

**Mapping.** `v_pos` is the object-space `VERTEX` after displacement. Both meshes have their origin on the inner floor, so `v_pos.y` is the height above the floor. Side and liner use UV0.x, the lathe angle, which has no derivative seam. Godot v grows down the image, so the minus signs keep image-up = world-up, as in the reference renders.

```glsl
// Mirror art/textures/make_starter_masks.py.
const float SIDE_REPEATS  = 1.0;        // 4.0 before 6B, with the 512 tile
const float SIDE_TILE_M   = 0.059690;   // the tile's height in v: 2 pi 0.038 / 4, square texels
const float TOP_TILE_M    = 0.048;
const float TOP_ROT       = 0.6;        // radians, hides the axis-aligned repeat on the cap
const float LINER_REPEATS = 2.0;
const float LINER_SPAN_M  = 0.060240;
const float LINER_EDGE_V  = 0.10;       // the peak line in the liner mask
const float GROW_RAMP     = 0.08;       // a feature grows in over this much density
const float SIZE_MIN      = 0.12;       // bubble_size 0 still shows features at 12% scale
const float STRETCH_K     = 0.35;       // vertical stretch at full `stretch` (web strands, §5)
const float TAP           = 1.5 / 512.0;
const vec2  LIGHT_UV      = vec2(-0.35, 0.94);   // key light in mask space: left and image-up

// Starter_Body, side and rim. stretch = bubble_size * smoothstep(1.5, 2.3, rise) (§5).
vec2 uv_side = vec2(UV.x * SIDE_REPEATS,
                    -v_pos.y / (SIDE_TILE_M * (1.0 + STRETCH_K * stretch)));
// Starter_Body, cap: planar on object XZ, rotated.
float c = cos(TOP_ROT), s = sin(TOP_ROT);
vec2 uv_top = vec2(v_pos.x * c + v_pos.z * s, v_pos.z * c - v_pos.x * s) / TOP_TILE_M;
// Starter_Liner: anchored to the peak line, not to UV.y.
float peak_h = peak_line * level_m;
vec2 uv_liner = vec2(UV.x * LINER_REPEATS + 0.5,
                     clamp(LINER_EDGE_V + (peak_h - v_pos.y) / LINER_SPAN_M, 0.004, 0.996));
// Side vs cap blend: n_obj = object-space normal of the displaced surface.
float top_w = smoothstep(0.55, 0.85, n_obj.y);
```

The cap's UV0 is the disc atlas, so `uv_side` is garbage there, but `top_w` is 1 on the cap, so it never shows.

### 16.4 The feature function and bubble depth

```glsl
// m.r = F, m.a = P. Returns (air, depth 0 at the outline to 1 at the center, lip).
vec3 feature(vec4 m, float density, float size) {
	float grow  = smoothstep(m.a, m.a + GROW_RAMP, density);
	float frac  = (SIZE_MIN + (1.0 - SIZE_MIN) * size) * grow;
	if (frac < 0.002) return vec3(0.0);
	float thr   = 1.0 - frac;
	float aa    = min(max(fwidth(m.r), 0.01), frac * 0.5);
	float air   = smoothstep(thr - aa, thr + aa, m.r);
	float depth = clamp((m.r - thr) / frac, 0.0, 1.0);
	float lip   = smoothstep(thr - 0.35 * frac, thr, m.r) * (1.0 - air);
	return vec3(air, depth, lip);
}

// Side: bigger bubbles higher up, then the cavity light from two extra taps.
vec4  ms    = texture(side_mask, uv_side);
float hfrac = clamp(v_pos.y / max(u_level, 0.001), 0.0, 1.0);
vec3  fs    = feature(ms, bubble_density, clamp(bubble_size * (0.85 + 0.3 * hfrac), 0.0, 1.0));
float gx    = texture(side_mask, uv_side + vec2(TAP, 0.0)).r - ms.r;
float gy    = texture(side_mask, uv_side - vec2(0.0, TAP)).r - ms.r;   // toward image-up
float facing = dot(vec2(gx, gy), LIGHT_UV) / max(length(vec2(gx, gy)), 1e-4);
float cav_s = (0.82 + 0.22 * facing * (1.0 - fs.y * fs.y))   // dark under the top lip, lit lower wall
            * (1.0 - 0.72 * fs.x * (1.0 - fs.x));             // thin contact line at the outline

// Cap: fewer, smaller open pits than at the glass; pinholes darkest at the center.
vec4  mt    = texture(top_mask, uv_top);
vec3  ft    = feature(mt, bubble_density * 0.9, bubble_size * 0.8);
float cav_t = 0.86 - 0.28 * ft.y;

float air = mix(fs.x, ft.x, top_w) * (1.0 - in_hooch);
float dep = mix(fs.y, ft.y, top_w);
float cav = mix(cav_s, cav_t, top_w);
```

**How bubble depth reads through the glass.** Depth comes from four cues, all in the reference:
1. **Pocket albedo:** `albedo = mix(albedo, pocket_color, air * (0.55 + 0.35 * dep))` with pocket `#D3BF9E`. A little darker and warmer, never brown. For whole wheat and rye, scale the pocket by the flour tint ratio.
2. **Cavity light:** `albedo *= mix(1.0, cav, air)`. The top inner wall sits in the shadow of the paste above it, and the lower wall catches the key. This is what makes a hole read as a hole and not a stain. It is baked, so it works on Tier A.
3. **Wet glint:** pocket `ROUGHNESS` 0.18, so the key leaves a small highlight on the lower wall. Optional on Tier B: tilt the normal toward the pocket center, `n += (tan_u * g.x + up * g.y) * 0.6 * air * (1.0 - dep)` with `g = normalize(vec2(gx, gy))`, so the glint lands in the right place when the camera orbits.
4. **No translucency inside a pocket:** it is air. Multiply the backlight and rim terms by `1.0 - 0.75 * air`.

**Craters on the cap:** add `0.25 * ft.z` (the lip) to the cap height for a soft raised rim, Tier B only. Optional blisters: features with P just above density (`density < P < density + 0.15`) can show as faint raised domes before they open. That is a nice tell for the rise, but not required for sign-off.

**Motion (Phase 3):** `grow` already fades features in as density rises, so new bubbles grow from a point instead of popping. For the §8 bubble life, breathe each one with `size *= 0.92 + 0.08 * sin(TIME * 0.9 + m.a * 40.0)`, since P is constant per bubble.

### 16.5 The look in Godot terms

**a. Albedo per state.** The paste never changes hue by state. State shows through bubbles, cap texture, hooch and residue. Flour tint per §2.1, times a tone of 0.96 to 1.02 from fine noise and a low-frequency mottle (any noise T2 already has).

| State | Paste and pockets | Cap extras | Liner residue | Cap `ROUGHNESS` |
|---|---|---|---|---|
| `freshly_fed` | Flour tint; few tiny pockets | Lumps, satin | none | 0.44 |
| `developing` | Small pockets | | none | 0.41 |
| `active` | Many small and medium | | none | 0.38 |
| `near_peak` | Bigger toward the top | | none | 0.36 |
| `at_peak` | Big, stretched | | none | 0.35 |
| `collapsing` | Big, fewer | Sunken, more open craters | Fresh cream ring, film and drips (age about 0.15) | 0.33 |
| `hungry` | Few, big | Hooch `#8A7860` band | Thinning pale film (age about 0.55) | 0.33 |
| `dormant` | Very few | Hooch `#8A7860` | As stored | 0.40 |
| `recovering` | Like `developing` | | As stored | 0.41 |
| `unhealthy` | Almost none | Crust `#CDBB98` at 0.85 dryness, crackle, dark hooch `#5A5045` | Aged (1.0), pale dried `#E2D9C8`, soft patches | 0.76 (dry) |
| `moldy` | None | As `unhealthy`, plus §6 colonies | Aged, plus glass colonies | 0.76 |

`ROUGHNESS` on the cap = `mix(0.55, 0.24, sheen)`, then `mix(r, 0.18, air)`, `mix(r, 0.8, dryness)` and `mix(r, 0.04, in_hooch)`.

**b. Fake translucency.** Keep the built-in lighting and add Godot's `BACKLIGHT`. It adds light where N·L is low, which is the cream-glow-into-shadow look.
- `BACKLIGHT = scatter_color * backlight_k * (1.0 - 0.75 * air) * (1.0 - in_hooch) * (1.0 - dryness)`.
- `scatter_color` = `#E3BF8F` (hue 34, warm cream). Start `backlight_k` at 0.35 and tune it until the shadow-side row passes (§16.6). If it is too weak, the shadow goes gray and flat. If it is too strong, the jar looks lit from inside.
- `RIM` 0.10 with `RIM_TINT` 0.5, times the same `(1.0 - 0.75 * air)`. It reads as thin-edge translucency where the paste meets the glass.
- Fallback, only if `BACKLIGHT` can't reach the row on one renderer: a custom `light()` with wrap 0.35, `max(0, (N·L + 0.35) / 1.35)`, plus `scatter_color` x 0.15 in the terminator band (N·L from -0.35 to 0.6). It replaces Godot's specular, so add GGX back. Check whether 4.7.2 multiplies `DIFFUSE_LIGHT` by `ALBEDO` after `light()`: the 4.x docs example leaves `ALBEDO` out.
- **Not allowed:** a per-renderer change to the palette hexes. **Allowed:** a per-renderer grade (starter color, `backlight_k`) set by the quality-tier switch, as long as both renderers hit the same rows.

**c. Glossy domed skin.**
- Cap: the `ROUGHNESS` above, `SPECULAR` 0.5, and `CLEARCOAT = sheen * mix(0.25, 0.6, top_w) * (1.0 - dryness)` with `CLEARCOAT_ROUGHNESS` 0.08. Where a renderer has no clearcoat, drop it and lower the cap `ROUGHNESS` by 0.06.
- Per-pixel cap normal from the displaced height (the spike's central differences are right), including lumps.
- The dome reads when, at the preview pose, `at_peak` shows a soft key highlight on the front-left of the cap, the far edge of the cap at least 6 value points darker than its center, and a convex silhouette. All three come from gloss and normals, not from more displacement. Keep `DOME_MAX_M` (§5).
- The side behind the glass touches the glass, so it gets little specular of its own. Its gloss lives in the pockets.

**d. Hooch:** as in §5. Its `ROUGHNESS` is 0.04, with no backlight.

**e. Liner residue** (`M_Starter_Liner`, the mapping in §16.3):

```glsl
vec4  ml    = texture(liner_mask, uv_liner);
float age   = clamp(max(surface_dryness, 1.4 * (peak_line - rise) / max(peak_line, 0.01) - 0.1), 0.0, 1.0);
float thr   = 1.0 - streak_amount;
float vis   = smoothstep(thr - 0.02, thr + 0.02, ml.r)
            * smoothstep(0.35 * age, 0.35 * age + 0.04, ml.a);
float above = smoothstep(u_level + 0.0003, u_level + 0.0018, v_pos.y);   // never over the paste
float thick = clamp((ml.r - thr) / 0.5, 0.0, 1.0);
ALPHA     = vis * above * (0.30 + 0.62 * thick) * (1.0 - 0.25 * age) * step(0.001, streak_amount);
ALBEDO    = mix(starter_color, dried_color, age);    // #E2D9C8: dried film is paler, never darker
ROUGHNESS = mix(0.22, 0.8, age);
```

`age` is derived, with no new field (§5 "residue aging"). It gives about 0.15 for `collapsing`, 0.55 for `hungry` and 0.85 for `unhealthy`. Keep the §4 alpha scissor, dithering only across the 1 px edge. The liner sits 0.35 mm outside the paste, so `above` is what keeps residue off the paste.

**Old residue must never read as dirt or mold.** It thins into soft pale patches (the D channel was regenerated for this). It never cracks into grit, and nothing dark or green shows through its gaps. Use the §6 `streak_amount` targets (`hungry` 0.5, `unhealthy` 0.6): a mapper value of 0.8 at `unhealthy` covers too much glass.

**f. Tier A vs Tier B:** the same masks, albedo, cavity light, `BACKLIGHT` and gloss. Tier B adds only the optional pocket normal tilt and the crater lip. Cost: 5 texture fetches on the starter (side 3, cap 2), 1 on the liner.

### 16.6 Sign-off: the rows each part must hit, in both renderers

Measure as in §3: 31 px patch means, sRGB 8-bit, HSV. Captures at the §7 pose and the §16.2 close-ups, for Mobile Tier B, Mobile Tier A and Compatibility Tier A. "Pockets" use the §16.1 split. Reference values are in brackets.

| Part | Capture | Row | Target [reference] |
|---|---|---|---|
| Paste, lit | Pose (290, 850), every state | §3 rows 1 and 3 | V 81 to 93%, S 8 to 16%, hue 30 to 40, max channel 0.92 or less [`#DACFBF`, V 85%, S 12%] |
| Paste, shadow side | Pose (450, 830) | §3 row 2 | V 50 to 62%, S 45% or less [`#816B4C`, V 51%, S 41%] |
| Bubble pockets | Side close-up, `active` and `at_peak` | R7 (new) | Pocket mean V 66 to 76%, S 18 to 30%, hue 30 to 40. Darkest 5% V 58% or more [V 71 to 73%, S 20 to 24%; darkest V 63%] |
| Pocket share | Side close-up | R8 (new) | `active` 8 to 16% of paste pixels, `at_peak` 12 to 22% [12%, 17%]. Bubbles irregular and clustered, not a grid of round holes |
| Cap | Top close-up, cap center | R9 (new) | V 84 to 92%, S 7 to 14% [`#E9E1D5`, V 91%, S 9%] |
| Hooch from above | Top close-up, `hungry` | R10 (new) | V 55 to 70%, S 25 to 40%, hue 30 to 40 [`#A28B69`, V 64%, S 35%] |
| Residue | Side close-up, `collapsing`, glass above the surface | R11 (new) | Cream to near-white, S 15% or less [20th to 80th percentile `#D4CAB9` to `#EAE5DE`]. A lacy film with a ring at the top, not a hard ragged band |
| `unhealthy` hooch | Top close-up, cap center | R12 (new) | Dark and dull: V 46 to 60%, S 30 to 45%, hue 30 to 40 [`#877152`, V 53%, S 39%] |
| Old residue | Side close-ups of `hungry` and `unhealthy`, glass above the surface | R13 (new) | Pale patches, no grit. 0.2% or less dark specks (hue 70 to 200, S over 12%, V under 60%) [0.00%] |
| Everywhere | Every capture | §2.3 | Nothing under hue 25 at S over 50% (orange is reserved for mold) |

I sign off when every row passes in all three captures and the board's tells (§16.2) read side by side. The director then shows the user, as D-037 requires.

**Final, 2026-11-26** (T2 04d5d07): **the starter look is signed off on all three renderers** (Mobile Tier B, Mobile Tier A, Compatibility Tier A). The director shows the user next, as D-037 requires.
- Compatibility `unhealthy` hooch now reads `#8F7A66` (V 56%, S 29%, hue 29), the same taupe as Mobile's `#927D65`. I grant R12 a 1-point tolerance, so S 28% or more and hue 28 to 40 pass. That is far from the §2.3 orange rule (hue under 25 at S over 50%). R10 is unchanged at V 59%.
- Compatibility glass `edge_absorb` 0.35: the walls no longer read smoky in the pose.
- Still open, not blocking: the `bubbles` inspection camera height (Phase 3), and the backdrop past ±15 degrees of yaw (§15).

**Re-check, 2026-11-26** (T2 c76af37, all three fixes and the kitchen set; 154 of 156 rows pass, plus the integrated `hungry` and `unhealthy` captures).

| Renderer | Verdict |
|---|---|
| Mobile Tier B | **Signed off** |
| Mobile Tier A | **Signed off** |
| Compatibility Tier A | Not yet at this re-check; signed off at Final, above |

- **Compatibility fix, dark hooch** (R12). The `unhealthy` cap reads `#645546` (V 39%) against V 46 to 60%; Mobile reads `#927D65` (V 57%).
  - Lift only the dark end, so `hungry` and `dormant` (R10, V 59% now) don't move.
  - For example, in the hooch grade, scale by `mix(hooch_value, hooch_value * 1.45, dullness)` on Compatibility.
  - Target: R12 V 46 to 60% with R10 still 55 to 70%.
- **Tolerances I'm granting** (the intent of each row holds):
  - R7 pocket saturation passes at 17% or more (Mobile A `active` 17%; reference 20 to 24%).
  - R7 darkest 5% passes at 55% or more on Compatibility (`active` 56%): Filmic shows a little more pocket contrast than AgX, and the spike's 46% was the failure case.
- **Pointed cap: accepted, not a blocker.** It shows only in the bubbles close-up, where the camera sits below the rim of a tall starter and sees the dome edge-on. It's gone in the pose and the surface view. Phase 3 follow-up for ux-designer and T2: keep the `bubbles` inspection camera at or above the rim height. If it still reads pointed there, art revisits the §5 dome profile.
- **Residue and `unhealthy`: fixed.** In the integrated captures, `hungry` shows a clean, pale ring, and `unhealthy` shows dark, dull hooch with clean glass, no grit and no specks of any color. Nothing reads as mold.
- **Kitchen set: approved.** The wall reads soft-focus on all three renderers, and the lid grain shows in the integrated captures. The Compatibility lid passes with T2's 0.8 saturation grade.
- **Minor, not blocking:** on Compatibility the glass walls are darker than the board's (darkest 5% V 22% against 34%) and read a little smoky. Lower `edge_absorb` there, from 0.5 toward 0.35.
- **Compatibility glass highlight: fixed.** `spec_strength` 1.5 plus `reflection_strength` 0.35 on Compatibility; the stripe was the sky's bright window reflection. Clipped pixels are now 0.11% in the side close-up and 0.01% in the pose. Mobile stays at 5.0 and 1.0.

**Review, 2026-11-26** (T2 work merged in 6aa85c1, `captures/view/`, 99 frames; 153 of 156 rows pass). **Not signed off yet on any renderer.** Bubbles, pockets, cap color, hooch and residue match the board on all three captures.

| Renderer | Verdict | Fixes before re-check |
|---|---|---|
| Mobile Tier B | Not yet | Fixes 1 and 3 |
| Mobile Tier A | Not yet | Fixes 1 and 3. Its R7 pocket S of 17.95% counts as a pass (rounding) |
| Compatibility Tier A | Not yet | Fixes 1, 2 and 3, then re-measure R7 and R8 on `active` |

- **Fix 1, pointed cap** (`src/view/shaders/starter_common.gdshaderinc`, `cap_offset()`). The cap term in `starter.gdshader` is correct (`1 - UV2.x²`). The point comes from the lump term:
  - `fbm3` spans about 0 to 1, which is wider than the Blender noise the board uses, and a lump near the center shows as a corner at grazing angles. A Blender render without depth of field confirms the board's arc stays round at the same height.
  - Change it to `float lump = lumps * LUMPS_MAX_M * (fbm3(xz * 70.0) - 0.5) * 0.5 * smoothstep(0.0, 0.3, length(xz) / starter_r);`.
  - Target: in the `at_peak` §16.2 side close-up, the cap's top edge is a smooth arc with no corner. To confirm the cause first, capture once with `lumps` = 0.
- **Fix 2, clipped glass stripe on Compatibility** (`glass_common.gdshaderinc`, `spec_strength`, now 5.0 on both renderers). Make it a `ViewLook` field. Set it to about 1.5 for Compatibility, where Filmic clips what AgX rolls off, and keep 5.0 on Mobile.
  - Target: under 0.5% of pixels at max channel 0.99 or above in the `at_peak` side close-up (now 11.5%), and under 0.1% in the pose (now 1.3%; the board has 0.07%).
- **Fix 3, old residue on `hungry` and `unhealthy`** (from the integrated capture `captures/integrated/mobile_unhealthy_day.png`).
  - The residue reads as dark, gritty and mottled, with olive specks along the band line. It's not mold: `mold` is 0 outside `moldy`, and the specks measure hue about 80, not the mold core's 150 to 190.
  - Cause: my old drying channel cracked residue into 2 to 3 mm cells. At game distance that reads as grit, and the gaps showed dark hooch and the sage wall.
  - Art has fixed the mask: reimport `starter_liner_streaks.png`.
  - In `liner.gdshader`: use keep `0.35 * age`, a pale dried color (§16.5e), and the §6 `streak_amount` (0.5 `hungry`, 0.6 `unhealthy`).
  - Targets: rows R12 and R13, and `ref_unhealthy_*.png`.
- **Minor, not blocking:** from the top view, the glass walls read gray. Lower `reflection_strength` on the inner pass, or lighten what the sky shows below the horizon.
- **Rulings on T2's deviations:**
  - **Shadow maps off on both renderers, with the counter shader drawing the drop shadow: accepted.** The drop shadow must follow the key direction. The lid shadow offset is a known gap to fix.
  - **Masks VRAM Uncompressed: accepted** (§16.3).
  - **Directional rim light: accepted** (§3).
  - **Home yaw:** reference captures and sign-off stay at yaw 0 (§7). The in-game home pose may use ux-designer's slight 3/4 angle. I propose -12 degrees, which moves the camera toward the key side so more of the lit cream faces the player. The baked backdrop card covers about ±15 degrees of yaw. Past that, the kitchen sky shows (§10).
  - **Also accepted:** key light direction and color (§3), backlight_k 0.15 instead of 0.35, Filmic plus a grade on Compatibility, band `#7A9271` (§2.1), pale dried residue.

## 17. Kitchen set textures (for T2)

Generator: `/Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/bake_kitchen_set.py` (seeded). It also writes `art/previews/kitchen_set_check.png`: the §7 pose at `at_peak` with these textures, the kitchen wall (§18) unshaded, no depth of field, which is how Godot draws it on a phone.

The card texture below was deleted with `Backdrop_placeholder` in Phase 3 (§18.5). Its row and item 1 stay as the record of the Phase 2 switch.

| File | Size | Format | What it is | Import |
|---|---|---|---|---|
| `assets/textures/kitchen_backdrop.png` (deleted) | 1024 x 512 | RGB, color (`source_color`) | The sage zellige wall under the afternoon lights. It is stored as scene-linear radiance with the sRGB curve and no tonemap, blurred by the §7 lens (sigma 8 mm on the wall, from a 21 mm circle of confusion) | VRAM Compressed, mipmaps off (it is always magnified). About 0.5 MB |
| `assets/textures/counter_oak_detail.png` | 512 x 512 | Gray, data | Butcher-block strips (9 per tile, about 40 mm), latewood lines, pores, glue lines, a few end joints. Tiles; strips run along u. Tile = 0.36 m | Mipmaps on. 0.35 MB |
| `assets/textures/lid_oak_detail.png` | 256 x 256 | Gray, data | Oak growth rings (26 per tile) with one cathedral arch, plus pores. Tiles; grain runs along u. Tile = 64 mm | Mipmaps on. 0.09 MB |

**Check render against the original preview** (31 px patches, §3 rows):

| Patch | Original preview | Check render with these textures |
|---|---|---|
| Tile wall (360, 150) | `#A7A183` | `#A49F80` (H 52, S 22%, V 64%) |
| Counter (600, 1150) | `#E3D7C9` | `#E6D9CC` (S 11%) |
| Lid top (330, 350) | `#C9AE91` | `#CEB498` (S 26%) |

**What T2 changes.** Node names and UVs stay as in §12. Only the three materials change.

1. **`Backdrop_placeholder`, `M_Backdrop` slot, `backdrop.gdshader`.**
   - Replace the procedural tiles and the `shade` falloff with the image. The light is baked, so drop the falloff.
   - The card's UV0 maps the image 1:1, and row 0 of the PNG is the top of the wall.
   - Keep `unshaded` and `tod_tint`.
   - Start `ViewLook.backdrop_energy` at 1.0 and tune each renderer to the §3 tile row. Cycles with the texture as emission strength 1.0 under AgX gives `#A49F80`.
   ```glsl
   uniform sampler2D wall_tex : source_color, filter_linear, repeat_disable;
   ALBEDO = texture(wall_tex, UV).rgb * tod_tint * energy;
   ```
2. **`Counter`, `M_Counter_Wood`, `counter.gdshader`.**
   - Replace the plank function with the map, and keep the measured `oak_light` and `oak_dark`, the contact shadow and the drop shadow.
   - The strips run left to right along world x.
   ```glsl
   uniform sampler2D oak_detail : filter_linear_mipmap, repeat_enable;
   float d = texture(oak_detail, v_world.xz / 0.36).r;
   vec3 oak = mix(oak_dark, oak_light, d);
   ROUGHNESS = mix(0.62, 0.42, d);
   ```
3. **`Jar_Lid_Loose`, `M_Lid_Wood`, `lid_wood.gdshader`.**
   - Triplanar in object space, so the grain runs around the side (horizontal rings) and shows the cathedral arch on top.
   - Pass the object-space `VERTEX` and `NORMAL` as varyings.
   ```glsl
   uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
   vec3 w = pow(abs(v_nrm), vec3(4.0));
   w /= w.x + w.y + w.z;
   float d = texture(grain, v_pos.zy / 0.064).r * w.x    // sides facing +-X
           + texture(grain, v_pos.xz / 0.064).r * w.y    // top
           + texture(grain, v_pos.xy / 0.064).r * w.z;   // sides facing +-Z
   vec3 oak = mix(oak_dark, oak_light, d);
   ROUGHNESS = mix(0.6, 0.4, d);
   ```

Total texture memory for the set is about 0.95 MB, inside the §13 budget. Time of day stays a tint on the wall (§3): the bake is the afternoon preset.

**Phase 3:** the wall moves to `Kitchen_Wall` and `kitchen_wall.png` (§18). Same encoding, same blur at the back, same shader body plus a night path. `kitchen_backdrop.png` and `bake_backdrop()` were removed after T2's switch (§18.5). The counter and lid maps don't change.

## 18. Kitchen wall (Phase 3, for T2; wrapped to ±82 degrees in Phase 5, D-078)

Generator: `/Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/bake_kitchen_wall.py`. It takes about 75 s on an M4 and is seeded. Add `-- --coverage-only` to run only the camera checks (about 25 s, exit 1 on any miss), and `--fine` for the finer jar band sweep (about 95 s). Verify the GLB: `python3 -I art/blender/scripts/verify_glb.py assets/3d/kitchen_wall.glb`. The `window_sill` atlas (§19.2) shares the layout: after any wall change, rebake it with `build_places.py -- --window-only` (about 75 s, keeps the box and `places.glb`).

Previews:
- `art/previews/kitchen_wall_check.png`: six in-game frames with an unshaded wall and no depth of field. Top row: yaw -70, 0 and +70 degrees at pitch 15. Bottom row: yaw 0 at pitch -5, yaw -70 at pitch 35, and yaw +70 at pitch -5 zoomed to 2.2x. The jar is `at_peak`, at a 0.68 m home distance.
- `art/previews/kitchen_wall_bands_check.png` (D-078): six whole-screen frames in the shortest jar band, 160 pt on an iPhone 17 Pro Max, framed as `OrbitCamera` frames it (1.50 m, frustum 1.66x wider, shifted 0.343 of the screen). Top row: yaw -70 and +70 at pitch 35, yaw -70 at pitch -5. Bottom row: yaw +70 at pitch -5, then the rubber-band corners (-78, 40) and (+78, -10) with the pinch held past 1x. Rays that leave the set render magenta, and the sheet is drawn as a light panel. Back faces are culled, as in Godot.

### 18.1 Shape, and why

| Part | Geometry (Godot meters, jar axis at x = z = 0, counter top at y = 0) |
|---|---|
| Arc | An arc of a circle. Center (0, ·, 0.65), radius 1.10, ±67.0 degrees, so its ends sit at x ±1.012, z 0.22. Height y -0.02 to 0.807. Its back is at z = -0.45, where the card was |
| Side returns (D-078) | The same circle carried on from ±67.0 to ±82.0 degrees: x ±1.012 to ±1.089, z 0.22 to 0.497, so they come 0.26 m forward of the counter's front edge. They run from the wall top down to y -1.10. Tiles above the counter line (y -0.02), the cabinet's paint below it |
| Cabinet front | A plane at z 0.22, from y -0.03 down to -1.10 (Phase 3: -0.45), x ±1.012. It closes the space under the counter's front edge, which pitch -5 shows. Greige painted doors, 0.60 m wide and centered on the jar, with a drawer line 0.15 m down. Baked in the overhang's shade |
| Under the doors | On the cabinet front and the side returns alike: the doors end at y -0.80, a recessed toe kick (the paint at 35%) runs to -0.90, where a real counter meets the floor, and the floor's tone `#7A6450` fills the rest down to -1.10. Only the far framings and the rubber bands see this |
| Counter (`jar_v0.glb`) | Widened from 0.90 to 2.20 m (x ±1.10) so it runs under the wall's ends. Same node, top, front edge, bevel and 32 tris. Unchanged by D-078 |

- **Why a curve.** A flat wall that works at yaw 70 would have to be about 3 m wide at grazing angles, and so would the counter. The curve keeps the wall 0.45 to 1.05 m behind the jar, so the texel density and the blur stay even. It reads like a soft photo-studio sweep, which fits the §1 product-photo mood.
- **Why D-078 wraps it further.** With a sheet open, the jar band can be as short as 160 pt (D-062). `OrbitCamera` then frames the jar from 1.5 m with a frustum up to 1.66x wider, so at yaw ±70 the camera sees past the arc's ends and under the counter. On the Phase 3 wall that missed 846 rays within the limits (fine sweep, below). The side returns close the sides and the lower cabinet closes the space under the counter. The top rose 7 mm, to 0.807 m, for one pose: a held pinch at the far corner of the rubber bands sees the wall up to 0.8006 m.
- **Yaw 0 is unchanged.** Rows 4 to 451 and 456 to 515 of the new atlas hold the Phase 3 atlas's rows 0 to 447 and 452 to 511 on the same texel grid over the surface. Rebaked and compared texel by texel against the Phase 3 files:

  | Island | Mean difference | Largest | Note |
  |---|---|---|---|
  | Arc, day | 0.23/255 | 9/255 (0.05% of channels over 2) | Noise, plus the arc's ends now blur into the returns instead of an edge |
  | Cabinet, day | 0.92/255, darker | 9/255 | The upper side returns shade it slightly. The low returns are left out of its bake, which would have darkened its ends by 4.7 levels |
  | Arc, night map | 0.19/255 | 2/255 | |
  | Cabinet, night map | 0 | 0 | |
  | `window_sill` arc and apron (§19.2) | 0.23 and 0.52/255 | Night map 1/255 | |

  The home-distance check sheet matches the Phase 3 sheet within 2 levels wherever it shows only the wall; the larger differences are Cycles noise in the glass. The Cycles check at the §7 pose reads the tile row (360, 150) at `#A09C7D` (H 54, S 22%, V 63%), against the card's `#A49F80` (H 52, S 22%, V 64%). Phase 3 read `#A09D7D`. The §18.3 night values hold.
- **Light around the orbit.** The bake uses the same §3 look-dev lights as the card. The window side (left, seen from yaw +70) is a deeper sage, about V 30%. The far side (seen from yaw -70) is lit, about V 65%. That is the natural falloff from a window on the left. It stays sage (hue 52 to 58) and never goes gray. The side returns' tiles get about half the arc's light (mean linear radiance 0.08 against 0.17). Their low parts, like the cabinet, take only the room light, at the cabinet's level.
- **Coverage, checked by the script.** A numpy ray cast takes the nearest front face each ray meets: the counter top, front edge and ends, the cabinet front, the arc and the side returns. Back faces are culled, as in Godot, so the wall counts where a ray leaves the circle. The camera is held 20 mm above the counter top, as `OrbitCamera` holds it (D-049). There are two sweeps:
  - **Jar band sweep (D-078).** It reads the rig's constants from `src/view/orbit_camera.gd`, so it follows the real camera. On four screens (iPhone SE, 17e, 17 Pro and 17 Pro Max) it frames the jar as `set_jar_region()` does: the default framing (the region between the HUD plate and the action bar, at 100% and 150% text, with every ray on screen counted) and every jar band a sheet leaves, from 160 pt to the tallest in 24 pt steps (rays from the screen top down to the sheet). Each framing runs every pose the rig can hold: yaw ±78 (the limit plus the band), pitch -10 to +40, six zooms (the held pinch past 1x and past 2.2x included), and every focus preset (`bubbles`, mold, `surface` and height at three starter heights, top, the development orbit and still, home). The mold close-up is swept from 38 degrees down to 10, 1 degree at a time, which covers D-079's lower look past the lid (§16.2). The script reads `MOLD_PITCH` and `MOLD_PITCH_MIN` when the camera has them.
  - **General sweep** (the Phase 3 check, kept for comparison): yaw ±78, pitch -10 to +40, distance 0.25 to 0.92 m, three aspect ratios, no sheet or a sheet over 20 to 60% of the screen, and the focus presets. It skips rays under the HUD plate (top 17%), the action bar (bottom 12.5%) or a sheet.

  | Sweep | Rays | Phase 3 wall: misses within the limits / in the rubber bands | D-078 wall |
  |---|---|---|---|
  | Jar bands | 239.7 M | 564 / 67,648 | **0 / 0** |
  | Jar bands, `--fine` (yaw 1.5, pitch 1.25 degrees) | 1.20 G | 846 / 275,702 | **0 / 0** |
  | Default framing | 31.4 M | 0 / 2 | **0 / 0** |
  | Default framing, `--fine` | 157.0 M | 0 / 4 | **0 / 0** |
  | General sweep | 18.1 M | 0 / 28 | 0 / 4 |

  - What the camera sees now: the widest wall angle is 70.8 degrees within the limits and 81.8 in the rubber bands (the returns end at 82.0). The highest point is 0.801 m (the top is 0.807), the lowest -1.056 m (the foot is -1.10). The camera is outside the circle in 33,373 of the 614,697 band poses, always near a side return, which culling makes see-through.
  - The general sweep's 4 remaining rays leave under the side returns' foot. They come from a 0.92 m camera with a sheet over 20% of the screen, which the rig never builds: with that sheet it frames the jar from 0.55 to 0.58 m, and at most 0.63 m with the pinch held. Phase 3's figure of 7,932 used the older cast without the D-049 clearance.
  - The bands check image agrees: 0 magenta pixels above the sheet in all six frames, and 115,292 under it, which shows the count can see them.

### 18.2 Contract (names are the interface)

| Item | Value |
|---|---|
| File | `assets/3d/kitchen_wall.glb`, 10.4 KB. Instance it with the same transform as `jar_v0.glb` (identity): both share the origin |
| Node | `Kitchen_Wall`. Origin (0, 0, 0), the jar axis on the counter top. Identity transform, 237 verts, 272 tris (Phase 3: 144) |
| Surface | One surface, so one draw call. Material slot `M_Kitchen_Wall` is a placeholder: put the backdrop shader on it as `material_override`, with `cast_shadow` off, as on the card |
| Normals | Toward the camera side: the arc and the side returns face the circle center, the cabinet faces +z. Keep the default back-face culling: in the far jar band framings (D-078) the camera can leave the circle beside a side return, and culling makes that near return see-through, as the §18.1 check assumes |
| UV0 | The atlas, 1024 x 640, v = row / 640 (row 0 is the top, as on the card). u runs left to right as seen from the front. **Arc:** u = angle, -67 to +67 degrees; rows 0 (y 0.807) to 452 (y -0.02), so v 0 to 0.70625; row 4 is y 0.80. **Cabinet:** u = x, -1.012 to +1.012; rows 456 (y -0.03) to 516 (y -0.45) to 552 (y -1.10), so v 0.7125, 0.80625 and 0.8625, one island with two row densities. **Side returns,** on their side: the rows run across the return from its seam with the arc (left 556 to 592, right 596 to 632), and u runs down it from the wall top (0) to the foot (1). Rows 452 to 455, 552 to 555, 592 to 595 and 632 to 639 are edge padding. Every island starts on a multiple of 4 rows, so no VRAM block mixes two islands |
| Extras | `wall_center_z_m` 0.65, `wall_radius_m` 1.1, `wall_end_deg` 82.0 (the side returns' ends), `arc_end_deg` 66.989, `wall_top_m` 0.80732, `wall_foot_m` -1.1, `arc_foot_m` -0.02, `cabinet_z_m` 0.22, `texture`, `atlas_px` [1024, 640]. No game code reads them |
| Attaches to the counter | The wall's foot runs 20 mm into the counter slab and the cabinet top 5 mm, so no gap shows at any pose. The counter reaches 88 mm past the arc's ends on each side. The side returns meet the arc and the cabinet front on shared edges, at the same vertex positions, so no crack shows at the corners |

| Texture | Size | What it is | Import (T2) |
|---|---|---|---|
| `assets/textures/kitchen_wall.png` | 1024 x 640 RGB, 281 KB | The day wall, side returns and cabinet front: scene-linear radiance with the sRGB curve, no tonemap, pre-blurred. Same encoding as the card (§17) | VRAM Compressed, mipmaps off, as the card had. About 0.63 MB with ASTC 4x4, 0.31 MB with ETC2 |
| `assets/textures/kitchen_wall_night.png` | 512 x 320 gray, 30 KB | Data, not color. The night lamp's light alone, in the same atlas layout, normalized to 1 at the brightest arc texel and stored as its square root | VRAM Compressed or Lossless, mipmaps off. 0.16 MB or less |

- **Why 1024 x 640 is enough.** The texels are 2.5 mm along the arc and 1.8 mm up the wall. On the side returns they are 8 mm across and 1.9 mm down, and on the cabinet below y -0.45 (plain paint) 18 mm per row. The bake is blurred with sigma 8 mm at the back, growing to 17.9 mm at the arc's ends and 20.6 mm at the returns' ends, so nothing finer than about 20 mm survives. 2.5 mm texels hold that about 3x over, 8 mm texels about 2.5x over the returns' 20 mm blur.
- **The side returns are blurred whole.** Each return is assembled at full height before the blur (the lit tiles over its low, room-lit part, plus 70 mm of the arc past its seam), so the tile line on it stays soft and the seam with the arc matches.
- **Zoom.** At 2.2x zoom one texel covers about 14 screen pixels on a 3x phone. The content is smooth, so bilinear filtering is fine. If block artifacts show at 2.2x on ETC2, import as Lossless (2 MB) rather than adding pixels.
- **Blur.** The blur grows with the distance behind the jar: sigma = 8 mm x (0.58 + d - 0.556) / 0.474, where d is the jar-to-wall distance. This is the preview lens's object-space circle of confusion, so the far sides read softer, as a real lens would show them.

### 18.3 Shader: `backdrop.gdshader`, extended

```glsl
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D wall_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D night_tex : filter_linear, repeat_disable;      // data, not color
uniform vec3 tod_tint : source_color = vec3(1.0);
uniform float energy = 1.0;                                     // ViewLook.backdrop_energy
uniform float night = 0.0;                                      // the shared night factor (D-043)
uniform vec3 lamp_color : source_color = vec3(1.0, 0.843, 0.659);     // #FFD7A8
uniform vec3 night_floor : source_color = vec3(0.102, 0.075, 0.063);  // #1A1310
uniform float night_gain = 0.5;
uniform float night_keep_hue = 0.5;

void fragment() {
	vec3 day = texture(wall_tex, UV).rgb;
	float m = texture(night_tex, UV).r;
	float l = max(dot(day, vec3(0.2126, 0.7152, 0.0722)), 1e-4);
	vec3 hue = mix(vec3(1.0), day / l, night_keep_hue);         // keep some sage under the warm lamp
	vec3 lamp = hue * lamp_color * (m * m) * night_gain + night_floor;
	ALBEDO = mix(day * tod_tint, lamp, night) * energy;
}
```

| Input | Mobile | Compatibility |
|---|---|---|
| `energy` (`ViewLook.backdrop_energy`) | 1.0, as the card | 1.0, as the card |
| `tod_tint` | White. Kept as the hook for location tints such as `fridge` (§3) | Same |
| `night`, `lamp_color`, `night_floor`, `night_gain`, `night_keep_hue` | Start values above. Set the colors from `ViewLook` as `Color("#FFD7A8")` and `Color("#1A1310")`, and confirm one value in a capture | Same start values. Re-measure N3 and N4 (§18.6) |

Re-measure the §3 tile row on both renderers after the switch. It must hold hue 45 to 70.

What the night path gives at n = 1 (a numpy run of this formula on the baked textures, before the tonemap):

| Where | Value |
|---|---|
| Lamp pool behind the jar | `#746143` (H 37, S 42%, V 45%) |
| Wall foot behind the jar | `#68563B` (V 41%) |
| Wall top above the lamp | `#211913` (V 13%) |
| Wall ends | `#271E17` (V 15%) |
| Cabinet front | `#1A1310` (V 10%) |

All of these pass §2.3.

### 18.4 How to check it in Godot

1. **Orbit captures.**
   - The scrubber's capture views are `pose`, `side` and `top`, all at yaw 0. T2 adds an orbit view, for example `--views=orbit --orbits=-70:15:1,0:15:1,70:15:1,0:-5:1,-70:35:1,70:-5:2.2` (yaw:pitch:zoom), using `OrbitCamera.set_pose()` and the real home distance.
   - Those six poses are the preview sheet, so compare frame by frame.
2. **No sky check.**
   - Set the `kitchen_sky` colors to pure magenta for one run.
   - Capture yaw -70, -35, 0, +35 and +70, each at pitch -5, 15 and 35, at zoom 1.0 and 2.2: 30 frames.
   - Count the magenta pixels between the HUD plate and the action bar. Pass: 0 in every frame. qa-engineer could turn this into a test.
3. **Look.**
   - At yaw 0 the wall matches the §3 tile row.
   - At yaw +70 the wall behind the jar is a deeper sage, and at yaw -70 it is lighter.
   - The wall's foot meets the counter with no gap or bright line at any yaw.
   - At pitch -5 the cabinet front shows as a soft, dark band under the counter edge.
4. **Jar band sky check (D-078).**
   - On an iPhone 17 Pro Max layout, open a sheet that leaves the 160 pt band, with the `kitchen_sky` colors magenta.
   - Capture the six `kitchen_wall_bands_check.png` poses: yaw ±70 at pitch 35 and -5, then hold the drag at (-78, 40) and (+78, -10) with the pinch held past 1x.
   - Count the magenta pixels from the screen top down to the sheet's top edge. Pass: 0 in every frame. Compare the frames with the sheet. The near side return must not show: the camera is outside it, and back-face culling hides it.

### 18.5 What to delete

| When | Who | What | Status |
|---|---|---|---|
| First | T2 | Reimport `jar_v0.glb` (wider Counter). Load `kitchen_wall.glb`, bind `Kitchen_Wall` and put the backdrop material on it. Hide `Backdrop_placeholder` (`visible = false`): it sits on the same back plane and would z-fight | Done |
| After T2's switch lands | art-director | Remove `Backdrop_placeholder` from `build_jar.py`, `jar_v0.glb` and `verify_glb.py`. Delete `kitchen_backdrop.png` and `bake_backdrop()` in `bake_kitchen_set.py`. Blender previews now show the curved wall (`Kitchen_Wall_preview`, render-only) | Done, lands in one merge with T2's row |
| In the same change | T2 | Drop `NODE_BACKDROP` and `Backdrop_placeholder` from `jar_geometry.gd`, delete `kitchen_backdrop.png.import`, and point `WALL_TEX` at `kitchen_wall.png` | Code done in dc5fb52. The `.import` file goes in the merge. Optional: the null-safe hide of the old card in `jar_view.gd` is then dead code |

`kitchen_sky` stays: it still drives ambient light and reflections. It just no longer shows behind the jar within the orbit limits.

### 18.6 Night look (signed off 2026-11-27)

Two looks on the one shared night factor n (D-043): day (the signed-off afternoon) at n = 0, and night at n = 1. Lerp every row by n. Exposure and tonemap never change: the darkness comes from the lights.

**Why the key stays on.** The lamp hangs behind the jar (z -0.26). It lights the paste's top and back and the counter around it, but hardly the face the player sees. The first plan faded the key to 15%, so T2 had to push the lamp to 3.5 to hold N1. That made the counter as bright as by day and clipped about 31% of the Compatibility frame at `at_peak`. It also backlit the bubble pockets, so they went dark. So the key now carries the jar, warmed to `#FFE6CC`, and the lamp adds only the warm pool and some top light. It reads as a lamp on in a dim kitchen.

Settings: the ruling started at key 45%, lamp about 1.0 and sky 30%. T2 tuned them per renderer to the rows below (`ViewLook`, T2's dc5fb52).

| Item | Day (n = 0) | Night, Mobile | Night, Compatibility |
|---|---|---|---|
| Key (DirectionalLight3D) | 60 degrees left, 50 degrees up, `#FFF6EE`, `key_energy` | Same direction, `#FFE6CC`, 55% of day | Same, 62% of day |
| Lamp (OmniLight3D) | Off | At (-0.10, 0.44, -0.26), just under the baked LED bar. `#FFE6CC`, range 1.2 m, attenuation 1.0, no shadow. Energy 1.0 | Same, energy 0.5 |
| Rim | `rim_energy` | 35% of day: the glass edge still reads | Same |
| Sky (ambient and reflections) | `sky_energy`, window on | 60% of day, `window_energy` 0 (the window is dark) | 80% of day, window 0 |
| Glass reflection | `glass_reflection` | 50% of day | Same |
| Night grades | None | Counter value x 0.75, pocket contrast (`pocket_k`, `pocket_tilt`) x 0.6, paste desaturation 0.3 | Counter x 0.9, pockets x 0.2, desaturation 0.5 |
| Counter drop shadow (`key_dir`) | Key direction | Toward the lamp from mid-jar: (-0.23, 0.77, -0.59). The lamp is the nearest light to the counter | Same |
| Wall | Day texture x `tod_tint` | The §18.3 night path | Same |
| HUD plate | `surface` | `surface_night` (T3, same n) | Same |

- **Why an omni light.** The lamp is only about 0.44 m from the middle of the jar. A point light gives the warm pool on the counter that matches the baked pool on the wall, with no counter shader work.
- **Fallback.** If the omni light costs too much on a phone, drop it and keep the key. Darken the counter away from the lamp in `counter.gdshader`:
  ```glsl
  vec2 d = v_world.xz - vec2(-0.10, -0.26);           // under the lamp
  float pool = 1.0 / pow(1.0 + dot(d, d) / (0.35 * 0.35), 2.0);
  ALBEDO *= mix(1.0, 0.25 + 1.5 * pool, night);      // about 0.8 at the jar, 0.27 at 1 m
  ```
- **Why `#FFE6CC` on the jar and `#FFD7A8` on the wall.** `#FFD7A8` times the cream paste comes out near 45% saturation, which drifts toward the reserved orange (§2.3). So the light that reaches the starter is `#FFE6CC`, and the wall and counter carry the warmth.
- **Why N1 allows S 27%.** Cream under a warm lamp reads warmer than by day. At hue 30 to 40, 27% is still cream-tan, far from the §2.3 line (hue under 25 at S over 50%).

**Night rows.** Measure at n = 1, `at_peak`, in the §7 pose capture, with 31 px patches as in §3 unless the row says otherwise. Measured values are from T2's dc5fb52:

| Row | Target | Mobile Tier B | Compatibility Tier A |
|---|---|---|---|
| N1 paste, lit (290, 850) | V 72 to 88%, S 27% or less, hue 30 to 40, max channel 0.92 or less | `#BCA991`, V 74%, S 23% | `#BEAD95`, V 75%, S 21% |
| N2 paste, shadow side (450, 830) | V 40% or more: night never hides the starter | V 55% | V 49% |
| N3 wall behind the jar (360, 150) | V 25 to 45%, hue 30 to 60, S 45% or less | V 42% | V 42% |
| N4 darkest wall in the yaw ±70 captures | V 8% or more, never pure black (about `#1A1310`). Wall pixels only, above the counter line | V 11% | V 10% |
| N5 everywhere | §2.3: nothing under hue 25 at S over 50% | Pass | Pass |
| N6 counter (600, 1150) and the whole frame | Counter V 55 to 75%, darker than the same renderer by day. Under 0.5% of the frame clipped | V 72% (day 86%), 0% clipped | V 61% (day 94%), 0.01% clipped |
| N7 bubble pockets, patch x 240 to 480, y 800 to 990 | Pocket mean V at least 0.68 x the paste's V (the patch's 80th percentile). Darkest 5% of pockets at V 35% or more. Skip the rubber band's pixels | 0.76, darkest V 42% | 0.71, darkest V 36% |

**Probe notes (fixed in dc5fb52).**
- N4 first scanned row y 260. At pitch 35 that row is all counter, so the "darkest wall" read the counter (`#F8EAD4`, V 97%) and passed without testing the wall. It now samples near the top of the frame, above the counter line at every pitch.
- N7 skips the sage rubber band where it crosses the patch, so the band never counts as a pocket.

**Sign-off.** Signed off 2026-11-27 on Mobile Tier B and Compatibility Tier A, at T2's dc5fb52 (merged in c214ac4). Still to come, not blocking: the Mobile Tier A night capture.

### 18.7 The `bubbles` inspection camera (the §16.6 follow-up)

**Agreed with ux-designer (ux-design §10), 2026-11-27.** Keep the camera a little above the starter's rim (where the cap meets the glass), at a fixed distance, and keep the whole cap inside the band the UI leaves free. Revised 2026-11-27 for ux-designer's condition: the peek sheet covers the bottom 42% and the HUD plate the top. That leaves a visible band of 215 pt (32%) on an iPhone SE, 195 pt (31%) on a 360 x 640 Android and 340 pt (36%) on an iPhone 17 Pro Max.

- **Today.** `focus_pose(&"bubbles")` aims at floor + 0.55 x `level_m`, the fed level of about 0.030 m. So the camera sits at y ≈ 0.037 whatever the rise. At `at_peak` the rim is at 0.077. The camera then frames the band and the jar base, below ux's "mid-height" (ux-design §10), and anything it sees of the cap is edge-on. That is what made the cap look pointed (§16.6).
- **Rule.**
  - Direction: yaw -28.0 degrees, pitch 4.4 degrees. This is the §16.2 board's offset direction.
  - Distance: 0.36 m, the same for every state. The glass fills about 70% of the screen width, as ux-design §10 asks.
  - Target: y_t = max(floor + 0.55 x `level_m` x `rise`, `starter_top_y` - 0.028). `starter_top_y` is the value the rig already gets from `JarGeometry.surface_top_m()`.
  - Frustum shift: put the target at the visible band's vertical center. T2 computes the band from the HUD plate's bottom and the sheet's top.
- **Why not pull back.** Keeping the target at mid-paste and pulling back until the cap fits the 31% band takes the camera to 0.53 m at `at_peak` and 0.88 m at maximum rise. The glass would then fill only 47% and 28% of the width.
  - Worse, the distance would change with the rise, so the bubbles would look smaller at peak than at `freshly_fed`. Bubble size is a state tell (§7), so the distance must stay fixed.
- **Result.** With the fixed distance, the target moves up only when the paste is tall:

  | State | Target, share of the paste height | Camera above the rim |
  |---|---|---|
  | `freshly_fed` | 0.55 | 14.1 mm |
  | `at_peak` | 0.74 | 9.7 mm |
  | Maximum rise (rise 3.0 at the 0.042 m level) | 0.87 | 11.7 mm |

  On the tightest band (31%), the cap's top stays within 85% of the band's upper half. The band shows about 67 mm of paste height.
- **Checked in Cycles** with the rule above, at 375 x 667 (iPhone SE, 1 px per pt), masked with the HUD plate and the sheet at 0.94 opacity:
  - `freshly_fed`: the whole paste and the rubber band are in the band.
  - `at_peak`: the upper paste and the whole domed cap, as a soft rounded top.
  - Maximum rise: the cap sits just under the band's top edge.
  - In all three, the bubbles read clearly through the glass.
  - The renders are not committed (D-045).
- **If the cap still reads pointed in Godot in this framing,** that is the §5 dome profile (art's follow-up), not the camera.
- **Wall coverage.** Covered: the check includes this pitch at close range.

## 19. Places: `window_sill` and `proofing_box` (Phase 4, for T2)

Generator: `/Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/build_places.py` (1.5 to 6.5 minutes on an M4, seeded; the first run of a session compiles Cycles kernels). Add `-- --check-only` for the ray checks alone (about 30 s, exit 1 on any blocked ray or wall miss), or `-- --preview-only` to re-render the sheet without baking. Verify: `python3 -I art/blender/scripts/verify_glb.py assets/3d/places.glb`.

Preview: `art/previews/places_check.png`, 726 x 786. Top row `window_sill`, bottom row `proofing_box`. Columns: yaw -70, home (-12), +70, all at pitch 15 and the 0.68 m home distance, then home at night. The jar is `at_peak`. Sets are drawn as Godot draws them: baked, unshaded, no depth of field, no shadow maps.

### 19.1 The rule: the jar never moves

Agreed with tech-architect, 2026-11-27.
- **The jar root stays exactly at the origin in every place.** The set changes around it. So the orbit, every focus preset, the wall's coverage (§18.1) and the §16 captures are the same in every place. `orbit_camera.gd` aims at world-space targets, and a moved jar would put every focus pose off.
- **The view reads `StarterSnapshot.location`.** It is set dressing, not starter, so it needs no VisualParams field and no new signal. `&""` or an unknown id falls back to `counter`.
- **Every place is a light preset (§19.5) plus a set:**

| `location` | Set | New files | Extra draw calls |
|---|---|---|---|
| `counter` | `Kitchen_Wall` with `kitchen_wall.png`, oak counter | none | 0 |
| `warm_spot` | As `counter` (light only, as designed in Phase 1) | none | 0 |
| `fridge` | As `counter`, glass `fog` 0.3 (light only) | none | 0 |
| `window_sill` | `Kitchen_Wall` with `place_window_sill.png` and its night map. The counter recolored as a painted sill | 2 textures | 0 |
| `proofing_box` | The `counter` set plus `Place_Proofing_Box` around the jar, and a contact shade on the counter | `places.glb`, 1 texture | 1 |

### 19.2 `window_sill`: the bay window

**What reads.** The jar stands on a deep painted sill in a curved bay of tall windows. Oatmeal linen cafe curtains, with the sage stripe near the hem, glow on the lower panes. Above the rod there is a soft garden and pale sky. The light is cooler and brighter, and the glass gets a stronger rim from the window. At night the panes go dark, a cool night sky, and the lamp warms the curtains and the sill.

**Why the wall, not new geometry.** The curved wall already holds over the whole orbit, so the bay is a second atlas on the same mesh: same UVs, same shader, same night path, 0 new draw calls. A window set close behind the jar would need its own side walls and its own coverage check. And at the home pose the frame is only about 0.3 m wide at the wall, so most of a near set would never show.

**Atlas.** Same layout as `kitchen_wall.png` (§18.2): rows 0 to 451 are the wall, 456 to 551 the area under the counter edge, 556 to 631 the side returns (D-078). Baked by the wall's own pipeline, `build_places.py -- --window-only`. In the wall's unrolled coordinates (s = meters along the arc from the back center, y = height above the counter top):

| Part | Where |
|---|---|
| Posts (painted `#ECE7DD`) | Every 0.42 m: s = ±0.21, ±0.63, ±1.05, 52 mm wide. A pane sits right behind the jar |
| Bottom rail | y up to 0.045 |
| Cafe curtain | y 0.052 (hem) to the rod at 0.168 to 0.176. Stripes at y 0.066 to 0.075 and 0.080 to 0.084. In B (§25.9.4) the stripes are muted cobalt `#4A6894` and the rod brass `#B89A52`. Phases 4 to 7 had both in sage `#8E9F86` |
| Garden and sky | Above the rod: soft foliage `#9AA887` to about y 0.40, pale sky `#DCE5EB` above |
| Transom | y 0.420 to 0.448 |
| Bay ends | Painted plaster `#E4DED2` past s = ±1.075 (seen only near yaw ±70), and on the side returns' upper part to s = ±1.574 |
| Under the counter edge | Painted boards, 90 mm wide, in B's cabinet paint `#ECE8E0` (`#E3DDD1` in Phases 4 to 7), in the counter's shade, also on the side returns' low part. Under y -0.80 the kitchen's toe kick band and floor tone (§18.1), here reading as a baseboard |

The day atlas is radiance, as `kitchen_wall.png`: the curtain and sky are light sources, the frames are lit paint. 1.1% of its texels are at 1.0 (the brightest curtain folds; 1.3% of the Phase 3 atlas, which had no side returns). On screen that stays under the clip line (row WS6).

**Shader.** `backdrop.gdshader` unchanged in its body. While the window is shown:
- `wall_tex` = `place_window_sill.png`, `night_tex` = `place_window_sill_night.png`.
- `night_floor` = `#15181C`, a cool night sky. The kitchen's warm `#1A1310` under the tonemapper pushed the dark panes into §2.3's reserved range in the preview (0.63% of the frame). With the cool floor: 0 pixels.

For the cross-fade, add a second set and a mix. Only during a change does it sample four textures:
```glsl
uniform sampler2D wall_tex_b : source_color, filter_linear, repeat_disable;
uniform sampler2D night_tex_b : filter_linear, repeat_disable;
uniform vec3 night_floor_b : source_color = vec3(0.102, 0.075, 0.063);
uniform float place_mix = 0.0;    // 0 shows set a, 1 set b; tween it, then swap b into a and reset
// in fragment(), compute `day`, `m`, `floor` from a and b and mix them by place_mix before the
// existing day/night formula. When place_mix is 0, skip the b fetches (a uniform branch).
```

**Counter as a painted sill.** `counter.gdshader`: `oak_light` `#D3CABB`, `oak_dark` `#C2B8A6`. The oak detail map stays and reads as faint grain under paint. Roughness, contact shadow and drop shadow are unchanged. Lerp the two colors during a change.

### 19.3 `proofing_box`: the open warm box

**What reads.** An insulated box, pale powder blue outside (`#9FB0C6`, direction B, §25.9.4; muted sage `#A6B59E` in Phases 4 to 7) and warm tan inside (`#CDBEA4`), stands on the counter around the jar. Its front door lies folded flat on the counter and its lid is propped open behind it, so every camera sees in. The jar stands on a warm-gray heat pad. The light is warm and enclosed, the rim is weak, and no window stripe shows in the glass.

**Size (Godot meters).** 600 x 222 x 210 mm outside (width, depth, height), walls 18 mm.
- Inner back face 140 mm behind the jar axis (98 mm behind the glass).
- The side walls' front edge is at z 0.064, 22 mm in front of the glass.
- The lid is hinged at the back top edge and open 100 degrees, leaning back.
- The door is 8 mm thick, lying from z 0.064 to 0.274.
- The floor is a 1.5 mm heat plate with the pad (300 x 165 mm, 12 mm corners) under the jar. The jar root stays at y = 0. The glass base sinks 1.5 mm into the plate, which never shows.
- **Why so wide.** At 580 mm the side wall's front inner corner grazed the jar's far edge at yaw ±70 when zoomed out (0.92 m), and a 12 mm door clipped the lowest paste at pitch -5. At 600 mm, with the front edge 6 mm further back and an 8 mm door, the ray check finds nothing in front of the jar.

**Contract (names are the interface).**

| Item | Value |
|---|---|
| File | `assets/3d/places.glb`, 19 KB. Instance it with the identity transform, like `jar_v0.glb` and `kitchen_wall.glb` |
| Node | `Place_Proofing_Box`. Origin (0, 0, 0), identity transform, 480 verts in the GLB, 444 tris |
| Surface | One surface, one draw call. `M_Proofing_Box` is a placeholder: put the box shader on it as `material_override`, `cast_shadow` off |
| UV0 | The atlas of `place_proofing_box.png` (512 x 512). Faces no camera can see (undersides, faces turned to the back) are removed, so every texel is used |
| Extras | `texture`, `inner_half_width_m` 0.282, `inner_back_z_m` -0.14, `front_z_m` 0.064, `wall_top_m` 0.21, `floor_top_m` 0.0015, `footprint_m` [x0, z0, x1, z1] = [-0.30, -0.158, 0.30, 0.274] (with the door), `night_mult` [0.27, 0.255, 0.24] |
| Checked by `verify_glb.py` | One node, identity, one surface, the material name, UVs in 0..1, no embedded image, nothing below the counter top, nothing above the floor within 55 mm of the jar axis, the floor at 2 mm or less, the box at 1,500 tris or less, and the heaviest visible set at 16k or less |

| Texture | Size | What it is | Import (T2) |
|---|---|---|---|
| `place_proofing_box.png` | 512 x 512 RGB, about 235 KB | The box's day radiance under the `proofing_box` preset, sRGB curve, no tonemap, island gutters filled. It carries the jar's soft shade on the pad (glass and lid only; the opaque starter baked a hard disk, so it casts none) | VRAM Compressed, mipmaps off (always magnified). 0.25 MB with ASTC 4x4 |

**Box shader (new, `box.gdshader`).**
```glsl
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D box_tex : source_color, filter_linear, repeat_disable;
uniform float energy = 1.0;                       // per renderer, tuned to row PB3
uniform float night = 0.0;                        // the shared night factor (D-043)
uniform vec3 night_mult = vec3(0.27, 0.255, 0.24); // places.glb extras; tune to row PB8
uniform float fade = 1.0;                         // place change: 0 gone, 1 shown

void fragment() {
	if (fade < 1.0) {                             // ordered dither, stays in the opaque pass
		ivec2 q = ivec2(FRAGCOORD.xy) % 4;
		float bayer = float((q.x * 2 + q.y * 3 + (q.x * q.y) % 2 * 5) % 16) / 16.0 + 0.03;
		if (fade <= bayer) discard;
	}
	ALBEDO = texture(box_tex, UV).rgb * mix(vec3(1.0), night_mult, night) * energy;
}
```
Use any 4 x 4 ordered dither T2 already has. The `discard` runs only during the 0.5 s fade: on a tile-based GPU, swap to a variant without it when `fade` is 1.

**Counter contact shade (`counter.gdshader`).** The box is unshaded and casts no shadow map, so the counter darkens around its foot:
```glsl
uniform float box_k = 0.0;     // 0 elsewhere, 1 in the proofing box (tween with the place)
uniform vec4 box_rect = vec4(-0.300, -0.158, 0.300, 0.274);   // extras footprint_m
float box_shade(vec2 xz) {
	vec2 c = (box_rect.xy + box_rect.zw) * 0.5;
	vec2 h = (box_rect.zw - box_rect.xy) * 0.5;
	float d = length(max(abs(xz - c) - h, 0.0));     // 0 under and at the box
	return mix(1.0, 0.55 + 0.45 * smoothstep(0.0, 0.035, d), box_k);
}
// ALBEDO *= box_shade(v_world.xz);
```
The jar's own drop shadow on the counter lies under the heat plate in this place. The bake carries its shade on the pad instead.

**Ray check (in the script, numpy).** Rays from the camera to the glass, from where the paste meets it (12 mm) to the highest possible paste (134 mm), on the half facing the camera, plus the paste top seen through the mouth. Every pose of the wall's coverage set (yaw -78 to +78, pitch -10 to +40, distance 0.25 to 0.92 m) and every focus preset (`surface` at 76 degrees, `mold`, `bubbles`, `height`, `top`) at the lowest, `at_peak` and highest starter.

| Result | Count |
|---|---|
| Rays | 1,525,716 from 9,971 poses |
| Starter and glass blocked within the limits (yaw ±70, pitch -5 to 35, zoom 1 to 2.2x, every preset) | **0** |
| Lid and upper glass blocked within the limits | 0 |
| Camera inside a box part | 0 |
| Blocked only past the limits, in the rubber bands | 18,124 (the side walls at yaw past ±70) |
| Skipped | 553 poses with the camera under the 20 mm counter clearance (D-049) |

The box sits inside the wall's circle, in front of the wall, so it can only add hits: the wall's own coverage (0 misses) holds. The script reruns that check too, and `window_sill` uses the same mesh.

### 19.4 Changing place

The jar lifts and sets down while the set cross-fades behind it (ux-design §13: "the jar animates to its new spot behind the sheet").

| Time | Jar | Set |
|---|---|---|
| 0 to 0.30 s | Lifts 18 mm, ease-out cubic | |
| 0.15 to 1.05 s | Holds, still breathing | Lights tween to the new preset (ease-in-out cubic). The wall's `place_mix`, the counter colors and `box_k` tween over 0.6 s from 0.15 s. The box `fade` goes 1 to 0 or 0 to 1 over 0.5 s. Glass `fog` follows (fridge) |
| 0.75 to 1.05 s | Sets down, ease-in cubic | |
| 1.05 to 1.30 s | Settles, a 1.5 mm spring bounce | |

- The lift is transient: the jar root is back at exactly (0, 0, 0) at 1.30 s. Approved by tech-architect (architecture §8.1), with these conditions for T2:
  - Snap the root to (0, 0, 0) at the end. Don't trust the tween's last value.
  - A second move during the lift retargets it. Offsets never stack.
  - Focus requests and `jar_region_changed` reframes wait for the lift to end (1.3 s at most).
  - Anything that sits on the jar is a child of the jar root (bubble pops already are). Smell wisps and flour dust live in world space under `World/Vfx`, so they must never run during a lift. Today a smell moment can't overlap a place change. Keep it that way.
- Reduce motion: no lift. A 0.4 s cross-fade.
- Sounds: a soft lift at 0 s and a set-down at 1.05 s (sound-designer).
- Two changes in a row: the second starts from the current blend.

### 19.5 Light presets (Godot)

Day values, relative to the signed-off `ViewLook` (§3, §18.6). **At night every place shares the signed-off night look:** each multiplier becomes `mix(place_value, 1.0, night)`, and each color `mix(place_color, the night color, night)`. So rows N1 to N7 (§18.6) hold in every place with no new tuning, and only the set tells places apart at night.

| Field | `counter` | `warm_spot` | `fridge` | `window_sill` | `proofing_box` |
|---|---|---|---|---|---|
| `key_color` | `#FFF6EE` | `#FFF0E2` (warmer) | `#EEF3F8` (§3) | `#FBF7F1` (a touch cooler) | `#FFF0E2` (warm) |
| `key_energy` x | 1.0 | 1.0 | 0.95 | 1.0 | 0.9 |
| `rim_energy` x, `rim_color` | 1.0, `#FFEEDD` | 1.0, `#FFEEDD` | 1.0, `#EEF3F8` | **1.6**, `#EEF3F8` (window backlight) | **0.4**, `#FFEEDD` (the back wall blocks it) |
| `sky_energy` x | 1.0 | 1.0 | 0.9 | 1.1 | 0.8 |
| Sky `top_color` | `#F3E8D8` | `#F3E8D8` | `#EAEDEF` | `#EFEEEA` | `#F5E6D2` |
| Sky `window_energy` x | 1.0 | 1.0 | 0.6 | 1.4 | **0.3** (no window stripe in the glass) |
| `glass_reflection` x | 1.0 | 1.0 | 1.0 | 1.0 | 0.7 |
| Glass `fog` | 0 | 0 | 0.3 | 0 | 0 |
| `starter_saturation` x | 1.0 | 1.0 | 0.8 (§3: -20%) | 1.0 | 1.0 |
| Wall textures | kitchen | kitchen | kitchen | window (§19.2) | kitchen |
| Counter | oak | oak | oak | painted sill (`#D3CABB`, `#C2B8A6`) | oak + `box_k` 1 |
| `night_floor` on the wall | `#1A1310` | `#1A1310` | `#1A1310` | `#15181C` | `#1A1310` |

T2 tunes energies per renderer to the rows in §19.7. The colors are the art values. The Blender look-dev mirror is `PRESETS` in `build_places.py`.

### 19.6 Budgets

| | `window_sill` | `proofing_box` |
|---|---|---|
| Triangles, heaviest visible set (jar, cloth cover, wall, set) | 14,600 (no new mesh) | 15,044 (box 444), budget 16,000 (`verify_glb.py`) |
| Draw calls | +0 | +1 (the box). Still under 30 in all |
| Texture memory, ASTC 4x4 | +0.6 MB (day 0.5, night 0.13). Both wall pairs are resident during a cross-fade | +0.25 MB |
| Shader cost | During a change only: 4 fetches on the wall instead of 2 | One unshaded fetch per box pixel. The counter gains one rounded-box distance |

### 19.7 Sign-off rows

Measure as in §3: the §7 pose capture at `at_peak`, 31 px patches, sRGB 8-bit, HSV, on Mobile Tier B and Compatibility Tier A. Brackets are the Cycles reference from `build_places.py`, which draws the sets the way Godot does (unshaded bakes, no shadow maps), so the in-game rows are the targets, not the bracket values.

| Row | Patch | Target | [Cycles] |
|---|---|---|---|
| WS1 paste, lit | (290, 850) | V 81 to 93%, S 7 to 16%, hue 30 to 42, max channel 0.92 or less | `#DAD4C8`, H 41, S 8%, V 85% |
| WS2 paste, shadow side | (450, 830) | V 50 to 66%, S 45% or less | `#9A9281`, V 60%, S 16% |
| WS3 the window behind the jar | (360, 150) | V 65 to 88%, S 14% or less, max channel 0.95 or less. Reads as light through a window, never as a gray wall | `#B7BCB6`, V 74%, S 3% (the garden) |
| WS4 curtain, left of the jar | (120, 520) | V 65 to 88%, S 14% or less, hue 30 to 60 | `#BCB8AC`, H 45, S 8%, V 74% |
| WS5 sill | (600, 1150) | V 82 to 93%, S 10% or less, never clipped. A sunlit painted sill is brighter than the oak counter (V 89) | `#EBEAE7`, V 92%, S 2% |
| WS6 frame | whole frame | Under 0.5% clipped. §2.3: nothing under hue 25 at S over 50% | 0.025% clipped, 0% reserved (and 0% at yaw -70, -12, +70) |
| WS7 orbit | yaw -70, 0, +70 at pitch 15; yaw 0 at -5; zoom 2.2 | The §18.4 magenta sky test with the window textures: 0 sky pixels | coverage: 0 misses |
| WS8 night | n = 1 | N1 to N7 (§18.6) hold. The panes behind the jar read dark and cool (V 5 to 25%, hue 180 to 240 or S 15% or less), never warm brown. The curtains warm | Panes `#0F1011` (H 213, V 7%), curtain V 29%, paste lit V 78% S 22%, 0% reserved |
| PB1 paste, lit | (290, 850) | V 78 to 92%, S 8 to 18%, hue 30 to 40 | `#D4C5B1`, H 35, S 17%, V 83% |
| PB2 paste, shadow side | (450, 830) | V 46 to 62% | `#755E41`, V 46%, S 45% |
| PB3 the box's back wall | (120, 520) | Hue 28 to 40, S 16 to 28%. Relative luminance at least 10% under PB1's and S at least 3 points over it, so the cream paste reads against the warm tan wall | `#CFB8A1`, H 30, S 22%, V 81%: luminance 0.50 vs the paste's 0.57 (12% lower) |
| PB4 the lid's inside, above the wall | (360, 150) | V 60 to 85%, hue 28 to 45 | `#D2BCA7`, H 30, S 20%, V 82% |
| PB5 floor in front (the door) | (600, 1150) | V 70 to 88%, hue 28 to 40, S 25% or less | `#C7B098`, H 31, S 23%, V 78% |
| PB6 frame | whole frame | Under 0.5% clipped. §2.3 | 0% clipped, 0% reserved (and at yaw -70, -12, +70) |
| PB7 occlusion | yaw ±70 at zoom 1 and at the most zoomed-out distance, pitch -5 and 35, and every focus preset | Nothing of the box in front of the jar's glass or paste. Art's ray check: 0 of 1.5 M rays | 0 blocked |
| PB8 night | n = 1 | N1 to N7 hold. Back wall (120, 520) V 35 to 60%, hue 28 to 40, S 45% or less: it sits in the dim kitchen, never glows | `#8A6743`, H 31, V 54%, S 51%. Cycles' AgX saturates the darks: the paste's own shadow side reads S 51% in the same frame. Godot's night grades (§18.6) bring both down |
| X1 `bubbles` band (ux §3, HUD tucked) | `bubbles` capture at `at_peak` and at the maximum rise, sheet open | The whole cap stays in the band, centered by the frustum shift (§18.7) | T2 |

Night shadow side in the box (N2): Cycles reads V 27% (the window bay 37%) because the box walls block some sky light from the jar's shadow side. Godot doesn't occlude ambient, so N2 should read as in the kitchen. If it doesn't, raise `sky_energy` in the box at night.

### 19.8 How to check it in Godot

1. Add `--place=<id>` to the scrubber, then capture `pose`, the six orbit poses of §18.4 and `top`, at day and night, for `window_sill` and `proofing_box`. Compare frame by frame with `places_check.png`.
2. Run the §18.4 magenta sky test once per place. It must stay at 0.
3. In the box, orbit by hand to yaw ±70 at the most zoomed-out distance on a 360 x 640 profile, and at pitch -5. The side walls and the door must never cut into the glass.
4. Change place 10 times in a row, quickly: no pop, and the jar always ends exactly at the origin.

## 20. Flour looks (Phase 4)

Reference: `/Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/render_flour_reference.py` (about 2 to 3 minutes) writes `art/previews/flours_check.png`, 1054 x 658: one column per flour (white_bread, whole_wheat, rye, spelt) at its own peak, the §16.2 side close-up on top and the surface close-up below. It reuses §16's masked starter and adds only what this section adds, so it shows what T2's shader can do.

Checked with sourdough-scientist, 2026-11-27: the color directions are true to real flours (confidence low to medium: baker consensus; `sourdough-science.md` has no cited color claim, and spec §4 marks the looks as tuned). Their three safety notes are built in (§20.4). Whether the game's `spelt` is whole or white spelt is an open decision for the director; sparse flecks fit either.

### 20.1 What each flour looks like

| Flour | Paste | Bran | Shape at its peak (spec §4, V5) | Texture |
|---|---|---|---|---|
| `white_bread` | Ivory `#F5EBD6` (the signed-off look, unchanged) | none | Tallest, about 2.2x, a smooth glossy dome | Satin, as §6 |
| `whole_wheat` | Oatmeal tan `#D8BD98` | Many small dark flakes | About 1.9x, a lower dome | A little more matte and lumpy |
| `rye` | Warm taupe `#AA9379`, gray-brown leaning | Few flakes | Rises least, about 1.65x. No dome: the top opens into a few wide cracks | Pasty and matte, but still bubbly and moist |
| `spelt` | Golden cream `#EFDCAC` | Sparse flakes | About 1.9x, a lower dome | Glossier and slacker than white at the same hydration |

Mixes blend everything by `flour_mix` weight, as `VisualMapper` blends the tint today.

### 20.2 Values for T1 (`SimCatalog`, `VisualMapper`)

Lands in T1's second Phase 4 commit, together with T2's new `crack` uniform (T1, 2026-11-27).

| Term | white_bread | whole_wheat | rye | spelt | How it applies |
|---|---|---|---|---|---|
| `SimCatalog.TINTS` (sRGB) | `#F5EBD6` (0.961, 0.922, 0.839) | `#D8BD98` (0.847, 0.741, 0.596) | `#AA9379` (0.667, 0.576, 0.475) | `#EFDCAC` (0.937, 0.863, 0.675) | Weighted average, as today |
| `SimCatalog.FLECKS` | 0.0 | 0.6 | 0.3 | 0.15 | Weighted average, as today |
| `dome_k` | 1.0 | 0.7 | 0.3 | 0.7 | `dome *= weighted dome_k` |
| `size_k` | 1.0 | 0.9 | 0.75 | 1.0 | `bubble_size *= weighted size_k` (bran and weak gluten hold smaller bubbles) |

**Firmness from h_eff** (the sim's `culture_hydration / absorb`, so the P1 hydration presets 60, 100 and 125% use the same rule):
```
firm  = clamp((100 - h_eff) / 40, -0.6, 1.0)      # white 100%: 0; whole wheat +0.27; rye +0.5; spelt -0.13
sheen *= 1 - 0.35 * max(firm, 0) + 0.25 * max(-firm, 0)
lumps  = (lumps + 0.25 * max(firm, 0)) * (1 - 0.5 * max(-firm, 0))
dome  *= 1 - 0.4 * max(-firm, 0)
```
Stiff (60%) reads matte, lumpy and craggy. Loose (125%) reads glossy and levels out.

**`crack`, new VisualParams field (float 0..1; tech-architect adds it to data-models §7).** The rule is spec §14 v1.1: cracks show **exactly** when the `surface` shape is `cracked` or `sunken_cracked`. That means rye share 0.5 or more, `rise` 1.3 or more, and the state is neither `moldy` nor `unhealthy`. They stay through the collapse, softening as the top sinks:
```
on    = rye_share >= 0.5 and rise >= 1.3 and state != unhealthy and state != moldy
crack = on ? 0.35 + 0.65 * smoothstep(0.5, 0.8, rye_share) * smoothstep(1.3, 1.5, rise) : 0.0
```
The 0.35 floor is the visible minimum at the thresholds, so the jar and the text agree. It is a step, and T2's easer smooths it. While collapsing, `rise` falls toward 1.3, so the cracks soften to the floor, then go away at the rule's threshold, never before.

### 20.3 Values for T2 (`starter.gdshader`)

- **Bran flakes**, replacing today's 0.38 mm specks, which don't read at game distance:
  ```glsl
  const vec3 FLECK_COLOR = vec3(0.2086, 0.1104, 0.0482);   // #7E5E3E, linear, every flour
  vec2 fc = tone_p / 0.0024;                                // about 2.4 mm cells
  vec2 fi = floor(fc);
  vec2 fo = fract(fc) - (0.25 + 0.5 * hash22(fi));
  float flake = (1.0 - smoothstep(0.16, 0.25, length(fo * vec2(1.0, 1.6))))      // 0.8 to 1.2 mm flakes
              * step(hash12(fi + 7.0), fleck * 0.45);
  paste = mix(paste, FLECK_COLOR, flake * 0.85);
  ```
  About 2% of the paste at `fleck` 0.6. They show on the side and the cap, and never inside a bubble pocket (`* (1.0 - air)`).
- **Rye cracks**, on the cap only. A few wide, moist splits about 16 mm apart, varying in width along each one. They are not the fine 2.5 mm crackle of a dry skin:
  ```glsl
  uniform float crack = 0.0;
  vec2 cp = p.xz + (vec2(vnoise(p.xz * 90.0), vnoise(p.xz * 90.0 + 17.0)) - 0.5) * 0.012;
  float e = cell_edge(cp / 0.016);                                  // noise.gdshaderinc
  float w = crack * 0.075 * mix(0.12, 1.0, smoothstep(0.38, 0.62, vnoise(p.xz * 70.0)));
  float on = step(0.001, crack) * top_w;
  float fissure  = (1.0 - smoothstep(w * 0.35, w, e)) * on;
  float shoulder = (1.0 - smoothstep(w, w * 2.2, e)) * on;
  albedo = mix(albedo, pocket, fissure * 0.85 + shoulder * 0.25);  // pocket tone, never dark lines
  albedo *= mix(1.0, cav_t, fissure);                              // lit like a pit
  // Tier B: cap height -= 0.0006 * fissure. Roughness stays the paste's (moist), never the dry 0.8.
  ```
- **No web for rye.** `stretch *= 1.0 - step(0.001, crack)`. Rye rises as a bubbly paste, not a stretchy web (spec §14 v1.1, `airy_pasty`). If the `consistency` view lifts a strand from a spoon, make it a short paste blob for rye (ux §10).
- **Hooch ignores the flour.** Drop `* mix(vec3(1.0), flour_ratio, 0.5)` from `hooch_col`. The scientist has no source that whole-grain hooch is darker, and dark hooch must stay a time cue on every flour (§20.4).
- **A dry skin hides the pits.** On the cap, `ft.x *= 1.0 - dry` (no open pits through a dry skin), so `unhealthy` reads as a film on every flour, rye included.
- Pockets keep `POCKET_COLOR * flour_ratio` (§16.4), as today.
- Flour dust tints: §9.

### 20.4 Safety

- **Danger hues.** Every tint is warm, at hue 31 to 43 and S 28 to 30% (white 13%). Rendered paste reads hue 32 to 37, far from §2.3's line (hue under 25 at S over 50%). Rye's real "slight pinkish-gray tinge" (science doc) is left out on purpose, because of D-026.
- **A healthy rye never reads `unhealthy`** (scientist). `unhealthy` is a dull dry skin with fine crackle, dark hooch, flat, with no bubbles showing. Rye at peak stays warm and moist, with bubbles and pits, and wide cracks with glossy edges. `crack` is 0 whenever the state is `unhealthy` or `moldy`, so a warning always reads on its own.
- **Dark hooch stays a time cue** (scientist). Normal hooch (`hooch_thin`) looks the same on every flour, and `hooch_dark` is clearly darker on every flour.

### 20.5 Look-probe rows

Captures: the §16.2 side and top close-ups at each flour's own peak (§20.2 values, 100% hydration), plus rye `hungry` and rye `unhealthy`, on Mobile Tier B and Compatibility Tier A. "Paste" is the §16.1 split. Brackets are the Cycles reference (`flours_check.png`, side / top), which reads lighter and less saturated than the tints because the paste is lit.

| Row | Capture | Target | [Cycles] |
|---|---|---|---|
| FL1 white_bread | side, top | The §16.6 rows, unchanged | `#D5CBBB` H 37 S 12% V 83% / `#DED3C3` H 34 S 12% V 87% |
| FL2 whole_wheat paste | side | Hue 30 to 40, S 14 to 26%, V 74 to 88%. Darker and warmer than white by at least 4 V points or 5 S points | `#CFBCA3` H 33 S 21% V 81% / top S 17% V 86% |
| FL3 rye paste | side | Hue 30 to 38, S 16 to 30%, V 66 to 82%. Never under V 64 (no gray sludge), never over S 32% | `#C2B097` H 34 S 22% V 76% / top S 19% V 83% |
| FL4 spelt paste | side | Hue 33 to 44, S 14 to 26%, V 78 to 90%. Lighter than whole wheat by at least 1 V point, and at least 2 degrees yellower | `#D4C5AC` H 37 S 19% V 83% / top S 16% V 87% |
| FL5 bran | side and top, whole_wheat | Flakes are visible: 0.5 to 3% of paste pixels at least 20 V points darker than the paste, at hue 25 to 40 | T2 |
| FL6 rye cracks | top, rye at peak | 3 to 6 splits across the cap, fissures in pocket tone (V 55% or more, hue 28 to 40). No 2.5 mm crackle | Visible in the sheet |
| FL7 rye safety | top, rye `unhealthy` | No splits (`crack` 0): only the dry skin's fine crackle and dark hooch | T2 |
| FL8 hooch | top, rye `hungry` vs white `hungry` | R10 holds for both, within 3 V points of each other. R12 (`unhealthy`) stays at least 6 V points darker than R10 on every flour | T2 |
| FL9 everywhere | every capture | §2.3, and no pink: no pixel group at hue 330 to 20 with S over 25% | 0% in the sheet |

## 21. On the iPhone 13 Pro (D-058)

The budgets in §13 and architecture §11 were written for this device class: a 2021 phone with an A15 (5-core GPU in the Pro), 6 GB, a 2532 x 1170 ProMotion screen at 460 ppi. Apple GPUs render in tiles, which changes what is cheap. **Nothing here changes yet.** Each item is something to measure on the phone first, with its likely outcome. Numbers from the phone replace Mac estimates (D-004).

| Item | Today | On the iPhone 13 Pro | Suggested check |
|---|---|---|---|
| Tier B glass (screen refraction) | Mobile default. The screen copy cost about 4.5 ms on the Mac spike | On a tile GPU a screen copy ends the render pass and writes the frame out to memory, so it can cost more than on the Mac | GPU frame time, Tier A vs Tier B, `at_peak` pose. If Tier B costs more than 3 ms over Tier A, default this phone to Tier A (signed off on Mobile too, §16.6) and keep Tier B as the high setting |
| MSAA | 2x (D-035) | MSAA resolves inside the tile on Apple GPUs and is close to free | Try 4x: crisper glass edges, band and box edges. Keep it if it costs under 0.5 ms |
| 3D render scale | 0.75 | 0.75 of 460 ppi is still about 2.3x density. The soft wall and box would hold at 0.67. The glass highlights and the band edge show it first | Captures at 0.75 and 0.67 side by side. Change only if the GPU time needs it |
| Frame rate | 60, 30 when idle (architecture §11) | ProMotion can run 120 Hz, but only if the app opts in | Don't opt in. Keep 60 and the idle 30. Breathing (6 to 9 s) reads the same at 30 |
| Texture compression | VRAM Compressed | A15 supports ASTC. All color maps and the wall, box and night maps fit in about 1.5 MB as ASTC 4x4. The masks stay uncompressed (§16.3) | Confirm the iOS export uses ASTC, not ETC2 fallbacks, and that the ASTC wall shows no block artifacts at 2.2x zoom |
| Shader compile hitches | Shader baker off (D-058) | Metal compiles each pipeline the first time it draws. The first place change, the first smell wisps, the first mold shells and the first night can each stutter once | Watch the first change to each place and the first feed on a fresh install. If it hitches, draw each material once at boot (box at `fade` 0, the window wall pair) |
| Overdraw | Glass 2 passes, wisps, dust | Blending stays inside the tile on Apple GPUs, so it's cheap. The box's dissolve `discard` runs only during a change | Nothing to do unless the GPU time says so |
| Battery and heat | The jar always breathes, so the app never stops drawing | The main cost of a calm app | 10 minutes idle on the home screen at 30 fps: battery drop and whether the phone warms. If it's high, the idle cap could go to 24 |
| Color and EDR | SDR, AgX on Mobile | The XDR screen shows SDR content as on the Mac | Keep SDR. Re-capture the §7 pose at `at_peak`, day and night, on the phone, and re-measure the §3 rows and N1 to N7. That's the first look check on real hardware |
| Memory | Scene textures under 4 MB | 6 GB: no pressure | Nothing |

## 22. Acceptance numbers: idle motion and visible change (AC-02.1, AC-02.3)

### 22.1 AC-02.1: alive but calm

**What moves at idle.** Only the cap breathes (`cap_offset` in `starter_common.gdshaderinc`): `motion_k * activity * 0.6 mm * sin(0.9 t + 1.7)`, with the dome's 1 - r² profile. It is off under hooch (`* (1 - hooch_flat)`, so from `hooch_depth` 0.15 on). The side bubbles don't move. The top pops (`bubble_pops.gd`) are 0.6 to 2.2 mm rings that last 0.25 s, about 0.06 on screen at a time at `active`. Each adds under 0.01% to the metric, so they are left out of it.

**Measured** with `/Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/measure_idle_motion.py` (2026-11-28). §7 pose without depth of field, as the scrubber's pose capture. Frame B is frame A with the cap moved by breath(2 s) - breath(0). Render size 360 x 640; the metric is a band over an area, so it hardly changes with resolution.

| State (§6 activity) | Cap moves in 2 s | Mean abs difference, starter region | Region pixels changed by more than 2/255 |
|---|---|---|---|
| `freshly_fed` (0.15) | 0.12 mm | 0.028% | 0.15% |
| `collapsing` (0.3) | 0.24 mm | 0.041% | 0.15% |
| `at_peak` (0.5) | 0.40 mm | 0.081% | 1.8% |
| `active` (0.8) | 0.64 mm | 0.092% | 2.1% |
| `at_peak` at activity 1.0 (the most it can move) | 0.81 mm | 0.145% | 4.1% |

The proposed 0.3% is above what the breathing can ever give, and 5% would let a visible jump through. The bounds below come from the table.

**The test.**
- Capture: the scrubber's §7 pose (720 x 1280, yaw 0), motion on, the bubble pops hidden. Two frames at `time_override` 0.0 and 2.0 s. Those two times sit at 86% of the largest 2 s change. Real time can land where both frames show the same height, so don't use it.
- Starter region: the screen rectangle around the paste. Project a ring of points at radius 0.038 m at the starter floor (y 0.008) and at the cap top (`JarGeometry.surface_top_m()` + 1 mm), and take their bounding box. That's the paste seen through the glass.
- Metric: the mean of |A - B| over the region's R, G and B, as a percent of full scale.

| Fixture | Bound |
|---|---|
| **Alive**: `activity` 0.3 or more and `hooch_depth` under 0.15 | Mean 0.02% or more (half the lowest alive state above) |
| **Calm**: every non-moldy fixture | Mean 0.40% or less. About 3x the most the breathing can give, so jitter, flicker or a snapping animation fails it |
| **Still**: `hooch_depth` 0.15 or more, or `activity` under 0.05 (`dormant`, `unhealthy`, and `hungry` with hooch) | Mean 0.005% or less: no breathing, as §7 asks of `dormant` |
| `freshly_fed` and other fixtures between 0.05 and 0.3 activity | Calm only |

**How it feels** is MAN-D3, on the iPhone. If the jar reads static there, the next step is §16.4's per-bubble breathing on the side, which the shader doesn't do yet. It would raise the alive numbers and would need the bounds re-measured.

### 22.2 AC-02.3: the smallest visible change per field

The smallest change a player can see at the home pose, judged at the §7 pose capture (720 x 1280, 3.7 px per mm at the jar). Geometry needs about 1 to 1.5 mm of movement: 4 to 5 px at the capture, twice that on a 3x phone. Surface and color changes need a clear change in the region they cover. Two fixtures "differ visibly" when at least one field differs by at least its value here.

| Field | Visible delta | Why |
|---|---|---|
| `rise` | 0.05 | 1.5 mm of surface height at the 30 mm fed level, against the band |
| `level_m` | 0.0015 m | The same 1.5 mm |
| `dome` | 0.15 | 1.5 mm at the cap center |
| `lumps` | 0.3 | Bumps of about 0.2 mm or more on the cap |
| `bubble_density` | 0.12 | About 2 to 3 points of pocket share (row R8) |
| `bubble_size` | 0.15 | Pockets about 13% wider |
| `peak_line` | 0.1, only when `streak_amount` is 0.15 or more | The residue ring moves 3 mm |
| `streak_amount` | 0.15 | Residue coverage on the glass |
| `hooch_depth` | 0.1 | A 1 mm liquid band, and the cap flattening under it |
| `surface_dryness` | 0.25 | Crust color and a matte cap |
| `sheen` | 0.25 | Highlight size on the cap |
| `dullness` | 0.3 | Grayer paste and darker hooch |
| `mold` | Any value above 0 | Only `moldy` has it (latched 0.75). Colonies and fuzz always show |
| `tint` | 0.03 on any channel (sRGB 0..1) | About 8 of 255. Any two of the four flours differ by 0.12 to 0.29 on their largest channel |
| `fleck` | 0.2 | Bran flakes appear |
| `crack` (Phase 4) | Any value above 0 | The 0.35 floor is visible by design (§20.2) |
| `big_bubble` | 0.5 | One big pocket |
| `crumb` (6D) | 0.15, or crossing 0.4 | The look switches on between 0.35 and 0.5 (paste to lumps), then the gaps fill with flour up to 1 (§24.7) |
| `liquid` (6D) | 0.3 | Lumps and dome flatten, the sheen rises (§24.7) |
| `activity` | Not a still tell | It changes motion only, which AC-02.1 tests |

Check against the §6 targets. Each required pair clears its delta several times over:

| Pair | Fields over the delta |
|---|---|
| `freshly_fed` / `at_peak` | `rise` 1.3, `dome` 0.7, `bubble_density` 0.55, `bubble_size` 0.7 |
| `at_peak` / `collapsing` | `dome` 1.2, `streak_amount` 0.8, `rise` 0.4 |
| `freshly_fed` / `hungry` | `hooch_depth` 0.35, `streak_amount` 0.5, `rise` 0.25, `bubble_size` 0.75 |
| `hungry` / `unhealthy` | `dullness` 1.0, `surface_dryness` 0.75, `sheen` 0.6, `rise` 0.3 |
| `moldy` / every other state | `mold` 0.75 against 0 |

QA's test runs on the mapped fixtures, not on these targets, so it also catches a mapper that drifts.

## 23. App icon and launch screen (Phase 5, D-072)

Source of truth: `art/blender/scripts/render_app_icon.py`. Never hand-edit the PNGs. Full run about 45 s; `-- --sheet-only` rebuilds the fill and both sheets in 2 s:
`/Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/render_app_icon.py`

`assets/icons/app/` has a `.gdignore`. The iOS export reads these files from disk by path (as it read `tools/build/placeholder_app_icon.png`), so they never ship in the PCK as textures.

### 23.1 The icon

| Item | Value |
|---|---|
| File | `assets/icons/app/app_icon_1024.png`. 1024 x 1024, 8-bit RGB, no alpha, square corners: iOS masks them. Godot's iOS export makes every smaller slot from it with Lanczos (`application/icon_interpolation=4`) |
| Subject | The game's jar, not a drawing of it: the runtime-mask starter (§16) at `at_peak` (§6, white_bread `#F5EBD6`), the oak loose lid, the sage band at the fed level, on the counter, in front of the sage wall. The starter well above the band says "alive and risen" with no face and no words |
| Camera | 135 mm, 4 degrees down, 0.93 m from the jar's middle, f/2.8. Jar and lid fill about 80% of the height, centered, inside the corner mask. The long lens blurs the wall more than a short one would at the same framing and jar sharpness |
| Light | The §3 preview rig with three icon-only changes. The key on the jar is `#FFE4CA`, a little warmer than `#FFEAD6`. The wall gets 45% of the key, in daylight `#E8F0EC` (a photographer's flag, done with light linking), so it stays sage and doesn't go khaki. The rim is 1.7x, for the glass edge on the shadow side |
| Wall | Grout pulled 75% toward the tile color. Blur alone leaves a plaid at 40 px unless the jar goes soft too |
| Why it reads small | At 40 px only big shapes survive: the oak lid, two glass edges, the cream block and the band. The wall is darker behind the jar's lit left side and lighter behind its shadow side, so both edges hold |

Measured on the master (31 px patch means as §3, sRGB 8-bit):

| Sample | Value | Rule |
|---|---|---|
| Paste, lit side | `#D2C6B3`, H 37, S 15%, V 82% | §3: S 8 to 16%, hue 30 to 40 |
| Paste, shadow side | `#9B8D6F`, V 61% | §3: V 50 to 62% |
| Wall | `#787A57` (top left) to `#8E9273` (right), hue 63 to 68 | §3: hue 45 to 70, sage not khaki |
| Reserved hues | 0 pixels at hue under 25 or over 330 with S over 50% | §2.3 |
| Clipped | 0.08% of pixels, glass highlights only | |

**Readability (the check sheet, `art/previews/app_icon_check.png`):**

| Size | iPhone slot | What reads |
|---|---|---|
| 180 px | Home screen @3x | Everything: lid grain, the dome, pockets, band |
| 120 px | Spotlight @3x, home screen @2x | Lid, glass edges, pockets as a texture, band |
| 80 and 60 px | Spotlight @2x, notification @3x | Lid, jar outline, cream block, band |
| 40 px | Notification @2x | A glass jar with a wooden lid and cream inside. The pockets are gone. The weakest size, and still a jar |

The sheet's Lanczos resize matches Godot's own exported `Icon-180`, `Icon-60` and `Icon-40` within 0.01% RMSE (checked in a scratch export, §23.3). The sheet's corner mask is a rounded rectangle (radius 22.37%), a stand-in for Apple's continuous corner.

### 23.2 The launch screen: one flat color

**`launch_bg` = `#B1B4B5`**, a cool light mist, since Phase 8 (direction B, §25.8.7). It was `#C2B79E`, a warm oat, through Phase 7. No jar, no logo, no text.

- **Why a color and not a render.** The first frame depends on the place (5) and the time of day (day, night). One image could match at most one of those 10 first frames and would jump on the rest.
- **Why this color.** It is the mean of the default first frame, so the start changes content, not brightness. In Phase 5 that was the oat day frame at 390 x 844 pt (`captures/ui/iphone_17e_390x844_at_peak_day.png`). In B it is the cobalt kitchen's day frame with B's HUD plates (#B4B4B2, Mac estimate, §25.8.7). B's night frame averages darker (about `#A1978B` with the plates), so a night start still steps down a little. The start fade softens that (§23.3).
- **Also used by** ux's "Erase all data" cover (ux-design §21.2).
- **Godot quirk, checked.** With no custom storyboard image, the iOS export puts `application/boot_splash/image` in the storyboard, or Godot's own logo when that is empty. Today's iPhone build (`build/ios/`, 2026-12-03) shows the Godot logo on gray 0.14 for exactly this reason. So a color-only launch still needs a flat fill image: `assets/icons/app/launch_fill.png`, 64 x 64 of `launch_bg` (`#B1B4B5` since Phase 8). Godot's own boot splash runs after the storyboard, so it gets the same color with its image off.

### 23.3 Values for `t1-core` (owner of `export_presets.cfg` and `project.godot`)

`export_presets.cfg`, both iOS presets (`[preset.0.options]` and `[preset.1.options]`):

```ini
icons/icon_1024x1024="res://assets/icons/app/app_icon_1024.png"
storyboard/image_scale_mode=4
storyboard/custom_image@2x="res://assets/icons/app/launch_fill.png"
storyboard/custom_image@3x="res://assets/icons/app/launch_fill.png"
storyboard/use_custom_bg_color=true
storyboard/custom_bg_color=Color(0.6941176, 0.7058824, 0.7098039, 1)
```

`project.godot`:

```ini
[application]
boot_splash/bg_color=Color(0.6941176, 0.7058824, 0.7098039, 1)
boot_splash/show_image=false

[rendering]
environment/defaults/default_clear_color=Color(0.6941176, 0.7058824, 0.7098039, 1)
```

These are B's values (`#B1B4B5`, Phase 8). The Phase 5 oat was `Color(0.7607843, 0.7176471, 0.61960787, 1)`, and the export check below was run with it.

The clear color covers any frame drawn before the world's environment is set. `image_scale_mode=4` is "Scale" (UIKit `scaleToFill`); any mode works for a flat image.

**Checked in a scratch copy of the project** with exactly these values (`--export-debug "iOS (no shader baker)"`, headless, exit 0):
- `Launch Screen.storyboard`: background `0.7608, 0.7176, 0.6196`, sRGB, and the image view is `scaleToFill`.
- `splash@2x.png` and `splash@3x.png`: 64 x 64, one color, `#C2B79E`.
- `Icon-1024.png` is pixel-identical to the master. `Icon-40` to `Icon-180` are RGB with no alpha.
- Neither file is in `Sourdough.pck`.

**Still to check on the iPhone (T1):** on a cold launch the icon zooms to flat oat, with no logo and no gray; no visible step between the storyboard and Godot's boot splash; then the first frame.

**The start fade (adopted by ux, ux-design §21.11).** A full-screen `launch_bg` cover holds from the first frame until the session is ready and the jar has drawn (at most 3 s). It then fades over 500 ms, cubic ease-out, or cross-fades in 200 ms with reduce motion. The "Erase all data" cover (§21.2) is the same cover. It softens the night start and hides a first-draw shader hitch (§21).

**Open:**
- **iOS 18 dark and tinted icons.** Godot 4.7.2 has `icons/icon_1024x1024_dark` and `icons/icon_1024x1024_tinted`. Left empty, iOS uses the master in dark mode and derives a tinted one itself **[unverified on the phone]**. iOS 26 also adds its own edge treatment to icons like this one. Art can render a night variant (the §18.6 look) from the same script if the director wants it.
- **Android:** the master can feed `launcher_icons/main_192x192`. Adaptive icons need separate foreground and background layers. Deferred with Android (D-054).

## 24. Phase 6: the screw lid, the held jar, the 6C fill range and props

### 24.1 The screw lid (6B, D-088)

Agreed with sourdough-scientist (signed off: a built-in gap, no gasket, so gas can always escape, SCI §12.2), ux-designer (1.0 turn to unscrew) and tech-architect (node names and extras). Built by `build_jar.py`.

| Item | Value |
|---|---|
| Look | The Phase 1 turned-oak lid, now a screw cap: Ø 85 mm, a 12 mm skirt over the glass thread, flat top, the same knob. Wood on glass, no gasket |
| Cover id and node | `loose_lid` and `Jar_Lid_Loose`, unchanged. It never seals: closed, it stops a quarter turn short of snug, its ceiling 1.05 mm above the lip |
| Neck thread | On `Jar_Glass` surface 0, no new surface. Single start, right hand, pitch 4.2 mm (6 per inch, like a common 70 mm finish), 1.25 turns, ridge 1.5 mm high and 2.6 mm wide, 35 degree run-outs. It starts at 180 degrees so the 160 degree stretch where two ridges stack faces the home camera |
| The lid's inner thread | Not modeled. The skirt hides it, and its inside clears the ridge crest by 0.5 mm |
| Unscrew | 1.0 turn counterclockwise seen from above (+ about Godot +Y), rising 4.2 mm. Then a straight lift of `lift_clear_m` (8.75 mm) before it moves sideways. Screwing on is the reverse |
| Lift with no turn | 13 mm or more. Seated, the skirt reaches 10.95 mm below the rim, so today's `LID_LIFT_M` of 8 mm drags it through the neck (T2 fix) |
| Seated lid, for the counter shader | `lid_y0` 0.15905, `lid_y1` 0.19735 (replace 0.163 and 0.2035) |
| GLB extras on `Jar_Lid_Loose` | `thread_pitch_m` 0.0042, `unscrew_turns` 1.0, `unscrew_dir`, `seat_gap_m` 0.00105, `skirt_m`, `lift_clear_m` 0.00875, `rest_spot` = `Spot_Lid` |
| Other covers | `Jar_Lid_Tight`'s skirt clears the thread crest by 0.4 mm. The cloth drape clears it too |

**Where it rests.** `Spot_Lid` (an Empty in `jar_v0.glb`) at Godot (0.095, 0.01095, -0.085), with no yaw, right side up on its skirt, foot at y 0. It sits 43 mm clear of the jar, back edge z -0.1275, side edge x 0.1375, so it fits inside the proofing box too (inner back wall -0.14, half width 0.282). The jar never moves between places (§19.1), so one spot serves every place. Whether the lid may come off away from the counter is ux's and tech-architect's call (tech-architect's §15.7 says counter only).

**Resting yaw: none (D-104, 6B exit).** The 25 degrees once named here is dropped, so §24.1 matches the `Spot_Lid` Empty, which has no rotation. The lid is round, so a yaw only turns its object-space oak grain, and Godot captures at the home frame (Tier A and B, 0 against 25 degrees) read no better with it. Idea for later: a yaw needs no `src/` change, since `world.gd` already reads `Spot_Lid` whole, only a rotation on the Empty plus an exception in `verify_glb.py`, which today requires identity rotation on every contract node. `build_jar.py`'s lid-off preview copies the Empty's transform, so it follows.

**How it reads at the home frame.** The lid is wider on screen (about 150 pt on the 13 Pro) than the room beside the jar (about 105 pt), so no spot shows all of it clear of the jar. This spot leaves the largest clear tap square: 61 pt on the SE (58 with the 6A info line) and 78 pt on the 13 Pro, where the right screen edge clips 18 pt of the lid. Where they overlap, the lid is behind the jar and seen through the glass. ux uses the projected rect plus 8 pt as the tap target.

**The resting lid on the counter (for T2, tech-architect §15.4).** Blob center (0.095, -0.085), foot ring radius 0.0425 m, top 0.0383 m above the counter, ring strength 0.45 (the jar's is 0.55), width about 5 mm. `lid_rest_k` eases 0 to 1 over the last 4 mm of the set-down.

**Renders** (`art/previews/`): `jar_v0_thread_closeup.png` (the bare neck: two stacked ridges read clearly), `jar_v0_unscrewing.png` (half a turn out), `jar_v0_lid_seated_closeup.png`, `jar_v0_lid_off_home.png` (the lid on its spot at the home framing). In Godot the thread reads more faintly, as soft fresnel lines in the glass, which suits glass.

### 24.2 The held jar (6B, D-089): close-up audit

**Method.** `art/godot/closeup_audit.gd` (dev only, `art/` has a `.gdignore`):
`/Applications/Godot.app/Contents/MacOS/Godot --path . -s <absolute path>/art/godot/closeup_audit.gd -- --out=DIR [--only=a,b]`.
It draws `world.tscn` in a 1170 x 2532 SubViewport (13 Pro pixels) with the project's 0.75 3D scale and MSAA, in Tier B, plus 4 shots in Tier A. It fakes the lift: every `Model` child except the Counter moves by (0, 0.05, 0.10) m and turns by the jar's yaw. Shots: the jar lifted at yaw 0, 90, 180 and 270; the side at 0.20, 0.12 and 0.08 m; streaks, band, lid and neck close-ups; held views at 1x and 3x; the counter lifted and resting; fills of 50 and 200 g; hooch at 50, 150 and 200 g.

**Zoom limit: keep `CLOSE_M` 0.12 m from the glass,** so the camera stays at least 0.162 m from the jar axis. At 0.12 m the side bubbles, liner streaks, band, lid oak and neck thread all hold, at 3 rendered px per mask texel. At 0.08 m the bubble cavities show bilinear creases and the 48-segment silhouettes start to show. ux's 3x at the 0.56 m held fit is 0.187 m, so the limit doesn't bite.

| Part | What I saw | Action |
|---|---|---|
| Side bubbles | The mask tiles 4 times around (`SIDE_REPEATS` 4), so turning the jar shows the same bubbles every 90 degrees | Fixed with the wrap mask (below). **Blocker for 6B until T2 switches to it** |
| Glass, band, lid oak, neck thread | Hold at 0.12 m | None |
| Liner and streaks | Hold at 0.12 m. The liner mask tiles twice around | None now. Streaks are sparse, so the repeat every 180 degrees didn't show in the captures. Re-check in T2's device pass |
| Cubemap reflections | Still read right with the jar 112 mm off center (50 up, 100 forward) | None |
| Counter under the lifted jar | The contact ring and drop shadow stay at the jar's resting spot. At +60 degrees the ring sits right behind the held jar | T2 adds two uniforms, below |
| Into the open jar at +60 degrees | The background is all counter | None |

**The wrap-around side mask (agreed with tech-architect, 32d8937 on their branch).**
- `assets/textures/starter_side_bubbles_wrap.png`: 2048 x 512, gray + alpha, once around the jar at the same 0.1166 mm texels. `make_starter_masks.py` builds it from the same bubble classes at 4 times the area: 3,865 features, 45.7% coverage (the 512 tile has 48.0%). It is drawn last from the same seeded generator, so the other three masks are byte-identical (checked with `cmp`). Import settings match the old mask (VRAM Uncompressed, mipmaps).
- T2's switch, in one commit: `SIDE_MASK` in `jar_view.gd` names the wrap file, `SIDE_REPEATS = 1.0`, and the old `starter_side_bubbles.png` and its `.import` are deleted. **`SIDE_TILE_M` stays 0.059690:** it sets only the height of one tile in v, and 512 px is still 59.69 mm.
- Checked in Godot with exactly that switch made locally and not committed (restored, `src/` clean): the four sides are all different, with the same bubble size and density, and Tier A loads it too (on the Mac). Sheet: `art/previews/jar_v0_side_mask_wrap_check.png`. Top row today, bottom row the wrap mask.
- VRAM: 2.67 MiB with mips, +2.0 MiB over today. The one exception to the 1024 px rule (§13).

**The counter while the jar is held (for T2; ux adopted the fade on lift and back on put back).** Two new uniforms on the counter shader, `jar_xz` and `jar_lift_m`:
- Contact ring: multiply by `1 - smoothstep(0.0, 0.004, jar_lift_m)`.
- Drop shadow: centered on `jar_xz`, softness times `1 + jar_lift_m / 0.05`, strength times `1 / (1 + jar_lift_m / 0.03)^2`, and gone by 0.15 m.

**Held-view ray sweep.** `bake_kitchen_wall.py` now runs `held_coverage_check` by default and with `--coverage-only`. It covers:
- the jar lifted 35, 50 and 80 mm, and moved 0, 35, 80 and 100 mm toward the camera;
- camera yaw -12 and 0;
- pitch -10 to +65 in 2.5 degree steps;
- distance 0.15 to 0.70 m;
- the target panned ±42 mm in x and -90 to +100 mm in y;
- aspects 390/844, 375/667 and 3/4, frame shift 0 and 5%, rays down to the hold bar.

Result: "COVERAGE held jar: 112814208 rays from 361584 poses ... misses within the limits: 0". The highest wall point seen is 0.791 m against a 0.807 m top. The older sweeps are unchanged (0 misses within the limits).

**Budget changes for the close-up.** `Starter_Liner` dropped from 24 rings to 4 (2,304 to 384 tris), because its vertex stage only passes the position on. `generate_lods=false` in `jar_v0.glb.import` (§13).

### 24.3 The 6C fill range and the hooch band (D-093, spec v1.2 §21)

**`classic_jar` holds 50 to 200 g: confirmed, the 200 g cap stands.** A 200 g total fills 40 mm, and 50 g fills 10 mm (`LEVEL_M_PER_G` = 0.030 / 150). The tallest rise inside the bounds is about 103 mm, and a feed just outside them about 115 mm, against the liner top at 125 mm and the shoulder at 129 mm above the floor. Godot captures at 50 g (fed, and 2.5x) and 200 g (2.57x, and 2.89x) all read right, with nothing reaching the shoulder.

**`surface` goes to 78 degrees from 6C** (ux adopted it). At 76 degrees the cap must be at least 33.6 mm above the jar base, but a 50 g fed jar's cap is 18 mm (8 mm floor plus 10 mm). At 78 degrees the sight line clears the lip down to 10 mm.

**The hooch band at 50 and 200 g.** Today's band is a fixed thickness, `hooch_depth` x 10 mm. At 50 g the column is only 10 mm tall, so at `hooch_depth` 1.0 the whole column turns into hooch. At 200 g the same band looks thin. The 6C formula (§5) keeps the band the same share of the column:

| Fill | Today, hooch 1.0 | 6C formula, hooch 1.0 | 6C formula, hooch 0.1 |
|---|---|---|---|
| 50 g (10 mm) | 10 mm, the whole column | 3.3 mm | 0.8 mm (the floor; true layer about 0.3 mm) |
| 150 g (30 mm) | 10 mm | 10 mm, unchanged | 1.0 mm |
| 200 g (40 mm) | 10 mm | 13.3 mm | 1.3 mm |

- The cap, `HOOCH_MAX_M` 0.014, is `LEVEL_M_MAX` 0.042 / 3.
- sourdough-scientist checked the physics: 45 g of hooch at `hooch_depth` 1.0 in a 150 g jar, spread over the 38.5 mm inner radius, is 9.7 mm.
- The 0.8 mm floor applies only below about 120 g at `hooch_depth` 0.1. It shows the hooch the sim produced. The scientist agrees it doesn't misstate safety, because hooch is a normal hunger sign and the scale still reads the true `hooch_g`.
- tech-architect recorded it in `data-models.md` §7.

**So:** with the 6C formula the band reads right at both 50 g and 200 g. With today's formula it doesn't at 50 g. Evidence: `art/previews/jar_v0_hooch_band_check.png`, rendered with the formula switched locally and then restored.
- Top row is today, bottom row is the 6C formula.
- Columns, left to right: 50 g at hooch 1.0; 150 g at 0.46 and 1.0; 200 g at 0.46 and 1.0.

**The hooch pour (ux §24.2, step 2).** The jar tips at most 35 degrees, about its base edge on the bowl side, and the band thins as it pours. This is stylized. A real jar this full needs about 70 degrees before liquid reaches the lip. But the starter is drawn level in jar space, so a deeper tip would show a tilted liquid line. The stream starts at the low lip as a VFX ribbon (§9 budget). Dew-point fog after a fridge move is out of Phase 6 (D-094).

### 24.4 The 6C hand-feed props (built, v0, D-097)

> **6D (§24.6) replaces part of this section:** the canister and the scoop are gone (four flour bags instead), the spoon is rebuilt round and rests on the counter, the jug moved, and the lid rests at `Spot_Lid_Feed`. The vertex contract, the scale, the bowl, the fill rule, `Spot_Tip_Pivot` and `Spot_Pour_Bowl` stand as written here.

The props come in only for the hand feed and the jar sits on the scale the whole time (ux §24.2, mechanics §15.2). So they don't need to read at the home frame, only in their step framings. Nothing here uses pink, orange or red (§2.3): every preview measures 0.000% reserved hues.

**Built by** `art/blender/scripts/build_props.py` (headless, about 90 s with the previews, 1 s with `-- --no-preview`). It writes `assets/3d/kitchen_props.glb` (83 KB), `art/blender/kitchen_props.blend` and the previews below. Same rules as §12: flat, translation only, meters, a placeholder material with a stable name. `kitchen_props.glb.import` sets `meshes/generate_lods=false`, as the jar does. **No new textures:** oak reuses `lid_oak_detail.png`, the speckle is procedural. Check: `python3 -I art/blender/scripts/verify_glb.py assets/3d/kitchen_props.glb`.

**The vertex contract** (every prop is one surface on `M_Prop`; T2's `props.gdshader` decodes it, the GLB's `M_Prop` is a placeholder that ignores vertex color):

| Channel | Meaning |
|---|---|
| `COLOR.a` | Material code, one per face so it never blends: **1.0** oak, **0.5** the flour surface, **0.25** the discard, **0** plain. Godot stores it in 8 bits (0.25 arrives as 0.2471), so decode with thresholds 0.75, 0.375, 0.125 |
| `COLOR.rgb`, plain faces | The albedo, **linear**, with the baked ambient occlusion (64 rays, 30 mm, counter included) multiplied in. Use it as `ALBEDO` with no conversion |
| `COLOR.rgb`, coded faces | A gray AO factor that multiplies the oak, `flour_tint` or `fill_tint` |
| `UV.x` | Roughness |
| `UV.y` | Glaze speckle amount, 0 to 1. Dots `#7A6A55`, round, 0.5 to 1 mm, about 5 per square cm, mixed in at 0.85 x `UV.y`, faded out where a dot is under a pixel so it never sparkles |
| Oak | As `lid_wood.gdshader`: triplanar in object space, tile 0.064 m, `#6E5B3F` to `#AD9670`, roughness 0.6 to 0.4, then x the AO |
| `flour_tint` | The plan's flour, dry: white_bread `#F4EFE6`, whole_wheat `#D9C6A6`, rye `#C8B9A5`, spelt `#EDE1C6` (§9). A mix uses the weighted average |
| `fill_tint` | The starter's own tint (`SimCatalog.TINTS`, §20.2), so the discard matches the jar |

**Measured in Godot 4.7.2:** the importer keeps `COLOR_0` exactly as the GLB stores it (linear, no sRGB conversion), quantized to 8 bits: the bowl's first vertex is (0.6076, 0.4946, 0.3125) in the GLB and (0.6039, 0.4941, 0.3098) in `ARRAY_COLOR`. glTF UVs arrive unchanged, so `UV.y` is the speckle (the bowl's foot reads (0.85, 0.5)). The importer's `M_Prop` is a `StandardMaterial3D` with `vertex_color_use_as_albedo` off, so it must be overridden.

| Node | Look | Godot position (counter top y 0) | Tris | Extras |
|---|---|---|---|---|
| `Prop_Scale` | Ø 150 x 20 mm. Cream enamel `#EFE7D8`, a pale oak platter Ø 94 mm (its top is the jar's floor). A display 44 x 16 mm (3 mm corners) sunk 0.8 mm into the top face behind a 45 degree bezel, centered 60 mm out toward yaw -12, glass `#3B3732`. A sage tare dome Ø 8 mm at yaw +18 | (0, 0, 0) | 488 | `display_center_m`, `display_glass_m`, `label_rotation_deg`, `label_cap_height_m`, `label_em_m`, `tare_center_m` |
| `Prop_Discard_Bowl` | Ø 125 x 50 mm stoneware, oat glaze `#E6DCCA` with speckle, unglazed foot ring `#CDBB98`. Rim at y 0.0497, inside radius 57.8 mm | (-0.150, 0, 0) | 408 | `rim_y_m`, `inner_radius_m` |
| `Prop_Discard_Fill` | The discard: a soft heap with a slight spooned wobble, code 0.25, roughness 0.28. At s = 1 it is Ø 112 mm and its top is 38.9 mm above the bowl's base | (-0.150, 0, 0), the bowl's base center | 120 | `fill_scale_table`, `rule`, `visual_share` |
| `Prop_Flour_Canister` | Ø 100 x 120 mm, matte cream `#ECE3D2`, one sage band `#8E9F86` (y 0.074 to 0.086). Flour surface code 0.5 at y 0.105, 15 mm below the rim, a faint mound | (-0.105, 0, -0.140) | 480 | `rim_y_m`, `flour_y_m`, `inner_radius_m` |
| `Prop_Flour_Scoop` | Oak, cup Ø 42 x 27 mm, handle 48 mm, rests in the flour with the handle toward -X and the front, 20 degrees up | (-0.1144, 0.1323, -0.1366), the cup's rim center | 140 | `handle_dir`, `cup_radius_m`, `cup_depth_m` |
| `Prop_Water_Jug` | Ø 85 x 110 mm (113 at the spout), cream glaze `#F0E8DA` with light speckle, sage inside the lip `#8E9F86`, a pulled spout toward the jar and a loop handle opposite | (0.120, 0, 0.070) | 516 | `spout_dir`, `spout_tip_m` |
| `Prop_Spoon` | Oak wooden spoon, 202 mm, resting in the bowl tipped 23.6 degrees, its bowl on the floor and its handle over the rim toward -X and the back | (-0.1444, 0.0259, 0.0021), the spoon bowl's rim center | 112 | `handle_dir`, `length_m`, `rest_tilt_deg` |
| `Spot_Scale_Top` | Empty | (0, 0.020, 0): the jar's root while it's on the scale. The jar and its lid sit 20 mm higher, so every step framing's target moves up 20 mm | | `meaning` |
| `Spot_Tip_Pivot` | Empty | (-0.035, 0.027, 0): the hooch pour turns the jar about the line through here parallel to Godot Z. A **positive** angle about +Z tips the mouth toward -X, over the bowl, up to 35 degrees | | `axis`, `max_deg`, `sign` |
| `Spot_Pour_Bowl` | Empty | (-0.142, 0.050, 0): where the hooch stream and the discard spoon land | | `meaning` |
| `Spot_Scale_Display` | Empty | (-0.0125, 0.0175, 0.0587): the `Label3D`'s position, 0.3 mm above the display glass | | `label_rotation_deg`, `em_m`, `glass_m`, `max_text_width_m` |
| `Spot_Jug_Spout` | Empty | (0.0795, 0.1115, 0.0464): the spout's tip at rest, where the water stream starts. It moves with the jug | | `dir` |

**Total 2,264 tris** (cap 2,300), 7 mesh surfaces, one material, no images.

**The scale's digits** are a `Label3D` T2 adds at `Spot_Scale_Display`: `rotation_degrees = Vector3(-90, -12, 0)` (Godot's default YXZ order, so the text lies flat and reads from the home camera), Figtree with `tnum` (and `wght` 600 in my check), `modulate` `#F1E7D6` (9.6:1 on the glass), `shaded = false`. Cap height 9 mm, so the em is 12.86 mm and `pixel_size = 0.01286 / font_size` (0.000201 at `font_size` 64). Measured in Godot: "148 g" is 34.6 mm wide inside the 44 mm glass. Keep the text within 40 mm: a 4-digit reading ("1048 g") needs the font scaled down to fit.

**The fill rule.** Scale `Prop_Discard_Fill` uniformly, (s, s, s) about its origin, with s read from `fill_scale_table` by the grams in the bowl (the discard plus any hooch), linear between rows. Hide it under 1 g, never go above s = 1. The table makes the visible heap 65% of the grams taken as milliliters, so 200 g never looks brimful. At every s from 0.05 to 1 the heap's edge stays hidden inside the bowl's wall (checked in the build, worst point 1.1 mm inside).

| Grams | 1 | 5 | 10 | 20 | 35 | 50 | 75 | 100 | 125 | 150 | 175 | 200 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| s | 0.340 | 0.413 | 0.464 | 0.531 | 0.599 | 0.651 | 0.727 | 0.793 | 0.852 | 0.905 | 0.954 | 1.000 |

**Changes from the spec, with reasons:**
- **`Spot_Tip_Pivot` moved from (-0.042, 0.020, 0) to (-0.035, 0.027, 0)**, the center of the glass's 7 mm rounded base edge. Tipping about the bounding corner lifts the base off the scale by up to 2.7 mm at 35 degrees (7 x (sin + cos - 1)). About the edge's center the rounded edge rolls on the scale: the build turns the real glass from 0 to 35 degrees and its lowest point stays at y 0.02000.
- **`Prop_Spoon` added**, at T2's ask: the discard step needs a spoon. One oak surface in the shared material (112 tris) instead of `inspect_spoon.gd`'s primitive meshes.
- **`Spot_Scale_Display` and `Spot_Jug_Spout` added**, at T2's ask, so the label and the stream need no hand-placed numbers.
- **Four codes instead of one:** the flour surface and the discard needed their own tints, and vertex alpha carries them for free.
- **Per-prop tris** came out a little different (scale 488, bowl 408, scoop 140, jug 516, and the spoon's 112); the total stays under the cap.
- **Draw calls: 8, not 7.** Seven surfaces plus the `Label3D`. D-097 said 7; D-112 accepts up to 8 (the binding limits are the 16k feed set and the iPhone 13 Pro frame time). The pour stream adds one more while it shows.

**Checks** (the build and `verify_glb.py`, 2026-12-17):

| Check | Result |
|---|---|
| Tip, 0 to 35 degrees about `Spot_Tip_Pivot` | Lowest glass point y 0.02000 (the scale's top), so no gap and no sinking. The glass stays 29.8 mm from the bowl at 35 degrees. The low lip ends at (-0.128, 0.156, 0.001), over the bowl (its inside runs from x -0.208 to -0.092) |
| The hooch starting framing below, projected | The tipped jar's axis is 204 pt long on the 13 Pro and 198 pt on the SE. Its mouth sits at 12% (13 Pro) and 14% (SE) of the screen height, its base at 33% and 38%, inside the 6 to 50% band |
| Clearance, plan view (footprints) | bowl to scale 12.5, canister to scale 50.0, jug body to scale 21.4, lid spot to scale 10.0, bowl to canister 34.6, jug to lid spot 72.0, canister to lid spot 114.9 mm |
| Clearance at the same height (`verify_glb.py`) | bowl to scale 20.5, jug to scale 24.1 (its spout overhangs above the scale's height, never into it), lid to scale 10.3 mm, every pair 5 mm or more |
| Every prop on the counter | Scale, bowl, canister and jug feet at y 0.00000 |

**The visible feed set**, from real counts: the jar with one cover (the cover rests on the counter while it's off), the wall, and every prop.

| Cover | Feed set | Budget |
|---|---|---|
| Loose lid | 12,848 + 272 + 2,264 = 15,384 | 16k |
| Tight lid | 11,312 + 272 + 2,264 = 13,848 | 16k |
| Cloth | 13,352 + 272 + 2,264 = 15,888 | 16k |

There is no room for more props (112 tris left with the cloth).

**Share on screen at the home frame** (from the footprints, which the built props match within 1 mm; none covers the lid's tap area except the jug, by 7% on the SE):

| Prop | SE | 13 Pro | 17 Pro Max |
|---|---|---|---|
| Scale | 100% | 100% | 99% |
| Canister | 52% | 26% | 23% |
| Jug | 21% | 0% | 0% |
| Bowl | 18% | 4% | 2% |

**A starting framing for the hooch step (T2 tunes).** The bowl and the tipped jar, above the step panel (3D kept between 6% and 50% of the screen height, so the frame shift is 0.5 - 0.28 = 0.22):
- SE: yaw -12, pitch 10, target (-0.07, 0.10, 0), 0.92 m.
- 13 Pro: yaw -40, pitch 10, target (-0.07, 0.08, 0), 1.02 m.

The discard step frames the mouth, the bowl and the display. Flour and water frame the mouth from about 25 degrees, with the scoop or jug lifted into view.

**Shadows.** The key light has no shadow map on either renderer (`ViewLook.key_shadow` is 0.0 and nothing sets it, so `world.gd` leaves `shadow_enabled` off). A prop's `cast_shadow` setting therefore draws nothing: the props are grounded by their baked AO alone (counter included), and the counter shader's fake drop shadow stays at the jar's origin, under the scale. T2's windowed runs show them sitting on the counter. A soft blob per prop in the counter shader stays optional, for the device check (§24.5).

**Previews** (Cycles, the counter light preset, render-only "148 g" in Figtree):
- `art/previews/props_v0_on_scale.png`: the jar on the scale and the display.
- `art/previews/props_v0_bowl.png`: the hooch step at the 13 Pro starting framing above, 390 x 844 aspect, the jar tipped 35 degrees, the step panel's half dimmed. The starter is hidden: its pour is T2's shader.
- `art/previews/props_v0_canister.png`, `art/previews/props_v0_jug.png`: the flour and water props at about 25 degrees.
- `art/previews/props_v0_check.png`: the home frame on the SE, 13 Pro and 17 Pro Max (target +20 mm), a plan view, the canister in the four flour tints, and the discard at 10, 50, 120 and 200 g.
- `art/previews/props_v0_godot.png`: Godot 4.7.2 (Metal, Forward Mobile, Tier B, 1170 x 2532): home on the 13 Pro, on the scale, the hooch framing, canister, jug. Made by `art/godot/props_capture.gd` (dev only), which loads the GLB beside `world.tscn`, prints every node, its extras and its vertex colors, and draws the props with a reference decode of the contract above. The run printed 0 errors. T2's shader replaces the reference.

### 24.5 Open (Phase 6 art)

- **T2:** switch to the wrap mask (three lines, §24.2). Use the seated `lid_y0`/`lid_y1`, set the no-turn lift to 13 mm or more, add `jar_xz`/`jar_lift_m`, and put in the 6C hooch formula (§5).
- **Liner repeat:** re-check the 2x liner tile in T2's device pass (§24.2).
- **Props, drop shadows (optional):** a soft blob under each prop in the counter shader, only if the iPhone 13 Pro check shows the props floating. Today the baked AO alone grounds them (no shadow maps, §24.4).
- **Props, the starter's pour:** T2 keeps the starter's surface and the hooch level with the world while the glass tips (b604e95, `tip_slope`). The hooch stream is T2's. Art re-checks the tipped look on the device. The Blender previews still hide the starter while tipped.
- **The lid off away from the counter:** art supports any place (one `Spot_Lid`). The rule is ux's and tech-architect's.
- **6D, T2:** adopt the new props contract (§24.6.6): `HandFeedProps.MESHES` and `POS`, the bags, `Spot_Lid_Feed`, the spoon's counter rest. Until then `test_hand_feed_props.gd` fails on this GLB.
- **6D, T2:** the stir pose puts the handle through the glass (§24.6.8).
- **6D, the 6D view's builder:** the bag arcs follow ux §25.11's trapezoid timing (§24.6.8); the back bags are 0.42 to 0.45 m from the mouth.
- **6D, the spelt sack's outline** is a 14-sided polygon. It reads as a soft sack at 46 to 70 pt wide; a rounder one costs about 25 tris the cap doesn't have.
- **6D, new starter looks** from free feeding: the dry crumb, the wet end and low fills are §24.7 (D-116). Rye's cracked top is §20 and unchanged.
- **6D, T2:** port §24.7.4 into `starter.gdshader` and the include, then measure the crumb's frame time on the iPhone 13 Pro (§24.7.4, cost).
- **Phase 7, the consistency spoon (§24.8):** T2's polish asks P-1 to P-4; the steel-or-oak call; P-5's lower view (ux-designer); the state strand's `VisualParams.consistency` field (T1), checked by sourdough-scientist.

### 24.6 The 6D props: a round spoon, a bag per flour, the counter layout (D-115)

The user's 6C check: "the spoon looked squarish". 6D also retires the canister and the scoop: a bag pours straight into the jar (ux §25.3, §25.4). Same rules as §24.4: one flat GLB, translation only, one `M_Prop` surface per prop on the vertex contract, no images. Every preview measures 0.000% reserved hues (§2.3).

#### 24.6.1 Why the spoon looked squarish

Captured in Godot 4.7.2 with the game's own `props.gdshader` at the iPhone 13 Pro's 1170 x 2532 (`art/godot/spoon_capture.gd`), at the 6C stir, discard and rest poses:

| Suspect | Finding |
|---|---|
| **Mesh (the cause)** | The bowl was a 10-sided outline with a hard crease at the rim. The handle was a separate 6-sided flattened prism with flat, hard-edged caps, and a step where it met the bowl |
| **Normals (made it worse)** | Smoothing across 60 degree facets left a dark band along the handle |
| **Shader (no change needed)** | `props.gdshader` is right. Its object-space triplanar oak draws chevron grain across a diagonal handle, which makes facets easier to see. Optional for T2: run the grain along `handle_dir` (§24.6.8) |
| **Texture** | Not involved |

#### 24.6.2 The new spoon

One continuous loft, no caps, smooth normals. Each section has 12 points: the bowl's underside, a soft rim and the dish, then the same points round an elliptical handle, so the bowl flows into the handle with no seam.

| Part | Built as |
|---|---|
| Bowl | An oval 55.5 x 35.6 mm (tip 26.5 mm, neck side 29.0 mm), underside 8.8 mm deep, dish 6.0 mm, rim 1.6 mm. 10 stations along its outline, 20 degrees apart at most, so the outline stays round in the stir view |
| Neck | Never thinner than the handle, and blended 60% toward the handle's round section, so the top goes from dished to round over two stations (a side view showed a waist and a crease) |
| Handle | Round-oval, 8.2 x 6.0 mm at the neck, 11.6 x 7.0 mm near the end, a rounded end at 175 mm. Length 202 mm |
| Rest | On the counter in front, bowl and handle end both touching (tilt -1.0 degrees), handle toward the front right (yaw 48). Bowl rim center (-0.035, 0.0084, 0.120) |
| Tris | 336 (6C: 112) |

Before and after in Godot, same poses, 2x crops: `art/previews/props_v1_spoon_godot.png` (left 6C, right 6D; rows: stir, discard trip, rest). Blender close-up: `art/previews/props_v1_spoon.png`.

#### 24.6.3 A bag per flour

No words on any bag (ux §25.3: the name shows on touch). Each one differs by height, silhouette and print as well as color, so a bag is never told by color alone (hard rule 7).

| Node | Look | Footprint, height | Print | Tris |
|---|---|---|---|---|
| `Prop_Flour_Bag_white_bread` | Tall white paper bag `#F2EBDD`, rolled top | 74 x 52 mm, 129 mm | One wide sage band `#8E9F86` | 142 |
| `Prop_Flour_Bag_whole_wheat` | Kraft paper bag `#C4A47C`, rolled top | 78 x 56 mm, 107 mm | A cream label `#F3EADB`, 42 x 34 mm | 128 |
| `Prop_Flour_Bag_rye` | Short, wide dark kraft bag `#9A7D5E` | 88 x 62 mm, 80 mm | Two thin cream bands | 166 |
| `Prop_Flour_Bag_spelt` | Round linen sack `#E3D8C3`, gathered top | Ø 80 mm, 98 mm | Three thin vertical sage stripes | 178 |

Each bag is open, its flour 12 mm below the roll with a 4 mm soft heap, in §20's dry flour colors (plain code 0, baked: white_bread `#F4EFE6`, whole_wheat `#D9C6A6`, rye `#C8B9A5`, spelt `#EDE1C6`, with speckle for the darker flours). Each faces the counter view's camera. Kraft's hue is 31 to 33 degrees at 37 to 39% saturation, outside the reserved hues.

**Bag extras** (Godot space, meters): `flour`, `mouth_center_m`, `mouth_half_m` (half the opening along `mouth_u` and `mouth_w`), `mouth_u` and `mouth_w` (unit, `mouth_w` points out of the front), `pour_lip_m` (the middle of the front edge, ux §25.3's one pour lip), `flour_y_m`, `grip_m`, `height_m`, `footprint_m`, `front_yaw_deg`.

#### 24.6.4 The counter layout (ux §25.3, measured)

Measured by `art/godot/layout_check.gd`. It loads both GLBs in Godot, puts the jar on the scale and the lid at `Spot_Lid_Feed`, frames ux's counter view (yaw -12, pitch 30, 33.4 degrees with `KEEP_HEIGHT`, the orbit camera's off-axis frustum, the jar on its scale centered in the free region) and renders flat ID colors at 2 px per pt. With `--fit=t2` it fits the jar the way T2's `HandFeedView.counter_pose` does (0d2fdd6: a 12-gon jar and the scale's box), so those numbers are the game's. Its own mesh fit frames about 1.5% bigger for the same fraction. Pictures at the D-122 framing (T2's fit, 160 pt floor): `art/previews/props_v1_layout_se.png` and `props_v1_layout_promax.png` (the rects are drawn in white, the free region's edges in gray).

| Prop | Godot position (x, z) |
|---|---|
| `Prop_Flour_Bag_white_bread` | (0.117, 0.090): front right, nearest the jar and lowest on screen (rule 8, the first bag) |
| `Prop_Flour_Bag_whole_wheat` | (-0.128, -0.120): left, behind the bowl |
| `Prop_Flour_Bag_rye` | (0.212, -0.380): back right, against the wall |
| `Prop_Flour_Bag_spelt` | (-0.080, -0.398): back left, against the wall |
| `Prop_Water_Jug` | (0.140, -0.080): right of the jar (6C: (0.120, 0.070)) |
| `Prop_Spoon` | (-0.035, 0.120): in front, handle to the front right |
| `Spot_Lid_Feed` | (-0.130, 0.130): front left |

**The free regions are T3's built ones** (QA-P6-46, ux §25.3 at 8dff08b): SE y 156 to 507 (351 pt), Pro Max y 198 to 762 (564 pt). The tallest live plate (5 lines, 168 pt, ux §25.7) ends at y 196 and y 238. ux's first estimates were 382 and 595 pt. At those, 40% passed every rule (00f9896, 8f8f0e6), and the same check at 40% on them still passes rules 2 to 8 today.

Rule 2 at the built regions, T2's fit. Each cell gives the padded rect (visible size plus 8 pt a side, 60 x 60 needed), then its own area in pt² (the part not on the jar and not in another prop's rect, 3,600 needed). **Bold** fails.

| Prop | SE 40% | SE 42% | SE 43% | SE 160 pt (45.6%) | Pro Max 40% | Pro Max 43% |
|---|---|---|---|---|---|---|
| white_bread | 70 x 104, 3,676 | 72 x 109, 4,106 | 74 x 112, 4,393 | 78 x 118, 5,039 | 104 x 159, 9,918 | 111 x 170, 11,444 |
| whole_wheat | 68 x 78, 4,618 | 70 x 82, 5,055 | 72 x 83, 5,209 | 74 x 87, 5,671 | 99 x 116, 10,640 | 105 x 123, 12,052 |
| rye | 66 x 68, 3,926 | 68 x 70, 4,120 | 69 x 70, 4,249 | 72 x 73, 4,658 | 94 x 97, 8,592 | 100 x 102, 9,659 |
| spelt | **58** x 78, 3,863 | 60 x 81, 4,108 | 61 x 82, 4,237 | 63 x 86, 4,650 | 83 x 115, 8,601 | 88 x 120, 9,486 |
| Jug | 73 x 91, **3,243** | 76 x 94, **3,520** | 76 x 96, 3,712 | 80 x 100, 4,084 | 107 x 135, 8,192 | 113 x 144, 9,421 |
| Spoon | 135 x 62, 7,637 | 141 x 64, 8,405 | 144 x 66, 8,715 | 152 x 69, 9,825 | 209 x 90, 18,018 | 224 x 97, 20,580 |
| Lid | 73 x **59**, 4,384 | 76 x 62, 4,774 | 78 x 63, 4,914 | 82 x 66, 5,412 | 108 x 86, 9,483 | 115 x 93, 10,904 |

Every rect sits inside its region. The Pro Max passes at 42% too (smallest: spelt 86 x 119, the jug's own area 8,854). A 160 pt floor leaves the Pro Max at 40%, since 40% of 564 pt is 225.6 pt.

The other rules, same runs:

| Check | SE 40% | SE 42% | SE 43% | SE 160 pt | Pro Max 40% | Pro Max 43% |
|---|---|---|---|---|---|---|
| Closest prop to the jar's outline, pt (rule 3, 12 needed) | 19.5 jug | 20.5 jug | 20.9 rye | 21.3 rye | 30.2 rye | 30.8 rye |
| Scale display visible (rule 4) | full | full | full | full | full | full |
| `Spot_Pour_Bowl` on the bowl's pixels (rule 5) | yes | yes | yes | yes | yes | yes |
| Highest prop pixel, y (rule 6 needs 180 on the SE, 222 on the Pro Max; the 5-line plate ends 196 and 238) | 219.0 rye | 214.5 rye | 212.0 rye | 206.0 spelt | 302.5 spelt | 292.0 spelt |
| Jug's top against the top third's end at y 386 (rule 7, Pro Max) | | | | | 393.5 | 387.5 |

"Full" is 98% or more of the display's pixels, the rest being its bezel edge at 2 px. On the Pro Max the white bag's top stays at y 458 or more in every run, well under the top third. With the mesh fit the verdicts are the same, except that at 43% the Pro Max's jug top lands at y 385.5, 0.5 pt into the top third.

**Pass ranges at the built regions** (T2's fit, swept from 28 to 58%):
- **SE: 43 to 52% for rules 2 to 8.** Below 43%, rule 2 fails on the jug's own area and spelt's width. By 54%, the spoon leaves the region's bottom (53% wasn't run). The 5-line plate caps the SE lower, at about 50% (176 pt, below).
- **Pro Max: 28% (the lowest run) to 43%.** Above 43%, the jug enters the top third (rule 7). From 46%, the side bags leave the region.
- They meet only at 43%, where the margins are 1 pt (spelt's width), 3% (the jug's own area) and 1.5 pt (Pro Max reach). ux's 42 to 43% doesn't hold: 42% fails the SE's jug, and 43% is a knife edge.

**The framing, decided in D-122 (T2's 797bf05): the jar on its scale at 40% of the region, but at least 160 pt tall.** That gives SE 45.6% (1.56 m, target y 0.0855) and leaves the Pro Max at 40% (1.58 m).
- Rule 2 binds only on the SE, and it's an absolute size, so the floor is in pt too. In `counter_pose`: `want = maxf(COUNTER_FRAC * region_frac, COUNTER_MIN_PT / screen_h_pt)`.
- The SE's window is 151 pt (rule 2) to about 176 pt (the highest prop reaches the 5-line plate's y 196). Measured: 151 pt has 16 pt under the plate, 170 pt has 4 and 175 pt has 1.
- 160 pt sits inside that window: spelt is 63 pt wide, the jug's own area is 4,084 pt², and the highest prop (spelt, y 206) is 10 pt under the 5-line plate and 26 pt under rule 6's line. 165 pt passes too, with 7 pt under the plate.
- `OrbitCamera` doesn't clamp the feed pose's zoom (home_dist / distance) at 0d2fdd6, so these distances need no other change.
- ux §25.7's estimate puts the SE's highest prop pixel at about y 219. That is the 40% frame, which fails rule 2. With the floor it's y 206.

**The jar and the band** are on ux's touchable list too. The jar's rect is far over 60 x 60. The band is about 6 mm tall, so it can't have its own 60 pt rect; architecture §17.7 picks the band by the jar's first 10 pt move, which this layout doesn't change.

#### 24.6.5 Clearances (the build and `verify_glb.py`)

| Check | Result |
|---|---|
| Counter gaps, height by height | Every pair 5 mm or more. Closest: scale to bowl 20.1 mm; every other pair over 30 mm |
| Wall | Every prop 4 mm or more in front of the kitchen wall's arc: spelt 9.6, rye 13.2 mm |
| Tip, 0 to 35 degrees | As §24.4: the glass rolls on the scale (lowest point y 0.02000), 29.7 mm from the bowl at 35 degrees |
| The pour (ux §25.3, a recommendation, not T2's motion) | Each bag turned so its lip faces the mouth's center, the lip 10 mm inside the mouth's inner edge (Ø 68 mm) and 10 mm above the rim, tipped 100 and 125 degrees about the lip: every bag point stays 8.5 mm or more above the rim, and the stream falls from the lip 10 mm inside the mouth. Past 90 degrees the whole bag is above its lip, so nothing touches the glass as long as the lip clears the rim |
| `Spot_Lid` (6B) | Now overlaps the jug's footprint. Fine for 6B (no props), but the feed must use `Spot_Lid_Feed` |
| Travel to the mouth, against ux §25.11's 1.5 m/s limit | Straight line from each rest mouth (the jug's spout) to 10 mm above the jar's mouth, and the shortest cubic in-out time that stays at 25 mm a frame (3 x distance / 1.5 m/s): white_bread 0.164 m, 0.33 s; whole_wheat 0.199 m, 0.40 s; rye 0.451 m, 0.90 s; spelt 0.419 m, 0.84 s; jug 0.145 m, 0.29 s. The 350 ms arc fits the white bag and the jug only. The 60 mm arc adds a little more |

#### 24.6.6 Contract changes (`kitchen_props.glb`)

| Change | Node |
|---|---|
| Removed | `Prop_Flour_Canister`, `Prop_Flour_Scoop` |
| Added | `Prop_Flour_Bag_white_bread`, `Prop_Flour_Bag_whole_wheat`, `Prop_Flour_Bag_rye`, `Prop_Flour_Bag_spelt` (extras §24.6.3) |
| Added | `Spot_Lid_Feed` (-0.130, 0.011, 0.130): where `Jar_Lid_Loose`'s origin goes on the counter during the feed (its foot at y 0, no yaw), extras `lid`, `meaning` |
| Moved | `Prop_Water_Jug` to (0.140, 0, -0.080); `Spot_Jug_Spout` to (0.0993, 0.1115, -0.0567) |
| Rebuilt | `Prop_Spoon`, at rest on the counter. Extras `handle_dir` (0.743, -0.018, 0.669), `up_dir` (out of the bowl, 0.013, 1.000, 0.012), `length_m` 0.2017, `bowl_m`, `rest_tilt_deg` |
| Unchanged | `Prop_Scale`, `Prop_Discard_Bowl`, `Prop_Discard_Fill`, `Spot_Scale_Top`, `Spot_Tip_Pivot`, `Spot_Pour_Bowl`, `Spot_Scale_Display` and the vertex contract. Code 0.5 stays in the contract, unused (the bags' flour is plain) |

#### 24.6.7 Counts

| Prop | 6C | 6D |
|---|---|---|
| Scale | 488 | 500 (tare dome 8 to 12 segments) |
| Bowl, fill | 408, 120 | 476, 140 (24 to 28 segments) |
| Jug | 516 | 528 (handle 6 flat sides to 8 round) |
| Spoon | 112 | 336 |
| Canister, scoop | 480, 140 | removed |
| Bags | | 142 + 128 + 166 + 178 = 614 |
| **Total** | **2,264** | **2,594** (cap 2,600, QA's test caps 2,600 too) |

9 mesh surfaces plus the `Label3D` (6C: 7 plus the label). The visible feed set, with the band at 768:

| Cover | Feed set | Budget |
|---|---|---|
| Loose lid | 12,464 + 272 + 2,594 = 15,330 | 16k |
| Tight lid | 10,928 + 272 + 2,594 = 13,794 | 16k |
| Cloth | 12,968 + 272 + 2,594 = 15,834 | 16k |

Without the band trim the cloth set would be 16,218, over budget.

**Other props, looked at for blocky reads:** the bowl and the fill went from 24 to 28 segments, the tare dome from 8 to 12, the jug's handle from a flat hexagon to a round 8-sided tube. The scale (32 segments) and the jug's body (24) read round at feed distance. The spelt sack's 14-sided outline is the one left (§24.5).

#### 24.6.8 For T2 (godot-developer)

- **Adopt the contract** (§24.6.6): `HandFeedProps.MESHES` and `POS` still list the canister and the scoop, so `test_hand_feed_props.gd` fails on this GLB until they change.
- **The lid rests at `Spot_Lid_Feed`** during the feed, not `Spot_Lid` (that one is inside the jug now).
- **The stir pose:** at lean 0.32 and 17 mm off the axis, the handle crosses the glass wall about 67 mm above the spoon's bowl (visible in the stir row of `props_v1_spoon_godot.png`), and the scrape pose pushes it through the glass too. A lean of about 0.10, and an inward lean for the scrape, keep it inside.
- **The bag arcs need a time per bag:** with a cubic at 350 ms, whole_wheat peaks at 28 mm a frame and rye and spelt at 60 to 64 (§24.6.5). The layout can't bring the back bags closer: in the counter view the space behind the jar is the jar's, and the Pro Max has no width to spare. **Settled by ux §25.11 (9bcf154):** the bag and jug arcs use a trapezoid profile (ease in for a third, steady, ease out for a third, peak 1.5 x path / time) over max(350 ms, 1.2 ms per mm of path). Every arc peaks at about 1.25 m/s: about 0.55 s for rye and spelt, 350 ms for the rest. A cubic at 0.9 s read as lag.
- **Optional, the oak grain:** for code 1 the UVs are unused, so the shader could run the grain along `handle_dir` instead of object-space triplanar, which drew chevrons across the old diagonal handle.

#### 24.6.9 Tools and previews

- `art/blender/scripts/build_props.py`: about 100 s with previews, 1 s with `-- --no-preview`. Ends `PASS: props 2594 tris, fill edge hidden True, tip clear True, counter gaps True, pour clear True, wall clear True`.
- `python3 -I art/blender/scripts/verify_glb.py assets/3d/kitchen_props.glb`: the 6D contract, fixed positions, bag extras, counter gaps with the lid at `Spot_Lid_Feed`, the feed sets.
- `art/godot/layout_check.gd` (dev only): `Godot --path . -s <absolute path>/art/godot/layout_check.gd -- --out=<dir> [--frac=0.40] [--min-pt=160] [--fit=t2] [--top-se=156] [--top-pm=198]`. Windowed, about 3 s. Ends `LAYOUT PASS` (exit 0) or `LAYOUT FAIL` (exit 1). The regions are the built ones (§24.6.4), and `--top-se` and `--top-pm` move their tops. Besides rules 2 to 7 it checks that the highest prop sits under the 5-line plate. Run at the D-122 framing: `--frac=0.40 --min-pt=160 --fit=t2`.
- `art/godot/spoon_capture.gd` (dev only): the spoon at T2's poses and the counter, with the game's shader.
- Both Godot tools draw with `RenderingServer.force_draw()`: macOS skips frame-loop draws while the window is hidden, and waiting on `frame_post_draw` hung 3 of about 15 runs.
- Previews: `art/previews/props_v1_counter.png` (the counter view, Cycles), `props_v1_bags.png` (the four bags), `props_v1_spoon.png`, `props_v1_spoon_godot.png`, `props_v1_layout_se.png`, `props_v1_layout_promax.png`. The `props_v0_*` set and `props_v0_check.png` are re-rendered with the 6D props.

### 24.7 The dry crumb, the wet end and low fills (D-116, spec v1.3 §22.9)

Free feeding (D-115) lets the jar's hydration go anywhere. D-116 adds two consistency keys and asks art for their look: `dry_crumb` (dry_f under 0.5, keyed on dry_f in every state, D-117) and `watery` (h_eff 250 and up). This section is the look, the new fields, the targets for T2's shader, the check of today's look at the other ends, and the probe rows for QA.

**Summary**

| End | Today | Needs |
|---|---|---|
| Dry crumb | Shows a plain smooth paste (sheet column 1). Wrong: a crumb can't look like a paste | Field `crumb`, the lump look below |
| Watery (250% up) | A smooth paste with bubbles at the glass. Not wrong, but it doesn't read as a batter | Field `liquid`: flat, glossier, fewer and smaller pockets at the glass, pinholes on top, a meniscus |
| Low fills (under 30 g) | **A bug:** the side folds under the foot, so a second, lower edge shows inside the glass at 5, 10 and 20 g | A clamp in the shader, no field. From 30 g up nothing changes |

#### 24.7.1 What a dry crumb looks like

Flour with too little water doesn't make a paste. It makes a shaggy pile of small damp lumps stuck to each other, with air between them and some loose flour. In the jar:
- **Lumps of 2 to 6 mm**, rounded, piled on and against each other, two sizes. Never a crack network or tiles (that reads as dried mud, the first prototype's mistake).
- **Matte and floury.** No sheen, no clear coat, little light through it.
- **The flour's own color.** The paste's tint, a touch warmer when damp and paler as it gets floury. Never gray, never white.
- **Damp end** (crumb 0.5, h_eff 30): bigger, darker shadowed gaps between the lumps.
- **Floury end** (crumb 1, h_eff 20 and below, or flour with almost no water): loose flour fills the gaps and dusts the tops, so it reads paler and powdery.
- **On the glass** the lumps press flat, so the side shows flattened lumps with gaps, lower relief than the top.
- **Flat and still.** No rise, no bubbles, no breathing, no pops. Spec §22.4 holds a crumb at rise 1.0 with no gas (sim.py since 3d2ad3e). The damp end keeps half of a paste's faint resting mound (§24.7.3), and the floury end is flat.
- **Mold and unhealthy draw on top.** Mold colonies over the lumps as on a paste. `dullness` grays the crumb a little more than a paste (0.30 against 0.15), never a new hue.

Between h_eff 30 and 40 (crumb under 0.5) the starter is still a stiff paste: spec §22.9 says a 1:1 feed at 33% still rises 1.89x. The look is off below crumb 0.35 and fully on at 0.5, where `dry_crumb` and `crumbly` start.

#### 24.7.2 Values for T1 (`VisualParams`, `VisualMapper`)

Two new fields, floats 0..1, neutral 0 (sent to t1-6d as pending stubs):

| Field | Mapper | Meaning |
|---|---|---|
| `crumb` | `1.0 - Sim.dry_factor(state)` in every state | 0 for any paste. 0.5 at h_eff 30 (the key's threshold), 1 at h_eff 20 and below |
| `liquid` | `smoothstep(125.0, 250.0, h_eff)` | 0 up to 125%, 1 exactly where `watery` starts |

Mapper terms (on top of today's, §20.2), with `c_on = smoothstep(0.35, 0.5, crumb)`:

```
dome           *= (1 - crumb) * (1 - liquid)
lumps          *= (1 - liquid)               # the shader swaps lumps for the crumb pile where c_on
base            = (0.35 + 0.35 * up) * (1 - 0.35 * stiff + 0.25 * loose)
sheen           = (base + (0.85 - base) * liquid) * (1 - 0.85 * dull) * (1 - smoothstep(0.0, 0.5, crumb))
bubble_size    *= (1 - 0.5 * liquid)
activity       *= (1 - c_on)                 # no pops, no breathing on a crumb
bubble_density *= (1 - c_on)
dullness        unchanged: mold_risk only, never from the crumb (hard rule 2: dullness is the unhealthy tell)
```

`level_m` stays 0.2 mm per gram for a crumb too. The scientist has no source for a crumb's density and recommends keeping the level from the mass; a loose pile would sit a little higher, but a level that jumps when the consistency changes would read as a bug.

#### 24.7.3 Mapped values (sim.py v1.3 states with the 3d2ad3e crumb fix, 22 °C, white unless named)

| Look | Feed (kept + flour + water) | h_eff | State | crumb | liquid | rise | dome | lumps | sheen | bubble_density | bubble_size |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Paste, fed | 50 + 50 + 50 | 100 | `freshly_fed` | 0 | 0 | 1.03 | 0.12 | 0.70 | 0.36 | 0.33 | 0.12 |
| Stiff paste | 50 + 46 + 0, 2 h | 35 | `active` | 0.25 | 0 | 1.32 | 0.21 | 0.49 | 0.14 | 0.41 | 0.27 |
| Damp crumb | 50 + 61 + 0, 2 h | 29 | `dormant` (dry) | 0.55 | 0 | 1.00 | 0.045 (see the note) | 0.49 | 0 | 0.05 (0 after c_on) | 0.10 |
| Floury crumb | 50 + 100 + 0, 2 h | 20 | `dormant` (dry) | 1.0 | 0 | 1.00 | 0 | 0.49 | 0 | 0.05 (0) | 0.10 |
| Whole wheat crumb | 50 + 100 + 0 | 18.2 | `dormant` (dry) | 1.0 | 0 | 1.00 | 0 | 0.49 | 0 | 0 | 0.09 |
| Rye crumb | 50 + 100 + 0 | 16.7 | `dormant` (dry) | 1.0 | 0 | 1.00 | 0 | 0.49 | 0 | 0 | 0.08 |
| Runny | 50 + 50 + 100, peak | 167 | `at_peak` | 0 | 0.26 | 1.93 | 0.34 | 0.08 | 0.73 | 0.28 | 0.52 |
| Batter | 20 + 20 + 80, peak (6.5 h) | 300 | `at_peak` | 0 | 1.0 | 1.39 | 0 | 0 | 0.85 | 0.22 | 0.15 |
| Thin batter | 20 + 20 + 160, at 6.2 h (no real peak) | 567 | `hungry` | 0 | 1.0 | 1.03 | 0 | 0 | 0.85 | 0.16 | 0.06 |

**The damp crumb's dome is its resting shape.** At rise 1.0, `up` and `fallen` are 0, so today's mapper (`VisualMapper`: `0.1 + 0.7 * up - 1.2 * fallen * ...`) gives the 0.1 resting dome every starter has, times the flour's `DOME_K` (1 for white) and `1 - 0.4 * loose` (1 for a stiff mix). The crumb term then scales it by `1 - crumb` (0.45), which gives 0.045. Neither rise nor gas adds to it, because the sim gives a crumb neither (spec §22.4). At crumb 1 the dome is 0.

At 300% after 48 h the full hooch layer covers the top (spec §22.9) and hides the batter look, as on any hooch.

#### 24.7.4 Values for T2 (`starter.gdshader`, `starter_common.gdshaderinc`)

The source is `art/godot/starter_6d_proto.gdshader`: today's shader with the include inlined, every addition marked `6D`. It never loads in the game (`art/` has `.gdignore`). Port the marked parts. New uniforms `crumb` and `liquid` (default 0); `FOOT_TOP_M` should come from the GLB extra `starter_foot_top_m` (0.004 m).

| Constant | Value | Use |
|---|---|---|
| `LOW_FILL_M` | 0.010 | Below a 10 mm fed level (50 g) the shape amplitudes scale down |
| `MENISCUS_W_M` | 0.008 | Width of the low-fill corner fillet |
| `MENISCUS_LIFT_M` | 0.0015 | How far a batter climbs the glass, within 4 mm of it |
| `CRUMB_HEAP_M` | 0.0036 | The crumb pile in the vertex (fbm at 110 per m), × (1 - 0.4 c_dry) |
| `CRUMB_CELL_M` | 0.0050 | Big lumps on the cap (side: 48 cells around, 5.0 mm) |
| `CRUMB_FINE_M` | 0.0016 | Small lumps on the cap (side: 149 cells around) |

**Vertex and shape** (`cap_height` takes the same terms, for normals):
- `cap_offset` takes `* fill_k()`, with `fill_k = clamp(level_m / LOW_FILL_M, 0.1, 1.0)`: dome, lumps, the crumb pile and breathing shrink with a thin layer. 1 from 50 g up.
- The lump term becomes `lumps * LUMPS_MAX_M * (fbm3(xz * 70) - 0.5) * 0.5 * (1 - c_on) + c_on * CRUMB_HEAP_M * (1 - 0.4 c_dry) * (fbm3(xz * 110 + 5) - 0.5)`, still times `smoothstep(0, 0.3, r)`.
- For `w > 0`: `VERTEX.y = max(VERTEX.y + w * meniscus(xz), low_floor(xz))`, where `low_floor(xz) = FOOT_TOP_M * smoothstep(starter_r - MENISCUS_W_M, starter_r, |xz|)` and `meniscus(xz) = liquid * (1 - hooch_flat) * MENISCUS_LIFT_M * smoothstep(starter_r - 0.004, starter_r, |xz|)`. The clamp is inactive from 30 g up.

**Fragment, the crumb** (only when `c_on > 0`, a branch on uniforms):
- `crumb_blob()`: on a jittered grid (center jitter 0.8 of a cell), each cell holds one rounded lump of radius 0.42 to 0.66 cells (fine: 0.45 to 0.70), squashed to 0.72..1 on a random turn (from a hash, no sin or cos). Lumps may overlap their neighbors; the highest dome `sqrt(1 - rho²) * (0.75 + 0.25 rand)` wins. Two layers: big, and fine at 0.5 height; the fine grid turned against the big one so no rows line up.
- Normal: the winning lump's direction times `min(rho / sqrt(max(1 - rho², 0.08)), 2.2) * mix(0.30, 0.80, top_w) * (big ? 1 : 0.6) * (1 - 0.25 c_dry)`, zero in gaps and under a feed layer.
- Albedo: `tint * tone * mix(vec3(0.95, 0.925, 0.88), vec3(1.03), c_dry) * (0.95 + 0.09 rand)`, times crevice shading `mix(mix(0.66, mix(0.80, 0.74, top_w), c_dry), 1, smoothstep(0, 0.55, h))`. Gaps (`h` under 0.08): `tint * mix(0.46, 0.52, top_w)` when damp, `tint` when floury (`mix` by 0.75 c_dry). Loose flour dust on the tops at the floury end. `dullness` grays it by 0.30. Bran flakes, the dry skin and mold as on the paste.
- Bubbles off where `c_on` (side and top features), crackle off.
- Light: roughness 0.82 (side) to 0.93 (cap), specular 0.22, no clear coat, back light × (1 - 0.6 c_on), rim × (1 - 0.6 c_on).

**Fragment, the batter** (`liquid`): top pits at `bubble_density * mix(0.9, 1.8, liq) + 0.08 liq` and `bubble_size * mix(0.8, 0.45, liq)` (more, smaller pinholes), lighter pinholes (`pocket` toward `paste * 0.97` by 0.45 liq), side pockets half as deep, the paste 14% toward its own gray, roughness to 0.10 (cap) and 0.34 (side), back light × (1 + 0.6 liq).

**Cost.** The crumb runs 2 × 9 cells of hashing per pixel, only while `crumb` is 0.35 or more. The paste path pays nothing new but `fill_k` and one `max`. T2 measures a crumb at the home pose and at the close-ups on the iPhone 13 Pro (the 30 fps cap holds, D-112's rule). If it misses: drop the fine layer on the side first.

#### 24.7.5 Low fills (the 6D scrape floor is 5 g)

`Starter_Body`'s foot top is fixed at 4 mm and its side stretches from there to the level. Below a 6 mm column (30 g) the side and rim land under the foot and fold back, which shows as a second edge inside the glass at 5, 10 and 20 g (`starter_6d_lowfill_check.png`, "today" columns). The clamp in §24.7.4 turns that into one clean edge with a 4 mm corner meniscus against the glass, and `fill_k` keeps a thin layer from carrying a full dome. 30 g and up render exactly as today. No mesh change.

The band sits at `floor_y + level_m`, centered: at 5 g its lower edge is at 6.75 mm, 0.25 mm into the glass's 7 mm outer fillet, where the glass recedes by 0.005 mm. Not visible.

#### 24.7.6 Look-probe rows (QA, AC-42.19's look side)

Captures by `art/godot/look_6d_capture.gd`, Mobile Tier B and Tier A, windowed on the Mac (estimates). Side: the `bubbles` framing; top: into the mouth at 70 degrees. Crops: side x 180..460, y 390..480 of 640 × 800 (between the band and the bottom fillet); top x 230..410, y 380..520. "Paste" is the §16.1 split; "V sd" is the standard deviation of V over the crop; "dark" is the share at least 15 V points under the 80th percentile.

| Row | Look | Target | Measured, Tier B / Tier A |
|---|---|---|---|
| CR1 | Stiff paste, crumb 0.25 | Reads as the paste, no lumps. A same-as-today comparison: `c_on` is 0 under crumb 0.35 (§24.7.2), so the 6D shot must match today's shot of the same state. Side and top, the mean of \|V 6d - V today\| over the whole shot is 1 point or less. Don't read the side crop's V sd here: at rise 1.32 the level band sits inside y 390..480, so that crop measures the band (V sd 17.1), not the paste | Same render as today at crumb 0.25. QA (crumb_look_check): 0.19 and 0.05 points |
| CR2 | Damp crumb, crumb 0.55 | Side V sd at least 5.5 and dark 8 to 20% (paste: 3.0 and 0.2%). Paste H 33 to 40, S 11 to 18%, V 78 to 88% | `#D1C6B5` H 37 S 14% V 82%, V sd 6.9, dark 12.0% / V sd 7.5, dark 13.7% |
| CR3 | Floury crumb, crumb 1 | Side V sd at least 4.0, dark under 6%, at least as light as CR2 | `#D5CBBB` H 37 S 12% V 84%, V sd 4.9, dark 1.9% / V sd 5.7, dark 3.5% |
| CR4 | Top, damp and floury | V sd at least 2.5 (paste 2.0); no clear-coat highlight on the cap | 3.5 and 2.9 / 3.7 and 3.8 |
| CR5 | Whole wheat and rye crumbs | Whole wheat H 30 to 38, S 16 to 24%, V 74 to 84%. Rye H 30 to 36, S 16 to 24%, V 66 to 78%, never under V 64 | `#CAB8A1` H 34 S 20% V 79%; `#B8A894` H 33 S 20% V 72% |
| CR6 | Unhealthy crumb | At least 1 S point grayer than CR3, same hue band. No new hue | `#D3CBBD` H 37 S 10% V 83% |
| CR7 | Moldy crumb | The `moldy` tells of §7 (3 or more colonies with halos), over the lumps | Visible in the sheet |
| CR8 | Still | No pops and no breathing while `crumb` is 0.5 or more | Mapper rule, §24.7.2 |
| CR9 | Home pose | The crumb reads as lumps, not a paste, at the §7 pose | `starter_6d_home_check.png` |
| W1 | Batter, 300% and 567% fed | No lumps or dome on the cap. Side V sd no higher than the paste's. Paste 1 to 3 V points lighter than the 100% paste | V sd 2.7 and 2.5 against 3.0; V 87% against 85% |
| W2 | Batter edge | The surface climbs the glass about 1.5 mm | Visible in the top captures |
| LF1 | 5, 10, 20 g | One edge, no second ring inside the glass | Fixed in the prototype; today fails |
| LF2 | 30 and 50 g | Identical to today | The clamp and `fill_k` are 1 and inactive there |
| S1 | Every capture | §2.3 and no pink (hue 330 to 20 with S over 25%) | 0.0% on all 78 crops (39 looks, side and top, both tiers) |

#### 24.7.7 Tools and previews

- `art/godot/starter_6d_proto.gdshader`: the prototype shader (dev only, never imported).
- `art/godot/look_6d_capture.gd` (dev only): `Godot --path . -s <absolute path>/art/godot/look_6d_capture.gd -- --looks=<looks.json> --out=<dir> [--sheets=<dir>] [--game-6d]`. Windowed, about 20 s (17 s on the Mac). Renders each look with the game's shader ("today") and the prototype ("6d"). Pass `--looks=<absolute path>/art/godot/looks_6d.json`: VisualParams per look from sim.py v1.3 through a Python port of the mapper, today's and the proposed, with every §24.7.2 term (`python3 -I art/godot/looks_6d.py [--sim=<dir>] > art/godot/looks_6d.json`, values in §24.7.3). The committed file was made with `--sim=` pointing at 3d2ad3e's sim.py, before that commit reached this branch. **Since Phase 8 wave 3** the prototype is `art/godot/starter_p8_proto.gdshader` by default (`--proto-6d` keeps the old `starter_6d_proto.gdshader`), `looks_6d.json` carries `side_density` and `side_size`, and the capture renders one unsaved warm-up shot first. Why, and the numbers, in §25.9.8.
- **Checking T2's port (QA).** Once the game shader has the §24.7.4 terms, add `--game-6d`: the "6d" shots then use the game's own shader, with the same looks file and file names, and `crumb` and `liquid` reach it through `VisualParams`. Measure those shots against §24.7.6. Without the flag, the "today" column is the game shader with `crumb` and `liquid` at 0, so it draws a paste, not a crumb.
- `art/blender/scripts/render_crumb_reference.py`: the Cycles reference, about 40 s. `Blender -b -P art/blender/scripts/render_crumb_reference.py`.
- Previews: `art/previews/starter_6d_reference.png` (Cycles: paste, damp crumb, floury crumb, whole wheat and rye crumbs, batter; side above, top below), `starter_6d_crumb_check.png` (rows: stiff paste, damp, floury, flour only, whole wheat, rye, watch, unhealthy, moldy, paste; columns: today top and side, 6D top and side), `starter_6d_wet_check.png` (fed 100, 167, 300, 567%, then the same at peak, then 300% after 48 h), `starter_6d_lowfill_check.png` (rows 5, 10, 20, 30, 50 g; columns fed today, fed 6D, peak today, peak 6D), `starter_6d_home_check.png` (home pose: floury crumb, damp crumb, batter, paste at peak, then the floury crumb as today draws it), `starter_6d_tierA_check.png`.

### 24.8 The consistency spoon (Phase 7 review, D-126)

The `consistency` inspection (ux §10, the `top` preset at 50 degrees) dips `InspectSpoon` (`src/view/inspect_spoon.gd`, T2) into the starter and lifts a strand. This is art's review of it as the running game draws it. Nothing in art's own files needed a change: the spoon is primitive meshes in T2's script, and `kitchen_props.glb` is untouched. The fixes below are asks for T2, and the strand that follows the state is a proposal for T1 and T2, not built.

#### 24.8.1 How it was captured (Mac estimate)

`art/godot/consistency_capture.gd` (dev only) runs `world.tscn` with the project's own settings: Mobile renderer, Tier B, 3D scale 0.75, 1170 × 2532 px (the iPhone 13 Pro at 3 px per pt), and the jar band the inspect sheet leaves (55 to 489.5 pt). Each case is a real sim state: `SimFixtures.mature()`, one feed, then `Sim.step` minute by minute until `Inspection.read(..., &"consistency")` gives the wanted key. It then opens the inspection the game's way (`_on_focus_requested(&"top")`), waits for the lid and the spoon, freezes the world and poses the spoon at three moments: mid-lift (1.40 s), full stretch (1.90 s) and falling (2.08 s). Every pose is drawn three times (all, no strand, no spoon) so the strand and the spoon are measured as masks.

| Case | Made from | State | Key |
|---|---|---|---|
| `fresh_thick` | 50 g kept, 50 g white bread at 100% | `freshly_fed` | `thick_batter` |
| `peak_webby` | the same, 366 min later | `at_peak` | `airy_webby` |
| `hungry_soupy` | the same, 1410 min later | `hungry` | `slack_soupy` |
| `fridge_cold` | the same in the fridge | `dormant` | `firm_cold` |
| `stiff` | fed at 40% | `freshly_fed` | `stiff_dough` |
| `crumb` | 50 g kept, 100 g flour, no water | `dormant` | `dry_crumb` |
| `loose` | fed at 160% | `freshly_fed` | `loose_batter` |
| `watery` | fed at 400% | `freshly_fed` | `watery` |
| `rye_peak` | rye at 100% | `active` | `airy_pasty` |

#### 24.8.2 What it looks like today (measured, Mac estimate)

| Measure | Value |
|---|---|
| Scale at the spoon | 9.5 to 10.3 px/mm, so 3.2 to 3.4 pt/mm on the 13 Pro |
| Strand at full stretch | 44 pt tall (`freshly_fed`) to 54 pt (`at_peak`), about 9 pt (3 mm) wide |
| Strand at mid-lift | Hidden behind the bowl: 1 px at `freshly_fed`, 5 pt at `at_peak`. The bowl's 28 mm long axis points at the camera |
| Strand color | `#B4A68C` against the surface `#E3D8C7`: 23% darker and yellower than the starter it came from (CREAM × tint on a matte material). Rye: `#99866B` against `#C7B5A0` |
| Spoon | Handle luma 0.36 to 0.40 (reads graphite), bowl up to 0.98 (chrome) |
| Reserved hues (§2.3) | 0.000% in all 27 crops |
| Lid | Every case: off at `Spot_Lid` (95, 11, -85 mm), not "slid 120 mm aside" as the board item says |

#### 24.8.3 Review against this bible

| # | Finding | Rule | Ask |
|---|---|---|---|
| 1 | The strand is the same in all 9 states. A dry crumb lifts a glossy strand; `watery` lifts the same strand as `stiff_dough`. Rye lifts a web, but §20.4 asks for "a short paste blob for rye" | Hard rule 2: the jar never shows what the sim didn't produce. §20.4 | §24.8.5 (T1 and T2) |
| 2 | The handle's lower end sits visibly inside the spoonful. It reads as a stick poked through a ring, not a spoon | Role rule: no primitive that reads as one | P-2 |
| 3 | The strand reads as a matte tan stick, darker than the starter, like the handle continuing under the bowl | §2.1 the starter is warm ivory, §16 creamy and glossy | P-1 |
| 4 | At `at_peak` the bowl at full lift is seen through the shoulder and neck glass, which slices it into bands. The sight line from the bowl's front rim meets the glass about 29 mm above the rim (the perspective camera sees the bowl at about 55 degrees, steeper than the preset's 50) | §1 the jar must be lovely | P-4, P-5 |
| 5 | Steel bowl and handle read as two materials, and the handle is dark | §2.3 low chroma, warm | P-3 |
| 6 | Two spoons in one kitchen: steel here, the oak round `Prop_Spoon` in the hand feed (§24.6.2) and the `freshly_fed` icon (§11) | §24.4 meant `Prop_Spoon` to replace these primitives | Open, see below |
| 7 | `hungry_soupy`: the bowl dips through the brown hooch layer and lifts a clean cream strand | Plausible (the spoon reaches the starter under the hooch) | None now; §24.8.5 gives `slack_soupy` a drip |

**Steel or oak (open, director with ux-designer):** recommend keeping a steel tasting spoon here, refined by P-2 and P-3. The oak `Prop_Spoon` bowl is 55.5 × 35.6 mm and would hide about twice the surface and the strand's base. The icon stays oak. If the director wants one spoon in the kitchen, T2 can load `Prop_Spoon` from `kitchen_props.glb` with its extras (`handle_dir`, `up_dir`, `bowl_m`), and art re-checks the hidden share. Until one of these is chosen, the primitive spoon is listed in §14.

#### 24.8.4 Polish asks for T2 (no new fields), mocked

`consistency_capture.gd --polish` draws P-1 to P-4 by changing the spoon's nodes and materials at run time; `src/` is not changed. Numbers are at full stretch, Mac estimate.

| Ask | Change | Measured |
|---|---|---|
| P-1 strand and spoonful | Albedo = `VisualParams.tint` (not CREAM × tint), roughness 0.35, `diffuse_mode = DIFFUSE_LAMBERT_WRAP` | Strand `#C0B6A5` against `#B4A68C` today (surface `#E3D8C7`); rye `#A59580` against `#C7B5A0`. Still darker, because a 3 mm cylinder lit from the side is half in shade. The full fix is the starter shader's `grade()` on the strand, T2's call |
| P-2 bowl and handle | Bowl 28 mm along the handle, 20 mm toward the camera; the handle joins the bowl's end, 2 mm up, not its middle. Bowl center at (-8, +12) mm from the jar axis | The handle no longer pierces the spoonful, and the strand clears the bowl sooner. Handle axis at the rim height 19 to 23 mm from the jar axis, inside the 34 mm neck |
| P-3 steel | One material for bowl and handle: metallic 0.6, roughness 0.35 | Handle luma 0.49 to 0.59 against 0.36 to 0.40 today |
| P-4 lift cap | The sight line from the bowl's front rim to the camera meets the glass at least 2 mm under the shoulder (138 mm). Solved from the camera's real position: bowl center at most 107.7 mm above the jar base at the `top` preset. Lift = clamp(107.7 mm - surface, 25 mm, 45 mm) | Only `at_peak` is capped (25.1 mm). The bowl is clean of bands. The handle still bands where it crosses the neck in view, which is real glass and reads fine |

**The cost of P-4, and P-5 (open, ux-designer and T2).** With the cap, the `at_peak` strand shows only 23 pt, the shortest of all, in the very state where it should be longest (`airy_webby`). A lower view fixes both: the `top` preset's yaw and distance at 20 degrees of pitch, aimed at the strand's middle. The mock shows a 150 pt strand (3.9 pt/mm) at every state, the bowl edge on, seen through the side glass, with no cap needed. This changes ux §10's 50 degree preset, so it is not polish. Recommend it for the state-driven strand (§24.8.5), where the strand is the whole point.

Previews (Mac estimate):
- `art/previews/consistency_spoon_godot.png`: today, 9 rows in the §24.8.1 order, columns mid-lift, full stretch, falling.
- `art/previews/consistency_spoon_frame.png`: the whole 13 Pro screen at `at_peak`, full stretch, with the sheet's area dimmed.
- `art/previews/consistency_spoon_polish.png`: today (left) and P-1 to P-4 (right) at full stretch, 9 rows.
- `art/previews/consistency_spoon_low_view.png`: P-5 at 20 degrees, `freshly_fed`, `at_peak`, `hungry`.

Command (windowed, about 35 s, one Godot window at a time): `Godot --path . -s <absolute path>/art/godot/consistency_capture.gd -- --out=<dir> [--sheet=<png>] [--frame=<png>] [--polish] [--compare=<dir of today's crops>] [--only=<case,...>] [--poses=<pose,...>] [--cap=<m>] [--pitch=<deg>]`. It prints CASE, LID, HANDLE, POSE and WROTE lines and exits 0.

#### 24.8.5 Proposal: a strand that follows the state (not built)

The readout names one of 9 consistency keys (spec v1.3 §14), but the view can't tell them apart. Two ways to fix it:

- **Option A, no sim change:** T2 guesses from today's fields (`crumb`, `liquid`, the rye tint, `activity`). It can find the crumb and the watery end, but not `stiff_dough`, `firm_cold`, `thick_batter` and `loose_batter` apart, and it copies the sim's rule into the view, where it can drift.
- **Option B, recommended:** T1 adds one non-uniform field, `VisualParams.consistency: StringName`, set by `VisualMapper` from the same function as `Inspection._consistency`, so the strand and the readout agree by construction (like `cover`). T2 maps the key to the table below. Budget: the same strand cylinder plus one small sphere for a blob or a drop, no textures, under 300 more tris, at most one more draw call, only while the spoon is out.

| Key | What the spoon shows | Reach | Base | Break | Surface |
|---|---|---|---|---|---|
| `dry_crumb` | No strand. A dry clump sits in the bowl, and 2 or 3 crumbs drop off as it lifts | 0 | n/a | n/a | The §24.7 crumb colors, matte |
| `stiff_dough` | A short, thick tear that snaps | 8 to 10 mm | 6 mm | Snaps in 0.15 s, the ends spring back | Satin, roughness 0.5 |
| `firm_cold` | Like `stiff_dough`, a little longer and slower | 12 mm | 5 mm | 0.4 s | Satin, 5% duller |
| `thick_batter` | A strand that thins, then breaks (today's look) | 25 to 30 mm | 5 mm | Thins to 1.5 mm, then breaks | Glossy, 0.35 |
| `loose_batter` | A flat ribbon that thins fast and folds onto the surface | 20 mm | 4 mm ribbon | Falls as a ribbon | Glossy |
| `airy_webby` | The longest strand, thinning to a thread, with 2 to 4 small holes near the base (the web) | 45 mm | 5 mm | Slow recoil, 0.5 s | Glossiest, 0.25 |
| `airy_pasty` | A short, bubbly paste blob that drops back whole (§20.4) | 10 mm | 7 mm blob | Drops back in one piece | Rye tint, satin |
| `slack_soupy` | A runny ribbon that drips 2 or 3 drops | 15 mm, then drips | 3 mm | Drips | Glossy, faintly gray-brown at the top when there is hooch |
| `watery` | No strand: a thin stream runs off the bowl's tip, then drops | A stream | 2 mm | Runs out | Glossy, liquid |

Every look keeps the §2.3 hue rule, and reduce motion holds the frame at full reach as today. These are art's reading of the 9 keys and the readout text. sourdough-scientist should check each tell against `docs/sourdough-science.md` before T2 builds it. P-5's lower view is assumed: at 50 degrees most of these differences are 20 to 50 pt tall.

## 25. Phase 8 proposals: the user's look requests (design round, art-p8, 2026-12-22)

These were proposals. D-128 picked B, "Cobalt Morning", and §25.8 records what wave 1 built. Nothing here changes the game until T1 and T2 switch to it. Every number from a render or a capture is a Mac estimate, not an iPhone measurement: renders are Blender Cycles with AgX, and captures are Godot 4.7.2 Mobile on an Apple M4. The previews are in `art/previews/p8/`.

The requests covered:
- water and ingredients that pour as "just a line" (§25.1)
- bubbles that look flat when zoomed (§25.2)
- jars and containers that need names or icons (§25.3)
- colors that are too pale (§25.4, with ux-p7's three UI directions)
- feeding past 200 g up to the brim (§25.5)
- the free 360 degree turn (§25.6)

### 25.1 Pour streams

Look target: `art/previews/p8/pour_sheet.jpg`, with rows for water, flour and starter and columns for today and proposed. It is rendered by `art/blender/scripts/render_p8_pours.py` in direction B's colors.

#### What changes

| Pour | Today (hand_feed_view.gd `_make_stream`) | Proposed |
|---|---|---|
| Water from the jug | Straight 8-sided cylinder, r 2.2 to 1.6 mm, opaque, color (0.80, 0.86, 0.88), roughness 0.08 | A ballistic tube that leaves the spout sideways, curves down, necks as it speeds up, wobbles more toward the bottom, and lands with a small crown, 3 ripple rings and 8 droplets |
| Flour from a bag | The same cylinder in FLOUR_DRY | A soft powdery curtain 15 mm wide at the lip, 25 mm at the landing, frayed edges and gaps, a few clumps, a low dust puff and a small mound where it lands |
| Starter into the discard bowl | The same cylinder in starter cream | A heavy glossy rope, 11 mm thick at the lip, 7 mm at the bowl, with slow bulges and stretched bubbles, that folds into a coil on the pile |

#### Rules shared by all three

| Rule | Why |
|---|---|
| One static mesh per stream, bent in the vertex shader from uniforms. No per-frame mesh rebuild from GDScript | Constant cost, no CPU work, no garbage |
| Opaque pass only (the flour uses alpha scissor, which still draws in the opaque pass) | D-009: everything inside the glass is opaque, so nothing sorts against the jar |
| No screen or depth texture reads, no refraction, no GPUParticles | Forward Mobile on the A15; GPUParticles are out by the art §9 budget |
| Splash, puff and droplets are one MultiMesh or one CPUParticles3D per stream, at most 64 instances in total, at most 2 systems alive at once (art §9) | Particle budget |
| The path comes from physics: P(τ) = P0 + v0·τ + ½·g·τ², g = 9.81 m/s² | The stream curves the way a real one does, and the landing point moves when the prop tips more |
| Status never rides on these looks (hard rule 7) | They are feedback for the hand, not state |

#### Shader uniforms (one set per stream)

| Uniform | Type | Meaning |
|---|---|---|
| `spout` | vec3 | Lip or spout point, world space (Godot already computes it: `carry_lip`, the tipped jar lip) |
| `exit_vel` | vec3 | Exit velocity, m/s (direction from the prop's spout axis, speed from the table below) |
| `gravity` | float | 9.81 |
| `land_y` | float | Height of the surface below (`_surface_y()` for the jar, the pile top for the bowl) |
| `rate` | float | Flow, g/s (already computed as the pour rate) |
| `t_start`, `t_stop` | float | Seconds since the pour started and since it stopped (`t_stop` < 0 while pouring) |
| `time` | float | `TIME` is enough; uniform only if the game pauses |
| `wobble` | float | Wobble gain, 0 to 1 (water only) |

The mesh carries, per vertex, the ring parameter `s` in [0, 1] (UV.y) and the angle around the tube (UV.x).
The shader turns `s` into fall time τ, evaluates P(τ) and its velocity, and builds the frame from them. Every path
lies in one plane (v0 and g), so the side axis is constant: `side = normalize(cross(exit_vel, vec3(0, -1, 0)))`,
which avoids frame twisting without parallel transport.

#### Start and stop

| Moment | What the shader does |
|---|---|
| Start | The visible window is τ in [0, min(T_fall, t_start)]. The head falls ballistically, so the stream grows down from the lip and reaches the surface after T_fall. The splash starts when the head lands |
| Pouring | The window is [0, T_fall] |
| Stop | The window becomes [t_stop, T_fall]. The tail leaves the lip and falls on the same arc, so the last of it lands T_fall after the stop. The splash stops then |
| Fall times at the counter (look-dev numbers) | Water 155 mm in 0.165 s, flour 155 mm in 0.170 s, starter 116 mm in 0.148 s |

The window maps the mesh's rings onto τ, so ring density stays even while the stream is short. This replaces
today's `TAIL_S` 0.12 lerp of the top to the bottom.

#### Water

| Item | Value |
|---|---|
| Mesh | Tube, 14 sides x 40 rings, no caps: 560 vertices, 1,092 triangles |
| Exit speed | 0.30 m/s at 30 degrees below the spout axis (0.3 to 0.5 m/s is realistic) |
| Radius at the spout | r0 = sqrt(Q / (ρ·π·v0)); 20 g/s gives 4.6 mm |
| Necking | r(τ) = r0·sqrt(v0 / abs(v(τ))) by continuity; 4.6 mm at the spout, 1.8 mm at the landing (1.79 m/s) |
| Off the spout | Flattened for the first 2 cm: 1.45 x by 0.70 x the radius, easing to round (exp(-s / 16 mm)) |
| Wobble | r·(1 + A·sin(k·s - ω·t)), wavelength about 9·r (the fastest-growing Rayleigh-Plateau wave), A from 0 at the spout to 0.11 at the landing (smoothstep). ω = 2π·speed / wavelength, so the bumps travel down |
| Flow rate to look | Higher rate: bigger r0 (sqrt of rate), lower wobble gain (A x clamp(10 / rate, 0.5, 1.5)). A trickle wobbles and beads, a gush is smooth |
| Material | Opaque, roughness 0.03, specular 0.75, clearcoat 0.6 at 0.02. Albedo by fresnel: facing #A3B8C1, grazing #64808D. Flow streaks: a stretched noise (UV.y x 0.45 per cm, scrolled down at the local speed) mixes up to 40% #EEF4F6 and bumps the normal. Reflections from the scene's reflection probe or sky only |
| Landing | Crown: a thin ragged ring 2.1·r_land + 0.6 mm wide, 1.1 mm high. Ripples: 3 rings at 6, 10, 15 mm radius, 0.4 mm high, expanding and fading by scale. A thin puddle disc, r 17.5 mm. One ring mesh (crown, ripples and puddle, about 300 triangles) with radius and height animated by uniforms |
| Droplets | 8 instances of a 20-triangle sphere in one MultiMesh, r 0.45 to 0.9 mm, thrown 3 to 9 mm out and 2 to 8 mm up, same material |
| Draw calls | 3 (stream, landing ring, droplets) |

#### Flour

| Item | Value |
|---|---|
| Mesh | Ribbon, 9 columns x 40 rings: 360 vertices, 624 triangles |
| Facing | Turned toward the camera around the path axis in the vertex shader: `side = normalize(cross(tangent, view_dir))`. A ribbon fixed along the bag's lip is edge-on from the counter camera (yaw -12) for most bags |
| Width | 15 mm at the lip to 25 mm at the landing (w = 15 + 10·f^0.8 mm, f = fall fraction), x sqrt(rate / 20 g/s) clamped 0.6 to 1.4. A slight bow (22% of the width) toward the camera and a sway of 1.2 mm with a 18 mm wavelength |
| Exit | 0.12 m/s at 40 degrees below the bag's lip axis, so the curtain falls almost straight |
| Alpha | Alpha scissor (threshold 0.5), plus alpha-to-coverage when MSAA is on. Three noises from one tileable 128 x 128 RGB8 noise texture, scrolled down with the flow: edge wander (4 across x 0.35 per cm), streaks (24 across x 0.9 per cm), breaks (9 across x 2.2 per cm). The solid core is 42% of the width at the lip and shrinks to 10% at the bottom, and the fray widens as it falls |
| Color | FLOUR_DRY of the flour, darkened up to 12% by the streak noise. Roughness 1, no specular |
| Clumps | 6 instances in one MultiMesh, r 0.7 to 1.4 mm, squashed 0.75, inside the curtain's width |
| Dust puff | CPUParticles3D, 48 small quads (r 0.7 to 2.2 mm), up to 20 mm above the landing, clamped inside the jar. Opaque with alpha scissor on a round mask; they fade by shrinking, not by alpha (no blending inside the glass, D-009) |
| Mound | Where it lands: r 11.5 mm, 4.8 mm high, a soft noisy cone. If the starter surface shader can already show dry flour, use that instead of a mesh. Otherwise a 24 x 8 disc, about 360 triangles |
| Draw calls | 3 or 4 (curtain, clumps, puff, mound) |

#### Starter (the discard)

| Item | Value |
|---|---|
| Mesh | Tube, 16 sides x 64 rings, closed end: 1,025 vertices, about 2,030 triangles. One mesh covers the lip, the fall and the coil |
| Over the lip | The first 2 cm is a flat tongue (1.40 x wide, 0.72 x thick, easing out with exp(-s / 14 mm)) that hugs the rim |
| Exit | 0.06 m/s: a viscous paste barely leaves the lip, so it falls close to vertical |
| Thickness | 11 mm at the lip, 7.2 mm in the coil. Thinning against speed with exponent 0.35 (not 0.5, a viscous rope thins less than water), floor 0.66 x |
| Bulges | Two traveling sines, 9% at 31 mm and 6% at 13 mm, plus 5% noise, so it never reads as a regular bead chain |
| Coil | The last quarter of the rings lies on a helix at the landing: radius 6.8 to 9 mm, 1.8 turns, 1.3 rope radii down per turn, flattened 18%, ending sunk into the pile. The turn count grows with the grams poured, up to 1.8 |
| Material | Opaque paste: albedo #E5D3A9 (hue 42), roughness 0.26, clearcoat 0.3 at 0.12, no subsurface (the look-dev's subsurface scatter pulled the shadow side to hue 24 at saturation 0.47, too close to orange). Stretched bubbles: a Voronoi cell texture on (around x along) with cells 2.5 mm by 18 mm, the sparse cells darkened to #C4AA80, glossier (roughness 0.10) and dented |
| Pile | The bowl's existing fill pile gets the same paste material |
| Jar side | At the 35 degree tip limit only a nearly full jar can reach the lip, so the look-dev fills the tipped jar to the lip. In the game, keep the starter body as the sim shows it and start the rope at the lip: a stylized cheat, accepted for readability |
| Draw calls | 1 |

#### Cost per stream (estimate)

Fragments at the counter view on the iPhone 13 Pro (3x, about 2.4 px per mm at the jar): an estimate from the
preview framing, not a measurement.

| Stream | Draw calls | Vertices (vertex shader) | Fragments |
|---|---|---|---|
| Water | 3 | 560 + about 300 + 8 x 12 | about 6,000 (stream 380 x 14 px) plus about 3,000 for the landing |
| Flour | 3 to 4 | 360 + 6 x 12 + 48 x 4 + about 200 | about 20,000, doubled to about 40,000 depth-tested for the scissor edge |
| Starter | 1 | 1,025 | about 8,000 |
| Today's cylinder, for scale | 1 | 16 | about 2,000 |

All three together stay under 2% of a 1170 x 2532 frame's pixels and under 3,000 vertices. Only one pour runs at a
time. The iPhone is the real gate (OD-65): measure with the 6D perf script after it lands.

### 25.2 Bubbles that hold up at 3x zoom

The prototype is two files:
- `art/godot/starter_p8_proto.gdshader`: the game's `starter.gdshader` plus the changes below.
- `art/godot/p8_capture.gd`: captures it in the real `world.tscn` at the iPhone 13 Pro's 1170 x 2532, with the project's 0.75 3D scale and 2x MSAA, the jar lifted and held at 3x (ux §23.3).

It runs windowed in about 4 s (Mac estimate).

#### Why they look flat today

| Cause | Detail |
|---|---|
| A tap bug | `starter.gdshader` uses `TAP = 1.5 / 512.0` for both gradient taps, but since 6B the side mask is 2048 x 512. So the u tap spans 6 texels (0.70 mm) and the v tap 1.5 (0.175 mm), and the pocket's "facing" and tilt lean about 4x toward horizontal. Fix: `TAP_SIDE = vec2(1.5 / 2048.0, 1.5 / 512.0)`. It is T2's file, and the fix changes the jar goldens. arch-p8 confirmed it and reported it to the director |
| A pocket is shaded as a disc | It gets a tint, a cavity term in mask space that ignores where the key light is, a 0.35 normal tilt and roughness 0.18. Nothing moves when the view or the jar turns, and the lip casts no shadow |
| Too few pockets | Measured on the side mask: the share of texels inside a pocket at each state's §6 values, against sci-p8's 1 - 0.9 / rise (SCI §14.2). freshly_fed 0.3% vs 10%, active 8.5% vs 47%, at_peak 30% vs 61%, collapsing 22% vs 53%, hungry 15% vs 28%. Today's mask tops out at about 46% (density 1, size 1) |

#### The technique: an analytic pocket per fragment

Each pocket is a spheroid cavity cut by the glass (on the side) or by the paste surface (cap pits). Its radius is 1 at the outline and its depth is k. The mask already gives what's needed: the gradient points to the pocket center, and `1 - depth01` is the fragment's distance from the center in pocket radii.

Per fragment, `pocket_wall()` does three things:
1. Solves where the view ray meets the cavity wall (one quadratic).
2. Returns that wall's normal.
3. Tests whether the lip shadows the wall from the key light (one ray to the opening).

| Item | Value |
|---|---|
| Side cavity depth `p8_k_side` | 0.75 of the radius (the glass presses pockets flat) |
| Cap pit depth `p8_k_top` | 0.9 |
| Key light | `key_dir_world` = `WorldView.KEY_DIR`. The jar view already passes it to the counter and the glass |
| Inside the lip's shadow | Albedo x 0.60, specular x 0.15 (no glint in shadow) |
| The deep wall | Albedo x 0.90 at the bottom of a side pocket |
| Pocket gloss | Roughness 0.10 (today 0.18). This is the wet glint on the lower wall, and it slides as the jar turns |
| Wet contact ring | Roughness 0.26 on the paste lip just outside each side pocket (the `lip` term of `feature()`) |
| Size fade | Full depth for pockets over about 10 px of radius, none under about 3 px: `1 - smoothstep(0.10, 0.30, fwidth(depth01))`. Small, far pockets don't alias, and the 1x home view stays calm |
| Cap pits | Only 0.25 of the wall normal, occlusion down to 0.60 at the bottom, specular x 0.35. From above, a lit far wall reads as a dome (the crater illusion: on the cap the key comes from the screen's lower left), so the cap leans on occlusion |
| Soup (`liquid`) | Depth x 0.4 on the side, x 0.5 on the cap, because a batter's bubbles are shallow |
| Cost | Side: no new texture taps, only the existing gx and gy, fixed. Cap: 2 taps. About 60 ALU per starter fragment in all. Estimate 0.2 to 0.4 ms on the A15 when the starter fills the screen at 3x, within arch §18.9's 1.0 ms |
| New VisualParams field | None for the depth. It reads `bubble_density`, `bubble_size`, `big_bubble` and `liquid`, as today |

#### What the captures show

| Sheet | Rows and columns | What I saw |
|---|---|---|
| `p8_bubbles_side.jpg` | Rows freshly_fed, active, at_peak, collapsing. Columns today, the tap fix only, the prototype. 440 px crops at 1:1 | Today and the tap fix read as tinted discs. The prototype reads as holes: a crescent of shadow under the upper lip, a wet glint low in each pocket, and a cream lip around it. The starter stays cream, never gray |
| `p8_bubbles_turn.jpg` | Rows: at_peak and active seen 35 degrees off axis, then the cap of at_peak and of collapsing from 60 degrees above. Columns today, prototype | Off axis, the glints move to the lit lower walls and the far walls darken, so the depth holds while the jar turns. The cap pits improve only a little and can still read as soft bumps from above. That is an open item |
| `p8_home.jpg` | Rows active and at_peak at the home pose (1x). Columns today, prototype. Crops at half size | At 1x the prototype is a little crisper, not busier or darker overall |
| `p8_turn360.jpg` | The lifted at_peak jar every 45 degrees, prototype | No seam and no back side at any turn (§25.6) |

#### Coverage from rise (VisualMapper, agreed with sci-p8)

| Rule | Value |
|---|---|
| Driver | `rise`, continuously. Never a per-state table (hard rule 2), so the look moves inside a state and through catch-up |
| Target | About (1 - 0.9 / rise) - 0.10, for readability and within sci's stated uncertainty. That's about 37% at rise 1.7 and 50% at 2.3 |
| Monotonic | More rise always shows more pocket |
| Cap | About 60% at rise 3.0, so paste walls always show between pockets |
| Collapsing | May stay a little above what its current rise gives while it sinks, so merged pockets linger. Never above the peak's coverage |
| How | Map rise to `bubble_density` and `bubble_size` with a measured coverage table (this round measured the mask). Regenerate the side mask (`art/textures/make_starter_masks.py`) with denser, partly merged large pockets, so about 60% is reachable. An optional `bubble_merge` (0 to 1 from rise_phase) for irregular merged pockets waits until mask v2 has been seen |

#### Open items

- The cap pits seen from above need another pass, such as a near-lip highlight and a darker core, before the depth there is worth shipping. The side, which the user zooms into, is ready to port.
- The prototype hasn't been run on Tier A (Compatibility). The code uses nothing Tier A lacks, but it still needs a capture.

### 25.3 Container labels

Look targets:
- `art/previews/p8/labels_counter.jpg`: the SE counter view.
- `labels_bags.jpg`: the five labels close up.

**Agreed with ux-p7 (ux-design §26.10):**
- The word printed in 3D is only 4 to 6 pt cap height on the SE's counter view, so it can't be how a player tells the bags apart there.
- The bag shape and the icon do the at-a-glance work.
- ux's screen-space name tags carry the names whenever the controls show.
- The 3D word is a bonus that reads on larger phones and when zoomed.
- While a bag is held, 6D's pour tag already names it.

#### Decision

| Part | Decision |
|---|---|
| Label panel | Cream paper #F3EADB rounded rectangle (r 3.5 mm) with a thin ink rule 1.8 mm inside the edge, as geometry decals in the prop mesh with vertex colors, built by build_props.py the way the current prints are. 0.6 mm off the paper |
| Icon | Flat geometry decal in the ink color #2B3A52, in the prop mesh's vertex colors, 1.1 mm off the paper. No texture, no new material, crisp at any zoom. Chosen over a shared icon atlas, which would add a texture, a material and alpha edges for 5 icons |
| Word | A Label3D per container with text from `tr()`: FLOUR_WHITE_BREAD, FLOUR_WHOLE_WHEAT, FLOUR_RYE, FLOUR_SPELT, and for the jug COUNTER_BTN_WATER or a new key (narrative's call). Never baked (hard rule 3) |
| Water jug | No paper: the drop icon and the word print straight on the glaze, turned 18 degrees toward the jar from the camera so the bread bag doesn't cover them |

#### Icons

| Container | Icon | Triangles |
|---|---|---|
| Bread flour (white_bread) | Plain wheat ear: stem, 4 pairs of grains, a top grain | 110 |
| Whole wheat | The same ear with 9 bran dots around it | 164 |
| Rye | A slimmer ear with long awns on every grain | 156 |
| Spelt | A two-row ear: 4 pairs of grains, each in a hull ring | 322 |
| Water jug | A drop with a highlight cut | 29 |

At the SE counter view the icons are about 10 pt tall, so the shape differences (dots, awns, hulls) blur. The panel,
the bag shape and the word carry the identity there. The differences read when the player looks closer.

#### Label3D settings

| Setting | Value |
|---|---|
| Font | Figtree (`assets/fonts/figtree/Figtree-Variable.ttf`), weight 500, cap height 0.700 em |
| `modulate` | Ink #2B3A52 |
| `shaded` | true (lit like the bag) |
| `alpha_cut` | `ALPHA_CUT_OPAQUE_PREPASS` |
| `double_sided`, `billboard`, `no_depth_test`, `fixed_size` | false, disabled, false, false |
| `font_size` | 64 (glyph quality) |
| `pixel_size` | Fit at runtime: min(cap_max / (0.70 x 64), inner_width / text_width_px), cap_max 11 mm. Long names shrink to fit, short names stop at 11 mm |
| Look-dev result | Bread flour 7.6 mm cap (pixel_size 0.000170), Whole wheat 7.0 mm (0.000156), Rye and Spelt 11.0 mm (0.000246), Water 7.8 mm (0.000174) |
| Position | Label center, baseline 2.8 mm + 0.31 cap above the panel's bottom edge, 1.1 mm out along the front normal, facing the front normal |
| Round props (spelt sack, jug) | Label3D is flat, so it sits on the chord: 3.1 mm off the sack at the word's ends (31 mm word on r 40 mm), 2.1 mm on the jug. Invisible at the counter view |

#### Label sizes and placement (look-dev)

| Container | Panel w x h | Center height | Icon | Word cap | Cap on the SE (pt) |
|---|---|---|---|---|---|
| Bread flour | 52 x 46 mm, above the sage band | 91 mm | 17.5 mm | 7.6 mm | 4.8 |
| Whole wheat | 58 x 46 mm, replaces the old cream label | 52 mm | 17.5 mm | 7.0 mm | 4.1 |
| Rye | 64 x 42 mm, over the two bands | 38 mm | 16.8 mm | 11.0 mm | 5.7 |
| Spelt | 52 x 46 mm arc, over the stripes | 46 mm | 17.5 mm | 11.0 mm | 5.9 |
| Water jug | 36 x 32 mm, no panel | 76 mm | 13.4 mm | 7.8 mm | 4.9 |

The SE counter view puts every word under 9 pt (4.1 to 5.9 pt). 9 pt would need about a 14 mm cap, so "Whole wheat"
would be about 100 mm wide, wider than the bag (78 mm). Reaching 9 pt is a UX question, not an art one. ux-p7 answered it with screen-space name tags (see the top of this
section).

#### Bag color change

| Look | Today | Brief's try | Proposed | Hue as sRGB | Rendered hue on the SE counter view (Mac estimate) |
|---|---|---|---|---|---|
| `kraft` (whole wheat) | #C4A47C (33 degrees) | #BFA677 (39) rendered 34.9 | #BDAA7A | 43 | 36.6, saturation 0.18 |
| `kraft_dark` (rye) | #9A7D5E (31 degrees) | #957E5C (36) rendered 32.5 to 33.8 | #93835F | 42 | 36.3, saturation 0.33 |

The warm key pulls hue down 2 to 4 degrees, so the brief's pair landed just under the 35 degree floor and the
proposal nudges it yellower. Reserved-hue share (hue under 25 at saturation over 50%) is 0.000% on the counter view
and on all label close-ups. The paper white bag renders at hue 32 with saturation 0.07 and the linen sack at 35.9
with 0.10, both neutral. Godot's tonemapper is not AgX, so re-measure in the game.

### 25.4 Scene directions for the refresh

Three looks for the 3D scene, made with ux-p7 to sit under its three UI directions. The user picks one. Each is a recolor of the signed-off set: no new meshes, no new textures. The tile wall, grout, counter wood, rubber band, light colors and world are the only changes. The starter, the glass and the lid keep their signed-off look, so the jar reads the same in every direction (hard rule 2).

Plates: `art/previews/p8/dir_<a|b|c>_{home,counter,share}.jpg`, `dir_b_share_unhealthy.jpg` and `dir_sheet.jpg` (one row per direction: home, counter view, share card; the swatch strip is tile, grout, counter, band, card). Script: `art/blender/scripts/render_p8_directions.py` (render only, about 130 s for all nine at 64 samples, Mac estimate; `-- --dirs b --frames home,share` redoes B's home and both share cards in about 45 s). `-- --home-band b=197,722` brings back B's first band.

#### Palette per direction (sRGB hex)

| Role | A "Sage and Honey" | B "Cobalt Morning" | C "Pantry Evening" |
|---|---|---|---|
| Wall tile (two tones) | #6E987F, #628C73 | #2F4E7A, #3A5C8C | #2D5A4A, #275043 |
| Grout | #D9CDB6 | #E8E2D6 | #8C8572 |
| Cabinet paint | #E2D8C3 | #ECE8E0 | #36443B |
| Counter wood (light, dark) | honey oak #C6A566, #A0804A | pale ash #D9C8A8, #C4AF8C | walnut #5E5039, #4B4131 |
| Rubber band | deep sage #5F7F55 | butter #D8B85A | brass olive #9A8A45 |
| Lid | oak, unchanged (#AD9670, #6E5B3F) | unchanged | unchanged |
| Starter | white_bread #F0E3C9, unchanged | unchanged | unchanged |
| Share-card backdrop | sage #8FAA82 | cobalt #2F4E7A | bottle green #2E4A3E |

The wall tiles are authored bluer than they render: the warm key and AgX pull green toward olive. Rendered wall patch: A #62794D, B #32608F, C reads deep green in the lit middle (#393A21 in the darker top left).

#### Lights and world (multipliers of the signed-off counter rig)

| | A | B | C |
|---|---|---|---|
| Key color, energy | #FFE4C8, x1.15 | #FAF3E8, x1.30 | #FFDDB2, x1.15 |
| Key place | unchanged | unchanged | higher, above left: Godot (-0.34, 0.58, 0.24) |
| Fill color, energy | #F4EEE4, x1.00 | #E4EBF5, x1.15 | #D6E0EA (cool), x0.60 |
| Rim color, energy | #FFEBD6, x1.10 | #F2F6FC, x1.25 | #FFE4C4, x0.95 |
| Top color, energy | #FFEFD9, x1.10 | #F7F8FA, x1.10 | #FFE6C6, x1.20 |
| World top, bottom | #F2E4CC, #57524A | #EEF0F2, #4E545C | #B9C3C6, #24272A |
| World strength | x1.00 | x1.10 | x0.60 |

C's evening mood comes from a warm lamp on the jar against a cool, dim room. With a warm fill as well, the bottle green turned brown. Keep the fill cool.

#### Checks (renders at 64 samples, Mac estimate)

| | A | B | C |
|---|---|---|---|
| Reserved hues (§2.3), home / counter / share | 0.001% / 0.001% / 0.000% | 0.000% / 0.000% / 0.000% | 0.006% / 0.018% / 0.024% |
| Counter as rendered, hue | #D4AD80, 32.4 deg | #DBCFC1, 32.3 deg | #9E784A, 32.6 deg |
| Jar in the home plate (pt of 844) | 253 to 702, band 202 to 730 | 206 to 604, band 161 to 630 (caption strip 638 to 696 below it) | 208 to 699, band 151 to 730 |

Every wood stays in the 30 to 45 degree range. The first honey and walnut picks rendered at 29 degrees and were moved yellower.

#### Cameras

| Frame | Values |
|---|---|
| Home | OrbitCamera as today: yaw -12, pitch 15, FOV 33.4 vertical, target (0, 0.1018, 0), distance and lens shift from `set_jar_region` for ux's band (A 0.666 m, shift 0.052; B 0.750 m, shift -0.031 for 161 to 630; C 0.607 m, 0.022). The jar sits about 10 pt below the band's middle, as in the game today (B's jar center is 405 pt for a band center of 395). Nothing of B's jar reaches below 604 pt |
| Counter | `counter_pose` for the region 190 to 690 pt: yaw -12, pitch 30, distance 1.58 m, target (0, 0.0858, 0), shift 0.021. The jar on its scale spans 340 to 540 pt (23.7% of the height) |

#### The share card's render (for Godot)

| Item | Value |
|---|---|
| Viewport | SubViewport 1080 x 1350, rendered once on demand, own World3D. Always this fixed rig on the plain backdrop below, never the place's light or time of day (D-128, arch §18.2) |
| Camera | yaw -18, pitch 7, distance 0.569 m, target (0, 0.0958, 0), FOV 33.4 vertical (keep height), lens shift -0.040 of the height (jar center 46% from the top) |
| Jar | the live state only (D-128), lid on, base at the origin. Spans 212 to 1039 px in Blender (61% of the height) and from row 213 in Godot (T2's share_check, both tiers, Mac estimate). The 203 first given here was the lid's bounding ring at full radius, not its visible top. About 200 px stay free above for the title and 150 px below the slab for the stats |
| Slab | 0.20 x 0.14 x 0.028 m, top at the jar's base, top edges rounded 5 mm, turned -18 degrees so its front faces the camera, in the direction's counter material. Built as `Card_Slab` in `assets/3d/share_card.glb` (§25.9.1) |
| Backdrop | an unshaded quad in the card color, 0.60 m behind the target on the view axis, facing the camera, lighting nothing. Its color is set so the output matches the card hex after tonemapping (the script finds it in 3 to 5 tiny renders; Blender output within 1.2 of 255). The glass refracts it, so a transparent background does not work for Tier A glass |
| Lights | in Godot only the key, the rim and the rim strip: no fill or top sun, the sky does their job (§25.9.1). In Blender: the direction's rig above, rim x1.5, plus a second rim strip 0.10 x 0.55 m at Godot (-0.32, 0.30, -0.36) aimed at (0, 0.08, 0), the rim's color, 0.6 of the rim's base energy. Both glass edges get a clear line |
| Text | not part of the 3D render. ux lays the stats and the starter's age over the top and bottom bands |
| Other states | the live state drives the starter, the same camera and lights. `dir_b_share_unhealthy.jpg` shows `unhealthy` (STATES["unhealthy"], §6): flat below the band, gray dull hooch with the crackle under it, pale residue streaks on the glass above, almost no bubbles, no fuzz. Reserved hues 0.000%. At pitch 7 the hooch reads mid gray rather than the darker gray of the §7 pose, because the top is seen nearly edge-on |

#### What the user should pick

| | Reads as | Strengths | Risks |
|---|---|---|---|
| A Sage and Honey | warm, bright, cozy | closest to today's set, so the least rework; honey wood and green tiles are much richer than today's | could still feel "the same app, a bit greener" |
| B Cobalt Morning | fresh, modern, high contrast | the cream jar pops hardest against cobalt; the share card stands out in a feed; butter accents feel current | the lower half (pale ash counter, cream props) stays light; cool rather than cozy |
| C Pantry Evening | moody, premium, warm lamp | the starter glows; the most "designed" look | dark all day long, close to the night look, so day and night tell apart less; text over the wall needs light-on-dark UI |

**Recommendation: B, Cobalt Morning.** It answers the user's complaint most directly (not pale, not old) while the jar stays the brightest thing on screen, and its share card is the most recognizable in a feed. A is the fallback if the user wants to keep the warm, cozy feel.

#### Open items

- The kraft flour bags (`LOOKS["kraft"]` #C4A47C and `["kraft_dark"]` #9A7D5E in build_props.py) read peach under AgX in all three counter plates. They stay under the reserved threshold (saturation below 50%), but they lean pink. Move them toward 40 degrees whichever direction wins. The measured proposal is in §25.3: #BDAA7A and #93835F.
- Godot rebuilds these as shader colors and light values: the tile wall is a baked atlas, so the winning direction needs a re-bake of `kitchen_wall.png` (and its night twin) with the new tile, grout and cabinet colors. Done for B in wave 1 (§25.8.4), and the two places in wave 2 (§25.9.4).

### 25.5 The jar to the brim: volume, fill table, band and overflow

The user said: "when the jar is full, just stop pouring. However it has to be full up to an edge, not just till rubber band." These numbers come from `art/blender/scripts/measure_jar_volume.py`, which measures Jar_Glass's inner surface in `assets/3d/jar_v0.glb` (`python3 -I art/blender/scripts/measure_jar_volume.py`, exit 0).

#### Measurements

| Height | Above the inner floor | Volume | At 1.074 g/ml |
|---|---|---|---|
| Today's cap, 200 g | 40 mm | 184 ml | 198 g |
| The straight body ends | 129 mm | 598 ml | 642 g |
| The neck starts (r 34.0 mm) | 141 mm | 648 ml | 696 g |
| The brim (lip top, y 0.170) | 162 mm | 723.4 ml | 777 g |

- The body holds 4.66 ml per mm. The game's 0.2 mm per g implies 1.074 g/ml, the density sci-p8 keeps (about 10% stirred-in air).
- The sim's brim stays BRIM_G 776.5 g, which is 723.0 ml (spec §23.1).
- The glass measures 723.4 ml. So any volume of 723.0 ml or more draws exactly at the lip, with no 0.1 mm sliver of light under it.

#### The fill table (for ContainerProfile)

The table is `assets/3d/classic_jar_fill_table.json`, written by `measure_jar_volume.py --table assets/3d/classic_jar_fill_table.json`.

- It holds 146 heights in m above the inner floor (y 0.008), one per 5 ml from 0 to 725 ml.
- Read it linearly between entries. `brim_snap_ml` 723.0 and over gives the last entry, which is the lip (0.162).
- Spot checks: 300 ml is 0.0649 m, 600 ml is 0.1295 m, 700 ml is 0.1556 m. The first 10 ml aren't linear because of the floor fillet.
- Above 129 mm the level can't come from grams in a straight line any more. VisualMapper reads the table for `level_m` and for the risen surface, `surface_m` (arch §18.5, data-models §11.5).
- The file stays art's. Rerun the script if the glass changes, and BRIM_G moves with it.

#### Meshes and the band

| Item | Change |
|---|---|
| Starter_Body | Today it's a straight 38 mm cylinder with 10 side rings, so stretched past 129 mm it pokes through the shoulder. Rebuild it with about 24 side rings, denser at the shoulder, still under its 4,000-triangle budget. Clamp the vertex radius to the inner profile r(y) in the vertex shader, which also shrinks the cap disc into the neck. `custom_aabb` grows to the brim plus the dome (y 0.180) |
| Starter_Liner | Today it's 125 mm tall with 4 rings. Rebuild it to the brim, following the shoulder, keeping UV v = height |
| LEVEL_M_MAX | From 0.042 to 0.162 |
| Rubber_Band | Rides the straight outer body only. For a fill above 129 mm it parks just under the shoulder (y 0.135) |
| Hooch | Today's band caps at 14 mm, which understates a big fill: sci says hooch 1 at 357 g is about 107 g, about 21 mm. Adopted (D-128): the hooch thickness comes from the hooch grams through the same table, capped at 25 mm. Art confirmed arch §18.5's formula with two fixes (§25.8.1) |

#### Overflow (sci-p8's physics, agreed with gd-p8 and arch-p8)

The lid never lifts, bulges or pops. The paste squeezes out at the gap between the loose lid's skirt and the neck, and runs down the outside.

| Step | What the jar shows | Need |
|---|---|---|
| Rising past the brim | The column stands at the brim under the lid | Minimum |
| The streak line | The liner's high-water mark reaches the brim | Minimum |
| After the fall | The level comes from `jar_g = min(fed grams, 776.5 / peak_rise)`, never from the fed grams. A brim-full 1:1:1 ends about 46% full | Minimum |
| The smear | `Overflow_Smear` is one new mesh: a thin shell on the outside of the glass, from the neck thread to the foot, with 2 or 3 drip runs at fixed spots around the jar. Its shader reveals the runs from the spilled grams, and they dry from wet cream to a paler matte beige over a few hours of sim time. The next feed or adjust wipes it. It shows dried starter only, never mold colors and never fuzz (rule 5). 1 draw call, opaque | Can follow later |

### 25.6 The free 360 degree turn

I checked it in Godot at 8 turns, 45 degrees apart (`p8_turn360.jpg`): no seam and no back side.
- The side mask wraps once around (D-097).
- The liner tile repeats twice and is tileable.
- The band is a closed ring.
- The cap pits and the mold colonies are placed in the jar's own space, so they turn with it.

A framing of a specific spot must take that spot through the jar's current turn, or turn the jar to it first (gd-p8, mechanics §17.6). That covers the `mold_found` colony close-up (D-023) and `big_bubble`.

### 25.7 New assets this round would add (placeholder policy)

| Asset | State |
|---|---|
| `assets/3d/classic_jar_fill_table.json` | Made, final data (regenerate it with the script) |
| `Starter_Body_Brim`, `Starter_Liner_Brim`, `Overflow_Smear` in `jar_v0.glb` | Built, hidden until T2 switches (§25.8.1) |
| Stream, ribbon and rope meshes, the landing ring, droplet and clump instances | Built in T2's code from §25.1, no GLB (§25.8.2) |
| `Label_*` panels and icons in `kitchen_props.glb`, kraft colors #BDAA7A and #93835F | Built, labels hidden until T2 (§25.8.3) |
| `kitchen_wall.png` and its night twin in B | Baked (§25.8.4) |
| Five UI icons | Made (§25.8.5) |
| Side mask v2 (coverage to about 60%) | Made, read only by the prototype until T2 ports it (§25.8.6) |
| `launch_fill.png` in B | Made (§25.8.7) |

Wave 1 added no placeholder to the game. Every GLB material stays a named placeholder that Godot replaces (§12), `M_Overflow_Smear` included.

### 25.8 Phase 8 wave 1: what was built (art-p8, 2026-12-22)

D-128 picked B. Wave 1 built the art side on branch `art-p8-w1`. The game looks the same with these files in: everything new is either hidden in its GLB or not read yet, until T1 and T2 switch to it. Every number from a render or a capture is a Mac estimate.

| Item | Commit | Section |
|---|---|---|
| The jar to the brim, the overflow smear | the wave's last commit | 25.8.1 |
| Pour streams: the spec for T2's code | doc only | 25.8.2 |
| Container labels, kraft colors | 3b89bdd | 25.8.3 |
| The kitchen wall in B | 133af5e | 25.8.4 |
| Five UI icons | 187c260 | 25.8.5 |
| Side mask v2 and the cap pits | 9773950 | 25.8.6 |
| The launch fill in B | 37cd142 | 25.8.7 |

#### 25.8.1 The jar to the brim (built, wave 1)

Three new nodes in `assets/3d/jar_v0.glb`, exported hidden. `build_jar.py` adds `KHR_node_visibility` (`visible: false`, in `extensionsUsed` only) to the GLB after Blender's export and keeps the binary chunk byte for byte.

**Nothing the game reads today changed.** Positions, normals, UVs, indices, transforms and extras of all 11 old nodes are byte-identical to the 6D export, checked node by node with a scratch script. The one exception is a new extra on `Rubber_Band`, `park_y_m`. A headless Godot 4.7.2 load lists all 14 nodes, with the three new ones at `visible = false`.

| Node | Built as | Tris |
|---|---|---|
| `Starter_Body_Brim` | Starter_Body's mesh with its 10 side rings moved up: stretch weights w = 0.775 to 1.0 in steps of 0.025, instead of evenly from the foot. The side is linear in w per column, so the rings change nothing below the shoulder, and at the brim they land in the shoulder. Same 48 segments, 16 cap rings, UV0, UV2, origin and the five contract extras, plus `brim_h_m` 0.162, `shoulder_h_m` [0.129, 0.1412], `neck_inner_r_m` 0.034, `clamp_gap_m` 0.0005, `side_w`, `inner_profile` and `t2_switch` | 3,360, the same as today |
| `Starter_Liner_Brim` | Open tube from the foot top (4 mm) to h 0.16025, where the lip starts to round over. Straight to 129 mm, 3 segments through the shoulder (at 0, 0.2, 0.8 and 1 of it), straight in the neck. 0.116 to 0.282 mm inside Jar_Glass's inner polyline. UV v = height / 0.16025, top v = 1. Extras `liner_height_m` 0.16025, `floor_y_m`, `gap_m` 0.0002, `double_sided`, `uv`, `t2_switch` | 480 (+96) |
| `Overflow_Smear` | A thin shell outside the glass, 0.40 to 0.42 mm off it, from under the lid skirt (y 0.1592) over the thread and shoulder down to the counter: 3 runs 30 degrees wide, 17 segments down, outward normals. UV u = (run + 0.02 + 0.96 x across) / 3, v = 0 under the skirt to 1 on the counter, by arc length (165.8 mm). Extras `runs`, `run_dir_xz_godot` (front left, front right, back), `run_width_deg`, `length_m`, `uv`, `double_sided`, `meaning`, `t2_switch` | 408 |
| `Rubber_Band` | Mesh unchanged. New extra `park_y_m` 0.135 | 768 |

**Budgets** (`verify_glb.py`, PASS):

| Set | Today's nodes | After T2's switch |
|---|---|---|
| All variants | 21,824 (budget 30k) | same |
| Visible, loose / tight / cloth | 12,464 / 10,928 / 12,968, unchanged | 12,968 / 11,432 / 13,472 with the smear |
| Feed set with the cloth (smear hidden) | 15,834 | 15,930, and 18,503 with the labels and the heaviest stream, of D-131's 19,000 |
| Heaviest wall and place set | 13,744 / 14,188 | same (the checks take the heavier set) |

**The clamp stays off the glass.** `build_jar.py` runs the shader's clamp on the brim body's side columns for every surface from 125 to 162 mm and measures the gap to Jar_Glass's inner polyline. The closest is 0.271 mm, at a 158.5 mm surface. The build stops if it goes under 0.1 mm. The Blender preview uses the same clamp in its geometry nodes (`GN_StarterShapeBrim`).

**What T2 switches** (also in each node's `t2_switch` extra):
1. Bind `Starter_Body_Brim` and `Starter_Liner_Brim` instead of `Starter_Body` and `Starter_Liner`, with the same shaders.
2. In the starter's vertex shader, after every y term (level, feed, cap, tip, meniscus, low floor):
   - `y = min(y, 0.162)`
   - `VERTEX.xz *= min(1.0, (r_in(y) - 0.0005) / 0.038)`, with `r_in(h) = 0.034 + 0.0045 * smoothstep(0.0, 1.0, (0.1412 - h) / 0.0122)` and h above the inner floor.
   - This also shrinks the cap disc into the neck. Tilting the side normal by the profile's slope is optional: the renders read fine without it.
3. `custom_aabb` top to world y 0.180, the brim plus the dome. `bubble_pops.gd` reads `surface_m` instead of `level_m * rise`, and its own AABB grows the same way.
4. `JarGeometry`: `LINER_HEIGHT_M` 0.16025, `LEVEL_MAX_M` 0.162, `HOOCH_MAX_M` 0.025, and the `EXTRAS` keys for the new node names.
5. The band: `y = min(floor_y + level_m, park_y_m)`. It parks from a 127 mm fill, its top at y 0.1372, under the outer shoulder at 0.138.
6. The liner shader reads only UV.x and the position, so it needs no change. In the neck the liner's radius is 33.8 mm against the 38.35 mm in its arc constant, so the streak tiles there are 12% narrower. That doesn't show in the renders.

**Hooch: confirmed with two fixes** (ruling 3, sent to arch-p8w and the director). Arch §18.5's formula stands with:
- `hooch_m = height_m(v) - height_m(max(v - hooch_g / 1.074, 0))`, with v = jar_g x rise / 1.074, capped at 0.025. The max keeps a layer from reaching under the floor.
- The floor keeps §5's ramp, `0.0008 * smoothstep(0.05, 0.10, hooch_depth)`, not a hard step at 0.1.

**The smear (P1, it fits the budget).** For T2's shader, built in wave 2 from this table. The Blender material `M_Overflow_Smear` previews the shape with fixed lengths, without the pinholes. The reveal numbers were accepted by sourdough-scientist, and the drying window and the tint rule follow the scientist's review (wave 1b).

| Item | Value |
|---|---|
| Shown | While `spill_g` > 0, except during the feed, which wipes it. Opaque with alpha scissor, `cull_disabled`, shadows off, 1 draw call |
| Reveal | Run k reaches v = L_k x clamp((spill_g - s_k) / span_k, 0, 1), with L = (0.90, 0.575, 0.30), s = (0, 10, 30) g and span = (40, 60, 80) g, in the order front left, front right, back. Accepted by the scientist |
| Big spills | Run 1 (front left) reaches the counter: L_1 = 0.90 + 0.10 x clamp((spill_g - 150) / 150, 0, 1), so 1.0 from 300 g. At v 1 its round end sits on the counter line. No puddle on the counter: that would need a decal and another draw call |
| Shape | Per run, with r = v / L_k: offset x = across - 0.5 - 0.08 x (drift noise - 0.5). Half width hw = 0.24 - 0.12 r, plus up to 0.20 where it squeezes out under the skirt (r under 0.12), plus a 0.05 bulb around r 0.92, plus or minus 0.035 of fine noise. A round end past r 0.95. Inside where (x / hw)^2 + e^2 < 1 |
| Wet profile | Height sqrt(1 - d^2) into the normal, so each run reads rounded and glossy |
| Color | The flour paste's own tint only: cream for white, tan for whole wheat, gray-brown for rye. Roughness 0.22 and a little clearcoat while wet. It never takes the mold overlay or the streak colors, it is never pink, orange or red, and it never shows fuzz. It never changes color on its own: only the drying below moves it (hard rules 2 and 5) |
| Pinholes | A few while wet, so it reads as risen starter, not icing. Cell noise in the shader, no texture: cells about 2 mm, a hole in about 1 cell in 4, radius 0.25 to 0.45 mm. Only where the run is over 2 mm wide, never at the ragged edges. **Amended by D-133:** a hole reads lighter than the paste, never darker, because dark specks on starter look like mold spores. As built (T2, `smear.gdshader`): a shallow dent in the normal, the core at the paste's tint x 1.06 and a glossy lip (roughness 0.12). Dry, the dent goes, the core keeps half the gain (x 1.03) and the paste is matte (roughness 0.8), so dry pinholes don't show: that is the intended result (§25.9.7). Not in the Blender preview |
| Drying | `smoothstep(7 h, 12 h, since_feed_s)` toward the liner's dried color (0.7605, 0.6939, 0.5776) and roughness 0.8. Partial fills spill at their peak, up to about 6 h after the feed, so fresh runs always come out wet. This is the scientist's option 2 and adds no save field. A stored spill start is on the Later list |

**Previews** (Blender Cycles, 48 samples, Mac estimate), from `build_jar.py -- --p8-only` in about 20 s. `-- --no-p8` skips them.

| File | Shows |
|---|---|
| `art/previews/p8/jar_p8_brim_brim_full.jpg` | at_peak standing at the brim (rise 2.3 on the 314 ml it keeps), lid set down on its spot, the band at the fed level (y 0.076) |
| `art/previews/p8/jar_p8_brim_shoulder.jpg` | freshly fed to 140 mm, close: the side follows the glass inward, the cap narrows with the neck, the band parked at 0.135 |
| `art/previews/p8/jar_p8_brim_overflow_after.jpg` | collapsing after an overflow (rise 1.4 on 314 ml), lid on: streaks to the neck, two runs down the front, the third behind |

What I saw: the column fills the neck with no gap and nothing pokes through at the shoulder. The parked band clears the shoulder. The runs read as wet cream, not as stripes or mold, and the starter stays cream.

#### 25.8.2 Pour streams: in code, not a GLB

The streams are built in T2's code as §25.1 specifies: one static tube, ribbon or rope per stream, bent in the vertex shader from uniforms. A GLB would add nothing, because the rings, sides and UVs are a loop and the shape comes from the uniforms. §25.1 has every number. The meshes in one place:

| Stream | Mesh, built once in code | Per vertex | Extras | Tris |
|---|---|---|---|---|
| Water | Tube, 14 sides x 40 rings, no caps | UV.x = angle 0 to 1, UV.y = s 0 to 1 | Landing ring (crown, 3 ripples, puddle), about 300 tris; 8 droplets, 20-tri spheres in one MultiMesh | about 1,550 |
| Flour | Ribbon, 9 columns x 40 rings | UV.x = across, UV.y = s | 6 clumps (MultiMesh), 48 puff quads (CPUParticles3D), the mound about 360 | about 1,200 |
| Starter | Tube, 16 sides x 64 rings, closed end | as water | none | about 2,030 |

Rules: one stream at a time (arch §18.8), opaque pass only, no GPUParticles, no screen reads, no mesh rebuild per frame.

**The feed's triangle budget: 19k (D-131).** After the brim switch the feed set with the cloth is 15,930. A stream adds 1,200 to 2,030 and the shown labels 543, so the heaviest feed reaches about 18,500 triangles, over D-031's 16k. The director raised the feed set's budget to 19k, amending D-031 for the feed only. Frame time on the iPhone stays the real gate. `verify_glb.py`'s props check enforces 19k on the heaviest case: the jar, a cover, the wall, the props, the shown labels and the heaviest stream (the starter rope, 2,030). The home and place sets keep 16k.


#### 25.8.3 Container labels (built, wave 1)

Built by `art/blender/scripts/build_props.py` into `assets/3d/kitchen_props.glb`. Preview: `art/previews/p8/labels_v1.jpg` (the counter view and the five labels close up).

| Part | As built |
|---|---|
| Nodes | `Label_White_Bread`, `Label_Whole_Wheat`, `Label_Rye`, `Label_Spelt`, `Label_Water`, one child mesh under each bag and the jug, so a carried prop takes its label along. No transform of its own |
| Geometry | Cream paper #F3EADB, r 3.5 mm, 0.6 mm off the prop. Ink rule #2B3A52 0.45 mm wide, 1.8 mm inside the edge. Icon in ink 1.1 mm off. The drop's highlight cut in the glaze color 1.4 mm off. The sack's paper and rule split at its ridges and its 32 mm ring, so every piece lies flat |
| Material | M_Prop, one surface per label, code 0 (plain), AO baked against the parent prop and the counter. No texture |
| Visibility | Exported hidden with `KHR_node_visibility` (`visible: false`, in `extensionsUsed` only). Godot 4.7.2 imports them as `visible = false`, so the game is unchanged until T2 |
| Kept apart | Not part of the 9 prop meshes, so QA's 2,600 props cap (2,594 today) and "one surface per prop" are untouched |

| Container | Panel w x h | Center height | Icon | Triangles | Label3D yaw |
|---|---|---|---|---|---|
| Bread flour | 52 x 46 mm | 91 mm | Ear, 17.5 mm | 74 | -12.61 |
| Whole wheat | 58 x 46 mm, over the old cream print | 52 mm | Ear with 9 bran dots, 17.5 mm | 110 | -9.43 |
| Rye | 64 x 42 mm, over the two bands | 38 mm | Ear with awns, 16.8 mm | 108 | -12.51 |
| Spelt | 52 x 46 mm arc | 46 mm | Two-row ear with hull rings, 17.5 mm | 234 | -6.20 |
| Water jug | 36 x 32 mm, no paper, turned 18 degrees toward the jar | 76 mm | Drop with a highlight cut, 13.4 mm | 17 | -35.21 |
| All five | | | | 543 (cap 600) | |

Draw calls while shown: 5 for the label meshes, 10 with T2's Label3D words.

##### Extras on each label node (prop space, Godot meters)

| Key | What |
|---|---|
| `text_key` | FLOUR_WHITE_BREAD, FLOUR_WHOLE_WHEAT, FLOUR_RYE, FLOUR_SPELT, COUNTER_BTN_WATER (narrative may give the jug a new key) |
| `panel_center_m`, `panel_size_m`, `front_normal`, `label3d_yaw_deg` | Where the panel is and which way it faces |
| `word_bottom_m`, `baseline_cap_k` | The word box's bottom center (2.8 mm above the panel's edge, 1.1 mm out) and the baseline rule (0.31, Rye 0.36) |
| `inner_width_m`, `cap_max_m` | Word box width (w - 6.8 mm) and cap limit (11 mm, the jug 7.8 mm) |
| `font`, `font_weight`, `font_size`, `cap_em`, `modulate`, `label3d` | Figtree 500, 64, 0.700, #2B3A52, and the §25.3 Label3D settings |
| `pixel_size_rule`, `pixel_size_lookdev` | min(cap_max / (cap_em x font_size), inner_width / text width in px), and the look-dev's English results |
| `t2_switch` | The steps below |

##### T2 switch

1. Give the label mesh the props' material (`material_override = HandFeedProps.make_material()`, as `HandFeedView.build()` does for the props), shadows off, and set `visible = true` while the feed shows.
2. Add one Label3D child: `tr(text_key)`, the font, size, modulate and settings from the extras, `rotation_degrees (0, label3d_yaw_deg, 0)`, `pixel_size` by `pixel_size_rule`.
3. Put the baseline's center at `word_bottom_m + (0, baseline_cap_k x cap, 0)`, with cap = pixel_size x cap_em x font_size. With Label3D's default centered alignment, raise the node by (ascent - descent) / 2 x pixel_size.
4. On the spelt sack and the jug the word is flat, so its ends float up to 3.1 mm and 2.1 mm off the surface. This is invisible at the counter view.
5. If the feed's draw calls get tight, the 5 `Label3D` words go first (D-128, arch §18.8). The screen-space tags carry the names, and the panels and icons can stay.

##### Kraft as built (Mac estimate, Cycles AgX, the props preview lights)

| Look | Color | Counter view | Close-up |
|---|---|---|---|
| `kraft` (whole wheat) | #BDAA7A | hue 33.5, saturation 0.24 | hue 33.4, saturation 0.26 |
| `kraft_dark` (rye) | #93835F | hue 33.1, saturation 0.36 | hue 33.3, saturation 0.39 |

These run about 3 degrees under the look-dev's 36.6 and 36.3 because the props preview still uses 6D's warm counter key, not B's lights. Re-measure in the game. Reserved hues (hue under 25 at saturation over 50%) measured 0.000% on the counter view and on all five close-ups (Mac estimate).

##### The word size in Godot (wave 3, accepted)

Godot's Label3D measures the words wider than the look-dev did, so `pixel_size_rule` gives a smaller `pixel_size` than `pixel_size_lookdev` on the labels where the width limit wins (T2's wave 2 capture, Mac estimate):

| Label | Godot | Look-dev | Ratio | Cap height in Godot |
|---|---|---|---|---|
| Bread flour | 0.000143 | 0.000170 | 0.84 | 6.4 mm |
| Whole wheat | 0.000135 | 0.000156 | 0.87 | 6.0 mm |
| Water | 0.000168 | 0.000174 | 0.97 | 7.5 mm |

**Accepted, and `inner_width` stays.** In T2's counter shots (390 x 844 pt at 2x, 780 x 1688 px) every word reads, and the width rule already runs "Bread flour" and "Whole wheat" from rule to rule: about 1.2 mm of paper is left between the word box and the ink rule on each side. A wider box would run the words into the rule. The GLB and its extras are unchanged. `pixel_size_lookdev` stays as the look-dev's record, and `pixel_size_rule` is the one T2 applies. The rule's thin line breaks up at the counter view, and the whole wheat ear's bran dots read as specks. Both are small, and both stay as built.

##### Note for QA

The labels are not in any budget yet. `verify_glb.py` reports them apart: `labels: 543 tris (cap 600)`, plus an info line per cover with the labels counted. Shown, the feed set is 15,873 tris with the loose lid, 14,337 with the tight lid and **16,377 with the cloth cover, 377 over the 16k budget**. D-131 has since set the feed's budget to 19k, and `verify_glb.py` counts the shown labels in it (§25.8.2). Before T2 shows the labels, the props test or a feed-set test should count the `Label_*` children (find them under each prop by name). It should also decide whether the cloth cover case keeps the labels, gets leaner icons or gets a budget change.

#### 25.8.4 The kitchen in B (built, wave 1)

`bake_kitchen_wall.py` bakes direction B: tile #2F4E7A / #3A5C8C, grout #E8E2D6, cabinet #ECE8E0, under B's lights and world (§25.4). The floor tone (#7A6450), the night lamp (#FFD7A8) and today's warm counter wood stay. B's pale ash counter would read cool, and the warm wood, warm grout and warm lamp keep the kitchen cozy around the cobalt. The wall GLB is unchanged (byte-identical), and the atlas sizes are unchanged (1024 x 640 RGB, 512 x 320 gray).

| Check | Result |
|---|---|
| `verify_glb.py assets/3d/kitchen_wall.glb` | PASS, 272 tris |
| Coverage misses within the limits (general, default framing, jar bands, held jar) | 0 / 0 / 0 / 0 |
| Band check, sky pixels above the sheet | 0 |
| Reserved hues (§2.3): atlas, Blender preview pose, Godot home day, Godot home night | 0.000% each (Mac estimate) |

| Patch (Mac estimate) | Value |
|---|---|
| Blender preview pose, tile row (360, 150) | #6B7B91 (H 214, S 27%, V 57%) |
| Godot home day, wall behind the jar | #5E738C (H 213, S 32%, V 55%) |
| Godot home night, wall behind the jar | #433C37 (H 25, S 18%, V 26%) |
| Godot home night, darkest wall away from the jar | #201C1A (V 12%) |
| Atlas cabinet mean | #504F4D (H 42, S 3%) |

At night the wall reads warm dark brown with a faint tile grid. N3's value and saturation pass, and so does N4. N3's hue lands at 25, just under the sage-era range of 30 to 60. The suggested B-era targets are a tile row of hue 205 to 220 and N3 hue 20 to 40. Captures: `art/previews/p8/kitchen_b_home_{day,night}.jpg`, from `art/godot/kitchen_b_capture.gd` (iPhone 13 Pro frame, B's band 161 to 630 pt, today's lights). Godot needs B's light and world values from §25.4 so the jar matches the baked wall. The window sill and proofing box textures were re-baked in B in wave 2 (§25.9.4).

#### 25.8.5 New UI icons (built, wave 1)

Five icons in the §11 style: 24 pt grid, 2 pt round stroke, white on transparent. Each imports at `svg/scale` 4 with mipmaps, like the rest. `textsize` was dropped.

| Icon | Shape | Used by |
|---|---|---|
| `ui_share` | a tray open at the top, an arrow up out of it | the share button in the top plate (ux §26) |
| `info_thermo` | `info_warming`'s thermometer alone, centered, solid bulb | the temperature chip |
| `info_calendar` | a calendar page with two rings, a header line and one day marked | the age chip ("day N") |
| `info_weight` | a kitchen weight with a ring handle, rounded corners | the weight chip |
| `ui_bell` | a bell with a top knob and a round clapper | the daily reminder setting |

Checked at 24, 20 and 16 px in ink on B's #EDF1F7 and in ink_muted on white (`art/previews/p8/icons_p8_check.png`). All five read at 16 px. The calendar's single dot can't form a face.

#### 25.8.6 Close-up bubbles: side mask v2 and the cap pits (built, wave 1)

Built on `art-p8-w1` (9773950). The game reads none of it until T1 and T2 port it. The three masks it reads today are byte-identical (SHA-256 checked before and after).

**Side mask v2.** `assets/textures/starter_side_mask_v2.png` comes from `art/textures/make_starter_masks.py`, drawn after the other masks from its own seed (20261222). It has the same size (2048 x 512), scale (0.1166 mm/px), channels (L feature field, A presence rank), wrap and import settings as `starter_side_bubbles_wrap.png`.

| | v1 (wrap mask) | v2 |
|---|---|---|
| Classes per 512 tile (times 4) | 30 / 110 / 260 / 520 | 9 big lobed (3.0 to 5.4 mm) / 36 / 150 / 340 / 700 |
| Merge share, two biggest classes | 0.40, 0.18 | 0.60, 0.40 |
| Spacing, two biggest classes | 0.90, 0.92 | 0.86, 0.88 |
| Rank weights (size, cluster, random) | 0.40, 0.25, 0.35 | 0.25, 0.25, 0.50 |
| Features | 3865 | 5035 in 3919 voids |
| Coverage at density 1, size 1 | 45.6% | 62.4% |

In v2, overlapping features share one rank: the largest member's. Without that, a pocket shown while its neighbor was hidden got cut along the line where the rank switched, leaving a hard dark jagged edge.

**Coverage** is the share of texels inside a pocket, as feature() draws it, on the 8-bit masks. These are mask measurements, not renders. The full grids are in `art/textures/side_mask_v2_coverage.json`.

| Density | v1, size 0.2 / 0.4 / 0.6 / 0.8 / 1.0 | v2, size 0.2 / 0.4 / 0.6 / 0.8 / 1.0 |
|---|---|---|
| 0.2 | 1.8 / 4.6 / 8.7 / 13.8 / 19.7 | 2.2 / 5.5 / 10.3 / 16.4 / 23.0 |
| 0.4 | 3.3 / 8.4 / 15.8 / 25.1 / 35.7 | 3.8 / 9.7 / 18.2 / 28.8 / 40.4 |
| 0.6 | 3.9 / 10.0 / 18.7 / 29.7 / 42.4 | 4.8 / 12.3 / 23.1 / 36.6 / 51.5 |
| 0.8 | 4.1 / 10.5 / 19.6 / 31.2 / 44.6 | 5.6 / 14.2 / 26.6 / 42.2 / 59.5 |
| 1.0 | 4.2 / 10.7 / 20.1 / 31.9 / 45.6 | 5.8 / 14.9 / 27.9 / 44.2 / 62.4 |

**The rise path (T1)** drives new `side_density` and `side_size`, for the side layer only. The cap and the bubble pops keep `bubble_density` and `bubble_size`.
- Target: `max(0, 1 - 0.9 / rise - 0.10)`.
- `side_density = clamp(0.15 + 0.85 * (rise_eff - 1) / 1.5)`.
- `side_size` is read from the table, linearly between rows. The table is for white bread; keep today's flour and liquid factors on top.
- `rise_eff = rise + min(0.5 * (peak - rise), 0.2)`: a collapsing starter keeps a little of its peak's pockets, never more than the peak's.

| Rise | 1.0 | 1.2 | 1.4 | 1.7 | 2.0 | 2.3 | 2.6 | 3.0 |
|---|---|---|---|---|---|---|---|---|
| Target | 0% | 15.0% | 25.7% | 37.1% | 45.0% | 50.9% | 55.4% | 60.0% |
| side_density | 0.150 | 0.263 | 0.377 | 0.547 | 0.717 | 0.887 | 1.000 | 1.000 |
| side_size | 0.000 | 0.661 | 0.764 | 0.844 | 0.866 | 0.880 | 0.924 | 0.973 |
| v2 coverage | 0.2% | 15.1% | 25.8% | 37.2% | 45.2% | 51.0% | 55.7% | 60.3% |

Collapsing (rise 1.9, peak 2.3) reads rise 2.1: 47.2%, against 42.6% for its own rise and 51.0% at the peak.

**The cap pits.** The eye assumes light from the top of the screen. So a pit lit as the key really lights it (from the screen's lower left) reads as a raised pillow: the crater illusion. The pass shades each pit as an inset lit from the top of the screen instead:
- a dark band inside the far edge,
- a lighter band inside the near edge,
- a thin bright lip on the paste just below the near edge.

Near and far come from the view against the cap's existing gradient taps, so there are no new taps.

| Built | Value | Design round |
|---|---|---|
| Wall normal share | 0.05 | 0.25 |
| Lit / shadowed shade | 0.82 / 0.74 | 0.92 / 0.58 |
| Bottom | 0.64 | 0.60 |
| Far-edge band | 0.55 | none |
| Near-side lift | +0.16 | none |
| Near-lip highlight | +0.26 (0.15 of it all around) | none |
| Specular inside pits | 0.20 | 0.35 |

**Captures** are in `art/previews/p8/*_v2*.jpg`. Every number is a Mac estimate, and the reserved-hue share was 0.000% on every crop.

| Luma | Today | Design round | v2 |
|---|---|---|---|
| Side at 3x, at_peak | 0.701 | 0.664 | 0.627 |
| Side at 3x, active | 0.723 | 0.714 | 0.642 |
| Cap from 60 degrees, at_peak | 0.855 | 0.852 | 0.854 |
| Home at 1x, side wall, at_peak | 0.718 | | 0.700 |
| Home at 1x, side wall, active | 0.783 | | 0.760 |

- At 1x the v2 jar is busier: that is the coverage target showing. It stays cream.
- Tier A (Compatibility) renders the same look, with a whiter near lip.
- No wrap seam shows in a 360 degree turn.

**Open:**
- Whether 1x should keep flat pockets (depth tied to the hold zoom).
- A Tier A rim grade of about 0.18 (untested).
- Frame time on the iPhone.

#### 25.8.7 The launch color in B

**`launch_bg` = `#B1B4B5`**, a cool light mist (§23.2 and §23.3 updated). The method is §23.2's: the mean color of the default first frame, so the start changes content, not brightness.

| Frame, measured with a headless Godot script (Mac estimate) | Mean |
|---|---|
| 6D day first frame (oat), re-measured | #C3B8A1, matching #C2B79E |
| B kitchen in Godot, day, with B's HUD plates laid in | #B4B4B2 |
| ux's B home mockup | #ADB3B7 |
| B kitchen in Godot, day, 3D only | #9FA09F |
| B kitchen in Godot, night, with the plates | #A1978B |

The pick sits between the Godot frame with plates and ux's mockup. Ink #13213A on it is 7.70:1 (WCAG formula). Godot value: `Color(0.6941176, 0.7058824, 0.7098039, 1)`.

Built: `LAUNCH_BG` in `render_app_icon.py`, `assets/icons/app/launch_fill.png` (64 px, one color) and `art/previews/launch_check.png`, which now shows the fill beside B's day and night frames. The app icon is unchanged. T1 sets the storyboard and `project.godot` values (§23.3), and T3a sets `UiPalette.LAUNCH_BG`, in one step with this fill. Re-measure once U4's HUD lands.

#### 25.8.8 Rulings folded in from the architect's cross-check (D-128)

1. The share card uses art's fixed card rig in its own World3D, on the plain backdrop, never the place's light (§25.4).
2. The card shows the live state only (§25.4).
3. Hooch comes from its grams through the fill table: confirmed with two fixes (§25.8.1).
4. If the feed's draw calls get tight, the 5 `Label3D` words go first (§25.8.3).
5. The feed set's triangle budget is 19k, amending D-031's 16k for the feed (director, D-131). Frame time on the iPhone stays the real gate. `verify_glb.py` enforces it (§25.8.2).
6. The smear dries over 7 to 12 h after the feed, and takes only the flour paste's own tint (scientist's review, §25.8.1).

### 25.9 Phase 8 wave 2: what was built (art-p8-w2, 2026-12-23)

Every number here is a Mac estimate (Forward Mobile on the Mac, Blender Cycles), not the iPhone.

#### 25.9.1 The share card: the slab GLB and the rig numbers

**The slab.** `art/blender/scripts/build_share_card.py` (about 1 s) writes `assets/3d/share_card.glb` and `art/blender/share_card.blend`. Two runs give byte-identical GLBs.

| Item | Value |
|---|---|
| Node | `Card_Slab`, the only node. Identity transform, origin at the center of its top face |
| Size | 0.20 x 0.028 x 0.14 m (x, y, z), top at y 0 |
| Edges | top edges rounded 5 mm in 4 segments, square vertical corners. Face-weighted normals keep the top flat: every top vertex faces straight up, so the key's highlight on the slab stays even |
| UVs | planar per face, in meters, as the counter |
| Surface | one, `M_Counter_Wood` (a placeholder: Godot keeps `counter_mat` with pale ash `#D9C8A8`, `#C4AF8C`) |
| Triangles | 44 (52 vertices after the export's splits) |
| Extras | `size_m`, `top_y_m` 0, `bevel_m` 0.005, `card_yaw_deg` -18, `wood_light_dark` |
| In Godot | load the node in place of the BoxMesh, under the jar root at (0, 0, 0) with `Basis(Vector3.UP, deg_to_rad(-18))`, `material_override = jar.counter_mat`. Its top is the jar's base, so the -0.014 offset goes |

`verify_glb.py assets/3d/share_card.glb`: "Card_Slab: 52 verts, 44 tris, material M_Counter_Wood, bounds x -0.1000..0.1000, y -0.0280..0.0000, z -0.0700..0.0700, flat top half 0.0950 x 0.0650 m", "card scene (jar without its counter, heaviest cover, slab): 13484 tris (budget 16000)" and "PASS: share card slab node, identity transform, one surface, size, flat top inside a 5 mm rounded edge, square corners, unit normals, extras, budgets". The first build failed the check ("4 top vertices are not facing straight up") with plain smooth shading. Face-weighted normals fixed it.

**The rig.** T2's `ShareCapture` matches §25.4, and it stays as built. Confirmed values:

| Part | Value |
|---|---|
| Viewport | 1080 x 1350, its own World3D |
| Camera | yaw -18, pitch 7, distance 0.569 m, target (0, 0.0958, 0), FOV 33.4 vertical, shift -0.040 |
| Jar top | row 213 of 1350 in Godot (both tiers), 212 in the Blender plate. Not 203 (§25.4 corrected) |
| Key | the live key's direction, `#FAF3E8`, the live key energy x1.30 |
| Rim | `#F2F6FC`, the live rim energy x1.25 x1.5 |
| Rim strip | from (-0.32, 0.30, -0.36) toward (0, 0.08, 0), the rim's color, 0.6 of the rim's base energy |
| Fill and top | **none**. The sky does their job (below) |
| Sky | top `#EEF0F2`, bottom `#4E545C`, x1.10, window energy 0.6 |
| Backdrop | matched after tonemapping: `#2E4E7A` against the card's `#2F4E7A` |
| Slab | `Card_Slab` as above |

**Why no fill or top sun.** I added each as a Godot sun in T2's own card scene (`art/godot/share_rig_check.gd --fill --top`) and measured patches at 1080 x 1350 against `dir_b_share.jpg` (value, 0 to 100):

| Patch | Blender plate | Godot as built | + top 0.25 of the key | + fill 0.12 and top 0.25 | + top 0.45 |
|---|---|---|---|---|---|
| Starter, lit side | 88 | 89 | | | |
| Starter, shadow side | 60 | 71 | 75 | 78 | |
| Slab top, left | 96 | 91 | | | |
| Lid top | 82 | 64 | 66 | 67 | 67 |
| Lid side | 77 | 48 | | 50 | |

The starter's shadow side is already brighter than the plate, and a fill pushes it further off. A top sun barely moves the lid, because the gap is the lid's material, not the light. The card shows the game's jar (the user's pick), so the lid stays as the game draws it.

**Decided (D-133), as built in T2's wave 2:**
- **The rig has no fill and no top light.** The sky does their job, as measured above.
- **The card's lid stays as the game draws it:** its top reads 64 against the plate's 82. A top sun barely moves it (64 to 67), and the card shows the game's jar, the user's pick.
- **The band is B's butter on the live jar and on the card.** Art's `#D8B85A`, lifted as the sage was until the lit side reads about `#DBC79E`, the plate's value: `JarView.BAND_COLOR` is `#D8C384`. Through Phase 7 it was sage (art `#5F7458`, game `#7A9271`).

**Known differences from the plate (not changed).** The lid reads darker than in Cycles (above). Godot's creams read a little warmer and more saturated than the plate (hue 35, saturation 13 to 16% against hue 42, 7 to 9%).

Preview: `art/previews/p8/share_card_rig.jpg`, the Blender plate beside the Godot card with `Card_Slab` (Tier A, at_peak). It predates the butter band and still shows the game's sage.

**The Blender side (wave 3).** `bj.C["band"]` is now butter `#D8B85A`, so the `.blend`, the jar previews and every script that builds the band picks it up on its next run. `bj.C["band_sage"]` keeps `#5F7458` for two things:
- **`jar_v0.glb`'s placeholder material.** `build_jar.py` exports the band in sage and switches the material to butter right after the export, so the GLB is unchanged: the rebuilt `assets/3d/jar_v0.glb` is byte-identical to the committed one (SHA-256 `d42e6d6a...a73a9b` before and after, `cmp` silent), and `verify_glb.py` passes. Godot replaces the material anyway.
- **The app icon** (`render_app_icon.py`), signed off in §23 with the whole sage-era jar. A B icon is an open decision.

Rebuilt with butter: `art/previews/jar_v0_{freshly_fed,active,at_peak,collapsing,hungry,dormant,unhealthy,moldy}.png`, the four Phase 6 lid shots and `art/previews/p8/jar_p8_brim_*.jpg`. `places_check.png`, the props sheets and the reference boards pick butter up on their next rebuild.

**Public repo.** Blender wrote each render's `.blend` path into the image's metadata ("File"). `bj.setup_render()` now turns that off (`use_stamp_filename = False`), and the rebuilt jar previews carry no path. Five committed props previews (`props_v0_canister`, `props_v0_jug`, `props_v0_on_scale`, `props_v1_counter`, `props_v1_spoon`) had the same field: it was removed from their PNG metadata, and every other chunk, the image data included, is byte-identical. **Still open:** the three committed `.blend` files (`jar_v0`, `kitchen_props`, `share_card`) each hold the Mac's home folder path in Blender's own file browser data, and `jar_v0.blend` also keeps the tail of the worktree path behind the lid texture's relative path (`//../../assets/textures/lid_oak_detail.png`), left over in Blender's fixed path buffer. Both were there before this wave. No other committed binary under `art/` or `assets/` holds a local path (scanned with `strings`, the `.blend` files after `zstd -d`).

#### 25.9.2 The big bubble's spot

At near_peak and at_peak after a big feed, `big_bubble` grows the side mask's top-rank voids (rank P under 0.10). The bubbles close-up looks from yaw -28, so to show them the jar turns to put the mask's strongest column of top-rank voids in front.

- In the mask, a side texel's model angle is ψ = 180 + 360 u degrees (u = UV.x, ψ measured from +Z toward +X; read from the GLB). The jar's turn adds to ψ, so the turn that faces a feature is -28 - ψ.
- Side mask v2 has a column of big top-rank voids at ψ +145 to +178 (96 to 185 mm², 3 to 50 mm up the tile), so about 165 to 175.
- Checked in Godot with `art/godot/big_bubble_check.gd` (the game's bubbles focus, iPhone SE band, at_peak, big_bubble 0 and 1). Pixels that change with big_bubble, all and in the center third:

| Mask, turn | All | Center third |
|---|---|---|
| v2, 0 | 995 | 449 |
| v2, 150 | 4064 | 3023 |
| v2, 165 | 4596 | 3482 |
| v2, 175 | 4560 | 3411 |
| v2, 180 | 4738 | 3594 |
| v2, 195 | 4553 | 2913 |
| wrap, 0 / 30 / -90 / -120 / 150 | 3035 / 2891 / 1061 / 1813 / 3272 | 2124 / 2233 / 666 / 646 / 1773 |

**As built (T2's wave 2, eb44f90, accepted in D-133).** The bubbles close-up turns the jar to **175** (`World.BUBBLE_SPOT_DEG`) over **0.9 s** (`BUBBLE_TURN_S`), a cut under reduce motion, and only when side mask v2 is bound and `big_bubble` is on. With `big_bubble` off, or on the wrap mask, there is no turn: no turn beats 0 on the wrap mask. 160 to 190 all work, and 175 keeps `turn_to`'s direction fixed. My first reading of the wrap mask (-105) was wrong: in Godot that region is the worst. The change stays subtle at at_peak, where `bubble_size` 0.8 already makes most voids large. Preview: `art/previews/p8/big_bubble_turn_v2.jpg` (175 with big_bubble 0, 175 with 1, 0 with 1). T2's capture of the game's turn is reviewed in §25.9.9.

#### 25.9.3 The cap's normal at the brim

At the brim the vertex shader flattens the cap and points its normal up, but the fragment still takes its cap normal from the unclamped dome. So a flat, brim-full top shows a dome's highlight. In the neck the fragment also reads the height at the squeezed position without the squeeze's slope. The fix, in the fragment (and the same in the vertex, with e 0.002):

```glsl
float s = neck_scale(v_pos.y);              // 1 below the shoulder, 0.882 in the neck
vec2 q = p.xz / s;                           // where the cap was before the squeeze
// h(x) = min(cap_height(x, t), BRIM_H_M), e = 0.0006
float hx = h(q + vec2(e, 0.0)) - h(q - vec2(e, 0.0));
float hz = h(q + vec2(0.0, e)) - h(q - vec2(0.0, e));
vec3 n_cap = normalize(vec3(-hx / s, 2.0 * e, -hz / s));
```

`uv_top` stays on `p.xz`, so the pits keep their real size in the neck. The pit pass values in §25.8.6's table don't change: the pass takes its frame from this normal, so at the brim it works on a flat, level top.

Checked with a patched copy of the game's shader (`art/godot/brim_cap_check.gd`, the surface close-up with the lid lifted, at_peak, Tier A):

| Surface | Pixels that change | Mean, max change (0 to 255) | What changes |
|---|---|---|---|
| 120 mm | none from the normal (s is 1, nothing clamped) | | |
| 150 mm | 2,655 | 0.27, 37 | the neck's slope, barely visible |
| 162 mm (brim) | 7,640 | 0.52, 46 | the false dome highlight at the lower left goes |

Preview: `art/previews/p8/brim_cap_normal.jpg` (the game's shader, the patched copy, their difference, 162 mm).

#### 25.9.4 The places in B

`build_places.py` now bakes both places in direction B. The meshes didn't change: `places.glb` came out byte-identical, so the D-059 contract holds.

| Part | Phases 4 to 7 | B |
|---|---|---|
| Curtain stripes (window) | sage `#8E9F86` | muted cobalt `#4A6894`, between the two tile tones |
| Curtain rod (window) | sage `#8E9F86` | brass `#B89A52`, a darker cousin of the butter band (hue 42) |
| Boards under the sill | `#E3DDD1` | B's cabinet paint `#ECE8E0` |
| Box outside | sage `#A6B59E` | pale powder blue `#9FB0C6`, lighter than the wall so the box never melts into it, cooler than the tan inside so the inside still glows |
| Unchanged | frames `#ECE7DD`, jambs `#E4DED2`, daylight, sky, garden `#9AA887`, box inside `#CDBEA4`, plate, heat pad, the painted sill | |

**Light.** By day both places are baked under B's base rig (§25.4: key x1.30, fill `#E4EBF5` x1.15, rim x1.25, top `#F7F8FA` x1.10, world x1.10 with bottom `#4E545C`) times each place's own multipliers, as Godot will light them. At night every place keeps the signed-off night look (§18.6): the pre-B counter row and the setup's fill and top colors. `PRESETS["counter"]` is now B's row. `build_props.py` previews use it, and `render_p8_directions.py` sets its lights absolutely, so its plates don't change.

**Checks** (`build_places.py`, 91 s):
- "OCCLUSION starter and glass ... blocked by the box within the limits ...: 0", "OCCLUSION lid and upper glass ... blocked within the limits: 0", "OCCLUSION camera inside a box part: 0" and "COVERAGE general sweep misses within the limits: 0".
- "WROTE assets/textures/place_window_sill.png 1024x640 RGB ... clipped 2.0457%" (the brightest curtain folds), "WROTE assets/textures/place_window_sill_night.png 512x320 gray", "BAKED assets/textures/place_proofing_box.png 512x512, 256 samples" and "EXPORTED assets/3d/places.glb 19484 bytes, Place_Proofing_Box 282 verts, 444 tris".
- Window by day at the home pose: 0.035% clipped. Reserved hues (§2.3): 0.000% on every pose of the check sheet.
- Patches at the home pose: window by day, lit paste `#E0DBD1`, backdrop behind the jar `#B7BCB6`; proofing box by day, lit paste `#D9CDBB`, backdrop `#D0C7B3`.
- `verify_glb.py assets/3d/places.glb`: "visible scene in the proofing box (jar, heaviest cover, wall, box): 14188 tris (budget 16000)" and "PASS: places node, identity transform, one surface, UVs, extras, clear of the jar, budgets".

Check sheet: `art/previews/places_check.png`. The stripe and rod changes are small in the blurred wall, by design.

**What Godot needs (§19.5 in B).** `src/view/place_presets.gd` is T2's file, and since T2's wave 2 (ccfd291) it carries B's base rig: `B_KEY` 1.30, `B_RIM` 1.25, `B_SKY` 1.10 and the colors below, with each place's own multipliers on top by day and the pre-B night unchanged. The baked places assume B's light. The counter row in B is key `#FAF3E8` x1.30, rim `#F2F6FC` x1.25, sky x1.10 with top `#EEF0F2` and bottom `#4E545C`. Each place's §19.5 multipliers ride on it by day: the window sill's key becomes x1.30, its rim x2.0 and its sky x1.21; the proofing box's key x1.17, rim x0.50 and sky x0.88. Their own key, rim and top colors stay, and the night is unchanged. Godot has no fill or top light: its sky does that job, as on the card.

#### 25.9.5 The mold close-up on a near-full jar (ruling B, reviewed)

T2 built ruling B (§16.2, D-133) at 3b539eb on `t2-p8-w2` and captured the mold close-up in both tiers. Art's review:

| Surface | What the camera does | How it reads |
|---|---|---|
| 135 mm | no lift: pitch 15, through the glass | the lid's underside covers about the top quarter of the band, 3 or more whole colonies show: white halos, blue-green cores |
| 142 mm | the 10 degree search hits the lid, so the lift runs: pitch 38 on the real top | many whole colonies |
| 150 mm | lift, pitch 38 | the same. The liner's colonies show on the glass above the surface, the signed-off look |
| 162 mm (brim) | lift, pitch 38 | the same, and none past the brim |

All four pass the §7 bar in both tiers, and the two tiers read alike. The switch lands at 142 mm, as the ruling expects. Tests pin 135 mm (no lift), and 150 and 162 mm (lift, the top in frame, the lid back after release).

#### 25.9.6 The icons from a script

`art/icons/make_icons.py` now writes the five Phase 8 icons too (§25.8.5: `ui_share`, `info_thermo`, `info_calendar`, `info_weight`, `ui_bell`), so all 68 SVGs come from one script. A run wrote 68 files, all byte-identical to the committed SVGs, and `--check` re-rendered `art/previews/icons_check_24px.png` with the five at the end of the UI row.

#### 25.9.7 The overflow smear: review of T2's first capture

T2's capture at 8fc3aa1 (Tier A, collapsing look, 40 g and 200 g wet, 200 g dry, front, -40, 160) passes §25.8.1:

- The reveal matches the table: front left, front right and back reach 0.90, 0.2875 and 0.0375 at 40 g, and 0.933, 0.575 and 0.30 at 200 g.
- The round end, the bulb near it, the squeeze under the lid's skirt and the ragged edges read as risen paste run down the glass.
- Color, measured: front left `#DBD1C2` wet, `#D3C9BC` dry. In shade `#A29784` wet, `#958B7A` dry. Warm, never gray sludge, and drying moves it only a little.

**One change asked of T2: the pinholes are too dark.** Their cores reach 0.53 to 0.64 of the paste's luma when wet, where the table meant about 0.85. At 1x they read as dark specks, and dark specks on starter look like the mold's spores. Hold a hole's core to at least 0.80 of the paste wet and 0.90 dry, halve the dent in the normal, and keep the bright lip. Still to see: one view straight at the back run (yaw -120) at 40 g and 200 g, where it should be about 6 mm and 50 mm long.

**T2's second capture (wave 2, after D-133), reviewed in wave 3: passes.** 40 g and 200 g, wet and dry, pinholes on and off, both tiers, yaw -120, -40, 0, 60 and 160 at 1.6x (Mac estimate):
- **The pinholes now read lighter than the paste, never darker** (D-133). Wet, they show as a few tiny glossy specks along the run. Nothing on the run reads as a dark speck at 1.6x.
- **Dry, the pinholes don't show:** the dry shots with pinholes on and off look the same. That matches the spec as D-133 left it. A hole can't be darker, a dry paste is matte so a pit has no gloss to catch, and a lighter dry pit would read as a fleck of flour. §25.8.1's row now says so.
- **The back run at yaw -120 has the right length:** a squeeze-out bead of about 6 mm under the skirt at 40 g, and about 47 mm with a round end at 200 g, against the table's 6 and 50 mm.
- Warm, glossy cream wet, a little paler and matte dry. No gray, no stripes.

#### 25.9.8 The crumb look check's baseline moves to the p8 prototype (wave 3)

**What failed.** `tools/qa/crumb_look_check.sh` failed two PORT rows in wave 2 (Mac estimate): `normal_100_peak_6d_side` at 1.09 V points and `runny_167_peak_6d_side` at 0.78, where the limit is 0.5. Two things were out of date, both art's:
- `art/godot/looks_6d.json` had no `side_density` or `side_size`, so the game's shots drew the side with no side bubbles at all. The game never does that in play: VisualMapper always sets both.
- The prototype was still `starter_6d_proto.gdshader`, which draws the side from `bubble_density` and `bubble_size` on the old wrap mask. §25.8.6 replaced that layer on purpose with side mask v2 and its own two fields, merged in D-131, with the two fields added to `VisualParams` in wave 2 (D-133). So the 6D prototype no longer shows the look the game should match.

**The fix (art only, QA's script unchanged):**

| File | Change |
|---|---|
| `art/godot/looks_6d.py`, `looks_6d.json` | Each look, today's and the proposed, now carries `side_density` and `side_size`, mirroring `VisualMapper`: `rise_eff = rise + min(0.5 * (peak_line - rise), 0.2)` (clamped to 1 to 3), `side_density = 0.15 + 0.85 * (rise_eff - 1) / 1.5`, `side_size` from the 21-row table in `art/textures/side_mask_v2_coverage.json`, times the flour blend. Moldy gets no side bubbles. The proposed block also applies `* (1 - c_on)` to the density and `* (1 - 0.5 * liquid)` to the size, as the mapper does. Every other field is unchanged. Examples: normal_100_peak 0.817 and 0.871, runny_167_peak 0.674 and 0.748 (proposed), crumb_35 0.334 and 0.747, the crumb looks 0 in the proposed block |
| `art/godot/look_6d_capture.gd` | The prototype is now `art/godot/starter_p8_proto.gdshader`, given `p8_side_density`, `p8_side_size` and `p8_depth` (the jar's own close depth) for each shot. `--proto-6d` keeps the old 6D prototype for a comparison. The ENV line adds `proto=<name>`. One unsaved warm-up shot renders before the first saved one (T2's note: the first capture of a run is a warm-up frame) |

**Why the p8 prototype is the right baseline.** It is the 6D prototype plus the §25.8.6 side layer, the cap pits and the close-up depth, so every 6D term the check was written for is still in it. Below the 129 mm shoulder, with `p8_depth` at the jar's close depth, it runs the same code as `src/view/shaders/starter.gdshader`. The game's extra terms (the brim clamp, the neck scale and the cap's normal at the brim) only act above the shoulder.

**Result** (`tools/qa/crumb_look_check.sh`, windowed, 107 shots in each run, Mac estimate; the check and the `--proto-6d` run below held the window lock 77 s together):
- `CRUMB_LOOK PORT game shader against art's prototype: worst 0.00 V points (normal_100_peak_6d_home.png) over 56 shots PASS`
- `CRUMB_LOOK_RESULT PASS (Mac estimate)`
- CR1 0.19 and 0.06 points, LF2 0.00 at 30 and 50 g, S1 0.00% pink, CR2 to CR6 and W1 all PASS. The crumb colors sit 3 to 4 V points lighter than §24.7's table (CR2 `#DBD1C0` V 86% against `#D1C6B5` V 82%), most likely from B's brighter key (not isolated), and stay inside every range.
- The two runs really used different shaders: 20 of the 56 shot pairs aren't byte-identical, though none differs by more than 0.005 V points on the mean.

**The same game shots against the old 6D prototype** (`--proto-6d`, a separate run): normal_100_peak side 4.78, runny_167_peak side 3.24, normal_100_peak at 50 g (low view) 0.77, crumb_35 side 0.68, and 0.41 or less elsewhere. Those four would now fail, and every one is the §25.8.6 side layer, which the 6D prototype doesn't have. That is why the whole PORT baseline moved, not only the two side rows. In the side shot the game draws the v2 voids, dense and cream, where the 6D prototype draws a few scattered ones.

**For QA (optional, no change needed):** the check still finds `6d_shader=proto` in the prototype's ENV line, so it passes as it is. To make sure no one runs it against the old prototype by mistake, line 88 of `tools/qa/crumb_look_check.sh` could also require the name: `! grep -q '6d_shader=proto proto=starter_p8_proto' "$OUT/proto.log"` in place of `! grep -q '6d_shader=proto' "$OUT/proto.log"`.

#### 25.9.9 Close-up bubbles: review of T2's wave 2 captures

T2's captures with side mask v2 bound, `p8_depth` following the zoom, both tiers, at_peak and collapsing, 1x, 1.6x, 2.2x and 3x, plus the big bubble turn (Mac estimate). **Accepted.**

- **At 1x nothing changes.** The 1x captures with the depth on and off are byte-identical for all four tier and look pairs (`cmp`), as §25.8.6 asks: `p8_depth` is 0 at 1x.
- **Side pockets, 1.6x and 2.2x:** with the depth on they read as real cavities in a soft cream paste, with a lit lower lip and a shaded upper wall. Cream in the shadows, never gray. The streaks and the butter band read as before.
- **Cap pits at 2.2x:** they read as insets, darker on the far edge and lighter on the near side, where the depth off draws flat darker spots. As designed. The few small brown dots on the cap are the bran flakes of §20.3, not new marks.
- **Big bubble turn (`bb0` and `bb1`, Tier A, at_peak):** at 175 the big top-rank voids face the camera. With `big_bubble` on they read as a few larger, deeper voids among the fine ones, so the change reads without looking like a different starter.
- **One note for T2, low priority:** at 3x the largest lobed voids show straight crease lines that meet at the void's center, like a lemon squeezer. They follow the void's medial axis, where the depth's slope changes direction, so they show more with the depth on. Flattening the depth near the center (for example, the depth eased by a smoothstep of the distance to the edge, so the floor is flat) would round them off. Only the biggest voids at the top zoom show it, so it doesn't hold the wave.
- **The warm-up frame:** T2 notes that the first capture of each run is a warm-up frame. Two shots above are firsts: `bb0` (the big bubble's "off" shot) and the Tier A at_peak 1x shot of the close-up run. Both look fully drawn, and the 1x one is byte-identical to its pair, but **T2: repeat `bb0` once** so the on and off pair is sure. `art/godot/look_6d_capture.gd` now renders one unsaved warm-up shot first (§25.9.8).

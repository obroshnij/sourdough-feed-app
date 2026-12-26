#!/usr/bin/env python3
"""Art, Phase 9 (D-139): lays out the App Store pictures from real game captures and store.json.

  python3 -I art/store/compose.py <shots dir> <out dir> [screenshot_1 ...]

Each picture is one HTML page (the game's own Fraunces, flat colors from the palette, a capture at its own
pixels) that the Google Chrome already on this Mac renders headless with a temporary profile. Nothing is
downloaded. A capture is only placed, cropped or scaled down, never retouched or enlarged.
Output: 1320 x 2868 PNG, 8-bit RGB, no alpha, and contact_sheet.png with all of them side by side.
"""
import html
import json
import pathlib
import struct
import subprocess
import sys
import tempfile
import zlib

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
FFMPEG = "/opt/homebrew/bin/ffmpeg"
W, H = 1320, 2868
MARGIN = 88
FRAUNCES = ROOT / "assets/fonts/fraunces/Fraunces-Variable.ttf"

CSS = """
@font-face { font-family: Fr; src: url('%s'); font-weight: 100 900; }
* { margin: 0; padding: 0; box-sizing: border-box; }
html, body { width: %dpx; height: %dpx; overflow: hidden; }
body { position: relative; }
.shot { position: absolute; overflow: hidden; }
.shot img { position: absolute; display: block; }
.fade { position: absolute; left: 0; width: 100%%; }
h1 { position: absolute; left: %dpx; right: 40px; font-family: Fr; font-weight: 800; letter-spacing: -0.012em;
     line-height: 0.98; font-variation-settings: 'opsz' 72, 'SOFT' 100, 'WONK' 0; white-space: nowrap; }
h2 { position: absolute; font-family: Fr; font-weight: 700; font-size: 84px; line-height: 1; text-align: center;
     font-variation-settings: 'opsz' 72, 'SOFT' 100, 'WONK' 0; white-space: nowrap; }
"""


def luminance(hex_color):
    c = [int(hex_color[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    c = [x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]


def contrast(a, b):
    hi, lo = sorted((luminance(a), luminance(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


def rgba(hex_color, alpha):
    return "rgba(%d,%d,%d,%.3f)" % (*(int(hex_color[i:i + 2], 16) for i in (1, 3, 5)), alpha)


def melt(color, top, hold, height):
    """The flat color runs down over the capture's empty wall and eases out before the game's own UI or the jar.
    It stays solid for `hold` px, then fades over `height` px."""
    stops = ["%s 0px" % rgba(color, 1)]
    for i in range(11):
        t = i / 10
        a = 1 - t * t * (3 - 2 * t)
        stops.append("%s %dpx" % (rgba(color, a), hold + round(height * t)))
    return "<div class='fade' style='top:%dpx;height:%dpx;background:linear-gradient(%s)'></div>" % (
        top, hold + height, ",".join(stops))


def image(shots, name, x, y, w, h, crop_x, crop_y, scale, radius):
    src = (shots / (name + ".png")).resolve().as_uri()
    return ("<div class='shot' style='left:%dpx;top:%dpx;width:%dpx;height:%dpx;border-radius:%s'>"
            "<img src='%s' style='left:%.1fpx;top:%.1fpx;width:%.1fpx'></div>") % (
        x, y, w, h, radius, src, -crop_x * scale, -crop_y * scale, W * scale)


def page(item, colors, shots):
    bg, ink = colors[item["bg"]], colors[item["ink"]]
    top = item["top"]
    body = []
    if item["layout"] == "melt":
        body.append(image(shots, item["shot"], 0, top, W, H - top, 0, item["crop_y"], 1.0, "0"))
        body.append(melt(bg, top - 1, item.get("hold", 0), item["melt"]))
    elif item["layout"] == "window":
        scale = item["scale"]
        w = round(W * scale)
        body.append(image(shots, item["shot"], (W - w) // 2, top, w, H - top + 2, 0, item["crop_y"], scale,
                          "96px 96px 0 0"))
    elif item["layout"] == "pair":
        cx, cy, cw, ch = item["crop"]
        gap, side = 24, 36
        w = (W - gap - 2 * side) // 2
        scale = w / cw
        for i, name in enumerate(item["shots"]):
            x = side + i * (w + gap)
            body.append(image(shots, name, x, top, w, round(ch * scale), cx, cy, scale, "72px"))
            body.append("<h2 style='left:%dpx;width:%dpx;top:%dpx;color:%s'>%s</h2>" % (
                x, w, top + round(ch * scale) + 40, colors[item["label_ink"]], html.escape(item["labels"][i])))
    size = item.get("size", 188)
    text = "<br>".join(html.escape(t) for t in item["lines"])
    body.append("<h1 style='top:%dpx;font-size:%dpx;color:%s'>%s</h1>" % (item.get("text_y", 150), size, ink, text))
    css = CSS % (FRAUNCES.as_uri(), W, H, MARGIN)
    return "<!doctype html><meta charset='utf-8'><style>%s body{background:%s}</style>%s" % (css, bg, "".join(body))


def chrome(page_path, out, width, height, transparent=False):
    with tempfile.TemporaryDirectory() as profile:
        cmd = [CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
               "--no-default-browser-check", "--disable-background-networking", "--disable-sync",
               "--disable-component-update", "--allow-file-access-from-files", "--force-device-scale-factor=1",
               "--force-color-profile=srgb", "--user-data-dir=" + profile, "--window-size=%d,%d" % (width, height),
               "--virtual-time-budget=4000", "--screenshot=" + str(out)]
        if transparent:
            cmd.append("--default-background-color=00000000")
        subprocess.run(cmd + [page_path.as_uri()], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                       timeout=60)


def tag_srgb(png):
    """Marks a PNG as sRGB, right after its header. ffmpeg drops the mark; the pixels stay as they are."""
    data = png.read_bytes()
    if b"sRGB" not in data[:200]:
        body = b"sRGB" + bytes([0])
        png.write_bytes(data[:33] + struct.pack(">I", 1) + body + struct.pack(">I", zlib.crc32(body)) + data[33:])


def main():
    shots, out = pathlib.Path(sys.argv[1]).resolve(), pathlib.Path(sys.argv[2]).resolve()
    only = set(sys.argv[3:])
    data = json.loads((HERE / "store.json").read_text())
    out.mkdir(parents=True, exist_ok=True)
    done = []
    with tempfile.TemporaryDirectory() as tmp:
        for item in data["screenshots"]:
            names = item.get("shots", [item.get("shot")])
            missing = [n for n in names if not (shots / (n + ".png")).exists()]
            if missing:
                print("SKIP %s, no capture %s" % (item["file"], ", ".join(missing)))
                continue
            target = out / (item["file"] + ".png")
            ratio = contrast(data["colors"][item["bg"]], data["colors"][item["ink"]])
            if ratio < 4.5:
                sys.exit("FAIL %s: headline contrast %.1f:1" % (item["file"], ratio))
            if not only or item["file"] in only:
                src, raw = pathlib.Path(tmp) / "page.html", pathlib.Path(tmp) / "raw.png"
                src.write_text(page(item, data["colors"], shots))
                chrome(src, raw, W, H)
                subprocess.run([FFMPEG, "-v", "error", "-y", "-i", str(raw), "-pix_fmt", "rgb24", str(target)], check=True)
                tag_srgb(target)
                print("%s: \"%s\", contrast %.1f:1" % (target.name, " ".join(item["lines"]), ratio))
            if target.exists():
                done.append(target)
    cmd = [FFMPEG, "-v", "error", "-y"]
    for p in done:
        cmd += ["-i", str(p)]
    n = len(done)
    graph = "".join("[%d]scale=440:956:flags=lanczos,pad=464:980:12:12:white[c%d];" % (i, i) for i in range(n))
    graph += "".join("[c%d]" % i for i in range(n)) + ("hstack=%d" % n if n > 1 else "null")
    subprocess.run(cmd + ["-filter_complex", graph, "-pix_fmt", "rgb24", str(out / "contact_sheet.png")], check=True)
    print("contact_sheet.png: %d pictures" % n)


if __name__ == "__main__":
    main()

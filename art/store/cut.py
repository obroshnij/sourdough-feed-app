#!/usr/bin/env python3
"""Art, Phase 9 (D-139): cuts the App Store preview from the takes (take.sh) with the edit list in store.json.

  python3 -I art/store/cut.py <takes dir> <out dir>

Each segment is one or more pieces of a take, found by the driver's marks (PROMO_MARK <name> <frame>), under a flat
block with the caption: the footage keeps its own pixels and the caption never covers the game. Segments meet with
a cut or a short dissolve. The sound is the takes' own, cut with the picture, with short fades so cuts don't click.
Output: app_preview.mp4 (886 x 1920, 30 fps, H.264 High 4.0, about 11 Mbps, AAC 256 kbps 48 kHz stereo) and
preview_frames.png (one frame per second).
"""
import html
import importlib.util
import json
import pathlib
import re
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
HERE = pathlib.Path(__file__).resolve().parent
SPEC = importlib.util.spec_from_file_location("compose", HERE / "compose.py")
compose = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(compose)

FFMPEG = compose.FFMPEG
W, H, FPS = 886, 1920, 30
HEAD = 330
FADE_S = 0.03

CSS = """
@font-face { font-family: Fr; src: url('%s'); font-weight: 100 900; }
* { margin: 0; padding: 0; box-sizing: border-box; }
html, body { width: %dpx; height: %dpx; overflow: hidden; background: transparent; }
.head { position: absolute; left: 0; top: 0; width: 100%%; height: %dpx; }
.corner { position: absolute; top: %dpx; width: 64px; height: 64px; }
.text { position: absolute; left: 56px; top: 0; height: %dpx; right: 24px; display: flex; flex-direction: column;
        justify-content: center; font-family: Fr; font-variation-settings: 'opsz' 72, 'SOFT' 100, 'WONK' 0;
        white-space: nowrap; }
.big { font-weight: 800; letter-spacing: -0.012em; line-height: 1.0; }
.small { font-weight: 600; font-size: 44px; line-height: 1; margin-top: 22px; }
"""


def head_page(colors, bg, ink, lines, small, size):
    """The color block with the caption, and the two rounded corners it cuts into the footage's top."""
    c = colors[bg]
    corner = "".join(
        "<div class='corner' style='%s:0;background:radial-gradient(circle at %s 100%%, transparent 63.5px, %s 64.5px)'>"
        "</div>" % (side, at, c) for side, at in (("left", "100%"), ("right", "0%")))
    text = "<div class='big' style='font-size:%dpx'>%s</div>" % (size, "<br>".join(html.escape(t) for t in lines))
    if small:
        text += "<div class='small' style='color:%s'>%s</div>" % (colors["cream"], html.escape(small))
    css = CSS % (compose.FRAUNCES.as_uri(), W, H, HEAD, HEAD - 1, HEAD)
    return ("<!doctype html><meta charset='utf-8'><style>%s</style><div class='head' style='background:%s'></div>%s"
            "<div class='text' style='color:%s'>%s</div>") % (css, c, corner, colors[ink], text)


def marks(log):
    return {m[1]: int(m[2]) for m in re.finditer(r"PROMO_MARK (\S+) (\d+)", log.read_text())}


def run(cmd):
    subprocess.run([FFMPEG, "-v", "error", "-y"] + cmd, check=True)


def cut_segment(n, seg, data, takes, tmp):
    """One segment under its caption, as a near lossless clip. Returns its path and length in seconds."""
    colors = data["colors"]
    ratio = compose.contrast(colors[seg["bg"]], colors[seg["ink"]])
    if ratio < 4.5:
        sys.exit("FAIL segment %d: caption contrast %.1f:1" % (n + 1, ratio))
    lines = data["name"].split(" ") if seg.get("name") else seg["lines"]
    page, png = tmp / "head.html", tmp / ("head%d.png" % n)
    page.write_text(head_page(colors, seg["bg"], seg["ink"], lines, seg.get("small", ""), seg.get("size", 92)))
    compose.chrome(page, png, W, H, transparent=True)
    cmd, graph, total = [], "", 0
    for i, p in enumerate(seg["pieces"]):
        frame = marks(takes / (p["take"] + ".log"))[p["mark"]] + round(p.get("offset", 0.0) * FPS)
        count = round(p["secs"] * FPS)
        cmd += ["-i", str(takes / (p["take"] + ".mkv"))]
        graph += ("[%d:v]trim=start_frame=%d:end_frame=%d,setpts=PTS-STARTPTS[v%d];"
                  "[%d:a]atrim=%.5f:%.5f,asetpts=PTS-STARTPTS,volume=%.1fdB,afade=t=in:d=%.3f,"
                  "afade=t=out:st=%.5f:d=%.3f[a%d];") % (
            i, frame, frame + count, i, i, frame / FPS, (frame + count) / FPS, p.get("gain_db", 0.0), FADE_S,
            count / FPS - FADE_S, FADE_S, i)
        total += count
    k = len(seg["pieces"])
    graph += "".join("[v%d][a%d]" % (i, i) for i in range(k)) + "concat=n=%d:v=1:a=1[v][a];" % k
    graph += "[v]pad=%d:%d:0:%d:black[p];[p][%d:v]overlay=0:0:format=gbrp,format=gbrp[o]" % (W, H, HEAD, k)
    clip = tmp / ("clip%d.mkv" % n)
    run(cmd + ["-i", str(png), "-filter_complex", graph, "-map", "[o]", "-map", "[a]", "-r", str(FPS),
               "-c:v", "libx264rgb", "-preset", "ultrafast", "-crf", "4", "-c:a", "pcm_s16le", str(clip)])
    print("segment %d: \"%s\"%s, %.1f s, contrast %.1f:1" % (
        n + 1, " ".join(lines), " + small line" if seg.get("small") else "", total / FPS, ratio))
    return clip, total / FPS


def main():
    takes, out = pathlib.Path(sys.argv[1]).resolve(), pathlib.Path(sys.argv[2]).resolve()
    out.mkdir(parents=True, exist_ok=True)
    data = json.loads((HERE / "store.json").read_text())
    video = data["video"]
    with tempfile.TemporaryDirectory(dir=out) as tmp_name:
        tmp = pathlib.Path(tmp_name)
        clips = []
        for n, seg in enumerate(video["segments"]):
            missing = [p["take"] for p in seg["pieces"] if not (takes / (p["take"] + ".mkv")).exists()]
            if missing:
                print("SKIP segment %d, no take %s" % (n + 1, ", ".join(missing)))
                continue
            clips.append((*cut_segment(n, seg, data, takes, tmp), seg.get("dissolve", 0.0)))
        cmd, graph = [], ""
        for clip, _, _ in clips:
            cmd += ["-i", str(clip)]
        v, a, length = "0:v", "0:a", clips[0][1]
        for i, (_, secs, dissolve) in enumerate(clips[1:], 1):
            if dissolve > 0.0:
                graph += "[%d:v]settb=1/%d[t%d];[%s][t%d]xfade=transition=fade:duration=%.5f:offset=%.5f[x%d];" % (
                    i, FPS, i, v, i, dissolve, length - dissolve, i)
                graph += "[%s][%d:a]acrossfade=d=%.5f:c1=qsin:c2=qsin[y%d];" % (a, i, dissolve, i)
            else:
                # A plain cut. No frame may mix the two pictures.
                graph += "[%s][%s][%d:v][%d:a]concat=n=2:v=1:a=1[c%d][y%d];[c%d]settb=1/%d[x%d];" % (
                    v, a, i, i, i, i, i, FPS, i)
            v, a, length = "x%d" % i, "y%d" % i, length + secs - dissolve
        out_s = video.get("fade_out_s", 0.6)
        graph += "[%s]fade=t=out:st=%.4f:d=%.4f:color=%s," % (
            v, length - out_s, out_s, data["colors"]["navy"].replace("#", "0x"))
        graph += "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p[ov];"
        graph += "[%s]afade=t=out:st=%.4f:d=%.4f,aresample=48000,aformat=channel_layouts=stereo[oa]" % (
            a, length - out_s, out_s)
        target = out / "app_preview.mp4"
        run(cmd + ["-filter_complex", graph, "-map", "[ov]", "-map", "[oa]", "-r", str(FPS), "-c:v", "libx264",
                   "-preset", "slow", "-profile:v", "high", "-level:v", "4.0", "-b:v", "11M", "-minrate", "11M",
                   "-maxrate", "11M", "-bufsize", "11M", "-x264-params", "nal-hrd=cbr:force-cfr=1", "-g", "30",
                   "-color_primaries", "bt709",
                   "-color_trc", "bt709", "-colorspace", "bt709", "-color_range", "tv", "-c:a", "aac_at",
                   "-aac_at_mode", "cbr", "-b:a", "256k", "-ar", "48000", "-ac", "2", "-movflags", "+faststart", str(target)])
    print("app_preview.mp4: %.2f s" % length)
    rows = -(-(int(length) + 1) // 7)
    run(["-i", str(target), "-vf", "fps=1:round=down:start_time=0,scale=300:-1:flags=lanczos,"
         "pad=312:662:6:6:white,tile=7x%d:color=white" % rows, "-frames:v", "1", "-pix_fmt", "rgb24",
         str(out / "preview_frames.png")])


if __name__ == "__main__":
    main()

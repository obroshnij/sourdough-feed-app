#!/usr/bin/env python3
"""Phase 8 mockups (ux-designer, ux-design.md §26). Three visual directions x four screens, at 390 x 844 pt, 2x.

Each mockup is an HTML page (the source, kept next to its PNG) that draws the UI over art-director's
no-HUD render of the scene. The UI uses the game's own fonts (assets/fonts) and icons (assets/icons), plus
the proposed icons in icons/. Headless Chrome renders each page, and ImageMagick quantizes the PNG to stay
under about 400 KB.

Run from the repo root:
  python3 -I docs/mockups/p8/build.py [--renders=art/previews/p8] [--only=b_home,b_share]

--renders points at art's render folder. The committed pages always link art/previews/p8 by a relative
path; a different folder is used only for the temporary copies that get rendered. A render that is
missing shows a labeled stand-in, never a drawing of the jar.
Needs Google Chrome and ImageMagick (magick). No network.
"""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
RENDERS_REL = "../../../art/previews/p8/"
GAME_ICONS = "../../../assets/icons/"
NEW_ICONS = {p.stem for p in (HERE / "icons").glob("*.svg")}
MAX_BYTES = 400 * 1024

# art-p8's file names (art/previews/p8). Filled in when the renders land.
RENDER_FILES: dict[str, dict[str, str]] = {
    "a": {"home": "dir_a_home.jpg", "counter": "dir_a_counter.jpg", "share": "dir_a_share.jpg"},
    "b": {"home": "dir_b_home.jpg", "counter": "dir_b_counter.jpg", "share": "dir_b_share.jpg",
          "share_unhealthy": "dir_b_share_unhealthy.jpg"},
    "c": {"home": "dir_c_home.jpg", "counter": "dir_c_counter.jpg", "share": "dir_c_share.jpg"},
}
NAMES = {"a": "A, Sage and Honey", "b": "B, Cobalt Morning", "c": "C, Pantry Evening"}

# Sample state (at_peak). Copy is today's catalog text where a key exists; new lines are placeholders
# that narrative-designer rewrites (ux §26.10).
S = {
    "name": "Bramble", "word": "At its peak", "hint": "Tall, domed, at its best", "stage": "Steady",
    "info": "Counter 22 °C · Day 42 · 148 g", "day": "42", "since": "since Nov 11, 2026",
    "rise": "2.4×", "last": "1:2:2 · rye", "temp": "22 °C", "place": "Counter",
}


def ic(name: str, size: int = 24, style: str = "") -> str:
    src = ("icons/" if name in NEW_ICONS else GAME_ICONS) + name + ".svg"
    return f'<span class="i" style="width:{size}px;height:{size}px;-webkit-mask-image:url({src});{style}"></span>'


def statusbar() -> str:
    return (
        '<div class="sb"><div class="t">9:41</div><div class="island"></div><div class="r">'
        '<svg width="18" height="12" viewBox="0 0 18 12" fill="currentColor"><rect x="0" y="8" width="3" height="4" rx="1"/>'
        '<rect x="5" y="6" width="3" height="6" rx="1"/><rect x="10" y="3" width="3" height="9" rx="1"/><rect x="15" y="0" width="3" height="12" rx="1"/></svg>'
        '<svg width="16" height="12" viewBox="0 0 16 12" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round">'
        '<path d="M1.5 4.5A9.5 9.5 0 0 1 14.5 4.5"/><path d="M4.2 7.4A5.6 5.6 0 0 1 11.8 7.4"/><circle cx="8" cy="10.3" r="1" fill="currentColor"/></svg>'
        '<svg width="27" height="13" viewBox="0 0 27 13"><rect x=".5" y=".5" width="23" height="12" rx="3.5" fill="none" stroke="currentColor" opacity=".45"/>'
        '<rect x="2" y="2" width="20" height="9" rx="2" fill="currentColor"/><rect x="24.5" y="4.5" width="2" height="4" rx="1" fill="currentColor" opacity=".45"/></svg>'
        "</div></div><div class=\"home-ind\"></div>"
    )


RENDER_DIR = ROOT / "art/previews/p8"  # where build() looks for art's files; set by --renders


def have(d: str, view: str) -> bool:
    return (RENDER_DIR / RENDER_FILES[d][view]).exists()


def scene(d: str, view: str, renders: str, extra: str = "") -> str:
    f = RENDER_FILES[d][view]
    if have(d, view):
        return f'<div class="scene" style="background-image:url({renders}{f});{extra}"></div>'
    return f'<div class="scene pending" data-note="art render pending: {f}" style="{extra}"></div>'


def page(d: str, title: str, body: str) -> str:
    return (
        "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\">"
        f"<title>{NAMES[d]}: {title}</title>"
        '<link rel="stylesheet" href="base.css">'
        f'<link rel="stylesheet" href="{d}.css"></head>'
        f'<body class="dir-{d}">{body}</body></html>\n'
    )


# ---------------------------------------------------------------- home

def home_a(r: str) -> str:
    slots = "".join(
        f'<div class="slot">{ic(icon, 28)}<span>{label}</span></div>'
        for icon, label in [("action_smell_outline", "Smell"), ("action_inspect_outline", "Inspect"),
                            ("action_environment_outline", "Place"), ("action_journal_outline", "Journal")])
    return scene("a", "home", r) + statusbar() + f"""
<div class="plate" style="left:16px;top:55px;width:358px;height:148px">
  <div class="abs col" style="left:16px;top:12px">
    <div class="name">{S['name']}</div><div class="info" style="margin-top:2px">{S['info']}</div></div>
  <div class="ib" style="right:64px;top:12px">{ic('share', 22)}</div>
  <div class="ib" style="right:12px;top:12px">{ic('ui_settings', 24)}</div>
  <div class="abs" style="left:16px;top:66px"><span class="pill">{ic('status_at_peak_filled', 24)}{S['word']}</span></div>
  <div class="hint abs" style="left:16px;top:115px">{S['hint']}</div>
</div>
<div class="plate bar" style="border-radius:28px">
  <div class="slot feed"><span class="tile"></span>{ic('action_feed_filled', 28)}<span>Feed</span></div>{slots}
</div>"""


def chip(icon: str, text: str) -> str:
    return (f'<span style="display:inline-flex;align-items:center;gap:5px;height:30px;padding:0 10px 0 8px;'
            f'border-radius:15px;background:var(--surface-alt);font:500 16px Figtree;color:var(--ink);white-space:nowrap">'
            f'{ic(icon, 16, "color:var(--ink-muted)")}{text}</span>')


def home_b(r: str, card: str = "") -> str:
    side = lambda icon, label: f'<div class="slot">{ic(icon, 28)}<span>{label}</span></div>'
    caption = "" if card else f"""
<div class="plate flex" style="left:16px;top:638px;width:358px;height:58px;border-radius:20px;padding:0 12px;gap:12px">
  <span class="flex" style="width:38px;height:38px;border-radius:50%;background:var(--good);justify-content:center;color:#fff">{ic('status_at_peak_filled', 22)}</span>
  <div class="col grow"><span style="font:800 17px/1.2 Figtree">{S['word']}</span><span class="hint" style="line-height:1.25">{S['hint']}</span></div>
  {ic('ui_chevron_right', 22, 'color:var(--ink-muted)')}
</div>"""
    return scene("b", "home", r) + statusbar() + f"""
<div class="plate" style="left:16px;top:55px;width:358px;height:98px">
  <div class="name abs" style="left:16px;top:12px">{S['name']}</div>
  <div class="ib" style="right:58px;top:10px;width:40px;height:40px">{ic('share', 21)}</div>
  <div class="ib" style="right:12px;top:10px;width:40px;height:40px">{ic('ui_settings', 22)}</div>
  <div class="abs flex" style="left:12px;top:56px;gap:6px">{chip('thermo', 'Counter 22 °C')}{chip('calendar', 'Day 42')}{chip('weight', '148 g')}</div>
</div>{caption}{card}
<div class="plate bar" style="border-radius:36px">
  {side('action_smell_outline', 'Smell')}{side('action_inspect_outline', 'Inspect')}
  <div class="slot" style="justify-content:flex-end;padding-bottom:10px"><span style="font-weight:800">Feed</span></div>
  {side('action_environment_outline', 'Place')}{side('action_journal_outline', 'Journal')}
</div>
<div class="fab">{ic('action_feed_filled', 32)}</div>"""


def home_c(r: str) -> str:
    slots = "".join(
        f'<div class="slot">{ic(icon, 26)}<span>{label}</span></div>'
        for icon, label in [("action_smell_outline", "Smell"), ("action_inspect_outline", "Inspect"),
                            ("action_environment_outline", "Place"), ("action_journal_outline", "Journal")])
    return scene("c", "home", r) + statusbar() + f"""
<div class="plate" style="left:16px;top:55px;width:358px;height:118px">
  <div class="name abs" style="left:16px;top:12px">{S['name']}</div>
  <div class="ib" style="right:58px;top:9px;width:40px;height:40px">{ic('share', 21)}</div>
  <div class="ib" style="right:12px;top:9px;width:40px;height:40px">{ic('ui_settings', 22)}</div>
  <div class="abs flex" style="left:16px;top:50px;height:40px;gap:8px;white-space:nowrap">
    <span style="color:var(--good)">{ic('status_at_peak_filled', 22)}</span>
    <span style="font:600 17px Figtree">{S['word']}</span><span class="hint">· {S['hint']}</span></div>
  <div class="info abs" style="left:16px;top:88px">{S['info']}</div>
</div>
<div class="plate bar" style="border-radius:28px">
  <div class="slot feed"><span class="disc"></span>{ic('action_feed_filled', 26, 'margin-top:4px')}<span style="margin-top:5px">Feed</span></div>{slots}
</div>"""


# ---------------------------------------------------------------- feed (the counter, 6D)

# Name tags over art's counter render (ux §26.10): (icon, word, left, top) in pt on 390 x 844.
# A tag sits above its prop, or below it when that would cover another prop (bread flour, behind the jug).
PROP_TAGS = [("bag_spelt", "Spelt", 38, 266), ("bag_rye", "Rye", 254, 266), ("bag_whole_wheat", "Whole wheat", 16, 341),
             ("counter_water", "Water", 258, 331), ("bag_white_bread", "Bread flour", 262, 552)]


def prop_tags() -> str:
    return "".join(
        f'<span class="abs flex" style="left:{x}px;top:{y}px;height:30px;padding:0 10px 0 7px;gap:5px;border-radius:15px;'
        f'background:var(--surface);box-shadow:0 1px 0 rgba(0,0,0,.12),0 0 0 1.5px var(--outline) inset;'
        f'font:700 16px Figtree;color:var(--ink);white-space:nowrap">{ic(icon, 18, "color:var(--ink-muted)")}{word}</span>'
        for icon, word, x, y in PROP_TAGS)

def feed(d: str, r: str) -> str:
    big = d == "b"
    slot = lambda icon, label, pressed=False: (
        f'<div class="slot" style="{"background:var(--surface-alt);border-radius:20px;margin:4px 2px;padding-top:6px" if pressed else ""}">'
        f'{ic(icon, 28)}<span>{label}</span></div>')
    return scene(d, "counter", r) + statusbar() + f"""
<div class="plate" style="left:16px;top:55px;width:358px;height:76px">
  <div class="abs col" style="left:16px;top:12px;gap:3px">
    <span style="font:{'800' if big else '600'} 17px/1.3 Figtree;color:var(--ink)">1 : 2 : 2 · 100% water</span>
    <span class="info">Bread flour 70% · Rye 30%</span></div>
  <div class="ib" style="right:12px;top:16px">{ic('ui_close', 22)}</div>
</div>{prop_tags()}
<div class="btn secondary abs" style="left:16px;top:662px;width:172px">Do it for me</div>
<div class="btn primary abs" style="left:202px;top:662px;width:172px">Lid on</div>
<div class="plate bar" style="border-radius:{'36px' if big else '28px'}">
  {slot('counter_pour_out', 'Pour out')}{slot('bag_white_bread', 'Flour')}{slot('counter_water', 'Water')}{slot('counter_stir', 'Stir')}
</div>"""


# ---------------------------------------------------------------- settings

def settings(d: str, r: str) -> str:
    tg = lambda on: f'<span class="tg{" on" if on else ""}"></span>'
    chev = ic("ui_chevron_right", 22, "color:var(--ink-muted)")
    row = lambda title, right, sub="": (
        f'<div class="row"><div class="col grow">{title}'
        + (f'<span class="sub">{sub}</span>' if sub else "") + f"</div>{right}</div>")
    content = f"""
<div class="group">{row('Daily share reminder', tg(True))}{row('Reminder time', '<span class="val">6:00 PM</span>' + chev)}</div>
<div class="group">{row('Warning alert', tg(False), 'One alert if warning signs start while away. Never at night.')}</div>
<div class="group">{row('Vibration', tg(True))}{row('Reduce motion', tg(False))}{row('Keep messages on screen', tg(False))}{row('Time-lapse on return', tg(True))}</div>
<div class="note" style="padding:0 6px">{ic('textsize', 22, 'margin-top:1px')}<span>Text size follows your iPhone’s Text Size setting.</span></div>
<div class="group">{row('Privacy', chev)}{row('Credits and licenses', chev)}</div>
<div class="group">{row('Start a new starter', chev)}{row('Erase all data', chev)}</div>"""
    return scene(d, "home", r) + statusbar() + f"""
<div class="scrim"></div>
<div class="sheet" style="top:59px">
  <div class="grab"></div>
  <div class="sh-head"><span class="sh-title">Settings</span><span class="ib">{ic('ui_close', 22)}</span></div>
  <div class="abs col" style="left:16px;right:16px;top:76px;gap:14px">{content}</div>
  <div class="fade" style="top:631px"></div>
  <div class="abs" style="right:4px;top:84px;width:3px;height:420px;border-radius:2px;background:var(--outline);opacity:.6"></div>
  <div class="abs" style="left:0;right:0;top:659px;height:126px;background:var(--sheet)"></div>
  <div class="btn secondary abs" style="left:16px;right:16px;top:675px">Done</div>
</div>"""


# ---------------------------------------------------------------- share

def card(d: str, r: str, radius: int = 22) -> str:
    """The share image, drawn at 360 x 450 (exported at 1080 x 1350, square corners)."""
    f = RENDER_FILES[d]["share"]
    ok = have(d, "share")
    photo = (f"background:url({r}{f}) center/cover" if ok else "background:var(--standin)")
    pend = "" if ok else f'<span class="abs" style="left:0;right:0;top:46%;text-align:center;font:600 13px Figtree;color:#fff">art render pending: {f}</span>'
    status = (f'<span class="flex" style="gap:6px;height:34px;padding:0 13px 0 9px;border-radius:17px;'
              f'background:#fff;border:2px solid var(--good);font:700 16px Figtree;color:#1E2A1E">'
              f'<span style="color:var(--good)">{ic("status_at_peak_filled", 20)}</span>{S["word"]}</span>')
    stats = lambda ink, muted, sep: "".join(
        f'<div class="col" style="flex:1;align-items:center;gap:2px;{"border-left:1.5px solid " + sep if i else ""}">'
        f'<span style="font:800 20px Figtree;color:{ink};white-space:nowrap">{v}</span><span style="font:500 14px Figtree;color:{muted}">{k}</span></div>'
        for i, (v, k) in enumerate([(S["rise"], "Tallest rise"), (S["last"], "Last feed"), (S["temp"], S["place"])]))
    if d == "a":  # the polaroid
        return f"""<div class="sc" style="position:relative;width:360px;height:450px;background:#FFFBF3;border-radius:{radius}px;overflow:hidden">
  <div class="abs" style="left:14px;top:14px;width:332px;height:282px;border-radius:14px;{photo.replace('center/cover', 'center 38%/cover')}">{pend}</div>
  <div class="abs col" style="right:14px;top:4px;width:86px;height:86px;border-radius:50%;background:#EFBE45;align-items:center;justify-content:center;transform:rotate(-8deg);box-shadow:0 4px 10px rgba(0,0,0,.2)">
    <span style="font:800 13px Figtree;letter-spacing:1.6px;color:#2A1D14">DAY</span><span style="font:900 36px/1 Fraunces;color:#2A1D14">{S['day']}</span></div>
  <div class="abs" style="left:20px;top:252px">{status}</div>
  <div class="abs" style="left:20px;top:303px;font:700 30px/1.1 Fraunces;color:#2A1D14;font-variation-settings:'opsz' 48,'SOFT' 50">{S['name']}</div>
  <div class="abs" style="left:21px;top:338px;font:600 16px Figtree;color:#5C4A3B">{S['stage']} · {S['since']}</div>
  <div class="abs flex" style="left:14px;right:14px;top:364px;height:54px;border-radius:14px;background:#F3EAD8">{stats('#2A1D14', '#5C4A3B', '#D9CBB1')}</div>
  <div class="abs" style="left:0;right:0;top:426px;text-align:center;font:700 14px Fraunces;color:#2F6B3A;letter-spacing:.3px">Sourdough</div>
</div>"""
    if d == "b":  # the poster
        return f"""<div class="sc" style="position:relative;width:360px;height:450px;background:#2F4E7A;border-radius:{radius}px;overflow:hidden">
  <div class="abs" style="inset:0;{photo}">{pend}</div>
  <div class="abs" style="left:0;right:0;top:0;height:120px;background:linear-gradient(#20385E,rgba(32,56,94,0))"></div>
  <div class="abs" style="left:20px;top:18px;font:900 36px/1.05 Fraunces;color:#fff;font-variation-settings:'opsz' 72,'SOFT' 100">{S['name']}</div>
  <div class="abs" style="left:21px;top:60px;font:700 16px Figtree;color:#fff">{S['stage']} · {S['since']}</div>
  <div class="abs" style="left:20px;top:304px">{status}</div>
  <div class="abs col" style="right:16px;top:16px;width:92px;height:92px;border-radius:50%;background:#F4C542;border:2.5px solid #13213A;box-shadow:0 4px 0 #13213A;align-items:center;justify-content:center;transform:rotate(7deg)">
    <span style="font:800 13px Figtree;letter-spacing:1.6px;color:#13213A">DAY</span><span style="font:900 40px/1 Fraunces;color:#13213A;font-variation-settings:'SOFT' 100">{S['day']}</span></div>
  <div class="abs flex" style="left:14px;right:14px;top:350px;height:62px;border-radius:16px;background:#fff;border:2px solid #13213A;box-shadow:0 4px 0 #13213A">{stats('#13213A', '#475673', '#DCE2EC')}</div>
  <div class="abs" style="left:0;right:0;top:424px;text-align:center;font:900 15px Fraunces;color:#fff;font-variation-settings:'SOFT' 100">Sourdough</div>
</div>"""
    return f"""<div class="sc" style="position:relative;width:360px;height:450px;background:#16201B;border-radius:{radius}px;overflow:hidden">
  <div class="abs" style="inset:0;{photo}">{pend}</div>
  <div class="abs" style="left:0;right:0;top:0;height:150px;background:linear-gradient(rgba(14,18,15,.85),rgba(14,18,15,0))"></div>
  <div class="abs" style="left:0;right:0;bottom:0;height:170px;background:linear-gradient(rgba(14,18,15,0),rgba(14,18,15,.92) 45%)"></div>
  <div class="abs" style="left:22px;top:20px;font:600 32px/1.05 Fraunces;color:#F7EFE2;font-variation-settings:'opsz' 72">{S['name']}</div>
  <div class="abs" style="left:23px;top:60px;font:500 16px Figtree;color:#CDBFAC">{S['stage']} · {S['since']}</div>
  <div class="abs col" style="right:22px;top:14px;align-items:flex-end">
    <span style="font:600 52px/1 Fraunces;color:#F2C75C;font-variation-settings:'opsz' 144">{S['day']}</span><span style="font:600 14px Figtree;color:#F2C75C;letter-spacing:.4px">days together</span></div>
  <div class="abs flex" style="left:16px;top:284px;height:36px;padding:0 14px 0 10px;border-radius:18px;gap:8px;background:rgba(20,17,14,.82);border:1.5px solid #7CCB8D;font:600 17px Figtree;color:#F7EFE2"><span style="color:#7CCB8D">{ic('status_at_peak_filled', 22)}</span>{S['word']}</div>
  <div class="abs flex" style="left:14px;right:14px;top:330px;height:62px;border-radius:16px;background:rgba(247,239,226,.08);border:1px solid rgba(247,239,226,.18)">{stats('#F7EFE2', '#CDBFAC', 'rgba(247,239,226,.18)')}</div>
  <div class="abs" style="left:0;right:0;top:418px;text-align:center;font:600 15px Fraunces;color:#F2C75C">Sourdough</div>
</div>"""


def share(d: str, r: str) -> str:
    scale = 342 / 360
    return scene(d, "home", r) + statusbar() + f"""
<div class="scrim"></div>
<div class="sheet" style="top:228px">
  <div class="grab"></div>
  <div class="sh-head"><span class="sh-title">Share {S['name']}</span><span class="ib">{ic('ui_close', 22)}</span></div>
  <div class="abs" style="left:24px;top:74px;width:360px;height:450px;transform:scale({scale:.4f});transform-origin:0 0;box-shadow:0 8px 24px rgba(0,0,0,.18);border-radius:22px">{card(d, r)}</div>
  <div class="btn primary abs" style="left:24px;right:24px;top:518px">{ic('share', 22)}Share</div>
</div>"""


def card_honest(r: str, radius: int = 22) -> str:
    """B's card for `unhealthy`, or any state at mold risk's watch stage (gd §17.2, sci): the true word and
    icon in the care tone, no stage word, no Tallest rise, no Day sticker. The jar render must be the same
    sim state, so a missing render shows a stand-in, never the at_peak jar."""
    f = RENDER_FILES["b"]["share_unhealthy"]
    ok = have("b", "share_unhealthy")
    photo = f"background:url({r}{f}) center/cover" if ok else "background:linear-gradient(#2F4E7A 62%,#E9E2D3 62%)"
    pend = "" if ok else f'<span class="abs" style="left:0;right:0;top:44%;text-align:center;font:600 13px Figtree;color:#fff">art render pending: {f}<br>(the unhealthy jar, never the peak jar)</span>'
    tiles = "".join(
        f'<div class="col" style="flex:1;align-items:center;gap:2px;{"border-left:1.5px solid #DCE2EC" if i else ""}">'
        f'<span style="font:800 20px Figtree;color:#13213A;white-space:nowrap">{v}</span><span style="font:500 14px Figtree;color:#475673">{k}</span></div>'
        for i, (v, k) in enumerate([("1:2:2 · rye", "Last feed"), ("22 °C", "Counter")]))
    return f"""<div class="sc" style="position:relative;width:360px;height:450px;background:#2F4E7A;border-radius:{radius}px;overflow:hidden">
  <div class="abs" style="inset:0;{photo}">{pend}</div>
  <div class="abs" style="left:0;right:0;top:0;height:120px;background:linear-gradient(#20385E,rgba(32,56,94,0))"></div>
  <div class="abs" style="left:20px;top:18px;font:900 36px/1.05 Fraunces;color:#fff;font-variation-settings:'opsz' 72,'SOFT' 100">{S['name']}</div>
  <div class="abs" style="left:21px;top:60px;font:700 16px Figtree;color:#fff">Day {S['day']} · {S['since']}</div>
  <div class="abs" style="left:20px;top:300px"><span class="flex" style="gap:6px;height:36px;padding:0 13px 0 9px;border-radius:18px;background:#F4E4BE;border:3px solid #6E4F12;font:700 16px Figtree;color:#13213A"><span style="color:#6E4F12">{ic("status_unhealthy_filled", 20)}</span>At risk</span></div>
  <div class="abs flex" style="left:14px;right:14px;top:350px;height:62px;border-radius:16px;background:#fff;border:2px solid #13213A">{tiles}</div>
  <div class="abs" style="left:0;right:0;top:424px;text-align:center;font:900 15px Fraunces;color:#fff;font-variation-settings:'SOFT' 100">Sourdough</div>
</div>"""


def share_honest(d: str, r: str) -> str:
    scale = 342 / 360
    return scene(d, "home", r) + statusbar() + f"""
<div class="scrim"></div>
<div class="sheet" style="top:196px">
  <div class="grab"></div>
  <div class="sh-head"><span class="sh-title">Share {S['name']}</span><span class="ib">{ic('ui_close', 22)}</span></div>
  <div class="abs" style="left:24px;top:74px;width:360px;height:450px;transform:scale({scale:.4f});transform-origin:0 0;box-shadow:0 8px 24px rgba(0,0,0,.18);border-radius:22px">{card_honest(r)}</div>
  <div class="abs flex" style="left:24px;right:24px;top:510px;gap:8px;font:400 16px/1.35 Figtree;color:var(--ink-muted)">{ic('status_unhealthy_outline', 20, 'flex:none;color:var(--care)')}<span>The card shows {S['name']} as it is today.</span></div>
  <div class="btn primary abs" style="left:24px;right:24px;top:550px">{ic('share', 22)}Share</div>
</div>"""


def card_page(d: str, r: str) -> str:
    return (page(d, "share card 1080 x 1350", card(d, r, radius=0))
            .replace("<body", '<body style="width:360px;height:450px"')
            .replace("</head>", "<style>html,body{width:360px;height:450px}</style></head>"))


# ---------------------------------------------------------------- extras for the recommended direction

def start_over(d: str, r: str) -> str:
    return scene(d, "home", r) + statusbar() + f"""
<div class="scrim"></div>
<div class="sheet" style="top:59px">
  <div class="grab"></div>
  <div class="sh-head" style="padding-left:12px;gap:4px"><span class="ib">{ic('ui_back', 22)}</span><span class="sh-title">Start a new starter?</span></div>
  <div class="abs col" style="left:24px;right:24px;top:92px;gap:14px;font:400 16px/1.4 Figtree;color:var(--ink)">
    <p>{S['name']} retires, and a friend’s spoonful of starter comes home in a clean jar. It’s at its peak and ready for its first feed.</p>
    <p style="font-weight:700">What you keep</p>
    <ul style="padding-left:20px;line-height:1.55"><li>The journal, with a page for {S['name']}</li><li>Everything you’ve learned and unlocked</li><li>Your settings and reminders</li></ul>
    <p style="font-weight:700">What starts fresh</p>
    <ul style="padding-left:20px;line-height:1.55"><li>The starter, from Day 1</li><li>Its place: back on the counter</li></ul>
    <p style="color:var(--ink-muted)">To wipe everything instead, use Erase all data.</p>
  </div>
  <div class="btn secondary abs" style="left:16px;right:16px;top:607px">Start a new starter</div>
  <div class="btn primary abs" style="left:16px;right:16px;top:675px">Keep {S['name']}</div>
</div>"""


def offer(d: str, r: str) -> str:
    c = f"""
<div class="card" style="top:444px">
  <div class="flex" style="gap:10px;margin-bottom:6px"><span class="flex" style="width:34px;height:34px;border-radius:50%;background:var(--accent);border:2px solid var(--ink);justify-content:center;color:var(--ink)">{ic('bell', 19)}</span>
  <h3 style="margin:0">A daily nudge to share?</h3></div>
  <p>A note at 6:00 PM, at most once a day, to show off {S['name']}. You can change it or turn it off in Settings.</p>
  <div class="btn text" style="margin-top:6px">Not now</div>
  <div class="btn primary" style="margin-top:2px">Turn on reminder</div>
</div>"""
    return home_b(r, card=c)


SCREENS = {
    "home": {"a": home_a, "b": home_b, "c": home_c},
    "feed": {d: (lambda r, d=d: feed(d, r)) for d in "abc"},
    "settings": {d: (lambda r, d=d: settings(d, r)) for d in "abc"},
    "share": {d: (lambda r, d=d: share(d, r)) for d in "abc"},
}
EXTRAS = {"b_start_over": ("b", start_over), "b_reminder_offer": ("b", offer), "b_share_honest": ("b", share_honest)}


def render(html_path: Path, png_out: Path, w: int, h: int, scale: int) -> None:
    tmp = Path(tempfile.mkdtemp(prefix="p8mock_"))
    try:
        raw = tmp / "raw.png"
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--mute-audio",
                        f"--user-data-dir={tmp / 'profile'}", "--allow-file-access-from-files",
                        f"--force-device-scale-factor={scale}", f"--window-size={w},{h}",
                        "--virtual-time-budget=3000", f"--screenshot={raw}", html_path.as_uri()],
                       check=True, capture_output=True)
        if png_out.suffix == ".jpg":
            subprocess.run(["magick", str(raw), "-quality", "90", str(png_out)], check=True)
        else:
            if os.environ.get("P8_RAW_DIR"):
                shutil.copy(raw, Path(os.environ["P8_RAW_DIR"]) / png_out.name)
            # Full color first. If that is over the budget, drop the low bits (6, then 5 per channel), which
            # keeps every flat UI color within 2 levels. Palette PNGs shifted cream toward pink, so they come last.
            for opts in ([], ["-depth", "6"], ["-depth", "5"], ["-dither", "None", "-colors", "256"]):
                fmt = "PNG8:" if "-colors" in opts else "PNG24:"
                subprocess.run(["magick", str(raw), "-strip", *opts, "-define", "png:compression-level=9",
                                "-define", "png:compression-filter=5", f"{fmt}{png_out}"], check=True)
                if png_out.stat().st_size <= MAX_BYTES:
                    break
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--renders", default="art/previews/p8", help="art's render folder, from the repo root")
    ap.add_argument("--only", default="", help="comma list, like b_home,b_share")
    a = ap.parse_args()
    if not Path(CHROME).exists() or shutil.which("magick") is None:
        print("needs Google Chrome and ImageMagick")
        return 2
    only = {s for s in a.only.split(",") if s}
    global RENDER_DIR
    abs_r = (ROOT / a.renders).resolve()
    RENDER_DIR = abs_r
    jobs: list[tuple[str, str, object]] = []
    for screen, by_dir in SCREENS.items():
        for d, fn in by_dir.items():
            jobs.append((f"{d}_{screen}", d, fn))
    for name, (d, fn) in EXTRAS.items():
        jobs.append((name, d, lambda r, d=d, fn=fn: fn(d, r)))
    work = Path(tempfile.mkdtemp(prefix="p8pages_"))
    try:
        for f in ("base.css", "a.css", "b.css", "c.css"):
            (work / f).write_text((HERE / f).read_text().replace("../../../", (ROOT.as_uri() + "/")))
        shutil.copytree(HERE / "icons", work / "icons")
        for name, d, fn in jobs:
            if only and name not in only:
                continue
            (HERE / f"{name}.html").write_text(page(d, name, fn(RENDERS_REL)))
            live = page(d, name, fn(abs_r.as_uri() + "/")).replace(GAME_ICONS, ROOT.as_uri() + "/assets/icons/")
            (work / f"{name}.html").write_text(live)
            render(work / f"{name}.html", HERE / f"{name}.png", 390, 844, 2)
            print(f"{name}.png {(HERE / f'{name}.png').stat().st_size // 1024} KB")
        for d in "abc":
            name = f"{d}_share_card_1080"
            if only and name not in only:
                continue
            (HERE / f"{name}.html").write_text(card_page(d, RENDERS_REL))
            live = card_page(d, abs_r.as_uri() + "/").replace(GAME_ICONS, ROOT.as_uri() + "/assets/icons/")
            (work / f"{name}.html").write_text(live)
            render(work / f"{name}.html", HERE / f"{name}.jpg", 360, 450, 3)
            print(f"{name}.jpg {(HERE / f'{name}.jpg').stat().st_size // 1024} KB")
    finally:
        shutil.rmtree(work, ignore_errors=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())

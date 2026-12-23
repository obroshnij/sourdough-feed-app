"""Sourdough UI icons (D-034): 21 icons x outline + filled = 42 SVGs.

Run from the repo root:
    python3 -I art/icons/make_icons.py            # writes assets/icons/*.svg
    python3 -I art/icons/make_icons.py --check    # also renders art/previews/icons_check_24px.png
                                                  # (needs rsvg-convert and magick on PATH)

Style (art-direction §11): 24 x 24 grid, 2 px stroke, round caps and joins,
2 px corner radius, 2 px safe margin. One color, pure white (#FFFFFF) on
transparent, so Godot tints an icon with modulate (white x tone = tone).
No masks, filters, text or currentColor: filled variants cut details out with
fill-rule="evenodd" only, which every SVG rasterizer handles the same way.
A hole sub-path is drawn 1 px larger than the visible hole, because the 2 px
stroke also runs around it.

File names: <group>_<canonical id>_<variant>.svg, groups status, action, inspect.
Plus five utility icons, one variant each: ui_settings, ui_close, ui_back,
ui_check, ui_chevron_right. And two info-line icons (D-091, Phase 6A), one variant
each: info_warming and info_cooling, a thermometer with an up or a down arrow. The
arrow's direction carries the meaning, never the color. And six hold-bar icons
(Phase 6B, ux-design §23.2 and §23.4), one variant each: hold_turn_left,
hold_turn_right, hold_closer, hold_farther, hold_put_back, hold_pick_up. And eight
6D icons (ux-design §25.6 and §25.14), one variant each: counter_pour_out,
counter_water, counter_stir, a bag per flour (bag_white_bread, bag_whole_wheat,
bag_rye, bag_spelt) and ui_chevron_up. And five Phase 8 icons (ux-design §26, art-direction §25.8.5), one
variant each: ui_share, info_thermo, info_calendar, info_weight and ui_bell.

Every SVG imports in Godot at svg/scale 4 with mipmaps (96 px for a 24 pt icon).
New files get that .import written here, so Godot never picks its 1x default.
"""

import math
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(REPO, "assets", "icons")
CHECK_OUT = os.path.join(REPO, "art", "previews", "icons_check_24px.png")
W = "#FFFFFF"

HEAD = ('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" '
        'fill="none" stroke="%s" stroke-width="2" stroke-linecap="round" '
        'stroke-linejoin="round">\n' % W)


def p(d, fill=False, evenodd=False):
    attrs = ' fill="%s"' % W if fill else ""
    if evenodd:
        attrs += ' fill-rule="evenodd"'
    return '  <path d="%s"%s/>\n' % (d, attrs)


def circle(cx, cy, r, fill=False):
    return '  <circle cx="%g" cy="%g" r="%g"%s/>\n' % (cx, cy, r, ' fill="%s"' % W if fill else "")


def ring(cx, cy, r):
    """Closed circle as a path (for evenodd holes)."""
    return "M%g %gA%g %g 0 1 0 %g %gA%g %g 0 1 0 %g %gZ" % (
        cx - r, cy, r, r, cx + r, cy, r, r, cx - r, cy)


def dot(x, y):
    return p("M%g %gh.01" % (x, y))


def dome(top):
    return ("M4 20V%g C4 %g 7.6 %g 12 %g C16.4 %g 20 %g 20 %g V20Z"
            % (top + 5.5, top + 2, top, top, top, top + 2, top + 5.5))


SAG = ("M4 20V15.5C4 12.5 5.8 11 8 11C10 11 10.6 13.2 12 13.2"
       "C13.4 13.2 14 11 16 11C18.2 11 20 12.5 20 15.5V20Z")


def octagon(cx=12.0, cy=12.0, R=9.6):
    pts = [(cx + R * math.cos(math.radians(22.5 + 45 * k)),
            cy + R * math.sin(math.radians(22.5 + 45 * k))) for k in range(8)]
    return "M" + " L".join("%.2f %.2f" % q for q in pts) + "Z"


def rrect(x0, y0, x1, y1, r):
    return ("M%g %gH%gA%g %g 0 0 1 %g %gV%gA%g %g 0 0 1 %g %gH%gA%g %g 0 0 1 %g %gV%gA%g %g 0 0 1 %g %gZ"
            % (x0 + r, y0, x1 - r, r, r, x1, y0 + r, y1 - r, r, r, x1 - r, y1,
               x0 + r, r, r, x0, y1 - r, y0 + r, r, r, x0 + r, y0))


SPARKLE = "M18 1.5Q18.5 5 22 5.5Q18.5 6 18 9.5Q17.5 6 14 5.5Q17.5 5 18 1.5Z"
GRAINS = [
    "M12 17.5C9.2 17 7.6 14.6 8 12C10.6 12.4 12 14.8 12 17.5Z",
    "M12 17.5C14.8 17 16.4 14.6 16 12C13.4 12.4 12 14.8 12 17.5Z",
    "M12 12.5C9.2 12 7.6 9.6 8 7C10.6 7.4 12 9.8 12 12.5Z",
    "M12 12.5C14.8 12 16.4 9.6 16 7C13.4 7.4 12 9.8 12 12.5Z",
    "M12 7.5C10.6 6.3 10.6 3.9 12 2.5C13.4 3.9 13.4 6.3 12 7.5Z",
]
NOSE_OPEN = "M17.5 3.5C17.5 8 15.2 12 13 15C12.1 16.2 12.7 17.8 14.3 17.8H16.4C17.4 17.8 17.8 19.2 17.1 20.3"
NOSE_SOLID = "M17.5 3.5C17.5 8 15.2 12 13 15C12.1 16.2 12.7 17.8 14.3 17.8H16.4C17.4 17.8 17.8 19.2 17.1 20.3L19.5 20.3V3.5Z"
WISPS = ["M6 14Q4 12 6 10T6 6", "M9.8 11Q8.3 9.5 9.8 8T9.8 4.5"]
HOUSE = "M12 3.5L20 10.5H18V18.5A2 2 0 0 1 16 20.5H8A2 2 0 0 1 6 18.5V10.5H4Z"
JAR = rrect(5, 6.5, 19, 20.5, 2.5)
LEAF_TIP = "M17.5 6.5C20 8 20.6 11.2 19.2 13.8C17.1 12.3 16.4 9 17.5 6.5Z"
LEAF_SIDE = "M12 14.5C10.4 12.6 7.4 12.4 5.6 14.2C7.4 16 10.4 16.2 12 14.5Z"
# Pinholes scattered unevenly, never two level dots over one (that reads as a face).
SURF_DOTS = [(7.6, 12.6), (10.6, 9.6), (13.8, 12.4), (16.4, 9.9), (11.2, 14.9)]
DROP = "M12 11C12 11 7.5 15.3 7.5 17.3A4.5 4.5 0 0 0 16.5 17.3C16.5 15.3 12 11 12 11Z"
ORBIT = "M20.18 14.66A8.6 8.6 0 1 1 16.30 4.55"
ORBIT_HEAD = "M15.31 1.51L16.30 4.55L13.17 5.22"
SMALL_JAR = rrect(9.5, 9, 14.5, 16, 1.5)
# Thermometer: a 4 px tube on a 3.6 px bulb, joined where the tube meets the bulb's circle.
# The bulb is solid and the column runs up the tube. 1.4 px clear to the arrow at the bulb.
THERMO = "M6 14.31V5.5A2 2 0 0 1 10 5.5V14.31A3.6 3.6 0 1 1 6 14.31Z"
THERMO_CENTERED = "M10 14.31V5.5A2 2 0 0 1 14 5.5V14.31A3.6 3.6 0 1 1 10 14.31Z"   # info_thermo (Phase 8)

ICONS = {
    # --- Status (ux-design §11 brief). Distinct silhouettes, readable in grayscale.
    "status_freshly_fed": (   # spoon
        '  <ellipse cx="8.3" cy="8.3" rx="3.4" ry="5.2" transform="rotate(-45 8.3 8.3)"/>\n'
        + p("M12.4 12.4L19.5 19.5"),
        '  <ellipse cx="8.3" cy="8.3" rx="3.4" ry="5.2" transform="rotate(-45 8.3 8.3)" fill="%s"/>\n' % W
        + p("M12.4 12.4L19.5 19.5")),
    "status_developing": (    # two small bubbles
        circle(9.5, 14.5, 4.5) + circle(16.5, 7, 2.75),
        circle(9.5, 14.5, 4.5, True) + circle(16.5, 7, 2.75, True)),
    "status_active": (        # three rising bubbles
        circle(9.5, 17.5, 3.25) + circle(15.5, 11, 2.5) + circle(9.5, 5, 2),
        circle(9.5, 17.5, 3.25, True) + circle(15.5, 11, 2.5, True) + circle(9.5, 5, 2, True)),
    "status_near_peak": (     # dome + up chevron
        p(dome(10)) + p("M8.5 6.5L12 3L15.5 6.5"),
        p(dome(10), True) + p("M8.5 6.5L12 3L15.5 6.5")),
    "status_at_peak": (       # dome + sparkle
        p(dome(9)) + p(SPARKLE),
        p(dome(9), True) + p(SPARKLE, True)),
    "status_collapsing": (    # sagging dome + down chevron
        p(SAG) + p("M8.5 3.5L12 7L15.5 3.5"),
        p(SAG, True) + p("M8.5 3.5L12 7L15.5 3.5")),
    "status_hungry": (        # empty bowl
        p("M3 10H21") + p("M4.5 10C4.5 15 7.8 18.5 12 18.5C16.2 18.5 19.5 15 19.5 10") + p("M9 21.2H15"),
        p("M3 10H21L19.5 10C19.5 15 16.2 18.5 12 18.5C7.8 18.5 4.5 15 4.5 10Z", True) + p("M9 21.2H15")),
    "status_dormant": (       # crescent moon
        p("M20 14.5A8.5 8.5 0 1 1 9.5 4A6.8 6.8 0 0 0 20 14.5Z"),
        p("M20 14.5A8.5 8.5 0 1 1 9.5 4A6.8 6.8 0 0 0 20 14.5Z", True)),
    "status_recovering": (    # half sun with rays
        p("M3 18.5H21") + p("M7 18.5A5 5 0 0 1 17 18.5")
        + p("M12 6V9") + p("M5.3 10L7.4 12.1") + p("M18.7 10L16.6 12.1"),
        p("M3 18.5H21") + p("M7 18.5A5 5 0 0 1 17 18.5Z", True)
        + p("M12 6V9") + p("M5.3 10L7.4 12.1") + p("M18.7 10L16.6 12.1")),
    "status_unhealthy": (     # wilted sprout
        p("M6 21H18") + p("M12 21V13C12 8.8 14.4 6.2 17.5 6.5") + p(LEAF_TIP) + p(LEAF_SIDE),
        p("M6 21H18") + p("M12 21V13C12 8.8 14.4 6.2 17.5 6.5") + p(LEAF_TIP, True) + p(LEAF_SIDE, True)),
    "status_moldy": (         # octagon with !
        p(octagon()) + p("M12 7.5V12.5") + dot(12, 16.5),
        p(octagon() + rrect(10, 6, 14, 14, 2) + ring(12, 17, 2.4), True, evenodd=True)),

    # --- Actions (bottom bar, canonical order). Selected = filled.
    "action_feed": (          # wheat ear (flour)
        p("M12 21.5V8") + "".join(p(g) for g in GRAINS),
        p("M12 21.5V8") + "".join(p(g, True) for g in GRAINS)),
    "action_smell": (         # wisps over the player's nose (the starter has no face)
        "".join(p(w) for w in WISPS) + p(NOSE_OPEN),
        "".join(p(w) for w in WISPS) + p(NOSE_SOLID, True)),
    "action_inspect": (       # magnifier with a bubble in the lens
        circle(10.5, 10.5, 6.5) + p("M15.3 15.3L20.5 20.5") + circle(10.5, 10.5, 1.5),
        p(ring(10.5, 10.5, 6.5) + ring(10.5, 10.5, 2.6), True, evenodd=True) + p("M15.3 15.3L20.5 20.5")),
    "action_environment": (   # house ("Place", sheet "Where it lives")
        p(HOUSE) + p("M10.5 20.5V16.5A1.5 1.5 0 0 1 13.5 16.5V20.5"),
        p(HOUSE + rrect(9.5, 13.5, 14.5, 18.5, 1.5), True, evenodd=True)),
    "action_journal": (       # book with spine and ribbon
        p(rrect(4, 3.5, 20, 20.5, 2)) + p("M8.5 3.5V20.5") + p("M13 3.5V9L14.75 7.75L16.5 9V3.5"),
        p("M6 3.5H6.5V20.5H6A2 2 0 0 1 4 18.5V5.5A2 2 0 0 1 6 3.5Z", True)
        + p("M10 3.5H18A2 2 0 0 1 20 5.5V18.5A2 2 0 0 1 18 20.5H10Z", True)),

    # --- Inspection kinds (chips). P0: height, bubbles, surface. P1: consistency, development.
    "inspect_height": (       # band, rise arrow, top line
        p("M7 3.5H17") + p("M5 20.5H19") + p("M12 7V17") + p("M9 9.5L12 6.5L15 9.5") + p("M9 14.5L12 17.5L15 14.5"),
        p("M7 3.5H17") + p("M5 20.5H19") + p("M12 7V17")
        + p("M9 9.5L12 6.5L15 9.5Z", True) + p("M9 14.5L12 17.5L15 14.5Z", True)),
    "inspect_bubbles": (      # jar with bubbles at the glass
        p("M8.5 3H15.5") + p(JAR) + circle(10, 15.5, 2) + circle(14.5, 11, 1.5),
        p("M8.5 3H15.5") + p(JAR + ring(10, 15.5, 3) + ring(14.5, 11, 2.5), True, evenodd=True)),
    "inspect_surface": (      # top surface seen at an angle, with pinholes
        '  <ellipse cx="12" cy="12" rx="9" ry="6"/>\n' + "".join(dot(x, y) for x, y in SURF_DOTS),
        p("M3 12A9 6 0 1 0 21 12A9 6 0 1 0 3 12Z" + "".join(ring(x, y, 2) for x, y in SURF_DOTS),
          True, evenodd=True)),
    "inspect_consistency": (  # a strand pulled from the spoon, ending in a drop
        p("M7 3H17") + p("M12 3V10.5") + p(DROP),
        p("M7 3H17") + p("M12 3V10.5") + p(DROP, True)),
    "inspect_development": (  # a slow orbit around the jar
        p(SMALL_JAR) + p("M10.5 7H13.5") + p(ORBIT) + p(ORBIT_HEAD),
        p(SMALL_JAR, True) + p("M10.5 7H13.5") + p(ORBIT) + p(ORBIT_HEAD)),
}

def gear():
    pts = []
    for k in range(8):
        c = 45.0 * k
        for a, r in ((c - 12, 9.4), (c + 12, 9.4), (c + 17, 7.2), (c + 28, 7.2)):
            pts.append((12 + r * math.cos(math.radians(a)), 12 + r * math.sin(math.radians(a))))
    return "M" + " L".join("%.2f %.2f" % q for q in pts) + "Z"


MERCURY = p("M8 15V10") + circle(8, 17.3, 1.8, True)


def arrowhead(tip, direction, length=4.0, spread_deg=35.0):
    """Two strokes back from tip, opening spread_deg each side of the reversed direction."""
    dx, dy = direction
    n = math.hypot(dx, dy)
    bx, by = -dx / n, -dy / n
    c, s = math.cos(math.radians(spread_deg)), math.sin(math.radians(spread_deg))
    a = (tip[0] + length * (bx * c - by * s), tip[1] + length * (bx * s + by * c))
    b = (tip[0] + length * (bx * c + by * s), tip[1] + length * (-bx * s + by * c))
    return "M%.2f %.2fL%.2f %.2fL%.2f %.2f" % (a[0], a[1], tip[0], tip[1], b[0], b[1])


def turn(right):
    """6B hold bar: the jar turning about its own axis. The orbit is a flat ellipse (a turntable seen
    from a little above), so it never reads as inspect_development's round orbit. Its back half is
    hidden by the jar; the arrowhead rides the front half, low on the side the jar turns toward.
    The left icon is the exact mirror of the right one."""
    m = 1.0 if right else -1.0                              # mirror about x = 12
    cx, cy, rx, ry = 12.0, 14.0, 9.0, 4.0
    a0, a1 = math.radians(200.0), math.radians(40.0)       # tail upper left, head lower right
    x0, y0 = cx + m * rx * math.cos(a0), cy + ry * math.sin(a0)
    x1, y1 = cx + m * rx * math.cos(a1), cy + ry * math.sin(a1)
    tangent = (m * rx * math.sin(a1), -ry * math.cos(a1))    # direction of travel at the head
    head = arrowhead((x1, y1), tangent)
    jar = rrect(9, 5, 15, 12.5, 1.5) + "M10 2.8H14"          # symmetric about x = 12
    sweep = 0 if right else 1
    orbit = "M%.2f %.2fA%g %g 0 0 %d %.2f %.2f" % (x0, y0, rx, ry, sweep, x1, y1)
    return p(jar) + p(orbit) + p(head)


LENS = ring(10.5, 10.5, 6.5)
HANDLE = "M15.2 15.2L20.5 20.5"
# An open right hand, palm toward the player, fingers up: four U-shaped fingers 3 px wide on a
# rounded palm, the thumb out to the left.
HAND = ("M8 13.5V6A1.5 1.5 0 0 1 11 6V11.5"
        "M11 11.5V4.5A1.5 1.5 0 0 1 14 4.5V11.5"
        "M14 11.5V5.5A1.5 1.5 0 0 1 17 5.5V12"
        "M17 12V8.5A1.5 1.5 0 0 1 20 8.5V14.5C20 18.4 17.4 21 13.8 21H12.6"
        "C10.5 21 8.8 20 7.6 18.4L4.4 14A1.5 1.5 0 0 1 6.9 12.3L8 13.5")


# --- 6D counter (ux-design §25.6, §25.14), requested by T3. One variant each.
def _turned(pt, c, deg):
    """pt turned deg clockwise (screen y down) about c."""
    a = math.radians(deg)
    x, y = pt[0] - c[0], pt[1] - c[1]
    return (c[0] + x * math.cos(a) - y * math.sin(a), c[1] + x * math.sin(a) + y * math.cos(a))


def _xy(pt):
    return "%.2f %.2f" % pt


def pour_out():
    """The jar tipping: the house jar's shape with its lid off (an open 9 x 11 body, a lip 1 px proud each
    side), turned 120 degrees clockwise so the mouth faces down and right, and a drop leaving the low lip.
    Plain paths: the rotation is baked into the points (circular corners stay circular)."""
    c, deg, w, h, r = (10.0, 8.85), 120.0, 9.0, 11.0, 2.5   # placed inside the 2 px safe margin
    loc = lambda x, y: _turned((c[0] - w / 2 + x, c[1] - h / 2 + y), c, deg)
    body = ("M" + _xy(loc(0, 0)) + "L" + _xy(loc(0, h - r)) + "A%g %g 0 0 0 %s" % (r, r, _xy(loc(r, h)))
            + "L" + _xy(loc(w - r, h)) + "A%g %g 0 0 0 %s" % (r, r, _xy(loc(w, h - r)))
            + "L" + _xy(loc(w, 0)))
    lip = "M" + _xy(loc(-1, 0)) + "L" + _xy(loc(w + 1, 0))
    lx, ly = loc(w, 0)                                   # the low end of the mouth
    x, y, k = lx + 0.6, ly + 1.6, 0.85                   # the drop's tip and size
    drop = ("M%.2f %.2fC%.2f %.2f %.2f %.2f %.2f %.2fA%.2f %.2f 0 0 0 %.2f %.2fC%.2f %.2f %.2f %.2f %.2f %.2fZ"
            % (x, y, x, y, x - 1.6 * k, y + 1.9 * k, x - 1.6 * k, y + 2.6 * k, 1.6 * k, 1.6 * k,
               x + 1.6 * k, y + 2.6 * k, x + 1.6 * k, y + 1.9 * k, x, y, x, y))
    return p(body) + p(lip) + p(drop, True)


# The water jug (kitchen_props' Prop_Water_Jug): a pulled spout to the left, a loop handle, water inside.
JUG = "M4.5 4.5C6.6 4.9 7.5 6.2 7.5 8.5V18.5A2.5 2.5 0 0 0 10 21H14A2.5 2.5 0 0 0 16.5 18.5V4.5Z"
JUG_HANDLE = "M16.5 8H17.5A2.5 2.5 0 0 1 20 10.5V13A2.5 2.5 0 0 1 17.5 15.5H16.5"
JUG_WATER = "M9.5 12.5Q10.75 11.3 12 12.5T14.5 12.5"


def stir():
    """The 6D round spoon, its bowl seen at an angle, and the stir as a flat ellipse in front of it with an
    arrowhead: the same "it goes around" language as hold_turn_*, with the spoon in place of the jar."""
    cx, cy, rx, ry = 12.0, 15.5, 8.5, 4.0
    a0, a1 = math.radians(165.0), math.radians(15.0)     # the front half, left to right
    x0, y0 = cx + rx * math.cos(a0), cy + ry * math.sin(a0)
    x1, y1 = cx + rx * math.cos(a1), cy + ry * math.sin(a1)
    orbit = "M%.2f %.2fA%g %g 0 0 0 %.2f %.2f" % (x0, y0, rx, ry, x1, y1)
    head = arrowhead((x1, y1), (rx * math.sin(a1), -ry * math.cos(a1)), length=3.5)
    bowl = '  <ellipse cx="11" cy="13.3" rx="3" ry="2.2"/>\n'
    return bowl + p("M13.3 11.6L18.5 3") + p(orbit) + p(head)


def paper_bag(x0, x1, top, crimp, bottom=21.0):
    """An open paper flour bag with a crimped top edge: straight sides, 2 px bottom corners, and the crimp's
    points as (x, y) pairs between the two top corners."""
    edge = "M%g %g" % (x0, top) + "".join("L%g %g" % q for q in crimp) + "L%g %g" % (x1, top)
    body = "M%g %gV%gA2 2 0 0 0 %g %gH%gA2 2 0 0 0 %g %gV%g" % (
        x0, top, bottom - 2, x0 + 2, bottom, x1 - 2, x1, bottom - 2, top)
    return p(edge) + p(body)


def _crimp(x0, x1, top, teeth, depth=2.0):
    w = (x1 - x0) / teeth
    pts = []
    for k in range(teeth):
        pts.append((x0 + w * (k + 0.5), top - depth))
        if k < teeth - 1:
            pts.append((x0 + w * (k + 1), top))
    return pts


# Each bag follows its prop (art-direction §24.6.3): white_bread tall with one wide band, whole_wheat
# shorter with a label, rye short and wide with two thin bands, spelt a round sack with a gathered top
# and three stripes. The shapes differ, not only the prints (hard rule 7). The props' rolled tops are
# drawn as a crimped paper edge: a roll drawn at 24 px reads as a jar lid (checked, art §11).
BAG_WHITE = (paper_bag(6.5, 17.5, 6.0, _crimp(6.5, 17.5, 6.0, 3))
             + p("M6.9 12.5H17.1V16H6.9Z", True))
BAG_WHOLE_WHEAT = (paper_bag(5.5, 18.5, 8.5, _crimp(5.5, 18.5, 8.5, 3))
                   + p(rrect(9, 12.25, 15, 17.25, 1)))
# A wide bag with evenly spaced points reads as a crown, so rye's crimp is uneven.
BAG_RYE = (paper_bag(4, 20, 10.5, [(7, 7.5), (10, 10.5), (12, 8.5), (14, 10.5), (17, 7.5)])
           + p("M4 15.5H20") + p("M4 18.5H20"))
BAG_SPELT = (p("M9.5 9C6.4 9.8 5 11.8 5 14.5V18.5A2.5 2.5 0 0 0 7.5 21H16.5A2.5 2.5 0 0 0 19 18.5V14.5"
               "C19 11.8 17.6 9.8 14.5 9Z")
             + p("M9 9H15") + p("M10 9L8 4.5H16L14 9") + p("M9 13.5V18M12 13V18M15 13.5V18"))


# Utility icons for the HUD and sheets (requested by T3). One variant each.
UI = {
    "ui_settings": p(gear()) + circle(12, 12, 2.8),
    "ui_close": p("M6.5 6.5L17.5 17.5") + p("M17.5 6.5L6.5 17.5"),
    "ui_back": p("M15 5L8 12L15 19"),
    "ui_check": p("M5 12.5L10 17.5L19 7"),
    "ui_chevron_right": p("M9 5L16 12L9 19"),
    # HUD info line (D-091): shown before "warming up" and "cooling down" while the jar catches up
    # to a new place's temperature. Same thermometer, the arrow says which way.
    "info_warming": p(THERMO) + MERCURY + p("M17.5 19.5V5") + p("M15 7.5L17.5 5L20 7.5"),
    "info_cooling": p(THERMO) + MERCURY + p("M17.5 5V19.5") + p("M15 17L17.5 19.5L20 17"),
    # 6B hold bar (ux-design §23.4) and Inspect's "Pick it up" chip (§23.2), requested by T3.
    # Both Turn buttons share the label "Turn": the arrowhead's side is the only difference.
    "hold_turn_left": turn(right=False),
    "hold_turn_right": turn(right=True),
    "hold_closer": p(LENS) + p(HANDLE) + p("M10.5 7.5V13.5") + p("M7.5 10.5H13.5"),
    "hold_farther": p(LENS) + p(HANDLE) + p("M7.5 10.5H13.5"),
    "hold_put_back": p("M12 3V14.5") + p("M7.5 10L12 14.5L16.5 10") + p("M4 20H20"),
    "hold_pick_up": p(HAND),
    # 6D counter bar (ux-design §25.6): Pour out, Water and Stir. Flour shows the current bag's icon.
    "counter_pour_out": pour_out(),
    "counter_water": p(JUG) + p(JUG_HANDLE) + p(JUG_WATER),
    "counter_stir": stir(),
    # The Flour button (the current bag) and the flour tray's chips (24 pt). Ids are vision.md's flour ids.
    "bag_white_bread": BAG_WHITE,
    "bag_whole_wheat": BAG_WHOLE_WHEAT,
    "bag_rye": BAG_RYE,
    "bag_spelt": BAG_SPELT,
    # The counter's handle (ux-design §25.14), 16 pt: ui_chevron_right turned a quarter turn up.
    "ui_chevron_up": p("M5 15L12 8L19 15"),
    # Phase 8 (ux-design §26, art-direction §25.8.5). The share button in the top plate: a tray open at
    # the top with an arrow up out of it.
    "ui_share": p("M8.5 9.5H7A2 2 0 0 0 5 11.5V19A2 2 0 0 0 7 21H17A2 2 0 0 0 19 19V11.5A2 2 0 0 0 17 9.5H15.5")
                + p("M12 3V14.5") + p("M8.5 6.5L12 3L15.5 6.5"),
    # The three info chips: info_warming's thermometer alone and centered (THERMO moved 4 px right),
    # a calendar page with two rings and one day marked (a single dot, so it can't form a face),
    # and a kitchen weight with a ring handle.
    "info_thermo": p(THERMO_CENTERED) + p("M12 15V10") + circle(12, 17.3, 1.8, True),
    "info_calendar": p("M6.5 5.5H17.5A2 2 0 0 1 19.5 7.5V18.5A2 2 0 0 1 17.5 20.5H6.5A2 2 0 0 1 4.5 18.5V7.5"
                       "A2 2 0 0 1 6.5 5.5Z")
                     + p("M4.5 10H19.5") + p("M8.5 3.5V7") + p("M15.5 3.5V7") + circle(15.5, 15.5, 0.8, True),
    "info_weight": p("M8.6 9H15.4Q16.6 9 16.9 10.2L19.1 18.6Q19.6 20.5 17.6 20.5H6.4Q4.4 20.5 4.9 18.6L7.1 10.2"
                     "Q7.4 9 8.6 9Z")
                   + circle(12, 6, 2.5),
    # The daily share reminder's setting: a bell with a top knob and a round clapper.
    "ui_bell": p("M12 3.5V5") + p("M6 16.5V11A6 6 0 0 1 18 11V16.5L19.5 18.5H4.5Z") + p("M10 21A2 2 0 0 0 14 21"),
}

STATUS_TONES = {   # ux-design §11 / §16.1: tone, pill fill
    "freshly_fed": ("#4F7A45", "#F1E7D6"), "developing": ("#4F7A45", "#F1E7D6"),
    "active": ("#4F7A45", "#F1E7D6"), "near_peak": ("#4F7A45", "#F1E7D6"),
    "at_peak": ("#4F7A45", "#F1E7D6"), "collapsing": ("#8A6414", "#F1E7D6"),
    "hungry": ("#8A6414", "#F1E7D6"), "dormant": ("#4E6A80", "#F1E7D6"),
    "recovering": ("#4E6A80", "#F1E7D6"), "unhealthy": ("#6E4F12", "#F4E4BE"),
    "moldy": ("#FFFCF5", "#8E2B22"),
}


def write_all():
    os.makedirs(OUT, exist_ok=True)
    written = []
    for name, (outline, filled) in ICONS.items():
        for variant, body in (("outline", outline), ("filled", filled)):
            path = os.path.join(OUT, "%s_%s.svg" % (name, variant))
            with open(path, "w") as f:
                f.write(HEAD + body + "</svg>\n")
            written.append(path)
    for name, body in UI.items():
        path = os.path.join(OUT, "%s.svg" % name)
        with open(path, "w") as f:
            f.write(HEAD + body + "</svg>\n")
        written.append(path)
    for path in written:
        write_import_if_missing(path)
    return written


IMPORT_REFERENCE = os.path.join(OUT, "ui_settings.svg.import")


def write_import_if_missing(svg_path):
    """Give a new icon the same import params as the rest (svg/scale 4, mipmaps). Godot fills in the
    uid and the paths on the next --import. Existing .import files are never touched."""
    imp = svg_path + ".import"
    if os.path.exists(imp):
        return
    ref = open(IMPORT_REFERENCE).read()
    params = ref[ref.index("[params]"):]
    with open(imp, "w") as f:
        f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n' + params)
    print("WROTE %s (svg/scale 4, mipmaps)" % imp)


def check():
    """Render every icon at 24 px (1x) and lay out a sheet, magnified 4x with
    nearest-neighbor so single pixels stay visible. Row A: ink on surface_alt.
    Row B: status icons in their real tone on their real pill fill, in grayscale
    (moldy and unhealthy filled, as the pill shows them)."""
    for tool in ("rsvg-convert", "magick"):
        if not shutil.which(tool):
            sys.exit("--check needs %s on PATH" % tool)
    tmp = tempfile.mkdtemp(prefix="icons_")
    cells = []

    def render(name, variant, color, bg):
        src = os.path.join(OUT, ("%s_%s.svg" % (name, variant)) if variant else name + ".svg")
        svg = open(src).read().replace(W, color)
        tsvg = os.path.join(tmp, "%s_%s_%s.svg" % (name, variant, color[1:]))
        open(tsvg, "w").write(svg)
        png = tsvg[:-4] + ".png"
        subprocess.check_call(["rsvg-convert", "-w", "24", "-h", "24", "-b", bg, "-o", png, tsvg])
        return png

    groups = [("status", [n for n in ICONS if n.startswith("status_")]),
              ("action", [n for n in ICONS if n.startswith("action_")]),
              ("inspect", [n for n in ICONS if n.startswith("inspect_")])]
    rows = []
    for gname, names in groups:
        for variant in ("outline", "filled"):
            row = [render(n, variant, "#33241A", "#F1E7D6") for n in names]
            rows.append(row)
        if gname == "inspect":
            rows.append([render(n, None, "#33241A", "#F1E7D6") for n in UI])
        if gname == "status":
            gray = []
            for n in names:
                tone, fill = STATUS_TONES[n[len("status_"):]]
                variant = "filled" if n in ("status_unhealthy", "status_moldy") else "outline"
                gray.append(render(n, variant, tone, fill))
            rows.append(gray)
    row_pngs = []
    for i, row in enumerate(rows):
        out = os.path.join(tmp, "row%02d.png" % i)
        subprocess.check_call(["magick"] + row + ["-bordercolor", "#F1E7D6", "-border", "4",
                                                  "+append", out])
        row_pngs.append(out)
    sheet = os.path.join(tmp, "sheet.png")
    spaced = []
    for rp in row_pngs:
        sp = rp[:-4] + "_s.png"
        subprocess.check_call(["magick", rp, "-background", "#FBF6EC", "-gravity", "north",
                               "-splice", "0x6", sp])
        spaced.append(sp)
    subprocess.check_call(["magick"] + spaced + ["-background", "#FBF6EC", "-gravity", "west",
                                                 "-append", sheet])
    # The grayscale row is the third row of the status block.
    subprocess.check_call(["magick", sheet, "-filter", "point", "-resize", "400%", CHECK_OUT])
    gray_row = os.path.join(tmp, "gray.png")
    subprocess.check_call(["magick", row_pngs[2], "-colorspace", "Gray", gray_row])
    subprocess.check_call(["magick", CHECK_OUT, "(", gray_row, "-filter", "point", "-resize", "400%", ")",
                           "-background", "#FBF6EC", "-append", CHECK_OUT])
    shutil.rmtree(tmp)
    return CHECK_OUT


if __name__ == "__main__":
    files = write_all()
    print("WROTE %d files in %s" % (len(files), OUT))
    if "--check" in sys.argv:
        print("CHECK", check())

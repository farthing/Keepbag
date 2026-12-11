"""Draws Keepbag's marks into Keepbag\\Media as 32x32 TGA pictures.

    .venv\\Scripts\\python tools\\make_art.py

  Shield.tga  protected: white with a black outline (the game tints it green)
  Pin.tga     pinned: a map pin, white with a black outline (tinted in the accent colour)
  Coin.tga    junk: a gold coin, in its own colours
  Sort.tga    the Sort button: three bars, longest at the top, white with a black outline
  SortJunk.tga  the junk sort's button: the same bars with the lower two cut short, leaving
              the lower right free for the junk coin (the game's own picture, put there in
              the game by UI\\Window.lua)
  Arrow.tga   the bag bar's fold arrow: a chevron pointing down, white with a black outline
              (turned upside down in the game for "up")
  MoneyArrow.tga  the guild bank's Deposit and Withdraw buttons: an arrow pointing up
              (deposit) whose shaft breaks into three lines, each thinner than the last;
              the game draws it upside down for withdraw
  CornerJunk.tga, CornerProtect.tga, CornerPin.tga, CornerQuest.tga, CornerCheck.tga
              the marks on items (0.11.1): an L in the cell's corner with a wedge in its
              angle, and a piece cut out of the wedge that tells the marks apart; drawn for
              the top left corner, white with a black edge (the game turns and colours them)
  Glow.tga    the glow round a cell for the "glow" item borders (white, tinted)
  Keepbag_QuestJunk\\Media\\Leftover.tga  the Quest Junk part's mark and button: a quest's
              exclamation mark struck through, white with a black outline (tinted quest gold
              for a leftover, grey for one to check by hand)
  Icon.tga    the addon (64x64): the addon list, the minimap button, the addon menu

    .venv\\Scripts\\python tools\\make_art.py --logo
  media\\logo.png  the same drawing as Icon.tga at 400x400: CurseForge's project logo

Plain Python, no libraries: every pixel is sampled 4x4 times for smooth edges.
"""
import math
import pathlib
import struct
import sys
import zlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
MEDIA = ROOT / "Keepbag" / "Media"
SIZE = 32
SAMPLES = 4


def inside_polygon(x, y, points):
    hit = False
    j = len(points) - 1
    for i, (xi, yi) in enumerate(points):
        xj, yj = points[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            hit = not hit
        j = i
    return hit


def grow(points, amount):
    """The polygon pushed out from its centre by amount (good enough for these convex shapes)."""
    cx = sum(p[0] for p in points) / len(points)
    cy = sum(p[1] for p in points) / len(points)
    out = []
    for x, y in points:
        dx, dy = x - cx, y - cy
        length = math.hypot(dx, dy) or 1
        out.append((x + dx / length * amount, y + dy / length * amount))
    return out


def render(shade):
    """shade(x, y) -> (r, g, b, a) in 0..1 for a point in 0..1 (y down). Returns BGRA rows."""
    rows = []
    for py in range(SIZE):
        row = []
        for px in range(SIZE):
            r = g = b = a = 0.0
            for sy in range(SAMPLES):
                for sx in range(SAMPLES):
                    x = (px + (sx + 0.5) / SAMPLES) / SIZE
                    y = (py + (sy + 0.5) / SAMPLES) / SIZE
                    cr, cg, cb, ca = shade(x, y)
                    r += cr * ca
                    g += cg * ca
                    b += cb * ca
                    a += ca
            n = SAMPLES * SAMPLES
            if a > 0:
                r, g, b = r / a, g / a, b / a
            row.append((r, g, b, a / n))
        rows.append(row)
    return rows


def write_tga(path, rows):
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, SIZE, SIZE, 32, 0x28)
    data = bytearray(header)
    for row in rows:  # top to bottom (descriptor bit 0x20)
        for r, g, b, a in row:
            data += bytes((round(b * 255), round(g * 255), round(r * 255), round(a * 255)))
    path.write_bytes(bytes(data))


def outlined(points, outline=0.07):
    outer = grow(points, outline)

    def shade(x, y):
        if inside_polygon(x, y, points):
            return (1, 1, 1, 1)
        if inside_polygon(x, y, outer):
            return (0, 0, 0, 1)
        return (0, 0, 0, 0)
    return shade


def shield():
    points = [(0.18, 0.16), (0.50, 0.07), (0.82, 0.16), (0.82, 0.48)]
    # the lower edge curves down to the point
    for i in range(1, 12):
        t = i / 12
        angle = t * math.pi / 2
        points.append((0.50 + 0.32 * math.cos(angle), 0.48 + 0.42 * math.sin(angle)))
    for i in range(11, 0, -1):
        t = i / 12
        angle = t * math.pi / 2
        points.append((0.50 - 0.32 * math.cos(angle), 0.48 + 0.42 * math.sin(angle)))
    points.append((0.18, 0.48))
    return outlined(points)


def pin():
    head_x, head_y, radius = 0.5, 0.36, 0.25

    def shade(x, y):
        distance = math.hypot(x - head_x, y - head_y)
        tip = [(0.30, 0.48), (0.70, 0.48), (0.5, 0.94)]
        if distance <= radius * 0.42:
            return (0, 0, 0, 1)  # the hole in the head
        if distance <= radius or inside_polygon(x, y, tip):
            return (1, 1, 1, 1)
        if distance <= radius + 0.07 or inside_polygon(x, y, grow(tip, 0.08)):
            return (0, 0, 0, 1)
        return (0, 0, 0, 0)
    return shade


def coin():
    def shade(x, y):
        distance = math.hypot(x - 0.5, y - 0.5)
        if distance > 0.46:
            return (0, 0, 0, 0)
        if distance > 0.40:
            return (0.10, 0.07, 0.02, 1)          # outline
        if distance > 0.33:
            return (0.78, 0.55, 0.12, 1)          # rim
        if distance > 0.29:
            return (0.55, 0.38, 0.08, 1)          # groove
        light = 0.18 * (0.5 - y)                  # a little light from above
        return (min(1, 0.98 + light), min(1, 0.80 + light), 0.28 + light, 1)
    return shade


def bars(boxes, outline=0.07):
    """White boxes (x0, y0, x1, y1) with a black outline round each."""
    def shade(x, y):
        for x0, y0, x1, y1 in boxes:
            if x0 <= x <= x1 and y0 <= y <= y1:
                return (1, 1, 1, 1)
        for x0, y0, x1, y1 in boxes:
            if x0 - outline <= x <= x1 + outline and y0 - outline <= y <= y1 + outline:
                return (0, 0, 0, 1)
        return (0, 0, 0, 0)
    return shade


def sort():
    # three bars, each shorter than the one above: the usual picture for "sort"
    return bars([(0.14, 0.18, 0.86, 0.32), (0.14, 0.43, 0.68, 0.57), (0.14, 0.68, 0.48, 0.82)])


def sort_junk():
    # the sort's bars, the lower two short: the junk coin goes over the lower right in the game
    return bars([(0.08, 0.14, 0.86, 0.28), (0.08, 0.42, 0.38, 0.56), (0.08, 0.70, 0.24, 0.84)])


def arrow():
    # a thick chevron pointing down
    points = [(0.12, 0.30), (0.26, 0.18), (0.50, 0.44), (0.74, 0.18), (0.88, 0.30), (0.50, 0.74)]
    outer = [(0.04, 0.30), (0.26, 0.09), (0.50, 0.35), (0.74, 0.09), (0.96, 0.30), (0.50, 0.84)]

    def shade(x, y):
        if inside_polygon(x, y, points):
            return (1, 1, 1, 1)
        if inside_polygon(x, y, outer):
            return (0, 0, 0, 1)
        return (0, 0, 0, 0)
    return shade


def money_arrow():
    """An arrow pointing up whose shaft trails away: the head with a piece of shaft on it,
    then three lines with a space before each, every one thinner than the one before (the
    owner's drawing, 0.10.18: "from the arrow head a piece of the shaft, then a thin piece, a
    space and a thinner ..., and a space and a thinner even still line"). White, with a black
    outline that also fills the spaces; the game colours it. The lines stay as wide as the
    shaft: the owner chose that over lines that also get narrower."""
    unit = 1 / 32  # drawn on the 32 x 32 grid
    head = [(16 * unit, 2.2 * unit), (27 * unit, 13 * unit), (5 * unit, 13 * unit)]
    # (top, bottom, half the width), in grid squares: the piece of shaft, then the three lines
    pieces = [(13, 17, 5), (19, 22, 5), (24, 26, 5), (28, 29.3, 5)]
    outline = 1.5 * unit

    def solid(x, y):
        if inside_polygon(x, y, head):
            return True
        for top, bottom, half in pieces:
            if top * unit <= y <= bottom * unit and abs(x - 0.5) <= half * unit:
                return True
        return False

    def shade(x, y):
        if solid(x, y):
            return (1, 1, 1, 1)
        # (the outline: anything within its width of the drawing, looked for all round)
        for step in range(12):
            angle = step * math.pi / 6
            dx, dy = math.cos(angle) * outline, math.sin(angle) * outline
            if solid(x + dx, y + dy) or solid(x + dx / 2, y + dy / 2):
                return (0, 0, 0, 1)
        return (0, 0, 0, 0)
    return shade


def corner(kind):
    """A mark for the corner of a cell, drawn for the top left one: the picture is the corner's
    16 x 16 of a cell 37 across. An L two wide, a wedge in its angle, and cut out of the wedge
    what tells the marks apart: nothing ("junk"), a chevron ("protect"), a round hole ("pin"),
    a bar and a dot ("quest"). "check" is the L alone, in dashes. The L and the wedge are those
    of the drawing the owner chose (U3 on the page of 2026-12-11); the cuts are a little bigger
    than drawn there, where they were two pixels at real size, and the quest mark's dot sits
    clear of the wedge's edge. White, a black edge round it; the cuts are clear, so the item
    shows through."""
    edge = 0.9

    def near_segment(x, y, ax, ay, bx, by, half):
        dx, dy = bx - ax, by - ay
        t = max(0.0, min(1.0, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)))
        return math.hypot(x - ax - t * dx, y - ay - t * dy) <= half

    arm = 12.2 if kind == "check" else 15.5

    def in_l(x, y, grow_by=0.0):
        low, wide, far = 1 - grow_by, 3 + grow_by, arm + grow_by
        return (low <= x <= wide and low <= y <= far) or (low <= y <= wide and low <= x <= far)

    def dash_on(x, y):
        # (dashes 2.4 long, 2 apart, one of them on the corner itself)
        along = max(x, y) - 2
        phase = along % 4.4
        return along <= 1.2 or phase <= 1.2 or phase >= 3.2

    def in_wedge(x, y, grow_by=0.0):
        if kind == "check":
            return False
        return x >= 2 - grow_by and y >= 2 - grow_by and x + y <= 14.5 + grow_by * 1.41

    def cut(x, y):
        if kind == "protect":
            return near_segment(x, y, 3.6, 7.4, 5.9, 5.9, 0.9) or near_segment(x, y, 5.9, 5.9, 7.4, 3.6, 0.9)
        if kind == "pin":
            return math.hypot(x - 5.5, y - 5.5) <= 2.0
        if kind == "quest":
            return near_segment(x, y, 3.5, 3.5, 4.7, 4.7, 0.9) or math.hypot(x - 6.5, y - 6.5) <= 0.95
        return False

    def shade(px, py):
        x, y = px * 16, py * 16
        line = in_l(x, y) and (kind != "check" or dash_on(x, y))
        if line:
            return (1, 1, 1, 1)
        if in_wedge(x, y) and not in_l(x, y):
            if cut(x, y):
                return (0, 0, 0, 0)
            return (1, 1, 1, 1)
        if in_l(x, y, edge) or in_wedge(x, y, 0.4):
            return (0, 0, 0, 0.85)
        return (0, 0, 0, 0)
    return shade


def leftover():
    """A quest's exclamation mark with a line struck through it: a quest item that no quest
    wants any more. White with a black outline; the game colours it."""
    unit = 1 / 32
    outline = 1.5 * unit
    # the line: from lower left to upper right, 3 squares thick
    ax, ay, bx, by = 5 * unit, 26 * unit, 27 * unit, 8 * unit
    length = math.hypot(bx - ax, by - ay)

    def on_line(x, y, half):
        t = ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / (length * length)
        if t < 0 or t > 1:
            return False
        return abs((x - ax) * (by - ay) - (y - ay) * (bx - ax)) / length <= half

    def mark(x, y):
        # (the stem narrows downwards, as the game's does; then the dot)
        if 3 * unit <= y <= 19 * unit:
            half = (4.2 - 1.6 * (y / unit - 3) / 16) * unit
            return abs(x - 0.5) <= half
        return math.hypot(x - 0.5, y - 25.5 * unit) <= 3.3 * unit

    def solid(x, y):
        return mark(x, y) or on_line(x, y, 1.5 * unit)

    def shade(x, y):
        if solid(x, y):
            return (1, 1, 1, 1)
        for step in range(12):
            angle = step * math.pi / 6
            dx, dy = math.cos(angle) * outline, math.sin(angle) * outline
            if solid(x + dx, y + dy) or solid(x + dx / 2, y + dy / 2):
                return (0, 0, 0, 1)
        return (0, 0, 0, 0)
    return shade


# Keepnet's icon colours (Keepnet\tools\make_art.py), so the two addons' icons are a pair
WATER_TOP, WATER_BOTTOM = (0x1D, 0x38, 0x50), (0x0A, 0x11, 0x18)
GLOW = (0x4F, 0xC3, 0xF7)
CYAN = (0x4F, 0xC3, 0xF7)
RIM = (0xD8, 0xF1, 0xFD)
DEEP = (0x0C, 0x1A, 0x26)
GOLD = (0xFF, 0xD1, 0x00)


def in_ellipse(x, y, cx, cy, rx, ry):
    return ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1


def icon():
    """The addon's icon, 64x64, solid: a pouch tied at the neck with a gold shield on it, on
    Keepnet's dark water."""
    body = [(0.37, 0.36), (0.63, 0.36), (0.81, 0.62), (0.19, 0.62)]
    flaps = [(0.37, 0.31), (0.29, 0.15), (0.42, 0.22), (0.50, 0.12), (0.58, 0.22), (0.71, 0.15), (0.63, 0.31)]
    band = [(0.33, 0.29), (0.67, 0.29), (0.67, 0.38), (0.33, 0.38)]
    # the shield on the front, as Shield.tga's outline, scaled into a small box
    shield_box = (0.39, 0.50, 0.22)  # left, top, size

    def shield_points():
        points = [(0.18, 0.16), (0.50, 0.07), (0.82, 0.16), (0.82, 0.48)]
        for i in range(1, 12):
            a = i / 12 * math.pi / 2
            points.append((0.50 + 0.32 * math.cos(a), 0.48 + 0.42 * math.sin(a)))
        for i in range(11, 0, -1):
            a = i / 12 * math.pi / 2
            points.append((0.50 - 0.32 * math.cos(a), 0.48 + 0.42 * math.sin(a)))
        points.append((0.18, 0.48))
        left, top, size = shield_box
        return [(left + px * size, top + py * size) for px, py in points]

    shield_shape = shield_points()
    edge = 0.035

    def in_body(x, y, grow_by=0.0):
        return (in_ellipse(x, y, 0.5, 0.66, 0.31 + grow_by, 0.25 + grow_by)
                or inside_polygon(x, y, grow(body, grow_by * 1.4) if grow_by else body))

    def shade(x, y):
        def solid(colour):
            return (colour[0] / 255, colour[1] / 255, colour[2] / 255, 1)
        if inside_polygon(x, y, shield_shape):
            return solid(GOLD)
        if inside_polygon(x, y, grow(shield_shape, 0.025)):
            return solid(DEEP)
        if inside_polygon(x, y, band):
            return solid(RIM)
        if inside_polygon(x, y, grow(band, edge)):
            return solid(DEEP)
        if in_body(x, y):
            # a little lighter at the top left, as if lit from there
            light = max(0, 0.18 - 0.35 * math.hypot(x - 0.36, y - 0.50))
            return tuple(min(1, c / 255 + light) for c in CYAN) + (1,)
        if inside_polygon(x, y, flaps):
            return solid(CYAN)
        if in_body(x, y, edge) or inside_polygon(x, y, grow(flaps, edge)):
            return solid(DEEP)
        depth = min(1, max(0, y))
        back = [(WATER_TOP[i] + (WATER_BOTTOM[i] - WATER_TOP[i]) * depth) / 255 for i in range(3)]
        glow = 0.22 * max(0, 1 - math.hypot(x - 0.5, y - 0.42) / 0.6)
        return tuple(back[i] + (GLOW[i] / 255 - back[i]) * glow for i in range(3)) + (1,)
    return shade


def glow():
    """A soft glow round a square, white (tinted in the game): the cell takes the middle of the
    picture, the glow fades out to its edge. Drawn with additive blending."""
    inner = 10 / 57  # the cell is 37 pixels inside a 57 pixel picture (10 each side)

    def shade(x, y):
        dx = max(inner - x, 0, x - (1 - inner))
        dy = max(inner - y, 0, y - (1 - inner))
        outside = math.hypot(dx, dy)
        if outside > 0:
            a = max(0.0, 1 - outside / inner) ** 2 * 0.85
        else:
            # a little way into the cell, fading fast
            into = min(x - inner, (1 - inner) - x, y - inner, (1 - inner) - y)
            a = max(0.0, 1 - into / 0.05) * 0.85
        return (1, 1, 1, a)
    return shade


def write_png(path, rows):
    """An RGBA PNG from render()'s rows (0..1 floats)"""
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff)
    raw = bytearray()
    for row in rows:
        raw.append(0)
        for r, g, b, a in row:
            raw += bytes(int(round(max(0, min(1, c)) * 255)) for c in (r, g, b, a))
    head = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", head) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)


def logo():
    global SIZE, SAMPLES
    SIZE, SAMPLES = 400, 3
    out = ROOT / "media" / "logo.png"
    write_png(out, render(icon()))
    print("wrote", out)


def main():
    global SIZE
    if "--logo" in sys.argv:
        return logo()
    MEDIA.mkdir(parents=True, exist_ok=True)
    for name, shade in (("Shield", shield()), ("Pin", pin()), ("Coin", coin()), ("Sort", sort()),
                        ("SortJunk", sort_junk()),
                        ("Arrow", arrow()), ("MoneyArrow", money_arrow()),
                        ("CornerJunk", corner("junk")), ("CornerProtect", corner("protect")),
                        ("CornerPin", corner("pin")), ("CornerQuest", corner("quest")),
                        ("CornerCheck", corner("check"))):
        write_tga(MEDIA / f"{name}.tga", render(shade))
        print("wrote", MEDIA / f"{name}.tga")
    part = ROOT / "Keepbag_QuestJunk" / "Media"
    part.mkdir(parents=True, exist_ok=True)
    write_tga(part / "Leftover.tga", render(leftover()))
    print("wrote", part / "Leftover.tga")
    SIZE = 64
    write_tga(MEDIA / "Glow.tga", render(glow()))
    print("wrote", MEDIA / "Glow.tga")
    write_tga(MEDIA / "Icon.tga", render(icon()))
    print("wrote", MEDIA / "Icon.tga")


if __name__ == "__main__":
    main()

"""Draws Keepbag's marks into Keepbag\\Media as 32x32 TGA pictures.

    .venv\\Scripts\\python tools\\make_art.py

  Sort.tga    the Sort button: three bars, longest at the top, white with a black outline
  SortJunk.tga  the junk sort's button: the same bars with the lower two cut short, leaving
              the lower right free for the junk mark (CornerJunk, put there in the game by
              UI\\Window.lua)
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
  Icon.blp    the addon (128x128 and smaller copies): the addon list, the minimap button, the addon menu

    .venv\\Scripts\\python tools\\make_art.py --logo
  media\\logo.png  the same drawing as Icon.blp at 400x400: CurseForge's project logo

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
    # the sort's bars, the lower two short: the junk mark goes over the lower right in the game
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


# Keepnet's icon colours (Keepnet\tools\make_art.py), so the two addons' icons are a pair
WATER_TOP, WATER_BOTTOM = (0x1D, 0x38, 0x50), (0x0A, 0x11, 0x18)
GLOW = (0x4F, 0xC3, 0xF7)
CYAN = (0x4F, 0xC3, 0xF7)
RIM = (0xD8, 0xF1, 0xFD)
DEEP = (0x0C, 0x1A, 0x26)
GOLD = (0xFF, 0xD1, 0x00)


def in_ellipse(x, y, cx, cy, rx, ry):
    return ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1


ICON_SIZE = 128   # (64 until 0.12.4: on a 4K screen the addon list draws it about 63 dots across,
                  # where a 64-dot picture comes out soft; 256 was tried and comes out jagged)
ICON_GROW = 1.12  # the pouch against the tile, about ICON_ABOUT: it now reaches the tile's edges
ICON_ABOUT = (0.5, 0.515)
ICON_EDGE = 0.035  # the dark line round each shape, against the tile


def icon():
    """The addon's icon, solid: a pouch tied at the neck with a gold shield on it, on Keepnet's
    dark water. The pouch fills the tile (0.12.4), with a light along its shoulder and two
    folds under the band, so it still reads as a pouch at the minimap's size."""
    body = [(0.37, 0.36), (0.63, 0.36), (0.81, 0.62), (0.19, 0.62)]
    flaps = [(0.37, 0.31), (0.29, 0.15), (0.42, 0.22), (0.50, 0.12), (0.58, 0.22), (0.71, 0.15), (0.63, 0.31)]
    band = [(0.33, 0.29), (0.67, 0.29), (0.67, 0.38), (0.33, 0.38)]
    # the shield on the front (the outline Shield.tga had until 0.11.3), scaled into a small box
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
    edge = ICON_EDGE

    def in_body(x, y, grow_by=0.0):
        return (in_ellipse(x, y, 0.5, 0.66, 0.31 + grow_by, 0.25 + grow_by)
                or inside_polygon(x, y, grow(body, grow_by * 1.4) if grow_by else body))

    def near(x, y, ax, ay, bx, by, half):
        dx, dy = bx - ax, by - ay
        along = max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)))
        return math.hypot(x - ax - along * dx, y - ay - along * dy) <= half

    def shade(x, y):
        def solid(colour):
            return (colour[0] / 255, colour[1] / 255, colour[2] / 255, 1)
        tile_x, tile_y = x, y  # the water behind is not grown with the pouch
        x = ICON_ABOUT[0] + (x - ICON_ABOUT[0]) / ICON_GROW
        y = ICON_ABOUT[1] + (y - ICON_ABOUT[1]) / ICON_GROW
        if inside_polygon(x, y, shield_shape):
            return solid(GOLD)
        if inside_polygon(x, y, grow(shield_shape, edge * 0.7)):
            return solid(DEEP)
        if inside_polygon(x, y, band):
            return solid(RIM)
        if inside_polygon(x, y, grow(band, edge)):
            return solid(DEEP)
        if in_body(x, y):
            # two folds under the band, where the neck is drawn together
            if near(x, y, 0.425, 0.405, 0.395, 0.475, 0.011) or near(x, y, 0.575, 0.405, 0.605, 0.475, 0.011):
                return tuple((CYAN[i] * 0.45 + DEEP[i] * 0.55) / 255 for i in range(3)) + (1,)
            # a light along the left shoulder: a crescent, as on something round
            if y < 0.70 and in_ellipse(x, y, 0.36, 0.66, 0.13, 0.17) and not in_ellipse(x, y, 0.39, 0.685, 0.13, 0.17):
                return tuple((CYAN[i] * 0.4 + RIM[i] * 0.6) / 255 for i in range(3)) + (1,)
            # a little lighter at the top left, as if lit from there
            light = max(0, 0.18 - 0.35 * math.hypot(x - 0.36, y - 0.50))
            return tuple(min(1, c / 255 + light) for c in CYAN) + (1,)
        if inside_polygon(x, y, flaps):
            return solid(CYAN)
        if in_body(x, y, edge) or inside_polygon(x, y, grow(flaps, edge)):
            return solid(DEEP)
        x, y = tile_x, tile_y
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


# ------------------------------------------------------------------------------- the icon file
# The icon is a BLP, the game's own picture format, since 0.12.4, because a BLP carries
# smaller copies of itself (128, 64, 32 ... 1 dots across) and the game draws from the copy
# nearest the size on screen. A TGA has only the one size, and the game makes it smaller by
# picking dots, not averaging them: slanted lines come out in stair-steps, the more so the
# larger the file. Every copy here is averaged down from one large drawing (ICON_MASTER), so
# each is as smooth as its size allows. (Found by drawing the icon at 64 to 768 dots and
# modelling the game's drawing of each; the owner picked the averaged one: "that looks the
# best".) The layout is the plain one other addons' pictures use: "BLP2", type 1, colour kind 3
# (blue, green, red, alpha bytes, nothing packed), 8 bits of alpha, the copies one after
# another from byte 1172. The same code in Keepnet, Keepbag and KeepBug: same author.
ICON_MASTER = 512  # the drawing every copy is averaged from
ICON_BASE = 128    # the largest copy in the file


def shrink(rows, size):
    """`rows` of (red, green, blue, alpha) in 0..255, averaged down to `size` dots across."""
    step = len(rows) // size
    out = []
    for top in range(0, size * step, step):
        line = []
        for left in range(0, size * step, step):
            red = green = blue = alpha = 0.0
            for y in range(top, top + step):
                row = rows[y]
                for x in range(left, left + step):
                    r, g, b, a = row[x]
                    red += r * a
                    green += g * a
                    blue += b * a
                    alpha += a
            if alpha > 0:
                red, green, blue = red / alpha, green / alpha, blue / alpha
            line.append((round(red), round(green), round(blue), round(alpha / (step * step))))
        out.append(line)
    return out


def write_blp(path, rows, base=ICON_BASE):
    """Writes `rows` (red, green, blue, alpha in 0..255, top row first, a power of two across)
    as a BLP whose largest copy is `base` dots across, with every smaller copy down to 1."""
    copies = []
    size = base
    while size >= 1:
        body = bytearray()
        for row in shrink(rows, size):
            for red, green, blue, alpha in row:
                body += bytes((blue, green, red, alpha))
        copies.append(bytes(body))
        size //= 2
    offsets, sizes, place = [0] * 16, [0] * 16, 1172
    for index, body in enumerate(copies):
        offsets[index], sizes[index] = place, len(body)
        place += len(body)
    header = b"BLP2" + struct.pack("<I4BII", 1, 3, 8, 8, 1, base, base)
    header += struct.pack("<16I", *offsets) + struct.pack("<16I", *sizes) + bytes(1024)
    path.write_bytes(header + b"".join(copies))
    print("wrote", path, base, "x", base, "and", len(copies) - 1, "smaller copies,", place, "bytes")


def main():
    global SIZE, SAMPLES
    if "--logo" in sys.argv:
        return logo()
    MEDIA.mkdir(parents=True, exist_ok=True)
    for name, shade in (("Sort", sort()),
                        ("SortJunk", sort_junk()),
                        ("Arrow", arrow()), ("MoneyArrow", money_arrow()),
                        ("CornerJunk", corner("junk")), ("CornerProtect", corner("protect")),
                        ("CornerPin", corner("pin")), ("CornerQuest", corner("quest")),
                        ("CornerCheck", corner("check"))):
        write_tga(MEDIA / f"{name}.tga", render(shade))
        print("wrote", MEDIA / f"{name}.tga")
    SIZE = 64
    write_tga(MEDIA / "Glow.tga", render(glow()))
    print("wrote", MEDIA / "Glow.tga")
    SIZE, SAMPLES = ICON_MASTER, 2
    master = [[(r * 255, g * 255, b * 255, a * 255) for r, g, b, a in row] for row in render(icon())]
    write_blp(MEDIA / "Icon.blp", master)


if __name__ == "__main__":
    main()

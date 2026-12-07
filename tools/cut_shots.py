"""Cuts the listing's pictures out of a capture of the game window, with the version labels
blurred out so the pictures don't go out of date with every release.

    .venv\\Scripts\\python tools\\cut_shots.py media\\raw\\three_0.png ^
        --blur 1906,710,2004,750 --blur 2992,708,3086,746 --blur 2696,1788,2786,1828 ^
        --cut 01-three-windows=1620,676,3596,1862 --cut 02-bags=2836,684,3584,1760 ^
        --cut 03-options=1628,688,2818,1484 --cut 04-gold-window=2410,1502,2800,1854

--blur l,t,r,b   blurred so it can't be read (as many as needed); done before any cut
--cut name=l,t,r,b   saved as media\\screens\\<name>.png (a cut of most of the screen can
                     take --shrink)
--shrink N       shrink every cut wider than N pixels to N across

Captures are of the game's own window at full size (a capture of that one window, never the
desktop). Find the boxes by looking at the capture: the game around a
window can show the character's name (unit frame, chat, nameplates), so cut close.
"""
import argparse
import pathlib

from PIL import Image, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parent.parent


def box(text):
    left, top, right, bottom = (int(v) for v in text.split(","))
    return left, top, right, bottom


def blur(image, area):
    part = image.crop(area)
    # pixelate first, then blur: a blur alone can leave digits half readable
    small = part.resize((max(1, part.width // 8), max(1, part.height // 8)), Image.BILINEAR)
    part = small.resize(part.size, Image.BILINEAR).filter(ImageFilter.GaussianBlur(6))
    image.paste(part, area[:2])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("capture")
    parser.add_argument("--blur", action="append", default=[], type=box)
    parser.add_argument("--cut", action="append", default=[])
    parser.add_argument("--shrink", type=int, default=0)
    arguments = parser.parse_args()
    image = Image.open(arguments.capture).convert("RGB")
    for area in arguments.blur:
        blur(image, area)
    out = ROOT / "media" / "screens"
    out.mkdir(parents=True, exist_ok=True)
    for cut in arguments.cut:
        name, area = cut.split("=", 1)
        piece = image.crop(box(area))
        if arguments.shrink and piece.width > arguments.shrink:
            piece = piece.resize((arguments.shrink, round(piece.height * arguments.shrink / piece.width)), Image.LANCZOS)
        path = out / (name + ".png")
        piece.save(path, optimize=True)
        print("wrote %s (%dx%d, %d KB)" % (path.relative_to(ROOT), piece.width, piece.height, path.stat().st_size // 1024))


if __name__ == "__main__":
    main()

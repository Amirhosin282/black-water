#!/usr/bin/env python3
"""Draws the inventory / notebook icons (96x96 RGBA PNG) for BLACK WATER.
Run: python3 tools/gen_icons.py
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "ui" / "icons"
OUT.mkdir(parents=True, exist_ok=True)
S = 96

GOLD = (214, 178, 118, 255)
GOLD_D = (150, 116, 72, 255)
CREAM = (228, 216, 190, 255)
DARK = (22, 24, 28, 255)
BROWN = (120, 78, 44, 255)
BROWN_D = (74, 46, 26, 255)
SEPIA = (188, 164, 124, 255)
RED = (140, 48, 38, 255)
BLUE = (110, 140, 170, 255)


def canvas():
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def save(im, name):
    im.save(OUT / f"{name}.png")


def book(name, cover=BROWN, mark=GOLD):
    im, d = canvas()
    d.rounded_rectangle((22, 14, 76, 82), 4, fill=cover, outline=GOLD_D, width=2)
    d.rectangle((22, 14, 30, 82), fill=BROWN_D)          # spine
    d.rectangle((34, 20, 72, 26), fill=mark)             # title strip
    d.rectangle((34, 34, 72, 37), fill=GOLD_D)
    d.rectangle((34, 42, 64, 45), fill=GOLD_D)
    d.rectangle((70, 16, 78, 80), fill=CREAM)            # page edge
    save(im, name)


def photo():
    im, d = canvas()
    d.rectangle((14, 18, 82, 78), fill=(60, 42, 24, 255), outline=GOLD_D, width=2)
    d.rectangle((20, 24, 76, 72), fill=SEPIA)
    # two figures
    d.ellipse((34, 34, 46, 46), fill=(70, 52, 36, 255))
    d.rectangle((31, 46, 49, 72), fill=(70, 52, 36, 255))
    d.ellipse((54, 40, 63, 49), fill=(60, 44, 30, 255))
    d.rectangle((52, 49, 65, 72), fill=(60, 44, 30, 255))
    save(im, "photo")


def tape(name="tape1"):
    im, d = canvas()
    d.rounded_rectangle((12, 26, 84, 70), 5, fill=(38, 38, 44, 255), outline=GOLD_D, width=2)
    d.rectangle((20, 30, 76, 46), fill=CREAM)
    d.line((24, 38, 72, 38), fill=(90, 70, 50, 255), width=2)
    for cx in (32, 64):
        d.ellipse((cx - 9, 50, cx + 9, 68), outline=GOLD, width=3)
        d.ellipse((cx - 3, 56, cx + 3, 62), fill=GOLD)
    save(im, name)


def key():
    im, d = canvas()
    d.ellipse((14, 26, 46, 58), outline=GOLD, width=6)
    d.line((46, 42, 86, 42), fill=GOLD, width=6)
    d.line((70, 42, 70, 58), fill=GOLD, width=6)
    d.line((80, 42, 80, 54), fill=GOLD, width=6)
    save(im, "key")


def flashlight():
    im, d = canvas()
    d.rounded_rectangle((14, 40, 62, 56), 4, fill=(60, 62, 68, 255), outline=GOLD_D, width=2)
    d.polygon([(62, 38), (78, 28), (78, 68), (62, 58)], fill=(90, 92, 98, 255))
    d.polygon([(78, 30), (90, 20), (90, 76), (78, 66)], fill=(230, 214, 150, 120))
    save(im, "flashlight")


def letter(name="letter"):
    im, d = canvas()
    d.rectangle((14, 24, 82, 72), fill=CREAM, outline=GOLD_D, width=2)
    d.line((14, 24, 48, 50), fill=GOLD_D, width=2)
    d.line((82, 24, 48, 50), fill=GOLD_D, width=2)
    d.line((14, 72, 38, 50), fill=GOLD_D, width=2)
    d.line((82, 72, 58, 50), fill=GOLD_D, width=2)
    save(im, name)


def page(name="doc", lines=5, color=CREAM):
    im, d = canvas()
    d.rounded_rectangle((20, 12, 76, 84), 3, fill=color, outline=GOLD_D, width=2)
    for i in range(lines):
        y = 26 + i * 10
        d.line((28, y, 68 - (i % 2) * 12, y), fill=(96, 76, 54, 255), width=3)
    save(im, name)


def echo():
    im, d = canvas()
    for r in (8, 18, 28):
        d.arc((48 - r, 48 - r, 48 + r, 48 + r), -50, 50, fill=GOLD, width=3)
        d.arc((48 - r, 48 - r, 48 + r, 48 + r), 130, 230, fill=GOLD, width=3)
    d.ellipse((42, 42, 54, 54), fill=GOLD)
    save(im, "echo")


def basin():
    im, d = canvas()
    d.ellipse((12, 34, 84, 74), fill=(40, 54, 62, 255), outline=GOLD_D, width=3)
    d.arc((24, 42, 72, 66), 200, 340, fill=BLUE, width=3)
    d.arc((32, 48, 64, 62), 20, 160, fill=BLUE, width=3)
    d.ellipse((40, 52, 56, 60), fill=GOLD_D)
    save(im, "basin")


def boiler():
    im, d = canvas()
    d.ellipse((16, 16, 80, 80), fill=(52, 46, 42, 255), outline=GOLD_D, width=3)
    d.ellipse((30, 30, 66, 66), outline=GOLD, width=3)
    d.line((48, 48, 60, 36), fill=GOLD, width=4)
    d.ellipse((44, 44, 52, 52), fill=GOLD)
    save(im, "boiler")


def sekine():
    im, d = canvas()
    d.ellipse((30, 12, 66, 48), fill=DARK)                  # chador
    d.ellipse((36, 22, 60, 46), fill=(150, 116, 92, 255))   # face
    d.polygon([(18, 84), (30, 46), (48, 40), (66, 46), (78, 84)], fill=DARK)
    d.ellipse((42, 30, 46, 34), fill=(20, 16, 12, 255))
    d.ellipse((52, 30, 56, 34), fill=(20, 16, 12, 255))
    d.line((46, 40, 54, 40), fill=(90, 50, 44, 255), width=2)
    save(im, "sekine")


def valve():
    im, d = canvas()
    d.ellipse((14, 14, 82, 82), outline=GOLD, width=4)
    for a in range(0, 360, 45):
        import math
        x = 48 + math.cos(math.radians(a)) * 30
        y = 48 + math.sin(math.radians(a)) * 30
        d.line((48, 48, x, y), fill=GOLD, width=3)
    d.ellipse((38, 38, 58, 58), fill=GOLD_D)
    save(im, "valve")


def main():
    book("book1")
    book("book2", (86, 62, 38, 255))
    book("book3", (58, 38, 30, 255))
    book("journal", (70, 52, 30, 255), CREAM)
    photo()
    tape("tape1")
    tape("tape2")
    key()
    flashlight()
    letter("letter")
    page("doc", 5)
    page("confession", 3)
    page("clue", 4, (196, 184, 160, 255))
    echo()
    basin()
    boiler()
    sekine()
    valve()
    print("icons written:", len(list(OUT.glob("*.png"))))


if __name__ == "__main__":
    main()

"""The Restock icon: two vials, one being filled, and a plus.

Run from the addon folder: python -B .dev/make_icon.py media/Restock-Icon.tga [preview folder]
(Pillow). It writes a 64x64 32-bit TGA, as the 1.12 client reads; with a
preview folder, two enlarged PNGs to look at. The look is the family's
(ActionBars' first): a dark round backdrop, the addons' orange, the part that
matters lit."""
import sys
from PIL import Image, ImageDraw, ImageFilter

S = 256
ORANGE, ORANGE_HI, ORANGE_LO = (255, 158, 56), (255, 214, 150), (178, 110, 39)
DIM, DIM_HI, DIM_LO = (120, 92, 66), (170, 140, 110), (84, 64, 46)
BLACK = (0, 0, 0, 255)


def vial(d, g):  # Restock: two tall vials, one full, one being filled, and a "+"
    for x, lit in ((70, False), (126, True)):
        d.rounded_rectangle((x - 6, 52, x + 50, 222), radius=26, fill=BLACK)
        d.rounded_rectangle((x, 60, x + 44, 216), radius=22, fill=DIM_LO)
        top = 112 if lit else 160
        d.rounded_rectangle((x, top, x + 44, 216), radius=22, fill=ORANGE if lit else DIM)
        d.rectangle((x, top, x + 44, top + 20), fill=ORANGE if lit else DIM)
        d.rounded_rectangle((x + 8, top + 8, x + 18, 200), radius=5, fill=ORANGE_HI if lit else DIM_HI)
        d.rounded_rectangle((x - 4, 40, x + 48, 62), radius=6, fill=BLACK)
        d.rounded_rectangle((x, 44, x + 44, 58), radius=4, fill=DIM_HI)
        if lit:
            g.rounded_rectangle((x, top, x + 44, 216), radius=22, fill=(255, 158, 56, 140))
    d.rounded_rectangle((184, 64, 228, 80), radius=4, fill=BLACK)   # the "+"
    d.rounded_rectangle((198, 50, 214, 94), radius=4, fill=BLACK)
    d.rectangle((188, 68, 224, 76), fill=ORANGE_HI)
    d.rectangle((202, 54, 210, 90), fill=ORANGE_HI)


def render(draw):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(img).ellipse((6, 6, S - 6, S - 6), fill=(12, 10, 8, 235))
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw(ImageDraw.Draw(layer), ImageDraw.Draw(glow))
    out = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(10)))
    out = Image.alpha_composite(out, layer)
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).ellipse((6, 6, S - 6, S - 6), fill=255)
    out.putalpha(Image.composite(out.getchannel("A"), Image.new("L", (S, S), 0), mask))
    return out.resize((64, 64), Image.LANCZOS)


small = render(vial)
small.save(sys.argv[1])
if len(sys.argv) < 3:
    sys.exit()
from pathlib import Path
out_dir = Path(sys.argv[2])
small.resize((256, 256), Image.NEAREST).save(out_dir / "preview_big.png")
# What the minimap shows: 20x20 on a green map.
bg = Image.new("RGBA", (40, 40), (90, 110, 80, 255))
bg.alpha_composite(small.resize((20, 20), Image.LANCZOS), (10, 10))
bg.resize((160, 160), Image.NEAREST).save(out_dir / "preview_minimap.png")

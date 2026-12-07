"""Give the gift renders the ink outline of the other HUD icons and size them to 256 px.

python assets/ui/gifts/_build/outline.py     (after gifts.py in Blender)
"""

from pathlib import Path

from PIL import Image, ImageChops, ImageFilter

HERE = Path(__file__).resolve().parent
INK = (0x1B, 0x10, 0x30)  # design/figcraft/icons/make_icons.py
WIDTH = 34  # px at 1024, about the 9 px outline at 256


def grow(alpha: Image.Image, px: int) -> Image.Image:
    """Round dilation: many small steps that alternate square and plus shapes."""
    solid = alpha.point(lambda a: 255 if a > 100 else 0)
    for i in range(px):
        if i % 2:
            solid = solid.filter(ImageFilter.MaxFilter(3))
        else:
            out = solid
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                out = ImageChops.lighter(out, ImageChops.offset(solid, dx, dy))
            solid = out
    return solid


icons = []
for n in range(1, 6):
    art = Image.open(HERE / "_renders" / f"gift{n}.png").convert("RGBA")
    ink = Image.new("RGBA", art.size, INK + (0,))
    ink.putalpha(grow(art.getchannel("A"), WIDTH))
    ink.alpha_composite(art)
    icon = ink.resize((256, 256), Image.LANCZOS)
    icon.save(HERE.parent / f"gift{n}.png")
    icons.append(icon)

sheet = Image.new("RGBA", (256 * 5 + 60, 276), (0x3A, 0x3A, 0x3A, 255))
for i, icon in enumerate(icons):
    sheet.alpha_composite(icon, (10 + i * 266, 10))
sheet.save(HERE.parent / "_all.png")
print("wrote gift1-5.png and _all.png")

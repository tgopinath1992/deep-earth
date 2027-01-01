#!/usr/bin/env python3
"""Cut the original ChatGPT sheets into optimised game sprites.

Usage: python3 tools/build_art.py <folder with rig.png ores.png ...>
Run again after replacing a source image. Needs Pillow."""
import sys, json, pathlib
from PIL import Image, ImageDraw
src = pathlib.Path(sys.argv[1]); out = pathlib.Path(__file__).resolve().parent.parent / "assets"
cfg = json.loads((out.parent / "configurations/game.json").read_text())

def save(im, rel, q=88):
    p = out / rel; p.parent.mkdir(parents=True, exist_ok=True); im.save(p, **({"quality": q, "method": 6} if p.suffix == ".webp" else {"optimize": True}))

def cells(name, cols, rows, size, pad=6):
    sheet = Image.open(src / name).convert("RGBA"); w, h = sheet.width / cols, sheet.height / rows
    for r in range(rows):
        for c in range(cols):
            cell = sheet.crop((round(c*w), round(r*h), round((c+1)*w), round((r+1)*h)))
            box = cell.getchannel("A").point(lambda a: 255 if a > 24 else 0).getbbox()
            cell = cell.crop(box); k = (size - 2*pad) / max(cell.size)
            cell = cell.resize((max(1, round(cell.width*k)), max(1, round(cell.height*k))), Image.LANCZOS)
            sq = Image.new("RGBA", (size, size)); sq.alpha_composite(cell, ((size-cell.width)//2, (size-cell.height)//2))
            yield sq

for im, l in zip(cells("ores.png", 4, 2, 192), cfg["layers"]): save(im, f"ores/{l['ore']}.webp")
for im, f in zip(cells("finds.png", 4, 4, 288), cfg["finds"]): save(im, f"finds/{f['id']}.webp")
names = [m["id"] for m in cfg["machines"]] + ["dynamite", "coin", "crystal"]
for im, n in zip(cells("machines.png", 4, 2, 224), names): save(im, f"machines/{n}.webp" if n in [m["id"] for m in cfg["machines"]] else f"ui/{n}.webp")

rig = Image.open(src / "rig.png").convert("RGBA")
split = round(rig.height * 0.555)   # cabin above, drill cone below; the cone slides up behind the cabin
body = rig.crop((0, 0, rig.width, round(rig.height * 0.68)))
mask = Image.new("L", body.size, 0); d = ImageDraw.Draw(mask)
d.rectangle((0, 0, rig.width, split), fill=255)
d.rectangle((0, split, 262, body.height), fill=255); d.rectangle((762, split, rig.width, body.height), fill=255)
body = Image.composite(body, Image.new("RGBA", body.size), mask)
cone = rig.crop((265, split, 759, rig.height))
k = 0.42
save(body.resize((round(body.width*k), round(body.height*k)), Image.LANCZOS), "rig/body.webp", 92)
save(cone.resize((round(cone.width*k), round(cone.height*k)), Image.LANCZOS), "rig/cone.webp", 92)

tip = rig.crop((265, 866, 759, rig.height)); tip.thumbnail((180, 180), Image.LANCZOS)
sq = Image.new("RGBA", (192, 192)); sq.alpha_composite(tip, ((192-tip.width)//2, (192-tip.height)//2)); save(sq, "ui/drill.webp")

sheet = Image.open(src / "layers.png").convert("RGB")
for i, l in enumerate(cfg["layers"]):
    w, h = sheet.width//2, sheet.height//4; c, r = i % 2, i // 2
    top = 46 if i == 0 else 6   # skip the grass fringe on the topsoil cell
    save(sheet.crop((c*w+6, r*h+top, (c+1)*w-6, (r+1)*h-6)).resize((512, 384), Image.LANCZOS), f"layers/{l['id']}.webp", 84)
save(Image.open(src / "surface.png").convert("RGB").resize((1200, 800), Image.LANCZOS), "layers/surface.webp", 84)

icon = Image.open(src / "icon.png").convert("RGB")
save(icon.resize((512, 512), Image.LANCZOS), "brand/icon.png"); save(icon.resize((192, 192), Image.LANCZOS), "brand/icon_192.png")
fg = Image.new("RGBA", (432, 432)); ic = icon.resize((300, 300), Image.LANCZOS); fg.paste(ic, (66, 66))
bg = Image.new("RGB", (432, 432), icon.getpixel((12, 12)))
save(fg, "brand/icon_fg.png"); save(bg, "brand/icon_bg.png")
save(rig.resize((240, 360), Image.LANCZOS), "brand/splash.png")

#!/usr/bin/env python3
"""Render CarrierSwitch's app icon without external design assets."""

from __future__ import annotations

import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont


ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "CarrierSwitch" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon1024.png"
S = 2  # supersample
N = 1024 * S


def px(value: float) -> int:
    return int(round(value * S))


def rounded_mask(size: tuple[int, int], radius: int) -> Image.Image:
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size[0] - 1, size[1] - 1), radius=radius, fill=255)
    return mask


def gradient(size: tuple[int, int], stops: list[tuple[float, tuple[int, int, int]]],
             diagonal: bool = True) -> Image.Image:
    w, h = size
    y = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    t = ((x + y) / 2) if diagonal else y
    values = np.zeros((h, w, 3), dtype=np.float32)
    for i in range(len(stops) - 1):
        a, ca = stops[i]
        b, cb = stops[i + 1]
        local = np.clip((t - a) / (b - a), 0.0, 1.0)
        if i == 0:
            values[:] = ca
        blend = local[..., None] if diagonal else local[..., None].reshape(h, 1, 1)
        for c in range(3):
            values[..., c] = values[..., c] + (cb[c] - ca[c]) * blend[..., 0]
        values = np.where((t[..., None] >= a), values, values)
    arr = np.clip(values, 0, 255).astype(np.uint8)
    return Image.fromarray(arr, "RGB").convert("RGBA")


def paste_rotated(canvas: Image.Image, layer: Image.Image, center: tuple[int, int], angle: float) -> None:
    rotated = layer.rotate(angle, resample=Image.Resampling.BICUBIC, expand=True)
    x = center[0] - rotated.width // 2
    y = center[1] - rotated.height // 2
    canvas.alpha_composite(rotated, (x, y))


def draw_sim(canvas: Image.Image) -> None:
    # Fine highlight ring behind the card to lift it off the gradient.
    halo = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse((px(120), px(160), px(980), px(1020)),
                                 fill=(255, 255, 255, 20))
    halo = halo.filter(ImageFilter.GaussianBlur(px(54)))
    canvas.alpha_composite(halo)

    card_w, card_h = px(480), px(590)
    card = Image.new("RGBA", (card_w, card_h), (0, 0, 0, 0))
    mask = rounded_mask((card_w, card_h), px(78))
    # Cut the upper-right SIM-card corner.
    cut = px(128)
    ImageDraw.Draw(mask).polygon(
        [(card_w - cut, 0), (card_w, 0), (card_w, cut)],
        fill=0,
    )

    face = gradient((card_w, card_h),
                    [(0.0, (253, 254, 255)), (0.55, (248, 252, 255)), (1.0, (226, 240, 255))])
    card.paste(face, (0, 0), mask)

    # Subtle rim light along the card's left edge.
    rim = Image.new("RGBA", (card_w, card_h), (0, 0, 0, 0))
    ImageDraw.Draw(rim).rounded_rectangle((px(2), px(2), card_w - px(3), card_h - px(3)),
                                          radius=px(76), outline=(255, 255, 255, 190), width=px(3))
    rim.putalpha(Image.composite(rim.getchannel("A"), Image.new("L", rim.size, 0), mask))
    card.alpha_composite(rim)

    d = ImageDraw.Draw(card)
    # Chip with soft shadow.
    chip_box = (px(128), px(86), px(346), px(242))
    shadow = Image.new("RGBA", card.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(chip_box, radius=px(36), fill=(20, 75, 170, 60))
    shadow = shadow.filter(ImageFilter.GaussianBlur(px(14)))
    card.alpha_composite(shadow, (0, px(7)))
    chip_mask = rounded_mask((chip_box[2] - chip_box[0], chip_box[3] - chip_box[1]), px(34))
    chip_fill = gradient((chip_box[2] - chip_box[0], chip_box[3] - chip_box[1]),
                         [(0.0, (25, 108, 238)), (1.0, (0, 166, 172))])
    card.paste(chip_fill, (chip_box[0], chip_box[1]), chip_mask)

    # Contact-pad lines on the chip.
    line = (255, 255, 255, 205)
    for x in (px(188), px(250), px(312)):
        d.line((x, px(86) + px(5), x, px(242) - px(5)), fill=line, width=px(4))
    for y in (px(132), px(180)):
        d.line((px(132), y, px(342), y), fill=line, width=px(4))
    ImageDraw.Draw(card).rounded_rectangle(
        (chip_box[0] + px(4), chip_box[1] + px(4), chip_box[2] - px(4), chip_box[3] - px(4)),
        radius=px(31), outline=(255, 255, 255, 110), width=px(3))

    # Two opposed arrows: the "switch" action.
    top_y, bottom_y = px(350), px(466)
    left, right = px(94), px(386)
    blue = (19, 98, 229, 255)
    teal = (0, 157, 157, 255)
    arrow = Image.new("RGBA", card.size, (0, 0, 0, 0))
    ad = ImageDraw.Draw(arrow)
    # right-pointing arrow
    ad.line((left, top_y, right - px(22), top_y), fill=blue, width=px(46))
    ad.ellipse((left - px(23), top_y - px(23), left + px(23), top_y + px(23)), fill=blue)
    ad.polygon([(right - px(100), top_y - px(73)), (right + px(18), top_y),
                (right - px(100), top_y + px(73))], fill=blue)
    # left-pointing arrow
    ad.line((left + px(22), bottom_y, right, bottom_y), fill=teal, width=px(46))
    ad.ellipse((right - px(23), bottom_y - px(23), right + px(23), bottom_y + px(23)), fill=teal)
    ad.polygon([(left + px(100), bottom_y - px(73)), (left - px(18), bottom_y),
                (left + px(100), bottom_y + px(73))], fill=teal)
    card.alpha_composite(arrow)

    # Shadow and the tilted card.
    shadow = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    shadow_card = Image.new("RGBA", (card_w, card_h), (0, 0, 0, 0))
    shadow_card.paste((4, 22, 60, 110), (0, 0), mask)
    paste_rotated(shadow, shadow_card, (px(506), px(530 + 30)), 7)
    shadow = shadow.filter(ImageFilter.GaussianBlur(px(34)))
    canvas.alpha_composite(shadow)
    paste_rotated(canvas, card, (px(506), px(530)), 7)

    # Small SIM-1 badge.
    badge = Image.new("RGBA", (px(204), px(204)), (0, 0, 0, 0))
    bd = ImageDraw.Draw(badge)
    bd.ellipse((0, 0, px(204) - 1, px(204) - 1), fill=(8, 24, 58, 75))
    badge = badge.filter(ImageFilter.GaussianBlur(px(12)))
    canvas.alpha_composite(badge, (px(704), px(170)))

    badge = Image.new("RGBA", (px(190), px(190)), (0, 0, 0, 0))
    bd = ImageDraw.Draw(badge)
    bd.ellipse((px(4), px(4), px(186), px(186)), fill=(255, 255, 255, 255))
    bd.ellipse((px(4), px(4), px(186), px(186)), outline=(255, 204, 112, 255), width=px(10))
    font_path = "/System/Library/Fonts/SFNSRounded.ttf"
    font = ImageFont.truetype(font_path, px(124))
    bbox = bd.textbbox((0, 0), "1", font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    bd.text(((px(190) - tw) / 2 - bbox[0], (px(190) - th) / 2 - bbox[1] - px(6)),
            "1", font=font, fill=(19, 98, 229, 255))
    canvas.alpha_composite(badge, (px(708), px(148)))


def main() -> None:
    canvas = gradient((N, N), [(0.0, (20, 91, 228)), (0.46, (15, 118, 226)),
                               (0.76, (0, 164, 179)), (1.0, (0, 147, 160))])

    # Soft depth glows.
    glow = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((px(660), px(-80), px(1160), px(420)), fill=(155, 205, 255, 90))
    gd.ellipse((px(-200), px(700), px(360), px(1260)), fill=(0, 240, 222, 65))
    glow = glow.filter(ImageFilter.GaussianBlur(px(95)))
    canvas.alpha_composite(glow)

    # Subtle diagonal lines for texture.
    texture = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    td = ImageDraw.Draw(texture)
    for offset in range(-900, 1400, 78):
        td.line((px(offset), px(1024), px(offset + 600), px(0)),
                fill=(255, 255, 255, 15), width=px(2))
    canvas.alpha_composite(texture)

    draw_sim(canvas)
    icon = canvas.convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    icon.save(OUT, optimize=True)
    print(f"wrote {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Regenerate Assets/UI/aseprite_font.fnt from the PNG using Aseprite/LAF rules."""

from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PNG = ROOT / "Assets/UI/aseprite_font.png"
FNT = ROOT / "Assets/UI/aseprite_font.fnt"
RED = (255, 0, 0, 255)


class Rect:
    __slots__ = ("x", "y", "w", "h")

    def __init__(self, x: int = 0, y: int = 0, w: int = 0, h: int = 0) -> None:
        self.x, self.y, self.w, self.h = x, y, w, h

    def empty(self) -> bool:
        return self.w <= 0 or self.h <= 0


def main() -> None:
    img = Image.open(PNG).convert("RGBA")
    w, h = img.size
    key = img.getpixel((0, 0))

    def px(x: int, y: int):
        return img.getpixel((x, y))

    def find_glyph(bounds: Rect) -> tuple[bool, Rect | None]:
        while px(bounds.x, bounds.y) == key:
            bounds.x += 1
            if bounds.x >= w:
                bounds.x = 0
                bounds.y += bounds.h
                bounds.h = 1
                if bounds.y >= h:
                    return False, None
        first = px(bounds.x, bounds.y)
        bounds.w = 0
        while bounds.x + bounds.w < w and px(bounds.x + bounds.w, bounds.y) != key:
            bounds.w += 1
        bounds.h = 0
        while bounds.y + bounds.h < h and px(bounds.x, bounds.y + bounds.h) != key:
            bounds.h += 1
        glyph = None if first[:3] == RED[:3] else Rect(bounds.x, bounds.y, bounds.w, bounds.h)
        return True, glyph

    glyphs: list[Rect] = [Rect(), Rect()]
    bounds = Rect(0, 0, 1, 1)
    while True:
        ok, gb = find_glyph(bounds)
        if not ok:
            break
        glyphs.append(gb if gb is not None else Rect())
        bounds.x += bounds.w

    default_h = glyphs[2].h if len(glyphs) > 2 and not glyphs[2].empty() else 7
    lines = [
        f'info face="Aseprite" size={default_h} bold=0 italic=0 charset="" unicode=1 '
        f"stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=0,0 outline=0",
        f"common lineHeight={default_h} base={default_h} scaleW={w} scaleH={h} "
        f"pages=1 packed=0 alphaChnl=1 redChnl=0 greenChnl=0 blueChnl=0",
        'page id=0 file="aseprite_font.png"',
    ]
    for gi, gb in enumerate(glyphs):
        if gi < 2 or gb.empty():
            continue
        cp = gi - 2 + ord(" ")
        if cp > 0xFFFF:
            continue
        lines.append(
            f"char id={cp} x={gb.x} y={gb.y} width={gb.w} height={gb.h} "
            f"xoffset=0 yoffset=0 xadvance={gb.w} page=0 chnl=15"
        )
    FNT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"Wrote {FNT} ({len(lines) - 3} glyphs)")


if __name__ == "__main__":
    main()
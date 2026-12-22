"""HStream marka görsellerini tek kaynaktan üretir.

Logo geometrisi şartnamedeki viewBox 0 0 100 100 değerleriyle birebir aynıdır.
Çalıştırmak için: python tool/generate_brand.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageColor, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "brand"
FONT_BOLD = ROOT / "assets" / "fonts" / "BricolageGrotesque-ExtraBold.ttf"

BG = "#131118"
FG = "#EDEAF0"
SS = 8  # süper örnekleme çarpanı


def draw_logo(size: int, color: str = FG, bg: str | None = None, logo_height_ratio: float = 1.0) -> Image.Image:
    """Logoyu verilen yükseklikte, isteğe bağlı zeminle çizer."""
    px = int(round(size * logo_height_ratio))
    # 100 birimlik viewBox'ı px'e ölçekle; logo yüksekliği 80 birim (y=10..90).
    s = px / 80.0
    layer_px = int(round(100 * s))
    layer = Image.new("RGBA", (layer_px * SS, layer_px * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    def p(x: float, y: float) -> tuple[int, int]:
        return (int(round(x * s * SS)), int(round(y * s * SS)))

    rgb = ImageColor.getrgb(color)
    fill = (*rgb, 255)

    # Sol ve sağ dikmeler: 22 genişlik, 80 yükseklik, rx=10.
    for x in (14, 64):
        d.rounded_rectangle(
            [p(x, 10), p(x + 22, 90)],
            radius=10 * s * SS,
            fill=fill,
        )

    # Oynat üçgeni: aynı renkle dolgu + 8 birim round-join kontur.
    tri = [(33, 33), (63, 50), (33, 67)]
    d.polygon([p(*q) for q in tri], fill=fill)
    width = max(1, int(round(8 * s * SS)))
    pts = [p(*q) for q in tri] + [p(*tri[0])]
    d.line(pts, fill=fill, width=width, joint="curve")
    r = width / 2
    for q in tri:
        cx, cy = p(*q)
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill)

    layer = layer.resize((layer_px, layer_px), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0) if bg is None else (*ImageColor.getrgb(bg), 255))
    canvas.alpha_composite(layer, ((size - layer_px) // 2, (size - layer_px) // 2))
    return canvas


def write_svg(path: Path, color: str) -> None:
    path.write_text(
        f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" role="img" aria-label="HStream">
  <rect x="14" y="10" width="22" height="80" rx="10" fill="{color}"/>
  <rect x="64" y="10" width="22" height="80" rx="10" fill="{color}"/>
  <path d="M33 33L63 50L33 67Z" fill="{color}" stroke="{color}" stroke-width="8" stroke-linejoin="round"/>
</svg>
''',
        encoding="utf-8",
    )


def draw_wordmark(text: str, font_path: Path, font_size: int, color: str, tracking_em: float = -0.04) -> Image.Image:
    font = ImageFont.truetype(str(font_path), font_size)
    tracking = font_size * tracking_em
    widths = [font.getlength(ch) for ch in text]
    total = int(sum(widths) + tracking * (len(text) - 1)) + 8
    asc, desc = font.getmetrics()
    img = Image.new("RGBA", (total, asc + desc + 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    x = 0.0
    for ch, w in zip(text, widths):
        d.text((x, 0), ch, font=font, fill=(*ImageColor.getrgb(color), 255))
        x += w + tracking
    return img.crop(img.getbbox())


def make_tv_banner() -> Image.Image:
    w, h = 1280, 720
    img = Image.new("RGBA", (w, h), (*ImageColor.getrgb(BG), 255))
    logo = draw_logo(720, FG, None, logo_height_ratio=0.42)
    logo = logo.crop(logo.getbbox())
    word = draw_wordmark("HStream", FONT_BOLD, 150, FG)
    gap = 42
    group_w = logo.width + gap + word.width
    x = (w - group_w) // 2
    img.alpha_composite(logo, (x, (h - logo.height) // 2))
    img.alpha_composite(word, (x + logo.width + gap, (h - word.height) // 2))
    return img


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    write_svg(OUT / "logo.svg", FG)
    write_svg(OUT / "logo_night.svg", BG)

    # Tam ikon: #131118 zemin, ortada #EDEAF0 logo.
    icon = draw_logo(1024, FG, BG, logo_height_ratio=0.68)
    icon.convert("RGB").save(OUT / "icon.png", optimize=True)

    # Adaptive foreground: güvenli alan içinde kalacak şekilde %58 yükseklik.
    fg = draw_logo(1024, FG, None, logo_height_ratio=0.56)
    fg.save(OUT / "icon_foreground.png", optimize=True)

    # Monokrom bildirim / temalı ikon.
    mono = draw_logo(432, "#FFFFFF", None, logo_height_ratio=0.56)
    mono.save(OUT / "icon_monochrome.png", optimize=True)

    # Native splash için şeffaf logo (koyu zeminde).
    splash = draw_logo(768, FG, None, logo_height_ratio=0.56)
    splash.save(OUT / "splash_logo.png", optimize=True)

    # 512'lik kare ikon (README / mağaza tanıtımı).
    icon.resize((512, 512), Image.Resampling.LANCZOS).convert("RGB").save(OUT / "icon_512.png", optimize=True)

    banner = make_tv_banner()
    banner.convert("RGB").save(OUT / "tv_banner.png", optimize=True)

    # Açık zeminli tanıtım logosu.
    light = draw_logo(512, BG, "#F5F3F6", logo_height_ratio=0.68).convert("RGB")
    light.save(OUT / "icon_light_512.png", optimize=True)

    print("Marka görselleri üretildi:", sorted(p.name for p in OUT.glob("*.png")))


if __name__ == "__main__":
    main()

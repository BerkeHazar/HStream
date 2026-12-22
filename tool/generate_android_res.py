"""HStream Android kaynaklarını (ikonlar, TV afişi, açılış logosu) üretir.

Kaynak görseller assets/brand klasöründedir. Çalıştırmak için:
    python tool/generate_android_res.py

Başlatıcı ikonundaki ve açılış ekranındaki logo, diğer uygulamalarla aynı
ölçüde görünmesi için tuvalin ortasında daha küçük bir alana yerleştirilir.
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
BRAND = ROOT / "assets" / "brand"
RES = ROOT / "android" / "app" / "src" / "main" / "res"

# Yoğunluk çarpanları (mdpi = 1x).
DENSITIES = {
    "mdpi": 1.0,
    "hdpi": 1.5,
    "xhdpi": 2.0,
    "xxhdpi": 3.0,
    "xxxhdpi": 4.0,
}

# Markanın tuval içindeki yükseklik oranı.
FOREGROUND_RATIO = 0.40  # Uyarlanabilir ikon katmanı (108 dp tuval)
LEGACY_RATIO = 0.48  # Klasik başlatıcı ikonu (48 dp)
SPLASH_RATIO = 0.40  # Açılış logosu (768 px tuval)
ICON_BACKGROUND = (19, 17, 24, 255)  # #131118


def save_resized(src: Path, target: Path, width: int, height: int) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    img = Image.open(src).convert("RGBA")
    img = img.resize((width, height), Image.Resampling.LANCZOS)
    img.save(target, optimize=True)


def _mark_layer(src: Path, canvas_size: int, content_ratio: float) -> Image.Image:
    """Kaynağı saydam sınırlarına kırpar ve tuvalin ortasına küçülterek koyar."""
    img = Image.open(src).convert("RGBA")
    bbox = img.split()[3].getbbox()
    if bbox is not None:
        img = img.crop(bbox)
    target_h = max(1, int(round(canvas_size * content_ratio)))
    scale = target_h / img.height
    target_w = max(1, int(round(img.width * scale)))
    resized = img.resize((target_w, target_h), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    canvas.alpha_composite(
        resized,
        ((canvas_size - target_w) // 2, (canvas_size - target_h) // 2),
    )
    return canvas


def _legacy_icon(src: Path, size: int) -> Image.Image:
    """Koyu zeminli klasik başlatıcı ikonu; marka ortada ve daha küçük."""
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(canvas)
    radius = int(round(size * 0.22))
    draw.rounded_rectangle(
        (0, 0, size - 1, size - 1), radius=radius, fill=ICON_BACKGROUND
    )
    mark = _mark_layer(src, size, LEGACY_RATIO)
    canvas.alpha_composite(mark)
    return canvas


def main() -> None:
    icon = BRAND / "icon.png"
    foreground = BRAND / "icon_foreground.png"
    monochrome = BRAND / "icon_monochrome.png"
    banner = BRAND / "tv_banner.png"
    splash = BRAND / "splash_logo.png"

    for name, scale in DENSITIES.items():
        density_dir = RES / f"mipmap-{name}"
        density_dir.mkdir(parents=True, exist_ok=True)

        # Klasik başlatıcı ikonu (48 dp).
        size = int(round(48 * scale))
        _legacy_icon(foreground, size).save(
            density_dir / "ic_launcher.png", optimize=True
        )
        # Uyarlanabilir ikon katmanları (108 dp) — logo küçültülmüş ortalanır.
        layer = int(round(108 * scale))
        _mark_layer(foreground, layer, FOREGROUND_RATIO).save(
            density_dir / "ic_launcher_foreground.png", optimize=True
        )
        _mark_layer(monochrome, layer, FOREGROUND_RATIO).save(
            density_dir / "ic_launcher_monochrome.png", optimize=True
        )
        # Android TV afişi (16:9).
        save_resized(
            banner,
            RES / f"drawable-{name}" / "tv_banner.png",
            int(round(320 * scale)),
            int(round(180 * scale)),
        )

    # Uyarlanabilir ikon tanımı (API 26+).
    anydpi = RES / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background" />\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
        '    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />\n'
        "</adaptive-icon>\n",
        encoding="utf-8",
    )

    # Açılış logosu (yoğunluktan bağımsız tek PNG, küçültülmüş marka).
    nodpi = RES / "drawable-nodpi"
    nodpi.mkdir(parents=True, exist_ok=True)
    _mark_layer(splash, 768, SPLASH_RATIO).save(
        nodpi / "splash_logo.png", optimize=True
    )

    print("Android kaynakları üretildi.")


if __name__ == "__main__":
    main()

"""Printable ArUco markers for the CDTP robot (docs/cdtp-isaretciler.pdf).

DICT_4X4_50, printed at true size on A4 (300 dpi): robot cube faces
0 (front), 3 (right), 4 (back), 5 (left) at 10 cm, station 1 at 10 cm,
medicine box 2 at 6 cm. Each with a 1 cm white margin and a dashed cut
line. Run: python tools/markers/make_pdf.py
"""

from pathlib import Path

import cv2
from PIL import Image, ImageDraw, ImageFont

DPI = 300
PX_PER_CM = DPI / 2.54
A4 = (round(21.0 * PX_PER_CM), round(29.7 * PX_PER_CM))
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
FONT_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
OUT = Path(__file__).resolve().parents[2] / "docs" / "cdtp-isaretciler.pdf"

MARKERS = [  # (id, side cm, title, note)
    (0, 10, "ID 0 · Robot ÖN yüz", "Robotun ileri gittiği yüz"),
    (3, 10, "ID 3 · Robot SAĞ yüz", "Robotun sağ yanı (robot ileri bakarken)"),
    (4, 10, "ID 4 · Robot ARKA yüz", "Ön yüzün tam karşısı"),
    (5, 10, "ID 5 · Robot SOL yüz", "Robotun sol yanı (robot ileri bakarken)"),
    (1, 10, "ID 1 · Şarj istasyonu", "İstasyonun kameraya bakan yüzü"),
    (2, 6, "ID 2 · İlaç kutusu", "Kutunun kameraya bakan yüzü"),
]

DICT = cv2.aruco.getPredefinedDictionary(cv2.aruco.DICT_4X4_50)


def cm(v: float) -> int:
    return round(v * PX_PER_CM)


def marker_image(marker_id: int, side_cm: float) -> Image.Image:
    side = cm(side_cm)
    cells = cv2.aruco.generateImageMarker(DICT, marker_id, 6)  # 6×6 cells
    return Image.fromarray(cells).resize((side, side), Image.NEAREST)


def dashed_rect(d: ImageDraw.ImageDraw, box, dash=cm(0.3)):
    x0, y0, x1, y1 = box
    for x in range(x0, x1, dash * 2):
        d.line([(x, y0), (min(x + dash, x1), y0)], fill=140, width=3)
        d.line([(x, y1), (min(x + dash, x1), y1)], fill=140, width=3)
    for y in range(y0, y1, dash * 2):
        d.line([(x0, y), (x0, min(y + dash, y1))], fill=140, width=3)
        d.line([(x1, y), (x1, min(y + dash, y1))], fill=140, width=3)


def page(items) -> Image.Image:
    img = Image.new("L", A4, 255)
    d = ImageDraw.Draw(img)
    title = ImageFont.truetype(FONT_BOLD, 40)
    small = ImageFont.truetype(FONT, 30)
    y = cm(1.5)
    for marker_id, side_cm, name, note in items:
        m = marker_image(marker_id, side_cm)
        x = (A4[0] - m.width) // 2
        d.text((x - cm(1), y), name, font=title, fill=0)
        d.text((x - cm(1), y + 52), note, font=small, fill=80)
        top = y + cm(1.8)
        img.paste(m, (x, top))
        d.text((x + m.width + cm(1.2), top), "↑ ÜST", font=small, fill=0)
        dashed_rect(d, (x - cm(1), top - cm(1), x + m.width + cm(1), top + m.height + cm(1)))
        d.text((x + m.width + cm(1.2), top + 50), f"{side_cm:g} cm", font=small, fill=80)
        y = top + m.height + cm(2.0)
    footer = ImageFont.truetype(FONT, 26)
    d.text((cm(1.5), A4[1] - cm(1.5)),
           "CDTP · ArUco DICT_4X4_50 · %100 ölçekle yazdırın (sayfaya sığdır kapalı), mat kâğıt.",
           font=footer, fill=100)
    d.text((cm(1.5), A4[1] - cm(1.0)),
           "Siyah karenin kenarını cetvelle ölçüp uygulamada Kalibrasyon'a girin. Kesik çizgiden kesin.",
           font=footer, fill=100)
    return img


def main() -> None:
    pages = [page(MARKERS[0:2]), page(MARKERS[2:4]), page(MARKERS[4:6])]
    pages[0].save(OUT, save_all=True, append_images=pages[1:], resolution=DPI)
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()

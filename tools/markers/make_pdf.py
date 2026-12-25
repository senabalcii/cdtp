"""Printable ArUco markers for the CDTP robot (docs/cdtp-isaretciler.pdf).

DICT_4X4_50, printed at true size on A4 (300 dpi). Every marker is 6 cm
(Sena, 25.12.2026): robot cube faces 0 (front), 3 (right), 4 (back),
5 (left), station 1, medicine box 2. Each with a 1 cm white margin and a
dashed cut line, two columns per page. Run: python tools/markers/make_pdf.py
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
    (0, 6, "ID 0 · Robot ÖN yüz", "Robotun ileri gittiği yüz"),
    (3, 6, "ID 3 · Robot SAĞ yüz", "Robot ileri bakarken sağı"),
    (4, 6, "ID 4 · Robot ARKA yüz", "Ön yüzün tam karşısı"),
    (5, 6, "ID 5 · Robot SOL yüz", "Robot ileri bakarken solu"),
    (1, 6, "ID 1 · Şarj istasyonu", "Kameraya bakan yüz"),
    (2, 6, "ID 2 · İlaç kutusu", "Kameraya bakan yüz"),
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


def page(items, heading: str) -> Image.Image:
    img = Image.new("L", A4, 255)
    d = ImageDraw.Draw(img)
    head = ImageFont.truetype(FONT_BOLD, 46)
    title = ImageFont.truetype(FONT_BOLD, 36)
    small = ImageFont.truetype(FONT, 28)
    d.text((cm(1.5), cm(1.2)), heading, font=head, fill=0)
    col_w = (A4[0] - cm(3)) // 2
    for i, (marker_id, side_cm, name, note) in enumerate(items):
        col, row = i % 2, i // 2
        cx = cm(1.5) + col * col_w + col_w // 2  # column centre
        y = cm(3.0) + row * cm(12.0)
        m = marker_image(marker_id, side_cm)
        x = cx - m.width // 2
        box = (x - cm(1), y + cm(1.6), x + m.width + cm(1), y + cm(1.6) + m.height + cm(2))
        d.text((box[0], y), name, font=title, fill=0)
        d.text((box[0], y + 48), note, font=small, fill=80)
        top = box[1] + cm(1)
        img.paste(m, (x, top))
        d.text((cx, box[1] + cm(0.5)), "↑ ÜST", font=small, fill=0, anchor="mm")
        d.text((cx, top + m.height + cm(0.5)), f"{side_cm:g} cm", font=small, fill=80, anchor="mm")
        dashed_rect(d, box)
    footer = ImageFont.truetype(FONT, 26)
    d.text((cm(1.5), A4[1] - cm(2.0)),
           "CDTP · ArUco DICT_4X4_50 · %100 ölçekle yazdırın (sayfaya sığdır kapalı), mat kâğıt.",
           font=footer, fill=100)
    d.text((cm(1.5), A4[1] - cm(1.4)),
           "Siyah karenin kenarı 6 cm olmalı; cetvelle ölçüp Kalibrasyon'a girin. Kesik çizgiden kesin.",
           font=footer, fill=100)
    return img


def main() -> None:
    pages = [page(MARKERS[0:4], "Robot (küp): dört yüz"),
             page(MARKERS[4:6], "Şarj istasyonu ve ilaç kutusu")]
    pages[0].save(OUT, save_all=True, append_images=pages[1:], resolution=DPI)
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()

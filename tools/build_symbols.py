"""Rebuild the six monochrome button glyphs with python3 and fontTools."""
from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib.tables._g_l_y_f import Glyph

# One square is 1/16 em. All shapes are independent of platform fonts.
SYMBOLS = {
    "⚙": (
        ".....###.....",
        ".....###.....",
        "..##.###.##..",
        "..#########..",
        "...##...##...",
        "####..#..####",
        "####.###.####",
        "####..#..####",
        "...##...##...",
        "..#########..",
        "..##.###.##..",
        ".....###.....",
        ".....###.....",
    ),
    "☀": (
        "......#......",
        "..#...#...#..",
        "...#.....#...",
        ".....###.....",
        "....#####....",
        "...#######...",
        "##.#######.##",
        "...#######...",
        "....#####....",
        ".....###.....",
        "...#.....#...",
        "..#...#...#..",
        "......#......",
    ),
    "◎": (
        "....#####....",
        "..#########..",
        ".###.....###.",
        ".##..###..##.",
        "##..#####..##",
        "##.##...##.##",
        "##.##...##.##",
        "##.##...##.##",
        "##..#####..##",
        ".##..###..##.",
        ".###.....###.",
        "..#########..",
        "....#####....",
    ),
    "ϟ": (
        "......###", ".....###.", "....###..", "...###...", "..###....",
        ".########", "########.", "....###..", "...###...", "..###....",
        ".###.....", "###......", "##.......",
    ),
    "◆": (
        "....#....", "...###...", "..#####..", ".#######.", "#########",
        ".#######.", "..#####..", "...###...", "....#....",
    ),
    "✓": (
        ".........##", "........###", ".......###.", "......###..", "#....###...",
        "##..###....", ".#####.....", "..###......", "...#.......",
    ),
}


def outline(rows: tuple[str, ...]) -> Glyph:
    pen = TTGlyphPen(None)
    for row, pixels in enumerate(rows):
        assert len(pixels) == len(rows[0])
        y = (len(rows) // 2 + 5 - row) * 64
        start = None
        for col, value in enumerate(pixels + "."):
            if value == "#" and start is None:
                start = (col + 1) * 64
            if value == "." and start is not None:
                end = (col + 1) * 64
                pen.moveTo((start, y))
                pen.lineTo((start, y + 64))
                pen.lineTo((end, y + 64))
                pen.lineTo((end, y))
                pen.closePath()
                start = None
    return pen.glyph()


def build() -> None:
    font = FontBuilder(1024, isTTF=True)
    names = {ord(c): f"uni{ord(c):04X}" for c in SYMBOLS}
    font.setupGlyphOrder([".notdef", *names.values()])
    font.setupCharacterMap(names)
    glyphs = {names[ord(c)]: outline(rows) for c, rows in SYMBOLS.items()}
    font.setupGlyf({".notdef": outline(()), **glyphs})
    widths = {names[ord(c)]: (64 * (len(rows[0]) + 2), 64) for c, rows in SYMBOLS.items()}
    font.setupHorizontalMetrics({".notdef": (512, 0), **widths})
    font.setupHorizontalHeader(ascent=832, descent=-192)
    font.setupNameTable({"familyName": "House Symbols", "styleName": "Regular"})
    font.setupOS2(sTypoAscender=832, sTypoDescender=-192, usWinAscent=832, usWinDescent=192)
    font.setupPost()
    font.font.recalcTimestamp = False
    font.font["head"].created = font.font["head"].modified = 3800000000
    font.save(Path(__file__).resolve().parents[1] / "ui/theme/house_symbols.ttf")


if __name__ == "__main__":
    build()

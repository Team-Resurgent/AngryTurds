"""Makes media/angryturds/shared/letters.as: the game's own bubble lettering, drawn as thick round strokes.

Each glyph is strokes through points on a grid 10 high (0 the top, 10 the baseline), y downward. A point marked round
gets a round cap or corner; the points along a curve don't need one. Run it again after changing a glyph:

    py -3 tools/make_letters.py
"""
import math
import os

STROKE = 2.7      # how thick, in grid units; the game draws it about this, and wider for the outline


def arc(cx, cy, rx, ry, a0, a1, n=None):
    """Points along an ellipse from one angle to another, in degrees, 0 to the right and 90 down."""
    n = n or max(6, int(abs(a1 - a0) / 12))
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n)), False)
            for i in range(n + 1)]


def P(*points):
    """Corners: each a round point."""
    return [(x, y, True) for x, y in points]


def S(*parts):
    """A stroke from parts: lists of points, joined in order."""
    out = []
    for part in parts:
        for p in part:
            if out and abs(out[-1][0] - p[0]) < 1e-3 and abs(out[-1][1] - p[1]) < 1e-3:
                out[-1] = (p[0], p[1], out[-1][2] or p[2])
                continue
            out.append(p)
    # Ends are always round.
    out[0] = (out[0][0], out[0][1], True)
    out[-1] = (out[-1][0], out[-1][1], True)
    return out


def dot(x, y):
    return [(x, y, True)]


G = {
    'A': [S(P((0.4, 10), (3.3, 0), (6.2, 10))), S(P((1.6, 6.6), (5.0, 6.6)))],
    'B': [S(P((0.9, 5), (0.9, 0), (3.5, 0)), arc(3.5, 2.5, 2.4, 2.5, -90, 90), P((3.5, 5), (0.9, 5), (0.9, 10), (3.8, 10))),
          S(P((3.8, 10)), arc(3.8, 7.5, 2.5, 2.5, 90, -90), P((3.8, 5), (2, 5)))],
    'C': [S(arc(3.6, 5, 3.0, 5, -48, -312))],
    'D': [S(P((0.9, 10), (0.9, 0), (2.6, 0)), arc(2.6, 5, 3.4, 5, -90, 90), P((2.6, 10), (0.9, 10)))],
    'E': [S(P((5.3, 0), (0.9, 0), (0.9, 10), (5.3, 10))), S(P((0.9, 5), (4.3, 5)))],
    'F': [S(P((5.3, 0), (0.9, 0), (0.9, 10))), S(P((0.9, 5), (4.3, 5)))],
    'G': [S(arc(3.6, 5, 3.0, 5, -45, -360), P((6.6, 5), (4.0, 5)))],
    'H': [S(P((0.9, 0), (0.9, 10))), S(P((5.7, 0), (5.7, 10))), S(P((0.9, 5), (5.7, 5)))],
    'I': [S(P((1.0, 0), (1.0, 10)))],
    'J': [S(P((4.9, 0), (4.9, 7.0)), arc(2.9, 7.0, 2.0, 3.0, 0, 180))],
    'K': [S(P((0.9, 0), (0.9, 10))), S(P((5.5, 0), (0.9, 6.2))), S(P((2.5, 4.3), (5.7, 10)))],
    'L': [S(P((0.9, 0), (0.9, 10), (5.1, 10)))],
    'M': [S(P((0.9, 10), (0.9, 0), (3.7, 6.2), (6.5, 0), (6.5, 10)))],
    'N': [S(P((0.9, 10), (0.9, 0), (5.7, 10), (5.7, 0)))],
    'O': [S(arc(3.6, 5, 3.0, 5, -90, 270, 36))],
    'P': [S(P((0.9, 10), (0.9, 0), (3.4, 0)), arc(3.4, 2.8, 2.6, 2.8, -90, 90), P((3.4, 5.6), (0.9, 5.6)))],
    'Q': [S(arc(3.6, 5, 3.0, 5, -90, 270, 36)), S(P((3.9, 7.0), (6.7, 10.4)))],
    'R': [S(P((0.9, 10), (0.9, 0), (3.4, 0)), arc(3.4, 2.8, 2.6, 2.8, -90, 90), P((3.4, 5.6), (0.9, 5.6))), S(P((3.0, 5.6), (5.8, 10)))],
    'S': [S(arc(3.2, 2.6, 2.5, 2.6, -25, -270), arc(3.2, 7.5, 2.7, 2.5, -90, 155))],
    'T': [S(P((0.2, 0), (6.2, 0))), S(P((3.2, 0), (3.2, 10)))],
    'U': [S(P((0.9, 0), (0.9, 6.8)), arc(3.3, 6.8, 2.4, 3.2, 180, 0), P((5.7, 6.8), (5.7, 0)))],
    'V': [S(P((0.3, 0), (3.2, 10), (6.1, 0)))],
    'W': [S(P((0.3, 0), (2.0, 10), (4.0, 3.2), (6.0, 10), (7.7, 0)))],
    'X': [S(P((0.5, 0), (5.9, 10))), S(P((5.9, 0), (0.5, 10)))],
    'Y': [S(P((0.3, 0), (3.2, 5.0))), S(P((6.1, 0), (3.2, 5.0), (3.2, 10)))],
    'Z': [S(P((0.6, 0), (5.6, 0), (0.6, 10), (5.8, 10)))],
    '0': [S(arc(3.1, 5, 2.6, 5, -90, 270, 36))],
    '1': [S(P((0.9, 2.0), (2.8, 0), (2.8, 10)))],
    '2': [S(arc(3.0, 3.0, 2.5, 3.0, -165, 25), P((0.6, 10), (5.6, 10)))],
    '3': [S(arc(2.9, 2.6, 2.4, 2.6, -160, 90), P((2.9, 5.2), (2.2, 5.2))), S(P((2.9, 5.0)), arc(2.9, 7.5, 2.7, 2.5, -90, 160))],
    '4': [S(P((4.2, 10), (4.2, 0), (0.4, 7.0), (6.0, 7.0)))],
    '5': [S(P((5.4, 0), (1.2, 0), (1.0, 4.9)), arc(3.1, 7.1, 2.7, 2.9, -140, 150))],
    '6': [S(P((4.9, 0.3), (1.2, 5.6))), S(arc(3.2, 7.0, 2.6, 3.0, -90, 270, 30))],
    '7': [S(P((0.5, 0), (5.8, 0), (2.4, 10)))],
    '8': [S(arc(3.1, 2.5, 2.2, 2.5, -90, 270, 26)), S(arc(3.1, 7.4, 2.7, 2.6, -90, 270, 28))],
    '9': [S(arc(3.0, 3.0, 2.6, 3.0, -90, 270, 30)), S(P((5.5, 3.6), (1.9, 10)))],
    '!': [S(P((1.0, 0), (1.0, 6.4))), dot(1.0, 9.6)],
    '?': [S(arc(3.0, 2.8, 2.6, 2.8, -165, 60), P((3.0, 5.6), (3.0, 6.4))), dot(3.0, 9.6)],
    '.': [dot(1.0, 9.6)],
    ',': [S(P((1.3, 9.2), (0.6, 11.2)))],
    ':': [dot(1.0, 3.8), dot(1.0, 9.6)],
    '-': [S(P((0.6, 5.5), (4.0, 5.5)))],
    "'": [S(P((1.0, 0), (0.9, 2.6)))],
    '+': [S(P((0.5, 5.2), (5.1, 5.2))), S(P((2.8, 2.9), (2.8, 7.5)))],
    'x': [S(P((0.6, 4.2), (4.4, 9.2))), S(P((4.4, 4.2), (0.6, 9.2)))],
    '/': [S(P((4.6, 0), (0.5, 10)))],
    '&': [S(P((6.0, 10), (1.8, 4.4)), arc(2.9, 2.3, 1.8, 2.2, 135, -150), P((4.0, 4.5), (1.5, 6.3)), arc(2.9, 7.7, 2.2, 2.3, -150, 35),
            P((5.9, 6.0)))],
}


def number(v):
    s = ('%.2f' % v).rstrip('0').rstrip('.')
    return '0' if s in ('-0', '') else s


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    lines = []
    for ch, strokes in G.items():
        right = max(p[0] for s in strokes for p in s)
        width = right + STROKE * 0.5 + 0.9
        parts = []
        for s in strokes:
            parts.append(' '.join(number(x) + ',' + number(y) + ('*' if r else '') for x, y, r in s))
        code = ch.replace('\\', '\\\\').replace('"', '\\"')
        lines.append('        "%s=%s:%s"' % (code, number(width), '|'.join(parts)))
    text = """// Made by tools/make_letters.py: don't change it here.
//
// The game's bubble lettering: each glyph is strokes through points on a grid 10 high, y down; * marks a round point.

namespace Letters
{
    const float Stroke = %s;
    const array<string> Glyphs = {
%s
    };
}
""" % (number(STROKE), ',\n'.join(lines))
    with open(os.path.join(root, 'media', 'angryturds', 'shared', 'letters.as'), 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    print('%d glyphs' % len(G))


if __name__ == '__main__':
    main()

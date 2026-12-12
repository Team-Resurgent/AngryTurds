"""Writes every level of Angry Turds: media/angryturds/shared/levels/world1.json to world6.json.

    py -3 tools/make_levels.py

Each world has 17: fifteen levels, the boss (16th) and the bonus (17th), as LEVELS.md lists them. A level is its name,
its turds in the order they're loaded, how far right it goes, its pieces, and anything special: gravity, darkness,
wind, rats, a bear, rising water. A piece is [kind, x, y, ...]: x is its middle across, y how high its bottom is above
the floor (the floor is at 640 on the screen, the sling at x 330). main/main.as, piece(), says what each kind takes.
"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'media', 'angryturds', 'shared', 'levels')


class Level:
    def __init__(self, name, turds, right=1500, **extra):
        self.d = {'name': name, 'turds': turds, 'right': right, 'pieces': []}
        self.d.update(extra)

    def add(self, *piece):
        self.d['pieces'].append(list(piece))
        return self

    # Building blocks, each returning the height of its top.
    def roll(self, x, y): self.add('roll', x, y); return y + 56
    def plank(self, x, y, w=190): self.add('plank', x, y, w); return y + 14
    def post(self, x, y, h=110): self.add('post', x, y, h); return y + h
    def block(self, x, y, w, h, stuff, turn=None):
        self.add(*(['block', x, y, w, h, stuff] + ([turn] if turn is not None else []))); return y + h
    def foe(self, kind, x, y): self.add(kind, x, y); return self
    def scrub(self, x, y): return self.foe('scrubbie', x, y)

    def frame(self, x, y, w=190, h=110, stuff='card', top=None, inside=None):
        """Two posts and a beam across: a room of a fort, something inside it if asked. Returns the top."""
        thick = 14 if stuff == 'card' else 18
        half = w / 2 - thick / 2
        if stuff == 'card':
            self.post(x - half, y, h); self.post(x + half, y, h); self.plank(x, y + h, w)
        else:
            self.block(x - half, y, thick, h, stuff); self.block(x + half, y, thick, h, stuff)
            self.block(x, y + h, w, top or 16, stuff)
        if inside: self.foe(inside, x, y)
        return y + h + (14 if stuff == 'card' else (top or 16))

    def tower(self, x, y, floors, w=170, h=110, stuff='card', who='scrubbie', last=True):
        for f in range(floors):
            y = self.frame(x, y, w, h, stuff, inside=who if (who and (f < floors - 1 or last)) else None)
        return y

    def rolls(self, x, y, n, gap=50):
        """A row of rolls, standing, centred on x."""
        for i in range(n): self.roll(x + (i - (n - 1) / 2) * gap, y)
        return y + 56

    def pyramid(self, x, y, base, who='scrubbie'):
        """Rolls in rows, each with a plank on it, narrower going up; a Scrubbie on top."""
        while base > 0:
            self.rolls(x, y, base, 52)
            y += 56
            if base > 1:
                self.plank(x, y, base * 52 + 10); y += 14
            base -= 1
        if who: self.foe(who, x, y)
        return y

    def golden(self, x, y): self.d['golden'] = [x, y]; return self

    def out(self): return self.d


def bb(n): return ['bigbrown'] * n


# ---------------------------------------------------------------------------------------------- World 1: Bathroom

def world1():
    L = []
    l = Level('First Movement', bb(3), 1450)
    l.roll(1100, 0); l.roll(1160, 0); l.roll(1220, 0); l.plank(1160, 56, 190)
    l.roll(1130, 70); l.roll(1190, 70); l.plank(1160, 126, 130)
    l.scrub(1160, 140); l.scrub(1320, 0); l.golden(1400, 330)
    L.append(l)

    l = Level('Roll Call', bb(3), 1600)
    for i in range(4): l.roll(1150, i * 56); l.roll(1300, i * 56)
    l.plank(1225, 224, 210); l.scrub(1225, 238); l.scrub(1225, 0)
    l.roll(1400, 0); l.scrub(1460, 0); l.golden(1540, 420)
    L.append(l)

    l = Level('Tissue Issue', bb(3), 1580)
    l.tower(1190, 0, 3, 190, 110)
    l.roll(1190, 372); l.post(1390, 0); l.plank(1430, 110, 110); l.scrub(1430, 0)
    l.golden(1190, 520)
    L.append(l)

    l = Level('Nuggets of Wisdom', ['nuggets', 'nuggets', 'bigbrown'], 1700)
    l.add('shelf', 1150, 250, 170); l.add('shelf', 1380, 360, 170); l.add('shelf', 1560, 190, 150)
    l.scrub(1120, 266); l.roll(1190, 266); l.scrub(1410, 376); l.roll(1340, 376)
    l.scrub(1560, 206); l.roll(1260, 0); l.roll(1260, 56); l.scrub(1320, 0); l.scrub(1500, 0)
    l.golden(1640, 480)
    L.append(l)

    l = Level('Slippery When Wet', bb(2) + ['nuggets'], 1750)
    # A soap bridge over the bath; the Bleach Boy stands at its end.
    l.add('water', 90, 1320, 1700)
    l.block(1340, 0, 30, 90, 'porcelain'); l.block(1680, 0, 30, 90, 'porcelain')
    for i in range(6): l.add('soap', 1395 + i * 54, 90)
    l.scrub(1450, 114); l.scrub(1620, 114); l.foe('bleach', 1180, 0)
    l.rolls(1180, 72, 1); l.golden(1510, 30)
    L.append(l)

    l = Level('The Medicine Cabinet', ['nuggets'] * 3, 1650)
    # A mirrored cabinet on the wall: shelves of glass with Scrubbies on them, a door of glass in front.
    l.add('wall', 1300, 120, 300, 16, 'shelf')
    l.add('wall', 1160, 136, 16, 300, 'shelf'); l.add('wall', 1440, 136, 16, 300, 'shelf')
    l.add('wall', 1300, 436, 300, 16, 'shelf')
    l.block(1300, 230, 260, 10, 'glass'); l.block(1300, 340, 260, 10, 'glass')
    l.scrub(1240, 136); l.scrub(1360, 240); l.scrub(1240, 350); l.add('bottle', 1360, 136)
    l.add('bottle', 1230, 240); l.add('bottle', 1380, 350)
    l.scrub(1550, 0); l.add('pane', 1500, 0, 120)
    l.golden(1300, 470)
    L.append(l)

    l = Level('Bath Time', ['bigbrown', 'nuggets', 'bigbrown'], 1800)
    l.add('water', 100, 1150, 1700)
    l.block(1130, 0, 30, 110, 'porcelain'); l.block(1720, 0, 30, 110, 'porcelain')
    for x in (1260, 1420, 1580):
        l.add('duck', x, 100)
    l.foe('bleach', 1300, 150); l.scrub(1430, 140); l.foe('bleach', 1560, 150); l.scrub(1650, 0)
    l.scrub(1180, 0)
    l.golden(1760, 300)
    L.append(l)

    l = Level('Skid Row', ['skidmark'] * 3, 1900)
    for i in range(14): l.add('soap', 980 + i * 60, 0)
    l.scrub(1150, 24); l.scrub(1390, 24); l.scrub(1630, 24); l.scrub(1820, 0)
    l.frame(1500, 24, 120, 90); l.golden(1880, 30)
    L.append(l)

    l = Level('Brush With Death', ['skidmark', 'nuggets', 'bigbrown'], 1700)
    # A tower of glass shelves above the basin.
    l.block(1280, 0, 120, 140, 'porcelain')
    y = 140
    for f in range(4):
        l.block(1230, y, 10, 90, 'glass'); l.block(1330, y, 10, 90, 'glass')
        l.block(1280, y + 90, 140, 10, 'glass')
        if f % 2 == 0: l.scrub(1280, y)
        else: l.add('bottle', 1280, y)
        y += 100
    l.scrub(1280, y); l.scrub(1500, 0); l.rolls(1500, 0, 0)
    l.golden(1600, 360)
    L.append(l)

    l = Level('Sponge Bob-bing', bb(2) + ['skidmark'], 1700)
    # A wall of sponges bounces shots back: go over.
    for i in range(4): l.add('sponge', 1080, i * 46, 50, 46)
    for i in range(4): l.add('sponge', 1130, i * 46, 50, 46)
    l.frame(1350, 0, 170); l.scrub(1350, 0); l.scrub(1350, 124)
    l.foe('bleach', 1540, 0); l.scrub(1620, 0)
    l.golden(1105, 260)
    L.append(l)

    l = Level('Hanging By A Thread', ['nuggets', 'skidmark', 'bigbrown'], 1750)
    # The shower rail across the top, two Soap-on-a-Ropes swinging from it.
    l.add('wall', 1350, 520, 700, 12, 'metal')
    l.add('hang', 1150, 520, 150, 'soaprope'); l.add('hang', 1450, 520, 200, 'soaprope')
    l.frame(1300, 0, 190); l.scrub(1300, 0); l.scrub(1300, 124)
    l.rolls(1550, 0, 2); l.scrub(1650, 0)
    l.golden(1700, 470)
    L.append(l)

    l = Level('Fizz Buzz', bb(2), 1800)
    # Four bath bombs in a row: set off one and they go off one after another.
    l.block(1200, 0, 460, 30, 'porcelain')
    for i in range(4): l.add('bomb', 1020 + i * 120, 30)
    l.scrub(1080, 30); l.scrub(1200, 30); l.scrub(1320, 30)
    l.frame(1600, 0, 170); l.scrub(1600, 0); l.scrub(1600, 124); l.scrub(1720, 0)
    l.golden(1200, 330)
    L.append(l)

    l = Level('Porcelain Throne', ['bigbrown', 'skidmark', 'nuggets', 'nuggets'], 1800)
    # A tiled tower round a toilet.
    l.tower(1350, 0, 2, 220, 120, 'porcelain', who='scrubbie')
    l.foe('bleach', 1350, 280); l.block(1350, 280, 60, 20, 'porcelain', None)
    l.tower(1600, 0, 1, 170, 110, 'porcelain', who='bleach')
    l.scrub(1720, 0); l.rolls(1120, 0, 3)
    l.golden(1600, 300)
    L.append(l)

    l = Level('The Shower Curtain Call', ['skidmark', 'nuggets', 'bigbrown', 'skidmark'], 1850)
    # The curtain, a hinged wall that swings, hides a bit of everything.
    l.add('wall', 1250, 500, 500, 12, 'metal')
    l.add('hinge', 1100, 100, 16, 380, 'cloth', 1100, 500, -80, 80)
    l.add('water', 60, 1150, 1700)
    l.block(1150, 0, 24, 80, 'porcelain'); l.block(1700, 0, 24, 80, 'porcelain')
    l.add('duck', 1300, 80); l.scrub(1300, 120)
    l.foe('bleach', 1450, 0); l.add('bomb', 1520, 0); l.scrub(1600, 80)
    for i in range(3): l.add('soap', 1460 + i * 54, 72)
    l.scrub(1790, 0); l.foe('bleach', 1250, 0)
    l.golden(1250, 450)
    L.append(l)

    l = Level('Plunge Into Chaos', bb(2) + ['nuggets', 'skidmark'], 1800)
    l.foe('sergeant', 1450, 0)
    l.frame(1450, 0, 220, 150); l.rolls(1450, 164, 2); l.plank(1450, 220, 140)
    l.scrub(1450, 234); l.scrub(1250, 0); l.scrub(1680, 0); l.rolls(1680, 44, 0)
    l.golden(1750, 380)
    L.append(l)

    # The boss: Captain Cistern on his stilts, his float valve hanging on a rope; three hits and he floods his fort.
    l = Level('Captain Cistern', ['bigbrown'] * 3 + ['nuggets'] * 2 + ['skidmark'] * 2, 1900)
    l.foe('cistern', 1650, 40)
    l.add('valve', 1460, 330, 160)
    l.frame(1250, 0, 190); l.scrub(1250, 0); l.scrub(1250, 124)
    l.frame(1450, 0, 150); l.scrub(1450, 0); l.scrub(1820, 0)
    L.append(l)

    # The bonus: one Golden Turd, twenty Scrubbies, a fort to turn to gold.
    l = Level('The Golden Throne Room', ['golden'], 1900)
    for i in range(5):
        l.tower(1050 + i * 180, 0, 2 + i % 2, 160, 100)
    for i in range(5): l.scrub(1060 + i * 180, 400 if i % 2 else 300)
    l.rolls(1450, 0, 0)
    L.append(l)
    return L


def main():
    os.makedirs(OUT, exist_ok=True)
    import levels_more
    worlds = {1: world1, 2: levels_more.world2, 3: levels_more.world3, 4: levels_more.world4, 5: levels_more.world5,
              6: levels_more.world6}
    for w, make in sorted(worlds.items()):
        levels = [l.out() for l in make()]
        path = os.path.join(OUT, 'world%d.json' % w)
        with open(path, 'w', newline='\n') as f:
            json.dump({'levels': levels}, f, indent=None, separators=(',', ':'))
            f.write('\n')
        print('world %d: %d levels' % (w, len(levels)))


if __name__ == '__main__':
    main()

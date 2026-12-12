"""Worlds 2 to 6 of Angry Turds, for make_levels.py, which writes them out with World 1."""
from make_levels import Level


def portaloo(l, x, y=0, who='scrubbie', door=True, stuff='plastic'):
    """A portaloo: sides and a roof, a door on a hinge at the front (left), someone inside."""
    l.block(x - 45, y, 12, 150, stuff); l.block(x + 45, y, 12, 150, stuff)
    l.block(x, y + 150, 110, 14, stuff)
    if door: l.add('hinge', x - 62, y, 10, 146, 'plastic', x - 62, y + 146, -100, 5)
    if who: l.foe(who, x, y)
    return y + 164


def outhouse(l, x, y=0, who='scrubbie'):
    l.block(x - 40, y, 14, 140, 'wood'); l.block(x + 40, y, 14, 140, 'wood')
    l.block(x, y + 140, 110, 18, 'wood')
    if who: l.foe(who, x, y)
    return y + 158


def tent(l, x, y=0, who='scrubbie'):
    """A tent: a pole and a sheet of canvas on a rope above it, someone either side."""
    l.post(x, y, 120)
    l.add('hang', x, y + 260, 110, 'cloth', 150, 16)
    if who: l.foe(who, x - 50, y); l.foe(who, x + 50, y)
    return y + 120


def lantern(l, x, y, reach=300): l.add('lantern', x, y, reach)


# ---------------------------------------------------------------------------------------------- World 2: Festival

def world2():
    L = []
    l = Level('Something In The Air', ['beanbomb', 'bigbrown', 'bigbrown'], 1600)
    l.add('mud', 900, 1100)
    portaloo(l, 1300, 0, 'scrubbie', door=False); l.scrub(1300, 164); l.scrub(1250, 0); l.scrub(1420, 0)
    l.golden(1300, 260)
    L.append(l)

    l = Level('Queue Jumpers', ['bigbrown', 'beanbomb', 'bigbrown'], 1900)
    for i in range(5): portaloo(l, 1000 + i * 170, 0, 'scrubbie' if i % 2 == 0 else None, door=False)
    l.golden(1850, 60)
    L.append(l)

    l = Level('Mud, Glorious Mud', ['bigbrown', 'beanbomb', 'bigbrown'], 1750)
    l.add('mud', 700, 1250)
    l.tower(1450, 0, 2, 170); l.scrub(1620, 0)
    l.golden(1000, 20)
    L.append(l)

    l = Level("Door's Locked!", ['bigbrown', 'beanbomb', 'beanbomb'], 1750)
    portaloo(l, 1150); portaloo(l, 1400); portaloo(l, 1650, 0, 'freshener')
    l.golden(1400, 300)
    L.append(l)

    l = Level('Glove Story', ['bigbrown', 'bigbrown', 'beanbomb', 'bigbrown'], 1750)
    l.foe('glove', 1050, 0); l.tower(1350, 0, 2, 170); l.foe('glove', 1560, 0); l.scrub(1650, 0)
    l.golden(1700, 380)
    L.append(l)

    l = Level('Stick The Landing', ['sticky', 'sticky', 'bigbrown'], 1750)
    portaloo(l, 1250, 0, 'scrubbie', door=False); portaloo(l, 1450, 0, 'scrubbie', door=False)
    l.block(1350, 164, 300, 14, 'wood'); l.scrub(1350, 178)
    l.golden(1600, 40)
    L.append(l)

    l = Level('Pine Fresh', ['beanbomb', 'bigbrown', 'beanbomb', 'sticky'], 1800)
    l.foe('freshener', 1080, 0); l.foe('freshener', 1160, 0)
    portaloo(l, 1400, 0, 'scrubbie'); portaloo(l, 1600, 0, 'freshener')
    l.golden(1500, 330)
    L.append(l)

    l = Level('Main Stage', ['bigbrown', 'sticky', 'beanbomb', 'bigbrown'], 1850)
    # The stage, speaker stacks of plastic either side, and a lighting rig of glass on top.
    l.block(1400, 0, 500, 60, 'wood')
    for x in (1200, 1600):
        for i in range(3): l.block(x, 60 + i * 70, 80, 70, 'plastic')
        l.scrub(x, 270)
    l.block(1400, 270, 480, 14, 'metal'); l.block(1300, 284, 10, 80, 'glass'); l.block(1500, 284, 10, 80, 'glass')
    l.block(1400, 364, 220, 10, 'glass'); l.scrub(1400, 60); l.foe('glove', 1400, 374)
    l.golden(1400, 470)
    L.append(l)

    l = Level('Wellies Up', ['beanbomb', 'beanbomb', 'bigbrown'], 1700)
    # Enemies down wellington boots: cups of rubber that a fart gets them out of.
    for x in (1150, 1350, 1550):
        l.block(x - 30, 0, 12, 90, 'plastic'); l.block(x + 30, 0, 12, 90, 'plastic'); l.block(x, 0, 72, 10, 'plastic')
        l.scrub(x, 10)
    l.golden(1350, 250)
    L.append(l)

    l = Level('Crowd Surfing', ['bigbrown', 'nuggets', 'sticky', 'bigbrown'], 1800)
    l.add('mover', 1350, 180, 260, 20, 300, 0, 5)
    l.scrub(1300, 200); l.scrub(1400, 200); l.tower(1650, 0, 2, 150)
    l.golden(1500, 420)
    L.append(l)

    l = Level('The VIP Loo', ['bigbrown', 'beanbomb', 'sticky', 'bigbrown'], 1800)
    l.add('pane', 1150, 0, 220); l.add('pane', 1180, 0, 220)
    portaloo(l, 1400, 0, 'freshener', stuff='porcelain'); l.scrub(1400, 164); l.foe('glove', 1600, 0)
    l.golden(1700, 300)
    L.append(l)

    l = Level('Tent City', ['sticky', 'sticky', 'beanbomb', 'bigbrown'], 1900)
    tent(l, 1150); tent(l, 1450); tent(l, 1750)
    l.golden(1450, 400)
    L.append(l)

    l = Level('Bin There, Done That', ['bigbrown', 'beanbomb', 'bigbrown', 'sticky'], 1850)
    l.add('wall', 1050, 260, 300, 18, 'shelf', 12)
    for i in range(3): l.block(960 + i * 70, 290, 54, 70, 'plastic')
    l.scrub(1300, 0); l.scrub(1420, 0); portaloo(l, 1600); l.scrub(1760, 0)
    l.golden(1050, 440)
    L.append(l)

    l = Level('The Big Tip', ['bigbrown', 'beanbomb', 'bigbrown'], 1950)
    for i in range(5): portaloo(l, 1000 + i * 150, 0, 'scrubbie' if i % 2 else 'freshener', door=False)
    l.golden(1900, 200)
    L.append(l)

    l = Level('Encore!', ['beanbomb', 'sticky', 'nuggets', 'bigbrown', 'beanbomb'], 2000)
    l.add('mud', 800, 1000)
    portaloo(l, 1150, 0, 'glove'); l.tower(1400, 0, 2, 170, 110, 'plastic')
    tent(l, 1700); l.foe('freshener', 1900, 0); l.add('mover', 1400, 420, 200, 16, 200, 0, 4); l.scrub(1400, 440)
    l.golden(1950, 450)
    L.append(l)

    l = Level('Madame Potpourri', ['beanbomb', 'bigbrown', 'beanbomb', 'sticky', 'bigbrown', 'beanbomb'], 1900)
    l.foe('potpourri', 1600, 220)
    portaloo(l, 1250); l.foe('freshener', 1400, 0); l.foe('freshener', 1800, 0)
    L.append(l)

    l = Level('The Golden Portaloos', ['golden'], 1900)
    for i in range(6): portaloo(l, 1000 + i * 150, 0, 'scrubbie', door=False, stuff='gold'); l.scrub(1000 + i * 150, 164)
    L.append(l)
    return L


# ---------------------------------------------------------------------------------------------- World 3: Woods

def world3():
    L = []
    l = Level('Float Like A Butterfly', ['floater', 'floater', 'bigbrown'], 1700, dark=0.5)
    l.add('light', 900, 520, 700); lantern(l, 1350, 396)
    # A tree: a trunk, branches as shelves, Scrubbies up it.
    l.add('wall', 1350, 0, 30, 380, 'wood'); l.add('shelf', 1350, 260, 220); l.add('shelf', 1350, 380, 160)
    l.scrub(1290, 276); l.scrub(1410, 276); l.scrub(1310, 396); l.scrub(1560, 0)
    l.golden(1600, 420)
    L.append(l)

    l = Level('Lights Out', ['bigbrown', 'floater', 'bigbrown'], 1700, dark=0.62)
    l.tower(1250, 0, 2, 170); lantern(l, 1250, 248); l.tower(1550, 0, 1, 170); lantern(l, 1550, 124)
    l.golden(1650, 300)
    L.append(l)

    l = Level('The Long Drop', ['floater', 'bigbrown', 'floater'], 1700, dark=0.5)
    l.add('light', 1350, 400, 500)
    l.add('wall', 1250, 0, 24, 200, 'wood'); l.add('wall', 1450, 0, 24, 200, 'wood')
    l.scrub(1310, 0); l.scrub(1390, 0); outhouse(l, 1600, 0)
    l.golden(1350, 30)
    L.append(l)

    l = Level('Log Jam', ['bigbrown', 'bigbrown', 'floater'], 1800)
    l.add('wall', 1200, 200, 420, 18, 'shelf', 14)
    for i in range(3): l.add('wheel', 1060 + i * 64, 230, 28)
    l.scrub(1500, 0); l.frame(1550, 0, 220); l.scrub(1550, 124); l.scrub(1680, 0)
    l.golden(1100, 420)
    L.append(l)

    l = Level('A-Maize-Ing', ['corny', 'corny', 'bigbrown'], 1700)
    for i in range(4): l.block(1150, i * 70, 16, 70, 'card')
    l.scrub(1250, 0); l.scrub(1330, 0); l.frame(1450, 0, 170); l.scrub(1450, 124)
    l.golden(1600, 60)
    L.append(l)

    l = Level('Wipe Out', ['bigbrown', 'corny', 'bigbrown'], 1700)
    l.foe('knight', 1250, 0); l.foe('knight', 1450, 0); l.frame(1450, 0, 140, 130); l.scrub(1450, 144)
    l.golden(1650, 300)
    L.append(l)

    l = Level('Lake Placid', ['floater', 'floater', 'bigbrown'], 1800)
    l.add('water', 30, 800, 1500)
    l.add('wall', 1600, 0, 60, 100, 'rock'); l.frame(1650, 100, 140); l.scrub(1650, 100); l.scrub(1650, 224)
    l.add('log', 1200, 40, 150); l.scrub(1200, 70)
    l.golden(1100, 300)
    L.append(l)

    l = Level("S'mores Wars", ['bigbrown', 'corny', 'bigbrown'], 1700, dark=0.6)
    l.add('light', 1350, 40, 450, [1, 0.6, 0.3, 1])
    l.block(1350, 0, 260, 30, 'rock'); l.add('bomb', 1300, 30); l.add('bomb', 1400, 30)
    l.scrub(1250, 30); l.scrub(1450, 30); l.foe('knight', 1600, 0)
    l.golden(1350, 300)
    L.append(l)

    l = Level('Pitched Battle', ['bigbrown', 'floater', 'corny', 'bigbrown'], 1850)
    tent(l, 1250, 0); tent(l, 1600, 0); l.add('shelf', 1425, 180, 120); l.scrub(1425, 196)
    l.golden(1750, 400)
    L.append(l)

    l = Level('Canoe Believe It', ['bigbrown', 'floater', 'bigbrown'], 1800)
    l.add('water', 40, 900, 1700)
    for x in (1150, 1450):
        l.block(x, 30, 160, 16, 'wood'); l.block(x - 75, 46, 10, 30, 'wood'); l.block(x + 75, 46, 10, 30, 'wood')
        l.scrub(x - 30, 46); l.foe('knight', x + 30, 46)
    l.golden(1600, 200)
    L.append(l)

    l = Level('Bear Necessities', ['bigbrown', 'corny', 'bigbrown'], 1800, bear=1550)
    l.add('shelf', 1350, 250, 200); l.scrub(1300, 266); l.scrub(1400, 266); l.scrub(1700, 0)
    l.golden(1550, 380)
    L.append(l)

    l = Level('Up The Creek', ['floater', 'floater', 'bigbrown'], 1900)
    l.add('water', 30, 700, 1900); l.add('current', 700, 1900, 0, 200, -260, 0)
    l.add('wall', 1750, 0, 60, 120, 'rock'); l.frame(1750, 120, 140); l.scrub(1750, 120); l.scrub(1750, 244)
    l.golden(900, 300)
    L.append(l)

    l = Level('Treehouse Throne', ['floater', 'corny', 'bigbrown', 'floater'], 1800)
    l.add('wall', 1350, 0, 34, 300, 'wood'); l.add('shelf', 1350, 300, 260)
    outhouse(l, 1350, 316, 'knight'); l.scrub(1250, 316); l.scrub(1600, 0)
    l.golden(1350, 520)
    L.append(l)

    l = Level('Ranger Danger', ['corny', 'bigbrown', 'corny', 'bigbrown'], 1800)
    l.tower(1400, 0, 2, 220, 120, 'wood', 'knight')
    l.block(1270, 0, 10, 140, 'glass'); l.block(1530, 0, 10, 140, 'glass'); l.scrub(1650, 0)
    l.golden(1400, 330)
    L.append(l)

    l = Level('Campfire Stories', ['floater', 'corny', 'bigbrown', 'floater', 'bigbrown'], 2000, dark=0.6, bear=1880)
    l.add('light', 1150, 40, 400, [1, 0.6, 0.3, 1]); lantern(l, 1450, 248); lantern(l, 1700, 158)
    l.tower(1450, 0, 2, 170, 110, 'wood'); outhouse(l, 1700, 0, 'knight'); l.add('bomb', 1150, 0); l.scrub(1080, 0)
    l.golden(1950, 400)
    L.append(l)

    l = Level('The Grizzly Plumber', ['bigbrown', 'floater', 'corny', 'bigbrown', 'floater', 'bigbrown'], 1900, dark=0.4)
    l.add('light', 1300, 500, 900)
    l.foe('grizzly', 1430, 0)
    # The outhouse on a ledge above him: knock it down onto him.
    l.add('wall', 1620, 0, 24, 260, 'wood'); l.add('shelf', 1540, 260, 180)
    outhouse(l, 1540, 276, 'scrubbie'); l.scrub(1760, 0)
    L.append(l)

    l = Level('The Golden Forest', ['golden'], 1900)
    for i in range(5): outhouse(l, 1000 + i * 180, 0); l.scrub(1000 + i * 180, 158)
    L.append(l)
    return L


# ---------------------------------------------------------------------------------------------- World 4: Sewer

def world4():
    L = []
    l = Level('Mega Movement', ['megadump', 'megadump', 'bigbrown'], 1700)
    l.tower(1350, 0, 2, 200, 110, 'porcelain'); l.scrub(1550, 0)
    l.golden(1600, 260)
    L.append(l)

    l = Level('Go With The Flow', ['bigbrown', 'bigbrown', 'megadump'], 1800)
    l.add('water', 20, 600, 1800); l.add('current', 600, 1800, 0, 300, 320, 0)
    l.tower(1550, 0, 2, 170)
    l.golden(1750, 300)
    L.append(l)

    l = Level('U-Bend It', ['bigbrown', 'bigbrown', 'megadump'], 1800)
    l.add('wall', 1150, 0, 40, 520, 'metal')
    l.add('pipe', 900, 300, 1300, 380, 300, -100)
    l.scrub(1350, 0); l.frame(1500, 0, 170); l.scrub(1500, 0); l.scrub(1500, 124)
    l.golden(1700, 400)
    L.append(l)

    l = Level('Grate Expectations', ['runny', 'nuggets', 'bigbrown'], 1700)
    l.add('grate', 1350, 140, 260); l.add('wall', 1215, 0, 16, 154, 'metal'); l.add('wall', 1485, 0, 16, 154, 'metal')
    l.scrub(1300, 0); l.scrub(1400, 0); l.scrub(1600, 0)
    l.golden(1350, 220)
    L.append(l)

    l = Level('Rat Race', ['bigbrown', 'bigbrown', 'megadump'], 1750, rats=2.5)
    l.tower(1300, 0, 2, 150); l.tower(1550, 0, 2, 150)
    l.golden(1420, 400)
    L.append(l)

    l = Level('The Blockage', ['megadump', 'bigbrown', 'runny'], 1800)
    l.add('water', 30, 1000, 1800)
    for i in range(3):
        for j in range(3): l.block(1150 + i * 50, j * 50, 46, 46, 'cloth')
    l.scrub(1400, 0); l.scrub(1500, 0); l.frame(1600, 0, 150); l.scrub(1600, 124)
    l.golden(1180, 260)
    L.append(l)

    l = Level('Vent Your Anger', ['bigbrown', 'bigbrown', 'runny', 'megadump'], 1800)
    l.add('vent', 1050, 1250, 0, 600, 0, -2400, 980, 330)
    l.tower(1500, 0, 2, 170); l.scrub(1680, 0)
    l.golden(1150, 450)
    L.append(l)

    l = Level('Leaky Pipes', ['runny', 'runny', 'bigbrown'], 1750)
    l.add('seesaw', 1350, 0, 300)
    l.scrub(1460, 60); l.frame(1620, 0, 140); l.scrub(1620, 0); l.scrub(1620, 124)
    l.golden(1270, 200)
    L.append(l)

    l = Level('Fatberg', ['megadump', 'bigbrown', 'megadump'], 1700)
    for i in range(4):
        for j in range(3 - i % 2): l.block(1250 + j * 70 + (i % 2) * 35, i * 24, 66, 24, 'soap')
    l.scrub(1320, 96); l.scrub(1500, 0); l.scrub(1580, 0)
    l.golden(1600, 300)
    L.append(l)

    l = Level('Slime Time', ['skidmark', 'bigbrown', 'runny'], 1800, dark=0.58)
    l.add('light', 1250, 10, 380, [0.5, 1, 0.4, 1]); l.add('light', 1600, 10, 380, [0.5, 1, 0.4, 1])
    for i in range(10): l.add('soap', 1100 + i * 55, 0)
    l.scrub(1250, 24); l.scrub(1450, 24); l.frame(1650, 24, 150); l.scrub(1650, 24)
    l.golden(1700, 200)
    L.append(l)

    l = Level('Waterfall', ['megadump', 'megadump', 'bigbrown'], 1800)
    l.add('current', 1150, 1300, 0, 700, 0, 1600)
    l.add('wall', 1400, 0, 30, 200, 'metal'); l.add('shelf', 1520, 200, 200)
    l.scrub(1470, 216); l.scrub(1570, 216); l.scrub(1680, 0)
    l.golden(1225, 400)
    L.append(l)

    l = Level('Pipe Dream', ['bigbrown', 'bigbrown', 'runny'], 1900)
    l.add('wall', 1150, 0, 40, 520, 'metal')
    l.add('pipe', 850, 120, 1300, 450, 100, 0)
    l.add('pipe', 950, 360, 1700, 450, -100, 0)
    l.add('pipe', 1050, 200, 1260, 100, 200, -100)
    l.scrub(1400, 0); l.scrub(1550, 0); l.frame(1700, 0, 160); l.scrub(1700, 124)
    l.golden(1050, 470)
    L.append(l)

    l = Level('Rising Damp', ['bigbrown', 'megadump', 'bigbrown'], 1750, rise=[18, 140])
    l.tower(1350, 0, 3, 170); l.scrub(1600, 0)
    l.golden(1600, 300)
    L.append(l)

    l = Level("Grandpa's Spa", ['runny', 'bigbrown', 'megadump'], 1800)
    l.add('water', 60, 1200, 1650)
    l.block(1180, 0, 30, 100, 'porcelain'); l.block(1670, 0, 30, 100, 'porcelain')
    l.add('duck', 1350, 60); l.add('duck', 1500, 60); l.scrub(1300, 100); l.scrub(1550, 100); l.foe('bleach', 1750, 0)
    l.golden(1420, 260)
    L.append(l)

    l = Level('Full Flush', ['megadump', 'runny', 'bigbrown', 'skidmark', 'megadump'], 2000, rats=4)
    l.add('water', 20, 700, 2000); l.add('current', 700, 2000, 0, 200, 200, 0)
    l.add('vent', 1150, 1300, 0, 600, 0, -2000, 1100, 300)
    l.tower(1500, 0, 2, 170, 110, 'porcelain'); l.add('grate', 1800, 120, 200); l.scrub(1800, 0)
    l.golden(1900, 400)
    L.append(l)

    l = Level('Sewer Croc-o-Clean', ['runny', 'runny', 'bigbrown', 'runny', 'megadump', 'runny'], 1900)
    l.foe('croc', 1450, 0)
    l.tower(1750, 0, 2, 150); l.scrub(1200, 0)
    L.append(l)

    l = Level('The Golden Sewer', ['golden'], 1900)
    for i in range(4): l.tower(1050 + i * 220, 0, 3, 170, 100, 'gold')
    L.append(l)
    return L


# ---------------------------------------------------------------------------------------------- World 5: Space

def world5():
    L = []
    l = Level('Houston, We Have A Poo-blem', ['rabbit', 'rabbit', 'bigbrown'], 1800, gravity=0.45)
    l.tower(1350, 0, 2, 170, 110, 'metal'); l.tower(1600, 0, 1, 150, 110, 'metal')
    l.golden(1700, 450)
    L.append(l)

    l = Level('Zero Gravity, Zero Dignity', ['bigbrown', 'rabbit', 'bigbrown'], 1800, gravity=0)
    for i in range(6): l.add('roll', 1150 + i * 90, 100 + (i % 3) * 110)
    l.scrub(1250, 260); l.scrub(1450, 160); l.scrub(1650, 300)
    l.golden(1700, 500)
    L.append(l)

    l = Level('Airlock And Load', ['bigbrown', 'bigbrown', 'rabbit'], 1750)
    l.add('airlock', 1100, 300)
    l.tower(1400, 0, 2, 170, 110, 'metal'); l.scrub(1600, 0)
    l.golden(1650, 380)
    L.append(l)

    l = Level('Gravity Flips', ['rabbit', 'bigbrown', 'rabbit'], 1800, flip=5)
    l.add('wall', 1400, 560, 900, 20, 'metal')
    l.tower(1300, 0, 2, 160, 110, 'metal'); l.scrub(1550, 0); l.scrub(1650, 0)
    l.golden(1500, 520)
    L.append(l)

    l = Level('Space Junk', ['bigbrown', 'rabbit', 'bigbrown'], 1850, gravity=0)
    for i, (x, y) in enumerate([(1100, 200), (1250, 380), (1400, 150), (1550, 320), (1700, 220)]):
        l.add('rock', x, y, 26 + i * 3)
    l.scrub(1250, 300); l.scrub(1550, 250); l.scrub(1700, 100)
    l.golden(1400, 450)
    L.append(l)

    l = Level('Boomerang Bum-nugget', ['boomerang', 'boomerang', 'bigbrown'], 1800, gravity=0.6)
    l.add('wall', 1420, 0, 30, 480, 'metal')
    l.scrub(1520, 0); l.frame(1620, 0, 180, 110, 'metal'); l.scrub(1620, 0); l.scrub(1620, 128)
    l.golden(1700, 400)
    L.append(l)

    l = Level('Orbit', ['bigbrown', 'boomerang', 'rabbit'], 1850, gravity=0.3)
    l.add('planet', 1400, 300, 70, 1600, 480)
    l.scrub(1400, 440); l.scrub(1400, 0); l.scrub(1650, 0)
    l.golden(1150, 450)
    L.append(l)

    l = Level('Moon Unit', ['bigbrown', 'bigbrown', 'rabbit'], 2000, gravity=0.2)
    l.tower(1700, 0, 3, 170, 110, 'metal'); l.scrub(1900, 0)
    l.golden(1300, 600)
    L.append(l)

    l = Level('Docking Procedure', ['boomerang', 'bigbrown', 'rabbit'], 1900)
    l.add('mover', 1250, 200, 200, 20, 200, 0, 5); l.add('mover', 1650, 200, 200, 20, -200, 0, 5)
    l.scrub(1250, 220); l.scrub(1650, 220); l.tower(1450, 0, 1, 170, 110, 'metal')
    l.golden(1450, 420)
    L.append(l)

    l = Level('Solar Wind', ['bigbrown', 'rabbit', 'boomerang'], 1800, wind=[180, 0], gravity=0.7)
    l.tower(1500, 0, 2, 170, 110, 'metal'); l.scrub(1700, 0)
    l.golden(1750, 400)
    L.append(l)

    l = Level('The Black Hole', ['bigbrown', 'rabbit', 'bigbrown'], 1850, gravity=0.5)
    l.add('hole', 1350, 300, 26, 900, 380)
    l.tower(1650, 0, 2, 150, 110, 'metal'); l.scrub(1150, 0)
    l.golden(1350, 520)
    L.append(l)

    l = Level('Space Walk', ['boomerang', 'rabbit', 'bigbrown'], 1850, gravity=0.3)
    l.add('wall', 1400, 0, 400, 300, 'metal')
    l.add('hang', 1150, 300, 140, 'scrubbie'); l.add('hang', 1650, 300, 160, 'scrubbie'); l.scrub(1400, 300)
    l.golden(1700, 500)
    L.append(l)

    l = Level('Asteroid Belt', ['bigbrown', 'bigbrown', 'rabbit'], 1900, gravity=0.4)
    l.add('wall', 1230, 220, 400, 16, 'metal')
    for i in range(6): l.add('rock', 1080 + i * 60, 236, 24)
    l.tower(1650, 0, 2, 170, 110, 'metal')
    l.golden(1230, 480)
    L.append(l)

    l = Level('Re-Entry', ['rabbit', 'bigbrown', 'boomerang'], 1800, gravityOn=4)
    for i in range(5): l.add('roll', 1250 + i * 70, 300 + (i % 2) * 80)
    l.scrub(1300, 440); l.scrub(1450, 440); l.tower(1600, 0, 1, 170, 110, 'metal')
    l.golden(1700, 450)
    L.append(l)

    l = Level('Lift Off', ['rabbit', 'boomerang', 'bigbrown', 'rabbit', 'bigbrown'], 2000, gravity=0.5)
    l.add('airlock', 1050, 320); l.add('planet', 1350, 380, 50, 1200, 330)
    l.tower(1650, 0, 2, 170, 110, 'metal'); l.add('hang', 1850, 500, 150, 'scrubbie')
    l.golden(1350, 600)
    L.append(l)

    l = Level('Captain Zero-G', ['boomerang', 'bigbrown', 'rabbit', 'boomerang', 'bigbrown', 'rabbit'], 1900, gravity=0.4)
    l.foe('zerog', 1500, 260)
    l.tower(1750, 0, 1, 150, 110, 'metal'); l.scrub(1250, 0)
    L.append(l)

    l = Level('The Golden Satellite', ['golden'], 1900, gravity=0.3)
    for i in range(4): l.tower(1050 + i * 220, 0, 3, 170, 100, 'gold')
    L.append(l)
    return L


# ---------------------------------------------------------------------------------------------- World 6: Palace

def world6():
    L = []
    l = Level('Palace Gates', ['bigbrown', 'sticky', 'bigbrown'], 1750)
    l.add('hinge', 1150, 0, 20, 220, 'gold', 1150, 220, -95, 0)
    l.tower(1400, 0, 2, 170, 110, 'marble'); l.foe('sergeant', 1600, 0)
    l.golden(1650, 320)
    L.append(l)

    l = Level('The Guard Changes', ['bigbrown', 'nuggets', 'skidmark', 'bigbrown'], 1850)
    for x in (1150, 1300, 1450, 1600): l.foe('sergeant', x, 0)
    l.add('mover', 1375, 220, 300, 16, 200, 0, 6); l.scrub(1375, 236)
    l.golden(1750, 260)
    L.append(l)

    l = Level('Hall Of Mirrors', ['nuggets', 'corny', 'nuggets'], 1800)
    for i in range(4): l.add('pane', 1150 + i * 120, 0, 200)
    for i in range(3):
        l.block(1210 + i * 120, 200, 130, 10, 'glass'); l.scrub(1210 + i * 120, 0); l.scrub(1210 + i * 120, 210)
    l.golden(1700, 100)
    L.append(l)

    l = Level('The Chandelier', ['bigbrown', 'corny', 'bigbrown'], 1800)
    l.add('hang', 1400, 620, 200, 'gold', 180, 40)
    l.scrub(1320, 0); l.scrub(1400, 0); l.scrub(1480, 0); l.foe('sergeant', 1650, 0)
    l.golden(1400, 520)
    L.append(l)

    l = Level('Ballroom Blitz', ['bigbrown', 'skidmark', 'bigbrown'], 1800)
    l.add('wall', 1400, 0, 30, 110, 'marble')
    l.add('hinge', 1400, 120, 320, 18, 'marble', 1400, 129, 0, 0, 40)
    l.scrub(1300, 138); l.scrub(1500, 138); l.scrub(1650, 0)
    l.golden(1400, 400)
    L.append(l)

    l = Level('Banquet', ['bigbrown', 'megadump', 'nuggets'], 1900)
    for x in (1250, 1450, 1650): l.block(x, 0, 30, 90, 'wood')
    l.block(1450, 90, 500, 16, 'wood')
    for x in (1300, 1450, 1600): l.add('porcelain', x, 106, 50, 40)
    l.scrub(1370, 106); l.scrub(1530, 106); l.foe('sergeant', 1780, 0)
    l.golden(1450, 330)
    L.append(l)

    l = Level('The Royal Bathroom', ['nuggets', 'skidmark', 'beanbomb', 'bigbrown'], 1850)
    l.add('water', 90, 1200, 1700); l.block(1180, 0, 30, 110, 'gold'); l.block(1720, 0, 30, 110, 'gold')
    l.add('duck', 1350, 90); l.add('duck', 1550, 90); l.foe('bleach', 1450, 120); l.scrub(1350, 130)
    l.tower(1000, 0, 1, 130, 110, 'gold')
    l.golden(1450, 350)
    L.append(l)

    l = Level('The Moat', ['floater', 'bigbrown', 'sticky'], 1900)
    l.add('water', 40, 1000, 1400)
    l.tower(1600, 0, 2, 170, 110, 'marble'); l.foe('glove', 1800, 0)
    l.golden(1200, 200)
    L.append(l)

    l = Level('Crown Jewels', ['corny', 'nuggets', 'corny'], 1800)
    for x in (1200, 1400, 1600):
        l.block(x, 0, 80, 60, 'marble'); l.block(x - 36, 60, 8, 80, 'glass'); l.block(x + 36, 60, 8, 80, 'glass')
        l.block(x, 140, 80, 8, 'glass'); l.scrub(x, 60)
    l.golden(1600, 300)
    L.append(l)

    l = Level('The Royal Garden', ['bigbrown', 'beanbomb', 'floater'], 1850)
    for x in (1150, 1550):
        for j in range(2): l.add('sponge', x, j * 50, 90, 50)
    l.add('water', 30, 1300, 1450); l.scrub(1150, 100); l.foe('freshener', 1650, 0); l.foe('freshener', 1750, 0)
    l.golden(1375, 300)
    L.append(l)

    l = Level('The Dungeon', ['bigbrown', 'corny', 'floater', 'bigbrown'], 1800, dark=0.62, rats=3)
    lantern(l, 1300, 248, 320); lantern(l, 1600, 124)
    l.tower(1300, 0, 2, 170, 110, 'wood', 'knight'); l.tower(1600, 0, 1, 170, 110, 'wood')
    l.golden(1700, 300)
    L.append(l)

    l = Level('The Royal Portrait Gallery', ['bigbrown', 'nuggets', 'sticky'], 1850)
    l.add('wall', 1450, 0, 700, 16, 'marble')
    for x in (1200, 1450, 1700):
        l.add('hinge', x, 220, 120, 150, 'gold', x, 370, -60, 60)
        l.scrub(x, 16)
    l.golden(1450, 460)
    L.append(l)

    l = Level('The Throne Room', ['bigbrown', 'nuggets', 'skidmark', 'beanbomb', 'sticky', 'megadump'], 1900)
    l.block(1550, 0, 300, 40, 'gold'); l.block(1550, 40, 160, 140, 'marble')
    l.scrub(1450, 40); l.scrub(1650, 40); l.foe('sergeant', 1550, 180); l.foe('knight', 1250, 0); l.foe('glove', 1800, 0)
    l.golden(1550, 400)
    L.append(l)

    l = Level('The Grand Staircase', ['rabbit', 'rabbit', 'bigbrown'], 1900)
    for i in range(5):
        l.add('wall', 1150 + i * 120, 0, 120, 70 * (i + 1), 'marble')
        l.scrub(1150 + i * 120, 70 * (i + 1))
    l.golden(1700, 470)
    L.append(l)

    l = Level('The Last Wipe', ['beanbomb', 'sticky', 'megadump', 'corny', 'boomerang', 'bigbrown'], 2100)
    l.add('water', 30, 900, 1100)
    l.tower(1250, 0, 2, 170, 110, 'marble', 'sergeant'); portaloo(l, 1500, 0, 'glove', stuff='gold')
    l.add('hang', 1750, 600, 220, 'gold', 160, 30); l.foe('knight', 1750, 0); l.foe('freshener', 1950, 0)
    l.golden(2000, 450)
    L.append(l)

    l = Level('Lord Flushington', ['sticky', 'beanbomb', 'megadump', 'bigbrown', 'sticky', 'corny', 'boomerang', 'bigbrown'], 1900)
    l.foe('flushington', 1600, 0); l.foe('sergeant', 1300, 0); l.foe('sergeant', 1420, 0)
    L.append(l)

    l = Level('The Golden Palace', ['golden'], 2000)
    for i in range(5): l.tower(1050 + i * 200, 0, 3, 170, 100, 'gold')
    L.append(l)
    return L

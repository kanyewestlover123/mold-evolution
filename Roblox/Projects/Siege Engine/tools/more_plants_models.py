"""More plants (2026-11-18): Blender models for the 106 new plants of zones 7-20.

Loaded by tools/s20_plant_models.py (exec'd into its globals), so every helper there
(box, blob, head, ring_xy, ring_xz, spokes_xz, arc_xy, star5, leaf_arms, sprig, spin,
swing, bob, emit, face, flag, the zone bodies and the colour names) works here.
The roster (names, colours, where each plant sits) is tools/more_plants_roster.py.

Same rules as S20: feet at y = 0, the plant faces -Z, the head's front stays at
z = -0.8 and nothing solid sits in front of the face. Under 100 parts with the aura.
"""

# =================================================================================
# 7 SKY GARDEN (new)
# =================================================================================

def p_KiteKiwi():
    body_sky()
    head('Body', (2.1, 1.8, 1.6))
    for x, y in ((-0.6, 3.9), (0.1, 2.75), (0.65, 3.85), (-0.75, 2.9)):
        box('KiwiSeed', (0.14, 0.2, 0.08), (x, y, -0.84), INK)
    box('KiwiFuzz', (2.2, 0.25, 1.7), (0, 4.25, 0), (175, 130, 80))
    box('String', (0.08, 1.6, 0.08), (0.9, 5.0, 0.4), WHITE, (0, 0, -0.5), g='kite')
    box('Kite', (1.2, 1.2, 0.12), (1.9, 6.0, 0.4), 'Accent', (0, 0, 0.785), g='kite')
    box('KiteCross', (0.12, 1.6, 0.14), (1.9, 6.0, 0.4), YELLOW, g='kite')
    box('KiteCross', (1.6, 0.12, 0.14), (1.9, 6.0, 0.4), YELLOW, g='kite')
    for k in range(3):
        box('KiteBow', (0.3, 0.2, 0.12), (1.9 + 0.15 * k, 5.0 - 0.4 * k, 0.4), (255, 225, 60) if k % 2 == 0 else 'Accent', g='kite')
    swing('kite', 'z', (0.5, 4.3, 0.4), 0.15, 1.3)


def p_BalloonBloom():
    body_sky()
    head('Body', (2.1, 1.8, 1.6))
    blob('Balloon', (0, 5.6, 0.2), 2.4, 2.2, 2.2, 'Body', g='balloon')
    for k, x in enumerate((-0.8, 0, 0.8)):
        box('Stripe', (0.35, 2.0, 2.0), (x, 5.6, 0.2), 'Accent', g='balloon')
    for x in (-0.6, 0.6):
        box('Rope', (0.08, 0.6, 0.08), (x, 4.35, 0.2), WOOD_DARK, g='balloon')
    box('Basket', (1.3, 0.25, 1.0), (0, 4.1, 0.25), WOOD, m='Trim')
    bob('balloon', 0.15, 1.6)


def p_ZephyrZinnia():
    body_sky()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Petal', 12, 1.6, (0, 3.35, 0.4), (0.5, 1.1, 0.4), 'Body', alt=['Body', 'Accent'])
    box('Hub', (0.5, 0.5, 0.5), (0, 5.0, 0.2), SILVER, m='Metal')
    for k in range(4):
        a = k * TAU / 4
        box('Blade', (0.35, 1.6, 0.12), (math.cos(a) * 0.85, 5.0 + math.sin(a) * 0.85, 0.2), 'Accent', (0, 0, a + PI / 2), g='prop')
    spin('prop', 'z', (0, 5.0, 0.2), 3.0)
    emit('wind', (0, 4.0, 0.3), (3.0, 2.0, 1.0))


def p_StratosStrelitzia():
    body_sky()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(5):
        box('Crest', (0.35, 1.5 - k * 0.15, 0.3), (-0.7 + k * 0.35, 4.85 + (2 - abs(k - 2)) * 0.25, 0.1), 'Body' if k % 2 == 0 else 'Accent', (0, 0, 0.5 - k * 0.25))
    box('Beak', (1.6, 0.35, 0.4), (1.25, 4.5, 0.1), 'Accent', (0, 0, -0.25))
    for s in (-1, 1):
        g = 'wingL' if s < 0 else 'wingR'
        blob('CloudWing', (1.85 * s, 3.8, 0.45), 1.4, 0.8, 0.8, CLOUD, m='Soft', g=g)
        blob('CloudWing', (2.55 * s, 4.2, 0.45), 0.9, 0.6, 0.7, CLOUD, m='Soft', g=g)
    swing('wingL', 'z', (-1.1, 3.8, 0.45), 0.18, 1.8)
    swing('wingR', 'z', (1.1, 3.8, 0.45), -0.18, 1.8)


def p_SkyshipSovereign():
    body_sky()
    head('Body', (2.1, 1.8, 1.6))
    box('Envelope', (3.4, 1.4, 1.6), (0, 5.4, 0.3), 'Body', m='Soft')
    box('Envelope', (2.8, 1.8, 1.3), (0, 5.4, 0.3), 'Body', m='Soft')
    box('EnvBand', (3.5, 0.25, 1.7), (0, 5.4, 0.3), 'Accent')
    box('Gondola', (1.6, 0.4, 0.9), (0, 4.35, 0.3), WOOD, m='Trim')
    box('Fin', (0.15, 0.9, 0.9), (1.85, 5.6, 0.3), 'Accent')
    box('PropHub', (0.3, 0.3, 0.3), (2.05, 5.4, 0.3), SILVER, m='Metal')
    box('PropBlade', (0.12, 1.2, 0.2), (2.15, 5.4, 0.3), SILVER, m='Metal', g='prop')
    box('PropBlade', (0.12, 0.2, 1.2), (2.15, 5.4, 0.3), SILVER, m='Metal', g='prop')
    spin('prop', 'x', (2.15, 5.4, 0.3), 4.0)
    box('FlagPole', (0.1, 0.8, 0.1), (-0.9, 6.5, 0.3), WHITE)
    box('Flag', (0.6, 0.35, 0.08), (-0.6, 6.7, 0.3), GOLD, g='flag')
    swing('flag', 'y', (-0.9, 6.7, 0.3), 0.3, 2.5)
    emit('sparkle', (0, 5.4, 0.3), (3.6, 2.0, 1.8))


# =================================================================================
# 8 AUTUMN ORCHARD (new)
# =================================================================================

def p_PersimmonPip():
    body_autumn()
    blob('Head', (0, 3.3, 0), 2.2, 1.8, 1.6, 'Body')
    for k in range(4):
        a = k * TAU / 4 + PI / 4
        box('Calyx', (0.9, 0.2, 0.5), (math.cos(a) * 0.55, 4.25, math.sin(a) * 0.55 + 0.1), 'Accent', (0, -a, 0))
    box('PipStem', (0.22, 0.4, 0.22), (0, 4.5, 0.1), WOOD_DARK)


def p_HaybaleHazel():
    body_autumn()
    head('Body', (2.2, 1.8, 1.6), round_=False)
    for y in (2.85, 3.75):
        box('Twine', (2.26, 0.12, 1.66), (0, y, 0), 'Accent')
    for x, z in ((-0.55, 0.2), (0.5, 0.0), (0.0, 0.55)):
        blob('Hazelnut', (x, 4.5, z), 0.7, 0.65, 0.65, (190, 120, 60))
        box('NutCap', (0.55, 0.18, 0.55), (x, 4.85, z), (150, 95, 50))
    for x in (-1.0, 1.05):
        box('Straw', (0.08, 0.5, 0.08), (x, 4.3, -0.4), (255, 225, 120), (0, 0, 0.4 if x < 0 else -0.4))


def p_CornucopiaCob():
    body_autumn()
    head('Body', (2.0, 1.8, 1.6))
    for y in (2.8, 3.25, 3.7):
        for x in (-0.75, 0.75):
            box('Kernel', (0.3, 0.3, 0.08), (x, y, -0.83), lighter((255, 210, 60), 0.3))
    for s in (-1, 1):
        box('Husk', (0.6, 2.2, 0.3), (1.1 * s, 4.2, 0.3), (160, 200, 90), (0, 0, -0.35 * s), g='husk%d' % (s + 2))
    swing('husk1', 'z', (-0.9, 3.2, 0.3), 0.08, 1.4)
    swing('husk3', 'z', (0.9, 3.2, 0.3), -0.08, 1.4)
    for k in range(4):
        box('Horn', (1.6 - k * 0.3, 0.6 - k * 0.08, 0.9 - k * 0.12), (0, 4.5 + k * 0.45, 0.6 + k * 0.25), 'Accent', (-0.4, 0, 0), m='Trim')
    for x, c in ((-0.5, RED), (0.0, ORANGE), (0.5, YELLOW)):
        box('Fruit', (0.4, 0.4, 0.4), (x, 4.9, 0.2), c)


def p_LanternleafLord():
    body_autumn()
    head('Body', (2.2, 1.9, 1.7))
    for x in (-0.85, 0.0, 0.85):
        box('Rib', (0.12, 1.8, 1.72), (x, 3.3, 0), darker((255, 150, 30), 0.15))
    box('GourdStem', (0.3, 0.6, 0.3), (0, 4.5, 0.1), (110, 80, 40))
    box('Handle', (1.5, 0.14, 0.14), (0, 5.1, 0.1), WOOD_DARK)
    for s in (-1, 1):
        box('Handle', (0.14, 0.6, 0.14), (0.75 * s, 4.8, 0.1), WOOD_DARK)
        box('LeafLantern', (0.55, 0.7, 0.55), (1.9 * s, 3.7, 0.3), 'Accent', g='lant%d' % (s + 2))
        box('LanternCap', (0.65, 0.15, 0.65), (1.9 * s, 4.1, 0.3), (200, 110, 40), g='lant%d' % (s + 2))
        box('LanternWire', (0.06, 0.5, 0.06), (1.9 * s, 4.4, 0.3), WOOD_DARK, g='lant%d' % (s + 2))
    swing('lant1', 'z', (-1.9, 4.65, 0.3), 0.15, 1.5)
    swing('lant3', 'z', (1.9, 4.65, 0.3), -0.15, 1.5)
    emit('glow', (0, 3.3, 0.2), (2.0, 1.6, 1.4))


def p_ScarecrowSunflower():
    body_autumn()
    box('Post', (0.3, 1.5, 0.3), (0, 3.4, 0.9), WOOD_DARK)
    box('CrossBar', (4.2, 0.3, 0.3), (0, 3.6, 0.9), WOOD_DARK)
    for s in (-1, 1):
        box('Sleeve', (1.1, 0.7, 0.6), (1.6 * s, 3.6, 0.85), 'Accent', m='Soft')
        box('StrawHand', (0.4, 0.5, 0.3), (2.25 * s, 3.4, 0.85), (255, 225, 120))
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Petal', 12, 1.55, (0, 3.35, 0.35), (0.5, 1.0, 0.35), (255, 220, 60))
    box('HatBrim', (2.8, 0.18, 2.4), (0, 4.4, 0.1), (240, 205, 110))
    box('HatTop', (1.6, 0.8, 1.4), (0, 4.85, 0.1), (230, 190, 95))
    box('HatBand', (1.66, 0.2, 1.46), (0, 4.55, 0.1), 'Accent')
    box('Crow', (0.6, 0.45, 0.4), (1.7, 4.1, 0.85), INK, g='crow')
    box('CrowBeak', (0.25, 0.12, 0.15), (2.05, 4.15, 0.85), YELLOW, g='crow')
    bob('crow', 0.1, 3.0)


def p_HarvestHeartwood():
    body_autumn()
    head('Body', (2.1, 1.8, 1.6))
    box('Trunk', (0.7, 1.0, 0.7), (0, 4.6, 0.3), WOOD_DARK)
    for x, y, z, s in ((0, 6.0, 0.3, 1.0), (-1.3, 5.6, 0.3, 0.75), (1.3, 5.6, 0.3, 0.75), (0, 6.8, 0.3, 0.6)):
        blob('Canopy', (x, y, z), 2.2 * s, 1.4 * s, 1.9 * s, 'Body')
    for x, y in ((-1.2, 5.3), (-0.4, 6.1), (0.5, 5.5), (1.3, 5.9), (0.1, 6.9), (-1.0, 6.3)):
        box('Apple', (0.38, 0.38, 0.38), (x, y, -0.65), RED if (x * 10) % 2 else 'Accent')
    emit('petals', (0, 6.0, 0.3), (3.4, 1.5, 2.0))


# =================================================================================
# 9 CORAL LAGOON (new)
# =================================================================================

def p_UrchinBud():
    body_coral()
    blob('Head', (0, 3.3, 0), 2.1, 1.8, 1.6, 'Body')
    for k in range(10):
        a = PI / 2 + k * TAU / 10
        if math.sin(a) < -0.2:
            continue
        box('Spine', (0.18, 0.9, 0.18), (math.cos(a) * 1.35, 3.3 + math.sin(a) * 1.25, 0.3), 'Accent', (0, 0, a - PI / 2))
    for k in range(5):
        a = k * TAU / 5
        box('Spine', (0.16, 0.8, 0.16), (math.cos(a) * 0.6, 4.4, math.sin(a) * 0.5 + 0.3), 'Accent', (math.sin(a) * 0.5, 0, -math.cos(a) * 0.5))


def p_StarfishSprout():
    body_coral()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(5):
        a = PI / 2 + k * TAU / 5
        if k == 0:
            g = 'arm'
        else:
            g = None
        box('StarArm', (0.75, 1.4, 0.5), (math.cos(a) * 1.4, 3.35 + math.sin(a) * 1.4, 0.35), 'Body', (0, 0, a - PI / 2), g=g)
        box('Dot', (0.2, 0.2, 0.08), (math.cos(a) * 1.6, 3.35 + math.sin(a) * 1.6, 0.06), 'Accent')
    swing('arm', 'z', (0, 4.2, 0.35), 0.2, 2.0)


def p_BubblekelpBard():
    body_coral()
    head('Body', (2.1, 1.8, 1.6))
    for k, x in enumerate((-0.8, -0.25, 0.3, 0.85)):
        for j in range(3):
            box('Kelp', (0.35, 0.9, 0.2), (x + (0.12 if j % 2 else -0.12), 4.6 + j * 0.8, 0.3), 'Body' if (k + j) % 2 else lighter((60, 200, 130), 0.25), (0, 0, 0.2 if j % 2 else -0.2), g='kelp')
    swing('kelp', 'z', (0, 4.2, 0.3), 0.07, 1.2)
    box('Lute', (0.7, 0.9, 0.3), (-1.6, 2.2, -0.5), (255, 200, 180))
    box('LuteNeck', (0.15, 0.9, 0.15), (-1.6, 3.0, -0.5), WOOD)
    emit('mist', (0, 5.2, 0.3), (2.0, 2.4, 0.8))


def p_LighthouseLily():
    body_coral()
    head('Body', (2.0, 1.8, 1.6))
    for y in (2.75, 3.85):
        box('Stripe', (2.06, 0.4, 1.66), (0, y, 0), 'Accent')
    box('Gallery', (2.4, 0.2, 2.0), (0, 4.3, 0.1), INK)
    box('Lamp', (1.1, 0.8, 1.1), (0, 4.8, 0.1), (255, 240, 150), m='Glass')
    box('Roof', (1.4, 0.35, 1.4), (0, 5.35, 0.1), 'Accent')
    box('RoofTip', (0.3, 0.4, 0.3), (0, 5.7, 0.1), 'Accent')
    box('Beam', (2.6, 0.35, 0.35), (1.6, 4.8, 0.1), (255, 245, 180), m='Glass', g='beam')
    spin('beam', 'y', (0, 4.8, 0.1), 1.2)
    for k in range(5):
        a = PI * 0.25 + k * PI * 0.125
        box('LilyPetal', (0.4, 0.9, 0.2), (math.cos(a) * 1.5, 1.9 + math.sin(a) * 0.3, 0.6), WHITE, (0, 0, a - PI / 2))
    emit('glow', (0, 4.8, 0.1), (1.2, 1.0, 1.2))


def p_ClamshellCountess():
    body_coral()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(7):
        a = PI * 0.15 + k * PI * 0.7 / 6
        box('ShellRib', (0.55, 2.3, 0.3), (math.cos(a) * 1.3, 4.0 + math.sin(a) * 1.0, 0.8), 'Body' if k % 2 else lighter((255, 190, 200), 0.3), (0, 0, a - PI / 2), g='lid')
    swing('lid', 'x', (0, 4.0, 0.9), 0.12, 1.0)
    box('Pearl', (0.8, 0.8, 0.8), (0, 4.65, 0.2), 'Accent', m='Glass')
    emit('sparkle', (0, 4.65, 0.2), (1.2, 1.0, 1.0))


def p_WhirlpoolWaterlily():
    body_coral()
    head('Body', (2.1, 1.8, 1.6))
    spokes_xz('LilyPetal', 8, 1.0, (0, 4.3, 0.2), (1.1, 0.3, 0.55), 'Accent', droop=-0.45)
    box('LilyHeart', (0.55, 0.4, 0.55), (0, 4.55, 0.2), YELLOW)
    ring_xz('Water', 12, 2.0, (0, 2.8, 0.2), (1.1, 0.3, 0.35), 'Body', alt=['Body', lighter((40, 190, 220), 0.4)], g='swirl', m='Glass')
    ring_xz('Water', 8, 1.45, (0, 5.2, 0.2), (1.0, 0.25, 0.3), lighter((40, 190, 220), 0.4), g='swirl2', m='Glass')
    spin('swirl', 'y', (0, 2.8, 0.2), 1.6)
    spin('swirl2', 'y', (0, 5.2, 0.2), -2.0)
    emit('mist', (0, 2.8, 0.2), (4.0, 0.6, 4.0))


def p_LeviathanLotus():
    body_coral()
    head('Body', (2.1, 1.8, 1.6))
    spokes_xz('Lotus', 10, 1.5, (0, 4.4, 0.2), (1.6, 0.35, 0.7), 'Body', droop=-0.5)
    spokes_xz('LotusIn', 7, 0.9, (0, 4.85, 0.2), (1.1, 0.3, 0.55), lighter((30, 170, 200), 0.45), droop=-0.7, phase=0.3)
    for k in range(9):
        a = k * TAU / 9
        box('Serpent', (0.75, 0.55, 0.55), (math.cos(a) * 2.2, 3.0 + k * 0.28, math.sin(a) * 2.2 + 0.2), (60, 200, 170), (0, -a, 0), g='coil')
        if k % 2 == 0:
            box('Fin', (0.3, 0.4, 0.15), (math.cos(a) * 2.2, 3.4 + k * 0.28, math.sin(a) * 2.2 + 0.2), 'Accent', (0, -a, 0), g='coil')
    box('SerpentHead', (0.8, 0.7, 0.9), (2.1, 5.6, 0.6), (60, 200, 170), g='coil')
    box('SerpentEye', (0.15, 0.15, 0.08), (2.0, 5.75, 0.12), INK, g='coil')
    spin('coil', 'y', (0, 4.0, 0.2), 0.35)
    box('Crown', (0.6, 0.6, 0.6), (0, 5.3, 0.2), 'Accent', m='Metal')
    emit('sparkle', (0, 4.6, 0.2), (3.6, 2.4, 3.6))


# =================================================================================
# 10 CANDY CANYON (new)
# =================================================================================

def p_JellybeanJumper():
    body_candy()
    box('Bean', (2.3, 1.6, 1.6), (0, 3.3, 0), 'Body', m='Glass')
    box('Bean', (1.9, 2.0, 1.6), (0, 3.4, 0.05), 'Body', m='Glass')
    box('Shine', (0.5, 0.25, 0.08), (-0.6, 4.1, -0.82), WHITE)
    sprig((0, 4.4, 0.1), c_stem='Accent', c_leaf='Accent', h=0.6)
    flag(hopFace='hop')


def p_DonutDaisy():
    body_candy()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Donut', 10, 1.65, (0, 3.35, 0.35), (1.0, 1.05, 0.9), 'Body', d=-0.05)
    ring_xy('Icing', 10, 1.65, (0, 3.35, 0.0), (0.9, 0.75, 0.3), 'Accent')
    cols = [YELLOW, SKY, WHITE, (120, 230, 120)]
    for k in range(8):
        a = k * TAU / 8 + 0.3
        box('Sprinkle', (0.12, 0.32, 0.08), (math.cos(a) * 1.7, 3.35 + math.sin(a) * 1.7, -0.18), cols[k % 4], (0, 0, a))


def p_TaffyTwister():
    body_candy()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(8):
        a = k * 0.8
        box('Taffy', (0.7, 0.42, 0.7), (math.cos(a) * 0.35, 4.4 + k * 0.32, math.sin(a) * 0.35 + 0.2), 'Body' if k % 2 else 'Accent', (0, a, 0), g='twist')
    spin('twist', 'y', (0, 5.0, 0.2), 1.2)
    for s in (-1, 1):
        box('WrapEnd', (0.6, 0.8, 0.2), (1.35 * s, 3.3, 0.3), 'Accent', (0, 0, 0.5 * s))


def p_CupcakeClover():
    body_candy()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(3):
        blob('Frosting', (0, 4.35 + k * 0.4, 0.15), 2.2 - k * 0.6, 0.5, 1.8 - k * 0.45, 'Accent')
    box('Cherry', (0.5, 0.5, 0.5), (0, 5.55, 0.15), RED)
    box('CherryStem', (0.08, 0.4, 0.08), (0.1, 5.95, 0.15), (90, 160, 60), (0, 0, -0.3))
    for s in (-1, 1):
        box('CloverLeaf', (0.7, 0.6, 0.15), (0.7 * s, 6.1, 0.15), (110, 200, 90), (0, 0, 0.5 * s))


def p_GingerbreadGuardian():
    body_candy()
    head('Body', (2.2, 1.9, 1.6), round_=False)
    box('HeadTop', (1.7, 0.35, 1.5), (0, 4.4, 0), 'Body')
    arc_xy('Icing', 1.18, 0.15, 0.1, (0, 3.3, -0.83), 'Accent', 10, a0=PI * 0.05, a1=PI * 0.95)
    for y in (2.6,):
        box('IcingSmile', (1.2, 0.12, 0.08), (0, y, -0.83), 'Accent')
    for s in (-1, 1):
        box('GumdropEar', (0.55, 0.55, 0.55), (1.05 * s, 4.55, 0.1), RED if s < 0 else (120, 230, 120))
    box('Shield', (1.1, 1.3, 0.2), (1.75, 2.1, -0.4), (205, 130, 70))
    box('ShieldIcing', (0.9, 0.12, 0.06), (1.75, 2.5, -0.52), 'Accent')
    box('ShieldIcing', (0.12, 0.9, 0.06), (1.75, 2.1, -0.52), 'Accent')
    box('Spear', (0.15, 2.6, 0.15), (-1.8, 2.8, -0.2), (255, 250, 245))
    for k in range(4):
        box('SpearStripe', (0.17, 0.25, 0.17), (-1.8, 1.9 + k * 0.6, -0.2), RED)


def p_SundaeSultan():
    body_candy()
    head('Body', (2.1, 1.8, 1.6))
    box('Bowl', (2.6, 0.5, 2.1), (0, 4.35, 0.15), (220, 240, 255), m='Glass')
    cols = ['Body', (255, 170, 200), (150, 95, 60)]
    for k, (x, y) in enumerate(((-0.65, 4.95), (0.65, 4.95), (0, 5.6))):
        blob('Scoop', (x, y, 0.15), 1.2, 0.9, 1.2, cols[k])
    box('Drizzle', (1.6, 0.18, 1.3), (0, 5.5, 0.15), (150, 95, 60))
    box('Cherry', (0.5, 0.5, 0.5), (0, 6.25, 0.15), 'Accent')
    for s in (-1, 1):
        box('Wafer', (0.35, 1.3, 0.25), (1.05 * s, 5.6, 0.4), (240, 200, 130), (0, 0, -0.45 * s))
    emit('sugar', (0, 5.5, 0.15), (2.4, 1.6, 2.0))


def p_BonbonBaron():
    body_candy()
    head('Body', (2.1, 1.8, 1.6))
    blob('Bonbon', (0, 5.1, 0.2), 1.9, 1.5, 1.7, 'Accent', m='Metal')
    for s in (-1, 1):
        for k in range(3):
            box('Wrapper', (0.35, 0.9 - k * 0.15, 0.7), (1.15 * s + 0.3 * s * k, 5.1, 0.2), 'Accent', (0, 0, 0.35 * s * (k - 1)), m='Metal', g='wrap%d' % (s + 2))
    spin('wrap1', 'x', (-1.4, 5.1, 0.2), 1.5)
    spin('wrap3', 'x', (1.4, 5.1, 0.2), -1.5)
    box('Monocle', (0.5, 0.5, 0.06), (0.45, 3.5, -0.88), GOLD_LIGHT, m='Glass')
    box('TopHat', (1.0, 0.8, 0.9), (0, 6.25, 0.2), INK)
    box('HatBrim', (1.4, 0.15, 1.3), (0, 5.85, 0.2), INK)


def p_ConfectionColossus():
    body_candy()
    head('Body', (2.1, 1.8, 1.6))
    box('CastleWall', (3.0, 1.0, 1.4), (0, 4.7, 0.3), (255, 240, 245))
    for x in (-1.2, -0.4, 0.4, 1.2):
        box('Battlement', (0.45, 0.4, 1.4), (x, 5.4, 0.3), 'Body')
    box('Gate', (0.8, 0.7, 0.08), (0, 4.6, -0.42), (150, 95, 60))
    for s in (-1, 1):
        box('Tower', (0.7, 2.2, 0.7), (1.6 * s, 5.3, 0.3), (255, 220, 235))
        box('TowerTop', (0.9, 0.5, 0.9), (1.6 * s, 6.5, 0.3), 'Accent')
        box('PopStick', (0.12, 1.0, 0.12), (1.6 * s, 7.2, 0.3), WHITE)
        g = 'popL' if s < 0 else 'popR'
        box('Pop', (0.9, 0.9, 0.2), (1.6 * s, 7.9, 0.3), 'Body', g=g)
        box('PopSwirl', (0.5, 0.5, 0.22), (1.6 * s, 7.9, 0.3), 'Accent', (0, 0, 0.785), g=g)
        spin(g, 'z', (1.6 * s, 7.9, 0.3), 1.4 * s)
    box('Flag', (0.6, 0.4, 0.08), (0.3, 6.1, 0.3), 'Accent')
    box('FlagPole', (0.08, 0.8, 0.08), (0, 5.95, 0.3), WHITE)
    emit('sugar', (0, 6.0, 0.3), (4.0, 2.4, 1.6))


# =================================================================================
# 11 BLOSSOM HILLS (new)
# =================================================================================

def p_MatchaMuffin():
    body_blossom()
    head('Body', (2.1, 1.8, 1.6))
    box('Cup', (2.0, 0.9, 1.7), (0, 4.6, 0.2), 'Accent', m='Main')
    box('CupBand', (2.05, 0.18, 1.75), (0, 4.75, 0.2), (70, 130, 230))
    box('Tea', (1.8, 0.1, 1.5), (0, 5.06, 0.2), (150, 210, 110), m='Glass')
    box('Handle', (0.25, 0.6, 0.6), (1.15, 4.6, 0.2), 'Accent')
    for x, z in ((-0.4, 0.0), (0.35, 0.3)):
        box('TeaLeaf', (0.6, 0.18, 0.4), (x, 5.2, z + 0.2), (110, 190, 80), (0, x, 0.3))
    emit('mist', (0, 5.4, 0.2), (1.4, 1.0, 1.2))


def p_FanFern():
    body_blossom()
    head('Body', (2.1, 1.8, 1.6))
    for s in (-1, 1):
        g = 'fanL' if s < 0 else 'fanR'
        for k in range(5):
            a = PI * 0.15 + k * PI * 0.35 / 4
            box('FanRib', (0.36, 1.7, 0.12), (s * (1.15 + math.cos(a) * 0.9), 4.0 + math.sin(a) * 0.9, 0.4), 'Body' if k % 2 else 'Accent', (0, 0, s * (a - PI / 2)), g=g)
        box('FanHub', (0.25, 0.25, 0.2), (s * 1.2, 3.85, 0.4), WOOD_DARK, g=g)
    swing('fanL', 'z', (-1.2, 3.85, 0.4), 0.15, 2.2)
    swing('fanR', 'z', (1.2, 3.85, 0.4), -0.15, 2.2)
    for x in (-0.3, 0.3):
        box('Frond', (0.3, 1.0, 0.2), (x, 4.8, 0.2), (110, 200, 90), (0, 0, -x))


def p_BonsaiBuddy():
    body_blossom()
    head('Body', (2.1, 1.8, 1.6))
    box('Tray', (2.6, 0.2, 1.8), (0, 4.3, 0.2), 'Accent', m='Trim')
    box('TrunkA', (0.4, 0.8, 0.4), (-0.2, 4.75, 0.2), 'Accent', (0, 0, 0.35))
    box('TrunkB', (0.35, 0.7, 0.35), (0.25, 5.3, 0.2), 'Accent', (0, 0, -0.5))
    for x, y, s in ((-0.7, 5.35, 0.9), (0.75, 5.75, 1.0), (0.0, 6.0, 0.7)):
        blob('Pad', (x, y, 0.2), 1.3 * s, 0.45, 1.1 * s, 'Body')
    box('Pebble', (0.3, 0.2, 0.3), (0.8, 4.5, -0.3), STONE)


def p_OrigamiOrchid():
    body_blossom()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(6):
        a = PI / 2 + k * TAU / 6
        box('Fold', (0.9, 1.3, 0.1), (math.cos(a) * 1.5, 3.35 + math.sin(a) * 1.5, 0.35), 'Body' if k % 2 else 'Accent', (0.2, 0, a - PI / 2))
    box('CraneBody', (1.0, 0.45, 0.6), (0, 5.1, 0.2), 'Body', g='crane')
    for s in (-1, 1):
        box('CraneWing', (1.2, 0.1, 0.7), (0.8 * s, 5.4, 0.2), 'Accent', (0, 0, 0.5 * s), g='crane')
    box('CraneNeck', (0.15, 0.8, 0.15), (-0.55, 5.55, 0.2), 'Body', (0, 0, 0.5), g='crane')
    bob('crane', 0.15, 1.5)


def p_PagodaPeony():
    body_blossom()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(3):
        w = 3.0 - k * 0.7
        y = 4.4 + k * 0.75
        box('Roof', (w, 0.25, w * 0.75), (0, y, 0.2), 'Accent')
        for s in (-1, 1):
            box('RoofTip', (0.3, 0.25, 0.3), (s * w / 2, y + 0.15, 0.2), 'Accent', (0, 0, 0.5 * s))
        box('Floor', (w * 0.6, 0.45, w * 0.45), (0, y + 0.35, 0.2), (255, 235, 220))
    box('Spire', (0.15, 0.7, 0.15), (0, 6.8, 0.2), GOLD, m='Metal')
    for x in (-1.4, 1.4):
        blob('Peony', (x, 3.0, 0.5), 0.9, 0.8, 0.8, 'Body')
    emit('petals', (0, 5.5, 0.2), (3.0, 2.0, 2.0))


def p_ToriiTulip():
    body_blossom()
    head('Body', (2.0, 1.8, 1.6))
    for k in range(5):
        a = PI * 0.15 + k * PI * 0.7 / 4
        box('TulipPetal', (0.65, 1.3, 0.3), (math.cos(a) * 1.05, 4.3 + math.sin(a) * 0.4, 0.3), 'Accent', (0, 0, a - PI / 2))
    for s in (-1, 1):
        box('Pillar', (0.4, 3.6, 0.4), (2.0 * s, 3.4, 0.6), 'Body')
    box('Kasagi', (5.2, 0.4, 0.55), (0, 5.4, 0.6), 'Body')
    for s in (-1, 1):
        box('KasagiTip', (0.6, 0.3, 0.55), (2.7 * s, 5.55, 0.6), 'Body', (0, 0, 0.3 * s))
    box('Nuki', (4.4, 0.3, 0.35), (0, 4.7, 0.6), 'Body')
    box('Tablet', (0.6, 0.6, 0.12), (0, 5.05, 0.38), GOLD, m='Metal')


def p_DragonKiteDahlia():
    body_blossom()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Dahlia', 14, 1.6, (0, 3.35, 0.35), (0.45, 1.0, 0.35), 'Body', alt=['Body', 'Accent'])
    box('DragonHead', (1.2, 1.0, 1.0), (1.5, 5.6, 0.4), 'Body')
    box('Snout', (0.6, 0.45, 0.8), (2.15, 5.45, 0.4), 'Accent')
    for s in (-1, 1):
        box('Horn', (0.15, 0.6, 0.15), (1.3, 6.3, 0.4 + 0.3 * s), GOLD, (0.3 * s, 0, 0.3), m='Metal')
    for k in range(7):
        box('Tail', (0.6, 0.5, 0.45), (0.8 - k * 0.55, 5.3 + math.sin(k * 1.1) * 0.35, 0.4), 'Body' if k % 2 else 'Accent', g='tail')
    swing('tail', 'y', (1.2, 5.4, 0.4), 0.18, 1.6)


def p_HanamiEmpress():
    body_blossom()
    head('Body', (2.1, 1.8, 1.6))
    box('Trunk', (0.6, 1.2, 0.6), (0, 4.7, 0.3), (150, 95, 60))
    for s in (-1, 1):
        box('Branch', (1.5, 0.3, 0.3), (0.8 * s, 5.3, 0.3), (150, 95, 60), (0, 0, -0.4 * s))
    for x, y, sz in ((0, 6.2, 1.0), (-1.5, 5.7, 0.8), (1.5, 5.7, 0.8), (-0.8, 6.6, 0.6), (0.8, 6.6, 0.6)):
        blob('Bloom', (x, y, 0.3), 1.8 * sz, 1.1 * sz, 1.6 * sz, 'Body')
    for s in (-1, 1):
        box('LanternCord', (0.06, 0.5, 0.06), (1.7 * s, 5.1, -0.1), INK, g='lantern')
        box('Lantern', (0.5, 0.65, 0.5), (1.7 * s, 4.6, -0.1), (240, 70, 60), g='lantern')
        box('LanternBand', (0.55, 0.12, 0.55), (1.7 * s, 4.6, -0.1), 'Accent', g='lantern')
    swing('lantern', 'z', (0, 5.3, -0.1), 0.06, 1.3)
    emit('petals', (0, 6.0, 0.3), (4.4, 2.0, 2.6))


# =================================================================================
# 12 CRYSTAL CLIFFS (new)
# =================================================================================

def p_AmberAcorn():
    body_crystal()
    blob('Head', (0, 3.2, 0), 2.1, 1.9, 1.6, 'Body', m='Glass')
    box('Cap', (2.4, 0.6, 1.9), (0, 4.35, 0.05), 'Accent')
    box('Cap', (1.9, 0.4, 1.5), (0, 4.75, 0.05), lighter((150, 95, 50), 0.15))
    box('CapStem', (0.25, 0.45, 0.25), (0, 5.15, 0.05), 'Accent')
    box('Bug', (0.3, 0.2, 0.08), (0.5, 2.6, -0.82), (255, 230, 150), m='Glass')


def p_RubyRadish():
    body_crystal()
    head('Body', (2.1, 1.8, 1.6), m='Glass')
    box('Facet', (1.6, 0.3, 1.4), (0, 2.3, 0), 'Body', m='Glass', d=-0.1)
    box('Tip', (0.6, 0.5, 0.6), (0, 2.0, 0.2), 'Body', m='Glass', d=-0.15)
    for x, a in ((-0.45, 0.35), (0, 0), (0.45, -0.35)):
        box('Leaf', (0.45, 1.3, 0.2), (x, 4.75, 0.1), 'Accent', (0, 0, a))
    emit('sparkle', (0, 3.3, 0), (2.0, 1.6, 1.4))


def p_EmeraldElf():
    body_crystal()
    head('Body', (2.1, 1.8, 1.6), m='Glass')
    for k in range(4):
        box('ElfCap', (1.8 - k * 0.42, 0.45, 1.5 - k * 0.35), (0.1 * k, 4.4 + k * 0.42, 0.1), 'Body' if k % 2 == 0 else lighter((40, 200, 110), 0.3), m='Glass')
    box('CapTip', (0.25, 0.4, 0.25), (0.5, 6.1, 0.1), 'Accent', (0, 0, -0.6), m='Glass')
    for s in (-1, 1):
        box('Ear', (0.6, 0.3, 0.2), (1.25 * s, 3.6, 0.0), 'Body', (0, 0, -0.4 * s), m='Glass')
    box('Shard', (0.4, 0.9, 0.4), (-1.5, 4.6, 0.6), 'Body', (0, 0, 0.3), m='Glass')


def p_JadeJuniper():
    body_crystal()
    head('Body', (2.1, 1.8, 1.6), m='Glass')
    for k in range(4):
        box('Tier', (2.6 - k * 0.55, 0.45, 2.0 - k * 0.4), (0, 4.45 + k * 0.55, 0.15), 'Body', m='Glass', d=0.08 * k)
        box('TierEdge', (2.7 - k * 0.55, 0.12, 2.1 - k * 0.4), (0, 4.25 + k * 0.55, 0.15), 'Accent', m='Metal')
    box('Star', (0.4, 0.4, 0.4), (0, 6.75, 0.15), 'Accent', (0, 0, 0.785), m='Metal')


def p_ChandelierChrysanthemum():
    body_crystal()
    head('Body', (2.1, 1.8, 1.6))
    spokes_xz('Petal', 12, 1.3, (0, 4.4, 0.2), (1.4, 0.25, 0.4), 'Body', droop=-0.3, m='Glass')
    box('Hub', (0.6, 0.4, 0.6), (0, 4.6, 0.2), 'Accent', m='Metal')
    for k in range(6):
        a = k * TAU / 6
        x, z = math.cos(a) * 1.85, math.sin(a) * 1.85 + 0.2
        if z < -0.5:
            continue
        box('Chain', (0.06, 0.6, 0.06), (x, 4.0, z), 'Accent', m='Metal', g='drops')
        box('Drop', (0.3, 0.6, 0.3), (x, 3.45, z), 'Body', (0, 0.785, 0), m='Glass', g='drops')
    swing('drops', 'x', (0, 4.4, 0.2), 0.05, 1.6)
    emit('sparkle', (0, 4.2, 0.2), (3.6, 1.6, 3.6))


def p_KaleidoCrown():
    body_crystal()
    head('Body', (2.1, 1.8, 1.6))
    cols = [(90, 220, 255), (255, 120, 160), (255, 220, 70), (110, 230, 150), (255, 160, 80), WHITE]
    for k in range(12):
        a = k * TAU / 12
        box('Shard', (0.5, 1.3, 0.25), (math.cos(a) * 1.4, 5.3 + math.sin(a) * 1.4, 0.4), cols[k % 6], (0, 0, a - PI / 2), m='Glass', g='kaleido')
    box('Lens', (1.0, 1.0, 0.3), (0, 5.3, 0.4), 'Body', (0, 0, 0.785), m='Glass', g='kaleido')
    spin('kaleido', 'z', (0, 5.3, 0.4), 0.8)
    box('CrownBand', (2.3, 0.35, 1.8), (0, 4.3, 0.05), GOLD, m='Metal')


def p_PrismPinnacle():
    body_crystal()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(5):
        box('Spire', (1.3 - k * 0.22, 0.75, 1.3 - k * 0.22), (0, 4.6 + k * 0.7, 0.2), 'Body', (0, 0.785 * (k % 2), 0), m='Glass')
    box('SpireTip', (0.25, 0.6, 0.25), (0, 8.1, 0.2), 'Accent', m='Glass')
    for k in range(3):
        a = k * TAU / 3
        box('Prism', (0.5, 0.8, 0.5), (math.cos(a) * 1.8, 5.8, math.sin(a) * 1.8 + 0.2), 'Accent' if k % 2 else (120, 230, 255), (0, a, 0.4), m='Glass', g='orbit')
    spin('orbit', 'y', (0, 5.8, 0.2), 1.0)
    emit('stars', (0, 6.0, 0.2), (3.0, 3.0, 3.0))


def p_DiamondDynasty():
    body_crystal()
    head('Body', (2.1, 1.8, 1.6))
    box('Diamond', (2.0, 0.6, 2.0), (0, 5.4, 0.2), 'Body', (0, 0.785, 0), m='Glass')
    for k in range(3):
        box('Pavilion', (1.6 - k * 0.5, 0.35, 1.6 - k * 0.5), (0, 5.0 - k * 0.3, 0.2), 'Body', (0, 0.785, 0), m='Glass', d=-0.05 * k)
    box('Table', (1.2, 0.3, 1.2), (0, 5.85, 0.2), lighter((240, 252, 255), 0.5), (0, 0.785, 0), m='Glass')
    ring_xz('Gem', 10, 2.0, (0, 4.4, 0.2), (0.4, 0.4, 0.4), 'Accent', alt=['Accent', (255, 140, 170), (255, 220, 70)], m='Glass', g='ring')
    spin('ring', 'y', (0, 4.4, 0.2), 0.7)
    box('Band', (2.3, 0.3, 1.8), (0, 4.3, 0.05), GOLD, m='Metal')
    emit('sparkle', (0, 5.4, 0.2), (2.6, 1.4, 2.6))


# =================================================================================
# 13 RAINBOW FALLS (new)
# =================================================================================

RAINBOW = [(240, 70, 70), (255, 150, 40), (255, 222, 60), (110, 210, 90), (70, 170, 255), (90, 210, 230), (255, 130, 180)]


def p_PuddlePansy():
    body_rainbow()
    head('Body', (2.1, 1.8, 1.6))
    for k, (x, y) in enumerate(((-0.95, 4.35), (0.95, 4.35), (-0.85, 2.4), (0.85, 2.4))):
        box('PansyPetal', (1.1, 1.0, 0.25), (x, y, 0.45), 'Body' if k < 2 else lighter((255, 210, 80), 0.3))
    box('PansyPetal', (1.2, 1.1, 0.25), (0, 4.6, 0.55), 'Body', d=-0.08)
    ring_xz('Ripple', 10, 1.9, (0, 0.35, 0), (1.1, 0.12, 0.2), 'Accent', g='ripple', m='Glass')
    bob('ripple', 0.05, 2.0)


def p_RainbootRadish():
    body_rainbow()
    head('Body', (2.0, 1.8, 1.6))
    for x, a in ((-0.4, 0.3), (0.05, 0), (0.45, -0.3)):
        box('Leaf', (0.45, 1.2, 0.2), (x, 4.75, 0.1), (110, 210, 90), (0, 0, a))
    box('Boot', (1.3, 1.6, 1.2), (1.7, 1.3, 0.2), 'Accent')
    box('BootToe', (0.8, 0.6, 1.2), (2.1, 0.6, -0.2), 'Accent')
    box('BootCuff', (1.4, 0.25, 1.3), (1.7, 2.1, 0.2), lighter((255, 225, 60), 0.3))
    for k in range(2):
        box('Drop', (0.2, 0.3, 0.2), (-1.4 + k * 0.4, 5.2 + k * 0.3, -0.2), SKY, g='drops', m='Glass')
    bob('drops', 0.2, 2.4)


def p_DropletDaffodil():
    body_rainbow()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Petal', 6, 1.5, (0, 3.35, 0.4), (0.9, 1.3, 0.3), 'Body')
    box('Trumpet', (1.0, 1.0, 1.0), (0, 4.85, 0.2), lighter((255, 230, 70), 0.0), d=-0.1)
    box('TrumpetRim', (1.25, 0.2, 1.25), (0, 5.4, 0.2), (255, 180, 60))
    for k, x in enumerate((-1.6, 1.6, -1.2, 1.2)):
        box('Drip', (0.25, 0.35, 0.25), (x, 2.0 + (k % 2) * 0.4, 0.3), 'Accent', m='Glass', g='drip')
    bob('drip', 0.25, 2.8)


def p_SpectrumSprout():
    body_rainbow()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(7):
        a = PI * 0.12 + k * PI * 0.76 / 6
        box('Band', (0.45, 2.0, 0.2), (math.cos(a) * 1.5, 4.0 + math.sin(a) * 1.5, 0.4), RAINBOW[k], (0, 0, a - PI / 2), g='fan')
    swing('fan', 'z', (0, 4.0, 0.4), 0.06, 1.4)


def p_GoldPotPoppy():
    body_rainbow()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(5):
        a = PI * 0.1 + k * PI * 0.8 / 4
        box('PoppyPetal', (1.0, 1.1, 0.3), (math.cos(a) * 1.15, 4.25 + math.sin(a) * 0.7, 0.3), 'Body')
    box('PoppyHeart', (0.55, 0.4, 0.55), (0, 4.5, 0.1), INK)
    box('Pot', (2.0, 1.0, 1.6), (1.9, 1.5, 0.3), INK, m='Metal')
    box('PotRim', (2.2, 0.2, 1.8), (1.9, 2.05, 0.3), (90, 95, 110), m='Metal')
    for x, y in ((1.5, 2.25), (1.95, 2.35), (2.4, 2.25), (1.7, 2.55), (2.2, 2.5)):
        box('Coin', (0.4, 0.4, 0.12), (x, y, 0.0), 'Accent', (0, 0, 0.2), m='Metal')
    emit('sparkle', (1.9, 2.4, 0.3), (1.8, 0.8, 1.4))


def p_WaterwheelWillow():
    body_rainbow()
    head('Body', (2.1, 1.8, 1.6))
    for k, x in enumerate((-1.2, -0.6, 0.0, 0.6, 1.2)):
        box('Weep', (0.3, 2.0 - abs(x) * 0.3, 0.25), (x, 4.6 - abs(x) * 0.15, 0.6), 'Body', g='weep')
    blob('WillowTop', (0, 5.5, 0.4), 3.0, 0.8, 1.8, 'Body')
    swing('weep', 'z', (0, 5.4, 0.6), 0.05, 1.2)
    for k in range(8):
        a = k * TAU / 8
        box('Paddle', (0.25, 0.9, 0.6), (-2.3 + math.cos(a) * 0.9, 2.4 + math.sin(a) * 0.9, 0.3), WOOD, (0, 0, a), g='wheel', m='Trim')
    box('Axle', (0.3, 0.3, 0.8), (-2.3, 2.4, 0.3), WOOD_DARK, m='Trim')
    spin('wheel', 'z', (-2.3, 2.4, 0.3), 1.2)
    emit('mist', (-2.3, 1.6, 0.3), (1.4, 0.6, 1.0))


def p_SevenfoldSovereign():
    body_rainbow()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(7):
        arc_xy('Arch', 2.6 - k * 0.22, 0.24, 0.5, (0, 4.0, 0.5), RAINBOW[k], 5, a0=0.1, a1=PI - 0.1)
    box('Crown', (1.6, 0.4, 1.4), (0, 4.4, 0.05), 'Accent', m='Metal')
    emit('sparkle', (0, 5.5, 0.5), (5.0, 2.4, 1.0))


def p_RainbowBridgeBloom():
    body_rainbow()
    head('Body', (2.1, 1.8, 1.6))
    spokes_xz('Bloom', 8, 1.3, (0, 4.4, 0.2), (1.5, 0.32, 0.7), 'Body', droop=-0.45, alt=['Body', 'Accent'])
    box('BloomHeart', (0.6, 0.5, 0.6), (0, 4.7, 0.2), YELLOW)
    for k, c in enumerate(RAINBOW[::2]):
        arc_xy('Bridge', 3.3 - k * 0.3, 0.3, 0.4, (0, 3.2, 1.0), c, 6, a0=0.0, a1=PI)
    for s in (-1, 1):
        for j in range(2):
            box('Fall', (0.5, 0.5, 0.3), (3.2 * s, 2.8 - j * 0.6, 1.0), lighter(SKY, 0.3 * (j % 2)), m='Glass', g='fall')
    bob('fall', 0.12, 3.0)
    emit('mist', (0, 0.8, 1.0), (6.0, 0.8, 1.4))


# =================================================================================
# 14 CLOCKWORK GARDEN (new)
# =================================================================================

def gear(n, center, R, teeth, depth, c, g=None, m='Metal'):
    """A flat gear facing the camera: a hub and teeth round it."""
    cx, cy, cz = center
    box(n, (R * 1.4, R * 1.4, depth), center, c, m=m, g=g)
    box(n, (R * 1.4, R * 1.4, depth), center, c, (0, 0, 0.785), m=m, g=g)
    for k in range(teeth):
        a = k * TAU / teeth
        box(n + 'Tooth', (0.3, 0.35, depth), (cx + math.cos(a) * R, cy + math.sin(a) * R, cz), c, (0, 0, a), m=m, g=g)


def p_BoltBud():
    body_clock()
    head('Body', (2.1, 1.8, 1.6), m='Metal')
    for k in range(6):
        a = k * TAU / 6
        box('NutSide', (1.25, 0.5, 0.2), (math.cos(a) * 1.1, 4.4, math.sin(a) * 1.1 + 0.1), 'Accent', (0, -a + PI / 2, 0), m='Metal')
    box('BoltHead', (1.2, 0.5, 1.2), (0, 4.75, 0.1), 'Body', m='Metal', d=0.1)
    box('Slot', (0.9, 0.12, 0.2), (0, 5.02, 0.1), INK)
    sprig((0.3, 5.0, 0.1), h=0.5)


def p_WindupWallflower():
    body_clock()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Petal', 8, 1.5, (0, 3.35, 0.35), (0.65, 1.1, 0.35), 'Body', alt=['Body', lighter((255, 150, 70), 0.35)])
    box('KeyStem', (0.3, 0.3, 1.0), (0, 3.8, 1.2), 'Accent', m='Metal')
    for k in range(2):
        box('KeyBow', (1.6 if k == 0 else 0.5, 0.5 if k == 0 else 1.6, 0.2), (0, 3.8, 1.8), 'Accent', m='Metal', g='key')
    spin('key', 'z', (0, 3.8, 1.8), 1.8)


def p_HourglassHosta():
    body_clock()
    head('Body', (2.1, 1.8, 1.6))
    for s in (-1, 1):
        for k in range(2):
            box('Hosta', (1.4, 0.3, 0.8), (1.5 * s, 3.4 + k * 0.7, 0.3), lighter((90, 190, 110), 0.2 * k), (0, 0, s * (0.4 + k * 0.3)))
    box('GlassTop', (0.9, 0.7, 0.9), (0, 5.15, 0.2), (220, 240, 255), m='Glass', g='glass')
    box('GlassBot', (0.9, 0.7, 0.9), (0, 4.35, 0.2), (220, 240, 255), m='Glass', g='glass')
    box('Sand', (0.6, 0.35, 0.6), (0, 4.25, 0.2), 'Accent', g='glass')
    box('Neck', (0.3, 0.2, 0.3), (0, 4.75, 0.2), (220, 240, 255), m='Glass', g='glass')
    for y in (3.95, 5.55):
        box('Cap', (1.2, 0.15, 1.2), (0, y, 0.2), BRASS, m='Metal', g='glass')
    swing('glass', 'z', (0, 4.75, 0.2), 0.25, 0.8)


def p_CuckooClover():
    body_clock()
    head('Body', (2.1, 1.8, 1.6))
    box('House', (2.0, 1.4, 1.4), (0, 4.95, 0.3), 'Accent', m='Trim')
    for s in (-1, 1):
        box('Roof', (1.4, 0.25, 1.6), (0.6 * s, 5.85, 0.3), (120, 80, 45), (0, 0, -0.55 * s), m='Trim')
    box('ClockFace', (0.8, 0.8, 0.1), (0, 4.75, -0.42), CREAM)
    box('Hand', (0.08, 0.35, 0.06), (0, 4.85, -0.48), INK)
    box('Door', (0.4, 0.4, 0.08), (0, 5.4, -0.42), INK)
    box('Bird', (0.4, 0.35, 0.5), (0, 5.4, -0.6), YELLOW, g='bird')
    box('BirdBeak', (0.15, 0.1, 0.2), (0, 5.4, -0.9), ORANGE, g='bird')
    bob('bird', 0.08, 3.5)
    for k in range(3):
        a = PI / 2 + k * TAU / 3
        box('CloverLeaf', (0.55, 0.55, 0.15), (math.cos(a) * 0.4, 6.4 + math.sin(a) * 0.4, 0.3), 'Body')


def p_GyroGardenia():
    body_clock()
    head('Body', (2.1, 1.8, 1.6))
    spokes_xz('Petal', 8, 0.95, (0, 4.4, 0.2), (1.1, 0.3, 0.6), 'Body', droop=-0.5)
    box('Bud', (0.5, 0.5, 0.5), (0, 4.7, 0.2), CREAM)
    ring_xz('RingA', 14, 2.0, (0, 4.6, 0.2), (0.9, 0.18, 0.18), 'Accent', g='ringA', m='Metal')
    spin('ringA', 'y', (0, 4.6, 0.2), 1.2)
    for k in range(12):
        a = k * TAU / 12
        box('RingB', (0.18, 0.8, 0.18), (math.cos(a) * 1.6, 4.6 + math.sin(a) * 1.6, 0.9), BRASS, (0, 0, a), g='ringB', m='Metal')
    spin('ringB', 'z', (0, 4.6, 0.9), -0.8)


def p_SteamworkSunflower():
    body_clock()
    head('Body', (2.1, 1.8, 1.6))
    gear('Gear', (0, 3.35, 0.45), 1.75, 14, 0.4, 'Body', g='gear')
    spin('gear', 'z', (0, 3.35, 0.45), 0.6)
    for s in (-1, 1):
        box('Pipe', (0.35, 1.6, 0.35), (1.0 * s, 5.4, 0.6), 'Accent', m='Metal')
        box('PipeCap', (0.5, 0.2, 0.5), (1.0 * s, 6.25, 0.6), BRASS_DARK, m='Metal')
    emit('mist', (0, 6.5, 0.6), (2.4, 1.0, 1.0))


def p_OrreryOak():
    body_clock()
    head('Body', (2.1, 1.8, 1.6))
    box('Trunk', (0.6, 0.9, 0.6), (0, 4.6, 0.3), (150, 95, 60))
    blob('Canopy', (0, 5.6, 0.3), 2.6, 1.2, 2.0, 'Body')
    box('Sun', (0.7, 0.7, 0.7), (0, 6.6, 0.3), GOLD, m='Metal')
    for k, (r, c) in enumerate(((1.4, (120, 200, 255)), (2.0, (255, 150, 90)), (2.6, 'Accent'))):
        g = 'orb%d' % k
        box('Arm', (r, 0.08, 0.08), (r / 2, 6.6, 0.3), BRASS, m='Metal', g=g)
        box('Planet', (0.45, 0.45, 0.45), (r, 6.6, 0.3), c, m='Metal', g=g)
        spin(g, 'y', (0, 6.6, 0.3), 1.4 - k * 0.35)


def p_ChronoColossus():
    body_clock()
    head('Body', (2.1, 1.8, 1.6))
    box('Dial', (3.0, 3.0, 0.4), (0, 5.8, 0.6), CREAM)
    box('Dial', (3.0, 3.0, 0.4), (0, 5.8, 0.6), CREAM, (0, 0, 0.785))
    ring_xy('Rim', 12, 1.75, (0, 5.8, 0.6), (0.95, 0.3, 0.5), 'Body', m='Metal')
    for k in range(4):
        a = k * TAU / 4
        box('Tick', (0.12, 0.3, 0.1), (math.cos(a) * 1.3, 5.8 + math.sin(a) * 1.3, 0.38), INK, (0, 0, a))
    box('HourHand', (0.18, 0.8, 0.1), (0, 6.15, 0.33), INK, g='hour')
    box('MinHand', (0.12, 1.2, 0.1), (0, 6.35, 0.3), 'Accent', g='min')
    spin('hour', 'z', (0, 5.8, 0.33), -0.15)
    spin('min', 'z', (0, 5.8, 0.3), -1.2)
    box('Pin', (0.25, 0.25, 0.2), (0, 5.8, 0.25), BRASS, m='Metal')
    gear('BackGear', (1.6, 7.2, 0.9), 0.7, 8, 0.25, BRASS, g='bg')
    spin('bg', 'z', (1.6, 7.2, 0.9), 1.0)
    emit('sparkle', (0, 5.8, 0.6), (3.2, 3.2, 1.0))


# =================================================================================
# 15 STORM PLATEAU (new)
# =================================================================================

def bolt(n, at, c, scale=1.0, g=None, m=None):
    x, y, z = at
    box(n, (0.3 * scale, 0.8 * scale, 0.2), (x, y + 0.5 * scale, z), c, (0, 0, -0.4), g=g, m=m)
    box(n, (0.6 * scale, 0.2 * scale, 0.2), (x, y + 0.1 * scale, z), c, g=g, m=m)
    box(n, (0.3 * scale, 0.8 * scale, 0.2), (x + 0.1 * scale, y - 0.35 * scale, z), c, (0, 0, -0.4), g=g, m=m)


def p_SparkplugSprout():
    body_storm()
    head('Body', (2.0, 1.8, 1.6), m='Metal')
    box('Insulator', (1.2, 1.0, 1.2), (0, 4.7, 0.1), WHITE)
    for y in (4.5, 4.85):
        box('Rib', (1.3, 0.12, 1.3), (0, y, 0.1), lighter(SILVER, 0.2))
    box('Electrode', (0.25, 0.6, 0.25), (0, 5.5, 0.1), SILVER, m='Metal')
    bolt('Zap', (0.6, 5.9, 0.1), 'Accent', 0.7, g='zap', m='Glass')
    bob('zap', 0.1, 5.0)
    emit('spark', (0, 5.8, 0.1), (1.0, 0.6, 1.0))


def p_WindsockWildflower():
    body_storm()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Petal', 7, 1.45, (0, 3.35, 0.35), (0.7, 1.0, 0.3), 'Body')
    box('Pole', (0.15, 2.6, 0.15), (-1.6, 4.8, 0.4), SILVER, m='Metal')
    for k in range(4):
        box('Sock', (0.7, 0.6 - k * 0.08, 0.6 - k * 0.08), (-1.2 + k * 0.65, 5.9, 0.4), 'Accent' if k % 2 else 'Body', g='sock')
    swing('sock', 'y', (-1.6, 5.9, 0.4), 0.35, 1.8)
    emit('wind', (0, 5.0, 0.4), (3.0, 1.6, 1.2))


def p_HailstoneHops():
    body_storm()
    head('Body', (2.1, 1.8, 1.6))
    for x, y in ((-0.8, 4.7), (0.0, 5.1), (0.8, 4.7)):
        for k in range(3):
            box('HopScale', (0.8 - k * 0.2, 0.35, 0.8 - k * 0.2), (x, y - k * 0.3, 0.2), 'Body', (0, 0.785 * k, 0), d=0.08 * k)
    for x, y in ((-1.5, 5.6), (1.4, 5.9), (0.3, 6.2), (-0.6, 6.4)):
        box('Hail', (0.3, 0.3, 0.3), (x, y, 0.1), 'Accent', m='Glass', g='hail')
    bob('hail', 0.3, 2.2)


def p_RaincoatRose():
    body_storm()
    head('Body', (2.1, 1.8, 1.6))
    box('Hood', (2.5, 0.5, 1.9), (0, 4.4, 0.1), 'Accent', m='Soft')
    for s in (-1, 1):
        box('HoodSide', (0.3, 1.6, 1.9), (1.2 * s, 3.5, 0.1), 'Accent', m='Soft')
    blob('Rose', (0, 5.1, 0.2), 1.4, 1.0, 1.3, 'Body')
    ring_xz('RosePetal', 6, 0.6, (0, 5.3, 0.2), (0.7, 0.5, 0.25), lighter((240, 60, 70), 0.2))
    box('Toggle', (0.15, 0.3, 0.1), (0, 2.5, -0.9), WOOD_DARK)


def p_LightningRodLily():
    body_storm()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(6):
        a = PI / 2 + k * TAU / 6
        box('LilyPetal', (0.6, 1.4, 0.3), (math.cos(a) * 1.45, 3.35 + math.sin(a) * 1.45, 0.4), 'Body', (0.25, 0, a - PI / 2))
    box('Rod', (0.22, 3.0, 0.22), (0, 5.6, 0.3), 'Accent', m='Metal')
    box('RodBall', (0.45, 0.45, 0.45), (0, 7.2, 0.3), 'Accent', m='Metal')
    for s in (-1, 1):
        bolt('Bolt', (0.9 * s, 6.8, 0.3), YELLOW, 0.8, g='bolts', m='Glass')
    bob('bolts', 0.15, 4.0)
    emit('spark', (0, 7.2, 0.3), (1.4, 1.0, 1.4))


def p_TornadoTulip():
    body_storm()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(5):
        a = PI * 0.15 + k * PI * 0.7 / 4
        box('TulipPetal', (0.65, 1.3, 0.3), (math.cos(a) * 1.05, 4.3 + math.sin(a) * 0.4, 0.3), 'Accent', (0, 0, a - PI / 2))
    for k in range(4):
        ring_xz('Funnel', 6, 0.9 + k * 0.45, (0, 4.9 + k * 0.6, 0.3), (0.9 + k * 0.25, 0.3, 0.3), 'Body', phase=k * 0.5, g='funnel', m='Soft')
    spin('funnel', 'y', (0, 5.5, 0.3), 2.6)
    emit('wind', (0, 5.8, 0.3), (3.6, 2.6, 3.6))


def p_SupercellSequoia():
    body_storm()
    head('Body', (2.1, 1.8, 1.6))
    box('Trunk', (0.8, 2.2, 0.8), (0, 5.3, 0.3), (170, 100, 60))
    for k in range(3):
        box('Tier', (2.4 - k * 0.5, 0.5, 2.0 - k * 0.4), (0, 5.0 + k * 0.7, 0.3), 'Body', d=0.08 * k)
    for x, y, s in ((0, 7.3, 1.0), (-1.4, 7.0, 0.75), (1.4, 7.0, 0.75), (0, 7.9, 0.6)):
        blob('StormCloud', (x, y, 0.3), 2.0 * s, 0.9 * s, 1.6 * s, (205, 215, 230), m='Soft')
    bolt('Bolt', (0.7, 6.3, -0.2), 'Accent', 0.9, g='bolt', m='Glass')
    bob('bolt', 0.12, 4.5)
    emit('spark', (0, 7.0, 0.3), (3.0, 1.0, 1.6))


def p_StormeyeSovereign():
    body_storm()
    head('Body', (2.1, 1.8, 1.6))
    box('Eye', (1.5, 1.5, 0.4), (0, 5.9, 0.5), 'Accent', m='Glass')
    box('Eye', (1.5, 1.5, 0.4), (0, 5.9, 0.5), 'Accent', (0, 0, 0.785), m='Glass')
    ring_xy('Ray', 8, 1.25, (0, 5.9, 0.55), (0.25, 0.5, 0.3), YELLOW)
    for k in range(8):
        a = k * TAU / 8
        box('Cloud', (1.2, 0.85, 0.9), (math.cos(a) * 2.3, 5.9 + math.sin(a) * 2.3, 0.6), 'Body', (0, 0, a), m='Soft', g='storm')
    for k in range(3):
        a = k * TAU / 3 + 0.5
        bolt('Bolt', (math.cos(a) * 3.0, 5.9 + math.sin(a) * 3.0, 0.6), YELLOW, 0.7, g='storm', m='Glass')
    spin('storm', 'z', (0, 5.9, 0.6), 0.7)
    box('CrownBand', (2.3, 0.35, 1.8), (0, 4.3, 0.05), GOLD, m='Metal')
    emit('spark', (0, 5.9, 0.6), (4.6, 4.6, 1.0))


# =================================================================================
# 16 GOLDEN RUINS (new)
# =================================================================================

def p_CoinClover():
    body_ruins()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(4):
        a = PI / 2 + k * TAU / 4 + PI / 4
        box('CoinLeaf', (1.0, 1.0, 0.18), (math.cos(a) * 0.75, 5.0 + math.sin(a) * 0.75, 0.2), 'Accent', (0, 0, a), m='Metal')
        box('CoinMark', (0.3, 0.3, 0.2), (math.cos(a) * 0.75, 5.0 + math.sin(a) * 0.75, 0.15), lighter((255, 205, 40), 0.4), m='Metal')
    box('CloverStem', (0.2, 0.8, 0.2), (0, 4.35, 0.2), 'Body')


def p_AmphoraAloe():
    body_ruins()
    head('Body', (2.1, 1.8, 1.6))
    box('Amphora', (1.5, 1.4, 1.3), (-2.0, 1.4, 0.3), 'Body', m='Trim')
    box('AmphoraNeck', (0.7, 0.6, 0.7), (-2.0, 2.4, 0.3), 'Body', m='Trim')
    for s in (-1, 1):
        box('AmphoraHandle', (0.15, 0.8, 0.25), (-2.0 + 0.55 * s, 2.3, 0.3), 'Body', m='Trim')
    box('AmphoraBand', (1.55, 0.2, 1.35), (-2.0, 1.6, 0.3), 'Accent', m='Metal')
    for k in range(5):
        a = PI * 0.15 + k * PI * 0.7 / 4
        box('AloeSpike', (0.4, 1.6, 0.3), (math.cos(a) * 0.8, 4.4 + math.sin(a) * 0.6, 0.2), (110, 200, 130), (0, 0, a - PI / 2))


def p_MosaicMoss():
    body_ruins()
    blob('Head', (0, 3.3, 0), 2.3, 1.8, 1.7, 'Body')
    cols = ['Accent', (90, 170, 230), (240, 100, 80), WHITE]
    for k in range(10):
        a = PI * 0.1 + k * PI * 0.8 / 9
        box('Tile', (0.35, 0.35, 0.12), (math.cos(a) * 1.25, 3.3 + math.sin(a) * 1.1, 0.1 - math.sin(a) * 0.3), cols[k % 4], m='Metal' if k % 4 == 0 else None)
    blob('MossTop', (0, 4.4, 0.1), 2.0, 0.6, 1.5, lighter((110, 200, 140), 0.15))
    sprig((0.5, 4.6, 0.2), h=0.5)


def p_TorchbearerTulip():
    body_ruins()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(5):
        a = PI * 0.15 + k * PI * 0.7 / 4
        box('TulipPetal', (0.65, 1.3, 0.3), (math.cos(a) * 1.05, 4.3 + math.sin(a) * 0.4, 0.3), 'Body', (0, 0, a - PI / 2))
    box('Torch', (0.3, 1.8, 0.3), (1.7, 2.8, -0.3), WOOD_DARK)
    box('TorchCup', (0.6, 0.4, 0.6), (1.7, 3.8, -0.3), GOLD, m='Metal')
    box('Flame', (0.5, 0.7, 0.5), (1.7, 4.3, -0.3), 'Accent', g='flame', m='Glass')
    box('FlameTip', (0.25, 0.4, 0.25), (1.7, 4.8, -0.3), YELLOW, g='flame', m='Glass')
    bob('flame', 0.08, 5.0)
    emit('glow', (1.7, 4.4, -0.3), (0.8, 0.8, 0.8))


def p_PharaohFern():
    body_ruins()
    head('Body', (2.1, 1.8, 1.6))
    box('Nemes', (2.5, 0.6, 1.9), (0, 4.4, 0.05), 'Body', m='Metal')
    for s in (-1, 1):
        for k in range(3):
            box('Lappet', (0.5, 0.55, 0.5), (1.25 * s, 3.85 - k * 0.55, 0.0), 'Body' if k % 2 == 0 else 'Accent', m='Metal' if k % 2 == 0 else None)
    for k in range(4):
        box('NemesStripe', (2.55, 0.1, 1.95), (0, 4.25 + k * 0.12, 0.05), 'Accent')
    box('Cobra', (0.35, 0.6, 0.3), (0, 4.95, -0.5), GOLD, m='Metal')
    for x, a in ((-0.7, 0.5), (-0.25, 0.15), (0.25, -0.15), (0.7, -0.5)):
        box('Frond', (0.35, 1.5, 0.2), (x, 5.5, 0.4), (110, 200, 90), (0, 0, a))


def p_SphinxSunflower():
    body_ruins()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Mane', 14, 1.65, (0, 3.35, 0.35), (0.55, 1.1, 0.4), 'Body', alt=['Body', 'Accent'], m='Trim')
    ring_xy('Petal', 10, 2.35, (0, 3.35, 0.4), (0.45, 0.7, 0.3), 'Accent', m='Metal')
    for s in (-1, 1):
        box('Paw', (0.8, 0.5, 1.3), (1.1 * s, 0.3, -1.1), 'Body', m='Trim')
        for k in range(3):
            box('Toe', (0.18, 0.15, 0.1), (1.1 * s - 0.25 + k * 0.25, 0.4, -1.78), lighter((240, 200, 120), 0.3))
    box('Crown', (0.9, 0.5, 0.8), (0, 5.4, 0.1), GOLD, m='Metal')


def p_ThroneThistle():
    body_ruins()
    box('Seat', (3.0, 0.5, 2.0), (0, 2.45, 0.3), 'Body', m='Metal')
    box('Back', (3.0, 3.0, 0.5), (0, 4.0, 1.2), 'Body', m='Metal')
    box('BackCushion', (2.2, 2.2, 0.2), (0, 4.0, 0.9), 'Accent', m='Soft')
    for s in (-1, 1):
        box('ArmRest', (0.5, 0.8, 2.0), (1.5 * s, 2.9, 0.3), 'Body', m='Metal')
        box('Finial', (0.5, 0.6, 0.5), (1.4 * s, 5.8, 1.2), GOLD_LIGHT, m='Metal')
    head((150, 200, 110), (2.1, 1.8, 1.6))
    for k in range(9):
        a = PI * 0.1 + k * PI * 0.8 / 8
        box('ThistleSpike', (0.3, 1.0, 0.3), (math.cos(a) * 0.9, 4.5 + math.sin(a) * 0.6, 0.0), 'Accent', (0, 0, a - PI / 2))
    box('Gem', (0.5, 0.5, 0.2), (0, 5.3, 0.9), (90, 200, 255), (0, 0, 0.785), m='Glass')
    emit('sparkle', (0, 4.2, 0.8), (3.2, 3.0, 1.0))


def p_ElDoradoElder():
    body_ruins()
    head('Body', (2.1, 1.8, 1.6), m='Metal')
    box('Trunk', (0.7, 1.2, 0.7), (0, 4.7, 0.3), 'Body', m='Metal')
    for x, y, s in ((0, 6.2, 1.0), (-1.5, 5.8, 0.8), (1.5, 5.8, 0.8), (0, 7.0, 0.65)):
        blob('GoldLeaves', (x, y, 0.3), 2.2 * s, 1.2 * s, 1.8 * s, 'Body', m='Metal')
    for k, (x, y) in enumerate(((-1.5, 4.9), (-0.5, 5.3), (0.6, 5.0), (1.6, 5.2))):
        g = 'dangle%d' % (k % 2)
        box('Chain', (0.06, 0.4, 0.06), (x, y + 0.2, -0.4), GOLD, m='Metal', g=g)
        box('Treasure', (0.35, 0.35, 0.35), (x, y - 0.1, -0.4), 'Accent' if k % 2 else (240, 70, 90), (0, 0.785, 0), m='Glass', g=g)
    swing('dangle0', 'z', (0, 5.6, -0.4), 0.05, 1.4)
    swing('dangle1', 'z', (0, 5.6, -0.4), -0.05, 1.7)
    emit('sparkle', (0, 6.2, 0.3), (4.4, 2.4, 2.4))


# =================================================================================
# 17 MOON MEADOW (new)
# =================================================================================

def p_MoondewMushroom():
    body_moon()
    head((240, 240, 250), (2.0, 1.8, 1.6))
    box('MushCap', (2.8, 0.7, 2.3), (0, 4.5, 0.1), 'Body')
    box('MushCap', (2.1, 0.5, 1.8), (0, 5.0, 0.1), 'Body', d=0.1)
    for x, z in ((-0.8, -0.5), (0.6, -0.6), (0.1, 0.6)):
        box('Dew', (0.3, 0.35, 0.3), (x, 5.15, z), 'Accent', m='Glass', g='dew')
    bob('dew', 0.05, 2.0)


def p_StardustSprout():
    body_moon()
    head('Body', (2.1, 1.8, 1.6))
    for x, a in ((-0.4, 0.4), (0.4, -0.4)):
        box('Leaf', (0.6, 1.3, 0.2), (x, 4.85, 0.1), (160, 230, 150), (0, 0, a))
    star5('Star', (0, 5.9, 0.1), 0.7, 0.35, 0.25, 'Accent', g='star')
    spin('star', 'y', (0, 5.9, 0.1), 1.4)
    emit('stars', (0, 5.2, 0.1), (2.4, 2.0, 1.6))


def p_CrescentClover():
    body_moon()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(3):
        a = PI / 2 + k * TAU / 3
        arc_xy('Crescent', 0.55, 0.3, 0.3, (math.cos(a) * 0.8, 5.2 + math.sin(a) * 0.8, 0.2), 'Accent', 5, a0=a + 0.6, a1=a + 0.6 + PI * 1.3)
    box('CloverStem', (0.2, 0.8, 0.2), (0, 4.4, 0.2), (160, 230, 150))


def p_NightlightLily():
    body_moon()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(6):
        a = PI / 2 + k * TAU / 6
        box('LilyPetal', (0.6, 1.4, 0.3), (math.cos(a) * 1.45, 3.35 + math.sin(a) * 1.45, 0.4), 'Body', (0.25, 0, a - PI / 2))
    box('Bulb', (0.9, 1.1, 0.9), (0, 5.0, 0.2), 'Accent', m='Glass')
    box('BulbBase', (0.6, 0.3, 0.6), (0, 4.35, 0.2), SILVER, m='Metal')
    emit('glow', (0, 5.0, 0.2), (1.2, 1.4, 1.2))


def p_MoonwellMagnolia():
    body_moon()
    head('Body', (2.1, 1.8, 1.6))
    spokes_xz('Magnolia', 7, 0.9, (0, 4.4, 0.2), (1.2, 0.35, 0.65), 'Body', droop=-0.7)
    box('Well', (2.2, 0.9, 1.6), (2.1, 1.0, 0.5), (215, 218, 232), m='Trim')
    box('WellWater', (1.8, 0.1, 1.2), (2.1, 1.5, 0.5), 'Accent', m='Glass')
    for s in (-1, 1):
        box('WellPost', (0.2, 1.5, 0.2), (2.1 + 0.9 * s, 2.2, 0.5), WOOD_DARK)
    box('WellRoof', (2.4, 0.25, 1.4), (2.1, 3.0, 0.5), (200, 205, 225), m='Trim')
    box('Moonlet', (0.5, 0.5, 0.5), (2.1, 2.2, 0.5), (255, 245, 200), m='Glass', g='moonlet')
    bob('moonlet', 0.15, 1.5)
    emit('glow', (2.1, 1.6, 0.5), (1.6, 0.6, 1.2))


def p_SilverglowSequoia():
    body_moon()
    head('Body', (2.1, 1.8, 1.6), m='Metal')
    box('Trunk', (0.7, 2.4, 0.7), (0, 5.4, 0.3), 'Body', m='Metal')
    for k in range(4):
        box('Tier', (2.6 - k * 0.5, 0.5, 2.1 - k * 0.4), (0, 4.9 + k * 0.75, 0.3), 'Body', m='Metal', d=0.08 * k)
        box('Glow', (2.2 - k * 0.5, 0.12, 1.7 - k * 0.4), (0, 4.62 + k * 0.75, 0.3), 'Accent', m='Glass')
    box('Top', (0.5, 0.5, 0.5), (0, 7.85, 0.3), 'Accent', m='Glass')
    emit('stars', (0, 6.0, 0.3), (2.8, 3.2, 2.0))


def p_LunarLotus():
    body_moon()
    head('Body', (2.1, 1.8, 1.6))
    spokes_xz('Lotus', 10, 1.4, (0, 4.4, 0.2), (1.5, 0.35, 0.7), 'Body', droop=-0.5)
    spokes_xz('LotusIn', 7, 0.85, (0, 4.85, 0.2), (1.1, 0.3, 0.55), lighter((120, 190, 255), 0.5), droop=-0.7, phase=0.3)
    blob('FullMoon', (0, 5.9, 0.2), 1.5, 1.5, 1.5, (255, 250, 225), m='Glass', g='moon')
    for x, y in ((-0.35, 6.1), (0.3, 5.7)):
        box('Crater', (0.3, 0.3, 0.1), (x, y, -0.55), (235, 230, 200), g='moon')
    bob('moon', 0.12, 1.2)
    emit('glow', (0, 5.9, 0.2), (1.8, 1.8, 1.8))


def p_MoonforgeMonarch():
    body_moon()
    head('Body', (2.1, 1.8, 1.6))
    box('CrownBand', (2.3, 0.4, 1.8), (0, 4.35, 0.05), 'Accent', m='Metal')
    for x in (-0.7, 0, 0.7):
        box('CrownPoint', (0.35, 0.7, 0.35), (x, 4.9, 0.05), 'Accent', m='Metal')
    phases = [(0.5, 0.0), (0.5, 0.3), (0.5, 0.5), (0.5, 0.7), (0.5, 1.0)]
    for k in range(8):
        a = k * TAU / 8
        size = 0.55
        box('Moon', (size, size, size), (math.cos(a) * 2.3, 5.4, math.sin(a) * 2.3 + 0.1), (255, 250, 225), m='Glass', g='phases')
        box('Shadow', (size * 0.55, size * 1.02, size * 1.02), (math.cos(a) * 2.3 + 0.13, 5.4, math.sin(a) * 2.3 + 0.1), (200, 210, 235), g='phases')
    spin('phases', 'y', (0, 5.4, 0.1), 0.7)
    box('Gem', (0.45, 0.45, 0.2), (0, 4.35, -0.85), (120, 200, 255), (0, 0, 0.785), m='Glass')
    emit('stars', (0, 5.4, 0.1), (5.0, 1.6, 5.0))


# =================================================================================
# 18 ASTEROID REEF (new)
# =================================================================================

def p_RocketRhubarb():
    body_asteroid()
    head('Body', (2.0, 1.8, 1.6))
    box('NoseCone', (1.4, 0.6, 1.3), (0, 4.5, 0.05), 'Body', d=0.1)
    box('NoseTip', (0.7, 0.5, 0.7), (0, 4.95, 0.05), WHITE)
    box('Window', (0.6, 0.6, 0.1), (0, 2.6, -0.84), (190, 230, 255), m='Glass')
    for s in (-1, 1):
        box('Fin', (0.6, 1.0, 0.3), (1.2 * s, 2.6, 0.2), 'Accent', (0, 0, -0.3 * s))
    for x, a in ((-0.3, 0.3), (0.3, -0.3)):
        box('RhubarbLeaf', (0.6, 1.0, 0.2), (x, 5.5, 0.1), 'Accent', (0, 0, a))
    emit('spark', (0, 1.4, 0.3), (0.8, 0.6, 0.8))


def p_SatelliteSunflower():
    body_asteroid()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Petal', 12, 1.55, (0, 3.35, 0.35), (0.5, 1.0, 0.35), 'Body')
    for s in (-1, 1):
        box('Panel', (1.6, 0.9, 0.12), (2.7 * s, 4.6, 0.4), (70, 130, 220), m='Glass', g='sat')
        box('PanelFrame', (1.7, 0.1, 0.14), (2.7 * s, 4.6, 0.4), 'Accent', m='Metal', g='sat')
        box('PanelArm', (0.9, 0.12, 0.12), (1.6 * s, 4.6, 0.4), 'Accent', m='Metal', g='sat')
    box('Dish', (0.9, 0.9, 0.2), (0, 5.4, 0.4), 'Accent', m='Metal', g='sat')
    box('DishPin', (0.1, 0.5, 0.1), (0, 5.8, 0.4), 'Accent', m='Metal', g='sat')
    swing('sat', 'y', (0, 4.6, 0.4), 0.15, 0.8)


def p_MoonrockMelon():
    body_asteroid()
    blob('Head', (0, 3.3, 0), 2.3, 2.0, 1.7, 'Body', m='Trim')
    for x, y, z in ((-0.7, 4.0, -0.4), (0.8, 2.7, -0.4), (0.9, 3.9, -0.1), (-0.95, 2.75, -0.2)):
        box('Crater', (0.45, 0.4, 0.1), (x, y, z - 0.45), darker((160, 170, 185), 0.12), m='Trim')
    for k in range(4):
        box('Stripe', (0.12, 1.9, 1.75), (-0.85 + k * 0.57, 3.3, 0.05), 'Accent')
    sprig((0, 4.4, 0.1), h=0.6)


def p_AstroAloe():
    body_asteroid()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(5):
        a = PI * 0.15 + k * PI * 0.7 / 4
        box('AloeSpike', (0.4, 1.5, 0.3), (math.cos(a) * 0.7, 4.4 + math.sin(a) * 0.5, 0.2), 'Body', (0, 0, a - PI / 2))
    box('Helmet', (2.7, 2.6, 0.12), (0, 3.6, -1.0), 'Accent', m='Glass')
    box('HelmetTop', (2.7, 0.12, 2.2), (0, 4.9, 0.1), 'Accent', m='Glass')
    box('HelmetRim', (2.8, 0.3, 2.3), (0, 2.3, 0), SILVER, m='Metal')
    box('Antenna', (0.12, 0.8, 0.12), (1.0, 5.3, 0.1), SILVER, m='Metal')
    box('AntennaBall', (0.3, 0.3, 0.3), (1.0, 5.8, 0.1), (255, 120, 120), g='blink')
    bob('blink', 0.05, 4)
    face(0, -0.02)


def p_GalaxyGardenia():
    body_asteroid()
    head('Body', (2.1, 1.8, 1.6))
    spokes_xz('Petal', 8, 0.95, (0, 4.4, 0.2), (1.1, 0.3, 0.6), 'Accent', droop=-0.5)
    for k in range(4):
        for j in range(6):
            a = j * TAU / 6 + k * 0.45
            r = 0.7 + k * 0.45
            box('Swirl', (0.5, 0.18, 0.35), (math.cos(a) * r, 5.6, math.sin(a) * r + 0.2), 'Body' if (j + k) % 2 else lighter((60, 120, 230), 0.45), (0, -a - 0.8, 0), m='Glass', g='galaxy')
    box('Core', (0.6, 0.4, 0.6), (0, 5.6, 0.2), (255, 250, 220), m='Glass', g='galaxy')
    spin('galaxy', 'y', (0, 5.6, 0.2), 0.9)
    emit('stars', (0, 5.6, 0.2), (4.4, 0.8, 4.4))


def p_SupernovaSunflower():
    body_asteroid()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Petal', 14, 1.6, (0, 3.35, 0.35), (0.5, 1.1, 0.35), 'Body', alt=['Body', lighter((255, 190, 40), 0.35)])
    for k in range(10):
        a = k * TAU / 10
        box('Ray', (0.25, 1.2 + (k % 2) * 0.6, 0.2), (math.cos(a) * (2.7 + (k % 2) * 0.3), 3.35 + math.sin(a) * (2.7 + (k % 2) * 0.3), 0.55), 'Accent', (0, 0, a - PI / 2), m='Glass', g='burst')
    spin('burst', 'z', (0, 3.35, 0.55), 0.35)
    emit('sparkle', (0, 3.4, 0.4), (5.0, 5.0, 1.0))


def p_ConstellationCrown():
    body_asteroid()
    head('Body', (2.1, 1.8, 1.6))
    box('CrownBand', (2.3, 0.4, 1.8), (0, 4.35, 0.05), GOLD, m='Metal')
    pts = [(-1.8, 5.2), (-0.9, 6.1), (0.0, 5.5), (0.9, 6.4), (1.8, 5.4), (0.0, 7.0)]
    for k, (x, y) in enumerate(pts):
        star5('Star', (x, y, 0.4), 0.45, 0.22, 0.18, 'Accent', g='twinkle%d' % (k % 2))
    for (x0, y0), (x1, y1) in zip(pts[:-2], pts[1:-1]):
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2
        ln = math.hypot(x1 - x0, y1 - y0)
        box('Line', (ln, 0.06, 0.06), (mx, my, 0.45), 'Body', (0, 0, math.atan2(y1 - y0, x1 - x0)), m='Glass')
    box('Line', (1.5, 0.06, 0.06), (0, 6.25, 0.45), 'Body', (0, 0, PI / 2), m='Glass')
    bob('twinkle0', 0.08, 2.4)
    bob('twinkle1', 0.08, 3.1)
    emit('stars', (0, 6.0, 0.4), (4.0, 2.4, 1.0))


def p_StarforgeSovereign():
    body_asteroid()
    head('Body', (2.1, 1.8, 1.6))
    box('CrownBand', (2.3, 0.4, 1.8), (0, 4.35, 0.05), (120, 210, 255), m='Metal')
    blob('ForgeStar', (0, 5.9, 0.3), 1.6, 1.6, 1.6, 'Body', m='Glass')
    ring_xy('Flare', 8, 1.3, (0, 5.9, 0.3), (0.35, 0.8, 0.35), YELLOW, m='Glass', g='flare')
    spin('flare', 'z', (0, 5.9, 0.3), 1.0)
    for k in range(3):
        a = k * TAU / 3
        g = 'comet%d' % k
        box('Comet', (0.45, 0.45, 0.45), (math.cos(a) * 2.6, 5.9, math.sin(a) * 2.6 + 0.3), 'Accent', m='Glass', g=g)
        box('CometTail', (0.8, 0.2, 0.2), (math.cos(a) * 2.6 + 0.45, 5.9, math.sin(a) * 2.6 + 0.3), WHITE, m='Glass', g=g)
        spin(g, 'y', (0, 5.9, 0.3), 1.1 + k * 0.2)
    emit('sparkle', (0, 5.9, 0.3), (5.2, 2.4, 5.2))


# =================================================================================
# 19 DREAMLAND (new)
# =================================================================================

def p_TeddyTulip():
    body_dream()
    head('Body', (2.1, 1.8, 1.6), m='Soft')
    for s in (-1, 1):
        box('Ear', (0.75, 0.75, 0.4), (0.85 * s, 4.35, 0.1), 'Body', m='Soft')
        box('EarIn', (0.4, 0.4, 0.1), (0.85 * s, 4.35, -0.12), 'Accent', m='Soft')
    box('Muzzle', (0.8, 0.45, 0.08), (0, 2.75, -0.82), lighter((210, 150, 100), 0.35), m='Soft')
    for k in range(3):
        a = PI * 0.25 + k * PI * 0.25
        box('TulipPetal', (0.5, 1.0, 0.25), (math.cos(a) * 0.6, 5.1 + math.sin(a) * 0.3, 0.2), 'Accent', (0, 0, a - PI / 2))


def p_SheepcountSprout():
    body_dream()
    head('Body', (2.1, 1.8, 1.6), m='Soft')
    for x, y, z, s in ((-0.9, 3.8, 0.3, 0.7), (0.9, 3.8, 0.3, 0.7), (0, 4.3, 0.3, 0.75), (-0.85, 2.8, 0.3, 0.65), (0.85, 2.8, 0.3, 0.65)):
        blob('Wool', (x, y, z), 1.4 * s, 1.1 * s, 1.3 * s, 'Body', m='Soft')
    box('Face', (1.5, 1.1, 0.12), (0, 3.3, -0.8), (255, 240, 225), m='Soft')
    for s in (-1, 1):
        box('SheepEar', (0.5, 0.25, 0.25), (1.0 * s, 3.9, -0.5), (255, 220, 200), (0, 0, 0.3 * s), m='Soft')
    for s in (-1, 1):
        box('FencePost', (0.2, 1.0, 0.2), (2.1 + 0.6 * s, 0.9, 0.5), WOOD, m='Trim')
    box('FenceRail', (1.5, 0.15, 0.15), (2.1, 1.1, 0.5), WOOD, m='Trim')
    sprig((0, 4.8, 0.2), c_leaf='Accent', h=0.4)
    flag(sleepy=True)


def p_NightcapNettle():
    body_dream()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(5):
        box('Cap', (2.2 - k * 0.38, 0.4, 1.8 - k * 0.3), (0.2 * k, 4.35 + k * 0.38, 0.1), 'Body' if k % 2 == 0 else WHITE, m='Soft')
    box('Pompom', (0.5, 0.5, 0.5), (1.15, 5.95, 0.1), 'Accent', m='Soft', g='pom')
    swing('pom', 'z', (0.8, 5.6, 0.1), 0.12, 1.0)
    for s in (-1, 1):
        box('NettleLeaf', (1.0, 0.25, 0.5), (1.45 * s, 3.1, 0.3), (130, 210, 120), (0, 0, 0.5 * s))
    flag(sleepy=True)


def p_MusicboxMarigold():
    body_dream()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Petal', 12, 1.55, (0, 3.35, 0.35), (0.5, 1.0, 0.35), 'Body', alt=['Body', lighter((255, 190, 80), 0.35)])
    box('MusicBox', (1.8, 0.8, 1.4), (0, 4.75, 0.3), 'Accent', m='Soft')
    box('BoxLid', (1.9, 0.2, 1.5), (0, 5.25, 0.3), lighter((255, 140, 170), 0.3))
    box('Dancer', (0.3, 0.7, 0.3), (0, 5.7, 0.3), WHITE, g='dancer')
    box('Tutu', (0.7, 0.15, 0.7), (0, 5.55, 0.3), 'Accent', g='dancer')
    spin('dancer', 'y', (0, 5.7, 0.3), 1.6)
    box('Crank', (0.12, 0.12, 0.5), (1.0, 4.75, 0.3), GOLD, m='Metal', g='crank')
    spin('crank', 'x', (1.0, 4.75, 0.3), 2.0)


def p_DreamcatcherDahlia():
    body_dream()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Dahlia', 12, 1.55, (0, 3.35, 0.35), (0.45, 0.95, 0.35), 'Body')
    ring_xy('Hoop', 16, 2.4, (0, 4.6, 0.8), (0.6, 0.2, 0.2), WOOD)
    for k in range(4):
        a = k * TAU / 8
        box('Web', (4.4, 0.05, 0.05), (0, 4.6, 0.82), WHITE, (0, 0, a))
    box('Bead', (0.3, 0.3, 0.3), (0, 4.6, 0.75), 'Accent', m='Glass')
    for k, x in enumerate((-1.2, 0, 1.2)):
        box('Cord', (0.05, 0.7, 0.05), (x, 2.0, 0.8), WHITE, g='feathers')
        box('Feather', (0.3, 0.9, 0.12), (x, 1.3, 0.8), 'Accent' if k % 2 == 0 else (255, 230, 120), g='feathers')
    swing('feathers', 'z', (0, 2.3, 0.8), 0.06, 1.5)


def p_CradleMagnolia():
    body_dream()
    head('Body', (2.1, 1.8, 1.6))
    spokes_xz('Magnolia', 7, 0.9, (0, 4.4, 0.2), (1.2, 0.35, 0.65), 'Body', droop=-0.7)
    arc_xy('Cradle', 2.5, 0.55, 1.4, (0, 4.2, 0.9), 'Accent', 11, a0=PI * 1.1, a1=PI * 1.9, m='Metal', g='rock')
    for s in (-1, 1):
        box('CradleTip', (0.5, 0.5, 1.2), (2.35 * s, 3.5, 0.9), 'Accent', m='Metal', g='rock')
    swing('rock', 'z', (0, 4.2, 0.9), 0.1, 0.9)
    box('Blanket', (1.6, 0.25, 1.2), (0, 2.0, 0.9), (180, 220, 255), m='Soft', g='rock')
    emit('stars', (0, 4.4, 0.3), (3.2, 2.0, 1.6))
    flag(sleepy=True)


def p_StorybookSequoia():
    body_dream()
    head('Body', (2.1, 1.8, 1.6))
    for s in (-1, 1):
        box('Page', (1.5, 0.12, 1.3), (0.78 * s, 4.35, 0.5), CREAM, (0, 0, -0.12 * s))
        box('Cover', (1.6, 0.1, 1.4), (0.8 * s, 4.25, 0.5), 'Accent', (0, 0, -0.12 * s))
    box('FlipPage', (1.4, 0.08, 1.2), (0.7, 4.5, 0.5), WHITE, (0, 0, -0.6), g='page')
    swing('page', 'z', (0, 4.4, 0.5), 0.6, 0.8)
    box('Trunk', (0.6, 1.3, 0.6), (0, 5.1, 0.5), (170, 115, 70))
    for k in range(3):
        box('Tier', (2.2 - k * 0.55, 0.5, 1.8 - k * 0.4), (0, 5.8 + k * 0.6, 0.5), 'Body', d=0.08 * k)
    box('Star', (0.35, 0.35, 0.35), (0, 7.6, 0.5), GOLD_LIGHT, (0, 0, 0.785), m='Metal')


def p_SandmanSovereign():
    body_dream()
    head('Body', (2.1, 1.8, 1.6))
    box('CrownBand', (2.3, 0.4, 1.8), (0, 4.35, 0.05), GOLD, m='Metal')
    for x in (-0.7, 0, 0.7):
        box('CrownPoint', (0.3, 0.6, 0.3), (x, 4.85, 0.05), GOLD, m='Metal')
        box('CrownMoon', (0.3, 0.3, 0.3), (x, 5.25, 0.05), 'Accent', m='Glass')
    for k in range(14):
        a = k * 0.55
        r = 1.2 + k * 0.08
        box('Sand', (0.28, 0.28, 0.28), (math.cos(a) * r, 4.6 + k * 0.22, math.sin(a) * r + 0.2), 'Body' if k % 2 else GOLD_LIGHT, m='Glass', g='sand')
    spin('sand', 'y', (0, 5.5, 0.2), 1.2)
    emit('sparkle', (0, 5.6, 0.2), (3.4, 3.4, 3.4))
    flag(sleepy=True)


# =================================================================================
# 20 GENESIS GROVE (new)
# =================================================================================

def p_Mossling():
    body_genesis()
    blob('Head', (0, 3.3, 0), 2.3, 1.8, 1.7, 'Body', m='Soft')
    for x, y, z in ((-0.9, 4.1, 0.2), (0.8, 4.2, 0.1), (0.0, 4.4, 0.4)):
        blob('MossTuft', (x, y, z), 0.8, 0.45, 0.7, lighter((110, 200, 90), 0.2), m='Soft')
    sprig((0.2, 4.5, 0.2), h=0.6)
    box('Pebble', (0.4, 0.25, 0.3), (-1.0, 2.5, -0.6), 'Accent')


def p_Dawnroot():
    body_genesis()
    blob('Head', (0, 3.2, 0), 2.1, 1.9, 1.6, 'Body')
    for k in range(5):
        a = PI * 0.15 + k * PI * 0.7 / 4
        box('SunRay', (0.25, 0.8, 0.2), (math.cos(a) * 1.6, 3.6 + math.sin(a) * 1.6, 0.4), (255, 220, 120), (0, 0, a - PI / 2), m='Glass')
    for x, a in ((-0.35, 0.35), (0.35, -0.35)):
        box('Shoot', (0.45, 1.2, 0.2), (x, 4.7, 0.1), 'Accent', (0, 0, a))
    emit('glow', (0, 3.4, 0.2), (2.2, 2.0, 1.6))


def p_SaplingSentinel():
    body_genesis()
    head('Body', (2.1, 1.8, 1.6))
    for x, a in ((-0.6, 0.6), (-0.2, 0.2), (0.2, -0.2), (0.6, -0.6)):
        box('Crest', (0.35, 1.3, 0.2), (x, 4.85, 0.1), 'Body' if abs(x) > 0.4 else 'Accent', (0, 0, a))
    box('BarkShield', (1.1, 1.5, 0.25), (-1.8, 2.2, -0.4), (150, 100, 55))
    box('ShieldBoss', (0.4, 0.4, 0.15), (-1.8, 2.2, -0.55), 'Accent', m='Metal')
    box('Staff', (0.15, 3.0, 0.15), (1.8, 2.8, -0.2), (150, 100, 55))
    blob('StaffLeaf', (1.8, 4.45, -0.2), 0.6, 0.5, 0.5, 'Body')


def p_LifespringLily():
    body_genesis()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(6):
        a = PI / 2 + k * TAU / 6
        box('LilyPetal', (0.6, 1.4, 0.3), (math.cos(a) * 1.45, 3.35 + math.sin(a) * 1.45, 0.4), 'Accent', (0.25, 0, a - PI / 2))
    for k in range(4):
        box('Spring', (0.35, 0.5, 0.35), (0.1 * (k % 2), 4.6 + k * 0.45, 0.2), 'Body', m='Glass', g='spring')
    ring_xz('Splash', 8, 0.9, (0, 6.3, 0.2), (0.5, 0.3, 0.2), 'Body', m='Glass', g='spring')
    bob('spring', 0.12, 2.6)
    emit('mist', (0, 6.0, 0.2), (1.6, 1.0, 1.6))


def p_EdenEmpress():
    body_genesis()
    head('Body', (2.1, 1.8, 1.6))
    zone_cols = [(255, 210, 60), (240, 60, 85), (255, 130, 185), (255, 150, 40), (200, 235, 255), (255, 90, 60), (255, 180, 210), (130, 210, 255), (255, 225, 60), (60, 200, 190)]
    for k in range(10):
        a = PI * 0.05 + k * PI * 0.9 / 9
        blob('Blossom', (math.cos(a) * 1.4, 4.3 + math.sin(a) * 0.7, 0.2), 0.6, 0.55, 0.55, zone_cols[k])
    for s in (-1, 1):
        box('Vine', (1.6, 0.3, 0.3), (1.6 * s, 2.4, 0.3), 'Accent', (0, 0, -0.7 * s), g='vine%d' % (s + 2))
        blob('VineLeaf', (2.3 * s, 1.8, 0.3), 0.6, 0.4, 0.4, 'Accent', g='vine%d' % (s + 2))
    swing('vine1', 'z', (-1.0, 2.9, 0.3), 0.08, 1.3)
    swing('vine3', 'z', (1.0, 2.9, 0.3), -0.08, 1.3)
    emit('petals', (0, 4.6, 0.2), (3.6, 1.8, 2.0))


def p_SunseedSovereign():
    body_genesis()
    head('Body', (2.1, 1.8, 1.6), m='Metal')
    blob('Sunseed', (0, 6.0, 0.3), 1.5, 1.9, 1.3, 'Body', m='Metal')
    box('SeedLine', (0.12, 1.8, 1.35), (0, 6.0, 0.3), (235, 175, 40), m='Metal')
    for k in range(12):
        a = k * TAU / 12
        box('Ray', (0.3, 0.9 + (k % 2) * 0.5, 0.2), (math.cos(a) * (1.75 + (k % 2) * 0.25), 6.0 + math.sin(a) * (1.75 + (k % 2) * 0.25), 0.4), 'Accent', (0, 0, a - PI / 2), m='Glass', g='rays')
    spin('rays', 'z', (0, 6.0, 0.4), 0.4)
    box('CrownBand', (2.3, 0.35, 1.8), (0, 4.3, 0.05), GOLD, m='Metal')
    emit('sparkle', (0, 6.0, 0.3), (4.0, 4.0, 1.4))


def p_Grovefather():
    body_genesis()
    head('Body', (2.1, 1.8, 1.6), m='Trim')
    for k, x in enumerate((-0.7, -0.35, 0, 0.35, 0.7)):
        box('VineBeard', (0.25, 0.7 + (k % 2) * 0.3, 0.2), (x, 2.15 - (k % 2) * 0.15, -0.82), (110, 200, 90), g='beard')  # tops at 2.5: under the mouth (2.95)
    swing('beard', 'z', (0, 2.5, -0.82), 0.04, 1.1)
    box('Trunk', (0.9, 1.4, 0.9), (0, 4.8, 0.4), (150, 100, 55), m='Trim')
    for s in (-1, 1):
        box('Bough', (1.8, 0.4, 0.4), (1.0 * s, 5.6, 0.4), (150, 100, 55), (0, 0, -0.45 * s), m='Trim')
    for x, y, sz in ((0, 6.8, 1.1), (-1.8, 6.3, 0.85), (1.8, 6.3, 0.85), (-0.9, 7.5, 0.7), (0.9, 7.5, 0.7)):
        blob('Canopy', (x, y, 0.4), 2.0 * sz, 1.2 * sz, 1.8 * sz, 'Body' if sz > 0.8 else lighter((120, 180, 80), 0.2))
    for x, y in ((-1.5, 6.0), (0.4, 6.4), (1.6, 6.1), (-0.3, 7.4)):
        box('GoldAcorn', (0.3, 0.35, 0.3), (x, y, -0.55), 'Accent', m='Metal')
    emit('glow', (0, 6.8, 0.4), (4.4, 2.0, 2.4))


def p_CradleOfLife():
    body_genesis()
    head('Body', (2.1, 1.8, 1.6))
    spokes_xz('PetalOut', 12, 2.0, (0, 4.3, 0.2), (2.2, 0.4, 0.8), 'Body', droop=-0.35)
    spokes_xz('PetalMid', 9, 1.35, (0, 4.75, 0.2), (1.6, 0.35, 0.7), lighter((255, 230, 150), 0.4), droop=-0.55, phase=0.35)
    spokes_xz('PetalIn', 6, 0.8, (0, 5.15, 0.2), (1.1, 0.3, 0.6), 'Accent', droop=-0.75, phase=0.15)
    blob('WorldSeed', (0, 6.1, 0.2), 1.3, 1.3, 1.3, (120, 200, 255), m='Glass', g='world')
    blob('Land', (0.2, 6.25, -0.15), 0.7, 0.5, 0.4, 'Accent', g='world')
    blob('Land', (-0.35, 5.85, 0.35), 0.5, 0.4, 0.5, 'Accent', g='world')
    spin('world', 'y', (0, 6.1, 0.2), 0.5)
    for k in range(5):
        a = k * TAU / 5
        box('OrbitSeed', (0.3, 0.45, 0.3), (math.cos(a) * 2.6, 6.1, math.sin(a) * 2.6 + 0.2), GOLD, (0, 0, 0.4), m='Metal', g='orbit')
    spin('orbit', 'y', (0, 6.1, 0.2), -0.8)
    emit('sparkle', (0, 5.6, 0.2), (5.4, 3.0, 5.4))

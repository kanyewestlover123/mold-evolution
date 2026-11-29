"""More plants (2026-11-18): put the 116 new plants and 8 new rarities into Config.lua.

Run once from Projects/Siege Engine:  python tools/more_plants_apply.py
It reads Config.lua fresh, so other edits in it are kept. Running it twice does nothing
the second time (it stops if the new plants are already there).

What it changes (Selim's plan, Design/More plants and rarities 2026-11-18.md):
- Config.Rarities: 8 new rarities between Infinite and Secret.
- Config.Critters: zones 3-20 get their new plants. Every plant in a zone gets its own
  rarity, climbing one rarity per plant from the zone's commonest. Odds come from LADDERS
  (one per plant count), so a 15-plant zone's rarest is about 1 in 500,000.
- Today's plants keep their Id, name, colours, look, income and size. Their Rarity and Odds
  change only because the in-between plants push them up the ladder.
- New plants: in-between ones earn between their neighbours, top ones x3 per step.
  The money fix (after the balance session) retunes every income anyway.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from more_plants_roster import ROSTER, PLANTS_PER_ZONE, check  # noqa: E402

CONFIG = ROOT / 'src' / 'ReplicatedStorage' / 'Config.lua'

NEW_RARITIES = [
    ('Luminous', (255, 170, 50), 'blazing orange (not "Radiant": that is a mutation)'),
    ('Stellar', (110, 210, 255), 'bright star blue'),
    ('Ethereal', (200, 255, 240), 'pearl mint'),
    ('Primordial', (110, 225, 90), 'living green'),
    ('Supreme', (255, 80, 80), 'ruby red'),
    ('Transcendent', (255, 245, 130), 'lemon light'),
    ('Godly', (40, 230, 210), 'turquoise'),
    ('Omega', (255, 255, 255), 'white, colour-cycling'),
]

RARITY_ORDER = ['Common', 'Uncommon', 'Rare', 'Epic', 'Legendary', 'Mythical', 'Divine', 'Prismatic',
                'Cosmic', 'Celestial', 'Eternal', 'Infinite'] + [r[0] for r in NEW_RARITIES] + ['Secret']

# Odds by how many plants the zone has (commonest first). 7 = today's. Made by keeping
# today's curve shape and stretching it so the rarest of 15 is about 1 in 500,000
# with Config.Rolls.StepOdds (see the design note).
LADDERS = {
    7: [1000, 300, 80, 20, 4, 0.8, 0.12],
    8: [1000, 340, 100, 30, 7.7, 1.8, 0.4, 0.072],
    9: [1000, 370, 120, 41, 13, 3.3, 0.86, 0.21, 0.042],
    10: [1000, 390, 140, 51, 17, 5.4, 1.5, 0.43, 0.11, 0.025],
    11: [1000, 410, 160, 61, 22, 8, 2.4, 0.73, 0.22, 0.058, 0.014],
    12: [1000, 430, 180, 71, 27, 10, 3.5, 1.1, 0.36, 0.12, 0.032, 0.0082],
    13: [1000, 440, 190, 79, 32, 13, 4.9, 1.6, 0.55, 0.19, 0.062, 0.017, 0.0047],
    14: [1000, 450, 210, 88, 37, 15, 6.1, 2.3, 0.79, 0.27, 0.096, 0.032, 0.0093, 0.0027],
    15: [1000, 460, 220, 96, 41, 18, 7.3, 3, 1.1, 0.39, 0.14, 0.05, 0.017, 0.0051, 0.0015],
}

LINE = re.compile(r'^(\t\{ Id = "(\w+)", Name = "[^"]+", Band = (\d+), Rarity = ")(\w+)(", Income = )([\d.e]+)(, Odds = )([\d.e]+)(, Size = )([\d.]+)(,.*)$')


def num(x):
    """Lua number text like the file uses (75000, 2.5e6, 15e42, 0.12)."""
    if x < 1e6:
        return ('%d' % round(x)) if abs(x - round(x)) < 1e-9 and x >= 1 else ('%.3g' % x)
    import math
    e = int(math.floor(math.log10(x) / 3)) * 3
    m = x / 10 ** e
    return ('%.4g' % m) + 'e%d' % e


def sig(x, n=2):
    return float('%.*g' % (n, x))


def rgb(c):
    return 'Color3.fromRGB(%d, %d, %d)' % c


def main():
    check()
    text = CONFIG.read_text(encoding='utf-8')
    if '"MirageMarigold"' in text:
        raise SystemExit('the new plants are already in Config.lua')
    lines = text.split('\n')

    # 1) the 8 new rarities, right after Infinite
    at = next(i for i, l in enumerate(lines) if l.strip().startswith('{ Id = "Infinite",'))
    add = ['\t-- 2026-11-18 more plants: eight more, so every plant in a 15-plant zone has its own.',
           '\t-- Players still see only colours and "1 in X" (S10 rule). No purple.']
    for name, c, note in NEW_RARITIES:
        add.append('\t{ Id = "%s",%s Color = %s }, -- %s' % (name, ' ' * max(1, 12 - len(name)), rgb(c), note))
    lines[at + 1:at + 1] = add

    # 2) the plants, zone by zone
    start = next(i for i, l in enumerate(lines) if l.startswith('Config.Critters = {'))
    end = next(i for i in range(start, len(lines)) if lines[i] == '}')
    by_zone = {}
    for i in range(start, end):
        m = LINE.match(lines[i])
        if m:
            by_zone.setdefault(int(m.group(3)), []).append(i)

    new_lines = {}
    for z in range(3, 21):
        old = [LINE.match(lines[i]) for i in by_zone[z]]
        assert len(old) == 7, (z, len(old))
        n = PLANTS_PER_ZONE[z]
        rows = [r for r in ROSTER if r[0] == z]
        order = [('old', m) for m in old]
        for r in sorted([r for r in rows if r[3] == 'B'], key=lambda r: -r[4]):
            order.insert(r[4], ('new', r))
        tops = [('new', r) for r in sorted([r for r in rows if r[3] == 'T'], key=lambda r: r[4])]
        if old[-1].group(4) == 'Secret':
            order[-1:-1] = tops  # the Secret plant stays the rarest
        else:
            order += tops
        assert len(order) == n
        first = RARITY_ORDER.index(old[0].group(4))
        assert first + n - 1 < len(RARITY_ORDER), z
        if old[-1].group(4) == 'Secret':
            assert RARITY_ORDER[first + n - 1] == 'Secret', z
        # incomes and sizes first: old plants keep theirs; in-between ones sit between their
        # nearest old neighbours; top ones earn x3 per step. In zones 18-20 the Secret plant
        # must stay the best earner, so it earns x3 the plant below it if that is more.
        inc = [float(o[1].group(6)) if o[0] == 'old' else None for o in order]
        size = [float(o[1].group(10)) if o[0] == 'old' else None for o in order]
        for k, (kind, item) in enumerate(order):
            if kind == 'old':
                continue
            if item[3] == 'B':
                j = next(j for j in range(k + 1, len(order)) if order[j][0] == 'old')
                inc[k] = sig((inc[k - 1] * inc[j]) ** 0.5)
                size[k] = round((size[k - 1] + size[j]) / 2, 3)
            else:
                inc[k] = sig(inc[k - 1] * 3)
                size[k] = 1.4
        if old[-1].group(4) == 'Secret':
            inc[-1] = max(inc[-1], sig(inc[-2] * 3))
        out = []
        for k, (kind, item) in enumerate(order):
            rarity = RARITY_ORDER[first + k]
            odds = LADDERS[n][k]
            if kind == 'old':
                m = item
                out.append(m.group(1) + rarity + m.group(5) + num(inc[k]) + m.group(7) + num(odds) + m.group(9) + m.group(10) + m.group(11))
                continue
            _, pid, name, where, _, body, accent, look = item
            kind_, crown = look if isinstance(look, tuple) else (('Lotus', 'Crown') if where == 'T' else ('Flower', 'Sprig'))
            out.append('	{ Id = "%s", Name = "%s", Band = %d, Rarity = "%s", Income = %s, Odds = %s, Size = %s, Shape = "Plant", PlantKind = "%s", Crown = "%s", Body = %s, Accent = %s }, -- 2026-11-18 new (%s)'
                       % (pid, name, z, rarity, num(inc[k]), num(odds), ('%g' % size[k]), kind_, crown, rgb(body), rgb(accent), 'in between' if where == 'B' else 'on top'))
        new_lines[z] = out

    # replace each zone's 7 lines with its new block (from the bottom up so indexes hold)
    for z in sorted(new_lines, reverse=True):
        idx = by_zone[z]
        assert idx == list(range(idx[0], idx[0] + 7)), ('zone lines not together', z)
        lines[idx[0]:idx[0] + 7] = new_lines[z]

    CONFIG.write_text('\n'.join(lines), encoding='utf-8')
    total = sum(len(v) for v in new_lines.values()) + 14
    print('ok: %d plants, %d rarities' % (total, len(RARITY_ORDER)))


if __name__ == '__main__':
    main()

"""Money fix (2026-11-19, Selim's picks). Run from Projects/Siege Engine:  python tools/more_plants_money.py
Safe to run again (it works from the plant lines as they are).

The friend's confusion: Snowbell Sprite (zone 5, $75K/s) and Pepper Peppy (zone 6, $2.5M/s)
were both Uncommon. Selim picked "Rise to 7, show the zone":

1. RARER ZONE STARTS. A zone's commonest plant is never a lower rarity than the zone before's,
   and zones 3-7 each start one rarity higher: zone 3 Uncommon, 4 Rare, 5 Epic, 6 Legendary,
   7 Mythical. 15 plants need 15 rarities in a row ending at Omega (or Secret), so zones 8-17
   stay at Mythical and zones 18-20 at Divine. Zones 1-2 are not touched. Every plant still has
   its own rarity, one step apart (START below).
2. TOP PLANTS x1.4. The new plants on top of a zone (marked "new (on top)") earn 1.4x the
   plant below (was x3), so a zone's best plant earns under 1,000x its commonest and zones
   overlap no more than before. A Secret plant earns its old income or 1.4x the plant below,
   whichever is more (it stays its zone's best).
Old plants keep their income; in-between plants keep theirs (between their neighbours).
(3. The zone name on cards and tiles is UI: Config.ZoneTag.)
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONFIG = ROOT / 'src' / 'ReplicatedStorage' / 'Config.lua'
BEFORE = ROOT / 'build' / 'more-plants-before' / 'Config.lua'  # the Secret plants' incomes before the new plants

START = {3: 'Uncommon', 4: 'Rare', 5: 'Epic', 6: 'Legendary', 7: 'Mythical'}
for z in range(8, 18):
    START[z] = 'Mythical'
TOP_STEP = 1.4

LINE = re.compile(r'^(\t\{ Id = "(\w+)", Name = "[^"]+", Band = (\d+), Rarity = ")(\w+)(", Income = )([\d.e]+)(, Odds = )([\d.e-]+)(,.*)$')


def sig(x, n=2):
    return float('%.*g' % (n, x))


def num(x):
    if x < 1e6:
        return '%d' % round(x) if abs(x - round(x)) < 1e-9 else '%.4g' % x
    import math
    e = int(math.floor(math.log10(x) / 3)) * 3
    return ('%.4g' % (x / 10 ** e)) + 'e%d' % e


def main():
    text = CONFIG.read_text(encoding='utf-8')
    rarities = re.findall(r'\{ Id = "(\w+)",\s+Color =', text.split('Config.Rarities = {', 1)[1].split('\n}', 1)[0])
    lines = text.split('\n')
    old_income = {}
    for l in BEFORE.read_text(encoding='utf-8').split('\n'):
        m = LINE.match(l)
        if m:
            old_income[m.group(2)] = float(m.group(6))
    zones = {}
    for i, l in enumerate(lines):
        m = LINE.match(l)
        if m and int(m.group(3)) >= 3:
            zones.setdefault(int(m.group(3)), []).append((rarities.index(m.group(4)), i))
    starts = []
    for z in sorted(zones):
        rows = sorted(zones[z])
        n = len(rows)
        first = rarities.index(START[z]) if z in START else rows[0][0]
        last = first + n - 1
        secret_zone = rarities[rows[-1][0]] == 'Secret'
        assert last <= len(rarities) - 1 and (secret_zone == (last == rarities.index('Secret'))), (z, first, n)
        incomes = []
        for k, (_, i) in enumerate(rows):
            m = LINE.match(lines[i])
            inc = float(m.group(6))
            if 'new (on top)' in lines[i]:
                inc = sig(incomes[-1] * TOP_STEP)
            elif k == n - 1 and secret_zone:
                inc = max(old_income[m.group(2)], sig(incomes[-1] * TOP_STEP))
            incomes.append(inc)
            lines[i] = m.group(1) + rarities[first + k] + m.group(5) + num(inc) + m.group(7) + m.group(8) + m.group(9)
        assert incomes[-1] < 1000 * incomes[0], (z, incomes[-1] / incomes[0])
        starts.append('%d:%s(x%d)' % (z, rarities[first], round(incomes[-1] / incomes[0])))
    CONFIG.write_text('\n'.join(lines), encoding='utf-8')
    print('ok', ' '.join(starts))


if __name__ == '__main__':
    main()

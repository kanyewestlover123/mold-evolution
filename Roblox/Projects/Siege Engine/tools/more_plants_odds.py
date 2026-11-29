"""More plants (2026-11-19): fit the Odds of zones 3-20 (Selim picked "1 in 1 million").

Run from Projects/Siege Engine:  python tools/more_plants_odds.py   (safe to run again)

The rules every zone's odds must keep (tools/s3_rolls_test, s17_test, economy_rewards_test):
- at normal luck the commonest plant is the most likely one;
- at the STRONGEST luck (best seed, Perfect, the valley's end: luck step S below) the
  commonest plant is still likelier than any Rare-or-better (2+ steps up) plant;
- the rarest plant stays under about 1.8% at the strongest luck, a Secret under 0.5%.
With 15 plants those rules allow a rarest plant of about 1 in 1 million (not 1 in 500,000).

How: at the strongest luck the 2-step plant weighs STEP2 x the commonest and each step up FLAT x the one below, the step-1
plant keeps today's 300, and the rarest weighs TOP_SHARE of everything. FLAT is searched
so the rarest is about TARGET[n] at normal luck. Zones 1-2 (7 plants) are not touched.
A Secret plant is 1/5 as likely as a normal rarest plant would be (as before).
"""
import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONFIG = ROOT / 'src' / 'ReplicatedStorage' / 'Config.lua'

S = 2.3223447363218908  # GameMath.luckStep at the strongest luck (4.5 million); s3_rolls_test checks the result
TOP_SHARE = 0.0172      # the rarest plant's share at the strongest luck
SECRET_SHARE = 0.2      # a Secret plant vs a normal rarest plant
TARGET = {8: 8e3, 9: 16e3, 10: 32e3, 11: 64e3, 12: 128e3, 13: 256e3, 14: 512e3, 15: 1e6}
ODDS1 = 300
STEP2 = 0.95  # the Rare (2-step) plant at the strongest luck: 0.95 x the commonest, like today's 7-plant zones (0.947)

LINE = re.compile(r'^(\t\{ Id = "(\w+)", Name = "[^"]+", Band = (\d+), Rarity = "(\w+)", Income = [\d.e]+, Odds = )([\d.e-]+)(,.*)$')


def lua_table(text, name):
    m = re.search(name + r'\s*=\s*\{([^}]*)\}', text)
    return m.group(1)


def sig(x, n=2):
    return float('%.*g' % (n, x))


def num(x):
    if x >= 1:
        return '%g' % x
    e = math.floor(math.log10(x))
    if e >= -3:
        return ('%.2g' % x)
    m = x / 10 ** e
    return ('%.2g' % m) + 'e%d' % e


def ladder(n, step_odds, flat):
    odds = [1000.0, float(ODDS1)]
    w_strong = [1000.0, ODDS1 * S * step_odds[1]]
    for k in range(2, n - 1):
        w = 1000 * STEP2 * flat ** (k - 2)
        w_strong.append(w)
        odds.append(w / (S ** k * step_odds[k]))
    total = sum(w_strong) / (1 - TOP_SHARE)
    w_top = TOP_SHARE * total
    odds.append(w_top / (S ** (n - 1) * step_odds[n - 1]))
    return [sig(o) for o in odds]


def base_one_in(odds, step_odds):
    w = [o * step_odds[k] for k, o in enumerate(odds)]
    return sum(w) / w[-1]


def main():
    text = CONFIG.read_text(encoding='utf-8')
    so = {}
    for k, v in re.findall(r'\[(\d+)\]\s*=\s*([\d.]+)', lua_table(text, 'StepOdds')):
        so[int(k)] = float(v)
    rarities = re.findall(r'\{ Id = "(\w+)",\s+Color =', text.split('Config.Rarities = {', 1)[1].split('\n}', 1)[0])
    lines = text.split('\n')
    zones = {}
    for i, l in enumerate(lines):
        m = LINE.match(l)
        if m and int(m.group(3)) >= 3:
            zones.setdefault(int(m.group(3)), []).append((rarities.index(m.group(4)), i, m))
    ladders = {}
    for n in TARGET:
        best = None
        for f in range(300, 1001):
            od = ladder(n, so, f / 1000)
            got = base_one_in(od, so)
            if best is None or abs(math.log(got / TARGET[n])) < abs(math.log(best[1] / TARGET[n])):
                best = (od, got, f / 1000)
        ladders[n] = best
        print('%2d plants: flat %.3f, rarest 1 in %s' % (n, best[2], format(round(best[1]), ',')), best[0])
    for z, rows in sorted(zones.items()):
        rows.sort()
        n = len(rows)
        odds = list(ladders[n][0])
        for k, (_, i, m) in enumerate(rows):
            o = odds[k]
            if k == n - 1 and m.group(4) == 'Secret':
                o = sig(o * SECRET_SHARE)
            lines[i] = m.group(1) + num(o) + m.group(6)
    CONFIG.write_text('\n'.join(lines), encoding='utf-8')
    print('ok')


if __name__ == '__main__':
    main()

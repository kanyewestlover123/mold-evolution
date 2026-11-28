"""Run the four gates for +1 Mold Evolution, in order, stopping at a failed build.

    python scripts/check.py          # all gates
    python scripts/check.py --fix    # let stylua rewrite files

1. rojo build      - every file parses and the tree assembles
2. lune run test   - pure Core logic holds (tests/*.spec.luau), no Studio
3. selene src      - lint
4. stylua --check  - format

Also fails if src/shared/Config/Balance.luau is older than balance/balance.xlsx,
because then the game is running numbers that are not in the sheet.
"""

import argparse
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def run(name: str, cmd: list[str]) -> bool:
    try:
        p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=600)
    except FileNotFoundError:
        print(f"  FAIL  {name}: {cmd[0]} not found on PATH (run `rokit install`)")
        return False
    out = (p.stdout + p.stderr).strip()
    ok = p.returncode == 0
    print(f"  {'ok  ' if ok else 'FAIL'}  {name}")
    lines = out.splitlines()
    if not ok:
        shown = [l for l in lines if l.startswith("FAIL") or not l.startswith("PASS")]
        for line in shown[-60:]:
            print(f"        {line}")
    elif name.startswith("lune") and lines:
        print(f"        {lines[-1]}")
    return ok


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--fix", action="store_true")
    a = ap.parse_args()

    results: list[bool] = []

    sheet = ROOT / "balance" / "balance.xlsx"
    gen = ROOT / "src" / "shared" / "Config" / "Balance.luau"
    if not gen.exists() or gen.stat().st_mtime < sheet.stat().st_mtime:
        print("  FAIL  balance export is stale: run `python scripts/export_balance.py`")
        results.append(False)
    else:
        print("  ok    balance export is up to date")

    with tempfile.TemporaryDirectory() as tmp:
        if not run("rojo build", ["rojo", "build", "-o", str(Path(tmp) / "check.rbxl")]):
            print("\nbuild failed - fix that first.")
            return 1

    results.append(run("lune run test", ["lune", "run", "test"]))
    results.append(run("selene", ["selene", "src", "lune"]))
    targets = ["src", "tests", "lune"]
    results.append(run("stylua", ["stylua", *([] if a.fix else ["--check"]), *targets]))

    if all(results):
        print("\nall gates green.")
        return 0
    print(f"\n{results.count(False)} gate(s) failed.")
    return 1


if __name__ == "__main__":
    sys.exit(main())

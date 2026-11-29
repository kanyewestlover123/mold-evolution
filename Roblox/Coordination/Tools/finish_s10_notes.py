from pathlib import Path
p=Path('Coordination/Tools/save_s10_completion_notes.py');s=p.read_text(encoding='utf-8').replace('.read_text()','.read_text(encoding="utf-8")');p.write_text(s,encoding='utf-8')
h=Path('Throw Seeds for Plants.md');content=h.read_text(encoding='utf-8')
try:
 repaired=content.encode('cp1252').decode('utf-8')
 if repaired!=content:h.write_text(repaired,encoding='utf-8')
except (UnicodeEncodeError,UnicodeDecodeError):pass
start=s.index("p=v/'Coordination/Current state.md'")
exec("from pathlib import Path\nv=Path(r'C:/Users/Selim/Desktop/Roblox')\n"+s[start:])

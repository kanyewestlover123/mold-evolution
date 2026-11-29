"""Integrate only the committed S10 game delta after verifying canonical baselines."""
import subprocess,json,hashlib,shutil
from pathlib import Path
ROOT=Path(__file__).resolve().parents[3]
GAME=ROOT/'Projects/Siege Engine'
VAULT=Path('C:/Users/Selim/Desktop/Roblox')
INTEGRATION=Path('C:/Users/Selim/Documents/Codex/Roblox-collaboration/Integration')
BASE='0bd01e03bfeb23e37e6d8dfae2c4c268cbfa5d0e'
BACK=GAME/'build/s10-finish-before-integration'
def git(root,*args):return subprocess.check_output(['git','-C',str(root),*args])
def norm(data):return data.replace(b'\r\n',b'\n')
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
head=git(ROOT,'rev-parse','HEAD').decode().strip()
paths=git(ROOT,'diff','--name-only',BASE,head,'--','Projects/Siege Engine').decode().splitlines()
assert paths and all(p.startswith('Projects/Siege Engine/') for p in paths)
assert git(INTEGRATION,'rev-parse','HEAD').decode().strip()==BASE,'integration moved'
assert not BACK.exists(),'backup already exists; inspect before retry'
BACK.mkdir(parents=True)
manifest=[]
for rel in paths:
 target=VAULT/rel
 exists=subprocess.run(['git','-C',str(ROOT),'cat-file','-e',BASE+':'+rel],capture_output=True).returncode==0
 if exists:
  baseline=git(ROOT,'show',BASE+':'+rel)
  assert target.exists() and norm(target.read_bytes())==norm(baseline),'canonical differs from base: '+rel
 elif target.exists():raise AssertionError('new target already exists: '+rel)
 if target.exists():
  backup=BACK/'originals'/rel;backup.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(target,backup)
 manifest.append({'path':rel,'before':sha(target) if target.exists() else None})
place=VAULT/'Projects/Siege Engine/SiegeEngine.rbxl'
shutil.copy2(place,BACK/'SiegeEngine.rbxl')
patch=git(ROOT,'diff','--binary',BASE,head,'--','Projects/Siege Engine')
(BACK/'s10-finish.patch').write_bytes(patch)
subprocess.run(['git','-C',str(VAULT),'apply','--check',str(BACK/'s10-finish.patch')],check=True)
subprocess.run(['git','-C',str(INTEGRATION),'cherry-pick',BASE+'..'+head],check=True)
subprocess.run(['git','-C',str(VAULT),'apply',str(BACK/'s10-finish.patch')],check=True)
for item in manifest:
 assert norm((VAULT/item['path']).read_bytes())==norm((ROOT/item['path']).read_bytes()),'integrated mismatch '+item['path']
 item['after']=sha(VAULT/item['path'])
shutil.copy2(GAME/'build/s10-finished.rbxl',place)
(BACK/'manifest.json').write_text(json.dumps({'base':BASE,'codex':head,'integration':git(INTEGRATION,'rev-parse','HEAD').decode().strip(),'placeBefore':sha(BACK/'SiegeEngine.rbxl'),'placeAfter':sha(place),'files':manifest},indent=2))
print('INTEGRATED_S10_FINISH',head,len(paths),'checked paths; place SHA256',sha(place))

// Integrate only the reviewed game delta through Git; preserve unrelated vault work.
import fs from 'node:fs';
import path from 'node:path';
import {execFileSync} from 'node:child_process';
const vault='C:/Users/OPT/Desktop/Roblox';
const source='C:/Users/OPT/Documents/Codex/Roblox-collaboration/Integration';
const base='3908112';
const target=process.argv[2];
if(!target || !/^[0-9a-f]{7,40}$/.test(target)) throw Error('Provide the reviewed integration commit hash.');
const git=(cwd,args)=>execFileSync('git',['-C',cwd,...args],{encoding:'utf8'});
const normalized=s=>s.replace(/\r\n/g,'\n');
const files=git(source,['diff','--name-status',base,target,'--','Projects/Siege Engine']).trim().split('\n').filter(Boolean).map(line=>line.split('\t'));
for(const [status,relative] of files){
  if(!['A','M'].includes(status)) throw Error('Unexpected integration operation: '+status+' '+relative);
  const dest=path.join(vault,relative);
  if(status==='A') { if(fs.existsSync(dest)) throw Error('New file already exists: '+relative); }
  else {
    const expected=git(source,['show',base+':'+relative]);
    if(normalized(fs.readFileSync(dest,'utf8'))!==normalized(expected)) throw Error('Local file differs from reviewed S2 baseline: '+relative);
  }
}
const patch=path.join(vault,'Coordination','S3 reviewed integration.patch');
git(source,['diff','--binary','--output='+patch,base,target,'--','Projects/Siege Engine']);
git(vault,['apply','--check',patch]);
git(vault,['apply',patch]);
for(const [,relative] of files){
  const expected=git(source,['show',target+':'+relative]);
  if(normalized(fs.readFileSync(path.join(vault,relative),'utf8'))!==normalized(expected)) throw Error('Integrated file mismatch: '+relative);
}
console.log(JSON.stringify({base,target,files:files.map(f=>f[1]),verified:true},null,2));

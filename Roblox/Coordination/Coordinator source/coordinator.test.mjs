import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {gateStatus,hash,validateTask,allowedPath,changedPaths,runTask,writeJson,git,runProcess,readJson,exists} from './lib.mjs';
const here=path.dirname(fileURLToPath(import.meta.url));
const task={id:'test-task',approvedByUser:true,userRequest:'Test fixture only',mode:'implementation',domain:'visuals',riskAreas:[],independentReview:'required',reviewReason:'Exercise independent review in the fixture.',acceptanceCriteria:['Fixture change reviewed'],allowedPaths:['Projects/Siege Engine/src/Example.lua'],playtestCheckpoint:'none'};
async function fixture(t,{accepted=true}={}){
  const root=await fs.mkdtemp(path.join(os.tmpdir(),'roblox-coordinator-test-'));
  t.after(async()=>{if(path.basename(root).startsWith('roblox-coordinator-test-'))await fs.rm(root,{recursive:true,force:true});});
  const workspace=path.join(root,'workspace'),handoffs=path.join(root,'handoffs');
  await fs.mkdir(path.join(workspace,'Projects','Siege Engine','src'),{recursive:true});await fs.mkdir(handoffs,{recursive:true});
  await fs.writeFile(path.join(workspace,task.allowedPaths[0]),'return 1\n');
  const config={git:'C:\\Program Files\\Git\\cmd\\git.exe',codexWorkspace:workspace,codexBranch:'codex/visuals',claudeBranch:'codex/visuals',taskRouting:{visuals:'codex',ui:'codex',gameplay:'claude',server:'claude'},claudeWorkspace:workspace,vault:root,handoffDirectory:handoffs,sharedRules:'fixture-rules',currentState:'fixture-state',workersEnabled:true,maxFixRounds:1,workerTimeoutMs:1000,claudeMaxTurns:2,codex:'fake-codex',claude:'fake-claude',commitName:'Fixture',commitEmail:'fixture@example.invalid'};
  await git(config,['init','-b','codex/visuals']);await git(config,['add','.']);await git(config,['-c','user.name=Fixture','-c','user.email=fixture@example.invalid','commit','-m','fixture']);
  const file=path.join(handoffs,'handoff.md');await fs.writeFile(file,'S2 handoff fixture. '.repeat(20));
  const approval={accepted,reviewedByUserFacingCodex:accepted,path:file,sha256:hash(await fs.readFile(file)),reviewSummary:'Reviewed fixture'};
  await writeJson(path.join(root,'state','handoff.json'),approval);
  await fs.mkdir(path.join(root,'schemas'),{recursive:true});await fs.copyFile(path.join(here,'schemas','review.json'),path.join(root,'schemas','review.json'));await fs.copyFile(path.join(here,'schemas','implementation.json'),path.join(root,'schemas','implementation.json'));
  return {root,config,file,approval,workspace};
}
const report={summary:'Fixture change',completed:true,needsUser:false,question:'',tests:[{name:'fixture',result:'passed',evidence:'stub'}],concerns:[]};
function worker(f,{reviews=['pass'],failed=false,mutateReview=false,revoke=false}={}){
  let calls=0,reviewsSeen=0;
  const invoke=async(exe,args)=>{
    calls++;
    if(exe==='fake-codex'){
      await fs.writeFile(path.join(f.workspace,task.allowedPaths[0]),'return 2\n');
      await writeJson(args[args.indexOf('-o')+1],failed?{...report,tests:[{name:'check',result:'failed',evidence:'fixture'}]}:report);
      if(revoke)await writeJson(path.join(f.root,'state','handoff.json'),{accepted:false});
      return {stdout:'',stderr:''};
    }
    if(mutateReview)await fs.writeFile(path.join(f.workspace,task.allowedPaths[0]),'return 99\n');
    const verdict=reviews[Math.min(reviewsSeen++,reviews.length-1)];
    return {stdout:JSON.stringify({structured_output:{verdict,summary:'Fixture review',findings:verdict==='pass'?[]:[{file:task.allowedPaths[0],issue:'Fixture issue',evidence:'fixture',suggestedFix:'fixture'}]}}),stderr:''};
  };
  return {invoke,count:()=>calls};
}
test('closed handoff gate prevents every worker call and preserves source',async t=>{
  const f=await fixture(t,{accepted:false}),w=worker(f),before=await fs.readFile(path.join(f.workspace,task.allowedPaths[0]),'utf8');
  const result=await runTask(f.root,f.config,task,{invoke:w.invoke});
  assert.equal(result.status,'blocked_handoff');assert.equal(w.count(),0);assert.equal(await fs.readFile(path.join(f.workspace,task.allowedPaths[0]),'utf8'),before);
});
test('a changed handoff closes an approved gate',async t=>{
  const f=await fixture(t);assert.equal((await gateStatus(f.config,f.approval)).open,true);
  await fs.appendFile(f.file,'Changed after review');assert.equal((await gateStatus(f.config,f.approval)).open,false);
});
test('a handoff outside the authorized folder cannot open the gate',async t=>{
  const f=await fixture(t);assert.equal((await gateStatus(f.config,{...f.approval,path:path.join(f.root,'outside.md')})).open,false);
});
test('scope excludes traversal, settings and unapproved requests',()=>{
  for(const p of ['../secret','Projects/Siege Engine/../../x','Projects/Siege Engine/.git/config','C:/x','Projects/Siege Engine/src/*.lua','.git/config'])assert.throws(()=>validateTask({...task,allowedPaths:[p]}));
  assert.throws(()=>validateTask({...task,approvedByUser:false}));assert.equal(allowedPath('Projects/Siege Engine/src/A.lua',['Projects/Siege Engine/src/**']),true);assert.equal(allowedPath('Projects/Siege Engine/srcOther/A.lua',['Projects/Siege Engine/src/**']),false);
});
test('review pass records only a local task commit',async t=>{
  const f=await fixture(t),base=await git(f.config,['rev-parse','HEAD']),w=worker(f);
  const result=await runTask(f.root,f.config,task,{invoke:w.invoke});assert.equal(result.status,'reviewed');assert.equal(w.count(),2);assert.notEqual(result.commit,base);assert.equal(await git(f.config,['status','--porcelain']),'');
});
test('default single-owner task checks and commits without calling Claude',async t=>{
  const f=await fixture(t),w=worker(f),single={...task};delete single.independentReview;delete single.reviewReason;
  const result=await runTask(f.root,f.config,single,{invoke:w.invoke});
  assert.equal(result.status,'checked');assert.equal(w.count(),1);assert.equal(result.review.verdict,'not_requested');assert.equal(await git(f.config,['status','--porcelain']),'');
});
test('single-owner feature still stops for playtesting',async t=>{
  const f=await fixture(t),w=worker(f);
  const result=await runTask(f.root,f.config,{...task,independentReview:'none',playtestCheckpoint:'feature'},{invoke:w.invoke});
  assert.equal(result.status,'ready_for_feature_playtest');assert.equal(w.count(),1);
});
test('review policy rejects invalid settings and unexplained escalation',()=>{
  assert.throws(()=>validateTask({...task,independentReview:'automatic'}));
  assert.throws(()=>validateTask({...task,reviewReason:''}));
});
test('failed checks prevent reviewer and commit',async t=>{
  const f=await fixture(t),base=await git(f.config,['rev-parse','HEAD']),w=worker(f,{failed:true});
  assert.equal((await runTask(f.root,f.config,task,{invoke:w.invoke})).status,'needs_attention');assert.equal(w.count(),1);assert.equal(await git(f.config,['rev-parse','HEAD']),base);
});
test('review findings stop after one partner review',async t=>{
  const f=await fixture(t),w=worker(f,{reviews:['changes','pass']});assert.equal((await runTask(f.root,f.config,task,{invoke:w.invoke})).status,'needs_attention');assert.equal(w.count(),2);
});
test('unresolved review stops at the configured round limit',async t=>{
  const f=await fixture(t),w=worker(f,{reviews:['changes']});assert.equal((await runTask(f.root,f.config,task,{invoke:w.invoke})).status,'needs_attention');assert.equal(w.count(),2);
});
test('revocation after implementation blocks the next agent',async t=>{
  const f=await fixture(t),w=worker(f,{revoke:true});await assert.rejects(runTask(f.root,f.config,task,{invoke:w.invoke}),/gate closed/);assert.equal(w.count(),1);
});
test('review-only mutation is detected and preserved for inspection',async t=>{
  const f=await fixture(t),w=worker(f,{mutateReview:true});await assert.rejects(runTask(f.root,f.config,task,{invoke:w.invoke}),/Review-only worker changed/);
});
test('feature completion creates a meaningful playtest checkpoint',async t=>{
  const f=await fixture(t),w=worker(f);assert.equal((await runTask(f.root,f.config,{...task,playtestCheckpoint:'feature'},{invoke:w.invoke})).status,'ready_for_feature_playtest');
});
test('change detection includes newly created and deleted files',()=>assert.deepEqual(changedPaths({a:'1',c:'3'},{a:'2',b:'4'}),['a','b','c']));
test('feature checkpoint stays blocking across supervisor polls',async t=>{
  const f=await fixture(t);await fs.copyFile(path.join(here,'coordinator.mjs'),path.join(f.root,'coordinator.mjs'));await fs.copyFile(path.join(here,'lib.mjs'),path.join(f.root,'lib.mjs'));await writeJson(path.join(f.root,'config.json'),f.config);
  await fs.mkdir(path.join(f.root,'queue'));await writeJson(path.join(f.root,'queue',task.id+'.json'),task);await writeJson(path.join(f.root,'state','previous-feature.json'),{status:'ready_for_feature_playtest'});
  await runProcess(process.execPath,[path.join(f.root,'coordinator.mjs'),'once'],{timeoutMs:10000});assert.equal(await exists(path.join(f.root,'state',task.id+'.json')),false);
});
test('Windows-created task JSON with a BOM is readable',async t=>{
  const f=await fixture(t),file=path.join(f.root,'bom.json');await fs.writeFile(file,'\uFEFF'+JSON.stringify(task));assert.equal((await readJson(file)).id,task.id);
});

test('Claude builds gameplay and Codex reviews it',async t=>{
 const f=await fixture(t), calls=[];
 const claudeWorkspace=path.join(f.root,'claude');
 await git(f.config,['clone',f.workspace,claudeWorkspace]);
 f.config.claudeWorkspace=claudeWorkspace;
 const invoke=async(exe,args,options)=>{
  calls.push(exe); assert.equal(options.cwd,f.config.claudeWorkspace);
  if(exe==='fake-claude') {
   assert.ok(args[args.indexOf('--tools')+1].includes('Edit'));
   await fs.writeFile(path.join(f.config.claudeWorkspace,task.allowedPaths[0]),'return 3\n');
   return {stdout:JSON.stringify({structured_output:report})};
  }
  assert.equal(args[args.indexOf('--sandbox')+1],'read-only');
  await writeJson(args[args.indexOf('-o')+1],{verdict:'pass',summary:'checked',findings:[]});return {stdout:''};
 };
 const result=await runTask(f.root,f.config,{...task,domain:'gameplay',riskAreas:['rewards']},{invoke});
 assert.equal(await fs.readFile(path.join(f.workspace,task.allowedPaths[0]),'utf8'),'return 1\n');
 assert.equal(result.status,'reviewed');assert.equal(result.builder,'claude');assert.deepEqual(calls,['fake-claude','fake-codex']);
});
test('missing domain and unreviewed sensitive tasks are rejected',()=>{
 assert.throws(()=>validateTask({...task,domain:undefined}));
 assert.throws(()=>validateTask({...task,domain:'mixed'}));
 assert.throws(()=>validateTask({...task,riskAreas:['money'],independentReview:'none'}));
});

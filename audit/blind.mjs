import fs from 'node:fs';
import {join} from 'node:path';
import {randomInt, createHash} from 'node:crypto';
import {execFileSync} from 'node:child_process';
const lab=process.argv[2];
const key=JSON.parse(fs.readFileSync(join(lab,'key.json')));
const hash=v=>createHash('sha256').update(v).digest('hex');
const trials=key.trials;
const threads=new Set();
const git=(cwd,...args)=>execFileSync('git',args,{cwd,maxBuffer:16000000});
const groups=new Set(), sourceHashes=new Set();
const out=[],privateKeys=[];
for(let i=trials.length-1;i>0;i--){const j=randomInt(i+1);[trials[i],trials[j]]=[trials[j],trials[i]]}
for (const {id,tree,commit} of trials){
 const dir=join(lab,id),r=JSON.parse(fs.readFileSync(dir+'.record'));
 if (git(dir,'status','--porcelain').length||git(dir,'rev-parse','HEAD').toString().trim()!==commit||
     git(dir,'rev-parse','HEAD^{tree}').toString().trim()!==tree||git(dir,'rev-list','--count','HEAD').toString().trim()!=='1')throw Error('invalid snapshot');
 groups.add(tree);
 sourceHashes.add(hash(git(dir,'ls-tree','-r','HEAD').toString().trim().split('\n').filter(l=>!l.endsWith('.md')).join('\n')));
 for(const phase of ['select','build']){
  const log=fs.readFileSync(dir+'.'+phase+'.jsonl');
  const events=log.toString().trim().split(/\r?\n/).map(line=>JSON.parse(line));
  if(hash(log)!==r[phase].logSha||events.some(e=>e.item&&!['agent_message','error','reasoning'].includes(e.item.type))
     ||events.findLast(e=>e.type==='item.completed'&&e.item.phase==='final_answer')?.item.text!==r[phase].answer)throw Error('unexpected tool or altered transcript');
  threads.add(events[0].thread_id);
 }
 const requested=JSON.parse(r.select.answer);
 for(const f of r.opened){
  if(!requested.includes(f.path)||hash(git(dir,'show','HEAD:'+f.path))!==f.sha256)throw Error('unrequested or changed file');
 }
 let file={};
 try{file=JSON.parse(r.build.answer)}catch{}
 const artifact=Object.fromEntries(['Socle','Complet','ad','management','gates'].filter(k=>k in file).map(k=>[k,file[k]]));
 const normalized=JSON.stringify(artifact).replace(/\b[a-f0-9]{7,40}\b|codex-feat\/\S+|\b(?:[Pp][Rr] )?#\d+\b/g,'[redacted]');
 const candidate='F'+(out.length+1);
 out.push({candidate,diff:'--- /dev/null\n+++ b/tests/proxmox.json\n@@ -0,0 +1 @@\n+'+normalized});
 privateKeys.push({id,candidate});
}
if(groups.size!==3||threads.size!==18||sourceHashes.size!==1)throw Error('isolation failure');
fs.writeFileSync(join(lab,'judge.json'),JSON.stringify(out,null,2),{flag:'wx'});
fs.writeFileSync(join(lab,'blind-key.json'),JSON.stringify(privateKeys),{flag:'wx'});
console.log(threads.size,'distinct threads;',groups.size,'clean trees, common file set',...sourceHashes);

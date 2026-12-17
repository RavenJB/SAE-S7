import fs from 'node:fs';
import {join} from 'node:path';
import {probes} from '../tools/probes.mjs';
import {createHash} from 'node:crypto';
const lab=process.argv[2],read=name=>JSON.parse(fs.readFileSync(join(lab,name)));
const {trials,skillList}=read('key.json');
const marks=read('marks.json');
const results=[];
for(const {candidate,id} of read('blind-key.json')){
  const trial=trials.find(x=>x.id===id);
  const rec=read(id+'.record');
  const grade=marks[candidate];
  if(!Array.isArray(grade)||grade.length!==4||!grade.every(g=>[0,1].includes(g))) throw Error('judge');
  let file=null;
  try {file=JSON.parse(rec.build.answer)} catch {}
  const checks=probes(file).map(Number);
  const total=[...checks,...grade].reduce((a,b)=>a+b,0);
  const diff=read('judge.json').find(d=>d.candidate===candidate).diff;
  const built=JSON.parse(diff.split('\n+').at(-1));
  if(!checks.every((v,i)=>v===Number(probes(built)[i])))throw Error('Blinding changed score');
  results.push({candidate,arm:trial.arm,automated:checks.join(''),judge:grade.join(''),total,
    reads:rec.opened.map(o=>o.path),delivered:rec.opened.reduce((n,f)=>n+f.bytes,0),denied:rec.denied,
    inputTokens:rec.select.usage.input_tokens+rec.build.usage.input_tokens,
    outputTokens:rec.select.usage.output_tokens+rec.build.usage.output_tokens,
    deliveredHashes:rec.opened.map(o=>o.sha256),transcripts:[rec.select.logSha,rec.build.logSha],
    root:trial.tree,artifact:createHash('sha256').update(JSON.stringify(built)).digest('hex')});
}
const median=list=>list.toSorted((a,b)=>a-b)[1];
const score=arm=>median(results.filter(x=>x.arm===arm).map(r=>r.total));
let winner='C';
for(const arm of ['B','A'])if(score(arm)>=score(winner)+2)winner=arm;
for(const arm of 'ABC'){
 const runs=results.filter(r=>r.arm===arm);
 if(runs.length!==3)throw Error('expected three runs per condition');
 console.log(arm,score(arm),runs.map(r=>[r.candidate,r.automated,r.judge,r.total,r.reads.length,r.inputTokens,r.denied.length]));
}
console.log('Retain',winner);
console.log('Opened', [...new Set(results.flatMap(r=>r.reads).filter(n=>n.endsWith('.md')))]);
const report={winner,skills:skillList.map(s=>({...s,opens:results.filter(r=>r.reads.includes(s.path)).length})),results};
fs.writeFileSync(join(lab,'results.json'),JSON.stringify(report,null,2)+'\n');

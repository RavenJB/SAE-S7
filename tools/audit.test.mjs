import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const read=f=>JSON.parse(readFileSync(new URL('../audit/'+f,import.meta.url)));
const {results,winner,skills}=read('results.json');
const {B}=read('protocol.json');
test('séparation des corpus et des lectures',()=>{
  assert.equal(new Set(results.map(r=>r.candidate)).size,9);
  assert.equal(new Set(results.flatMap(r=>r.transcripts)).size,18);
  assert.equal(new Set(results.map(r=>r.root)).size,3);
  const known=new Map();
  for(const r of results){
    assert.equal(r.denied.length,0);
    assert.equal(r.reads.length,r.deliveredHashes.length);
    assert.ok(r.delivered<=210000 && r.reads.length<=12);
    r.reads.forEach((name,i)=>{
      if(name.endsWith('.md')&&r.arm!=='A')assert.ok(r.arm==='B'&&B.includes(name),name);
      if(known.has(name))assert.equal(known.get(name),r.deliveredHashes[i],name);
      known.set(name,r.deliveredHashes[i]);
    });
  }
  for(const skill of skills){
    assert.equal(skill.opens,results.filter(r=>r.reads.includes(skill.path)).length);
    if(skill.opens)assert.equal(known.get(skill.path),skill.sha256);
  }
});
test('recalcul de la règle préenregistrée',()=>{
  const medians={};
  for(const arm of 'ABC'){
    const runs=results.filter(r=>r.arm===arm);
    assert.equal(runs.length,3);
    assert.equal(new Set(runs.map(r=>r.root)).size,1);
    for(const r of runs){
      assert.match(r.automated,/^[01]{16}$/);
      assert.match(r.judge,/^[01]{4}$/);
      assert.equal(r.total,[...r.automated,...r.judge].filter(x=>x==='1').length);
    }
    medians[arm]=runs.map(r=>r.total).sort((a,b)=>a-b)[1];
  }
  let keep='C';
  for(const arm of ['B','A'])if(medians[arm]>=medians[keep]+2)keep=arm;
  assert.equal(winner,keep);
});

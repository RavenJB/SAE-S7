// Run from the repository root. Keep the private lab outside the checkout.
import fs from 'node:fs';
import { execFileSync, spawn } from 'node:child_process';
import { join, resolve, dirname } from 'node:path';
import { randomBytes, randomInt, createHash } from 'node:crypto';
const [labArg, pack, adr, ...options] = process.argv.slice(2);
if (!labArg || !pack || !adr || !options.includes('read-only')) throw Error('Expected lab, both skill roots and read-only Codex CLI flags');
const lab=resolve(labArg);
const p=JSON.parse(fs.readFileSync('audit/protocol.json'));
const git=(cwd,...args)=>execFileSync('git',args,{cwd,windowsHide:true,maxBuffer:16000000});
const hash=data=>createHash('sha256').update(data).digest('hex');
const put=(path,data)=>{ fs.mkdirSync(dirname(path),{recursive:true});fs.writeFileSync(path,data,{flag:'wx'}); };
const base=git('.', 'ls-tree','-r','--name-only',p.baseline).toString().trim().split('\n');
const src=base.filter(x=>/\.(ps1|sh|csv|conf|gitattributes)$/.test(x));
const docs=base.filter(x=>x.endsWith('.md'));
const exportsDir=join(lab,'base');
fs.mkdirSync(exportsDir,{recursive:true});
const tar=git('.','archive','--format=tar',p.baseline,...src,...docs);
execFileSync('tar',['-xf','-','-C',exportsDir],{input:tar,windowsHide:true});
const skills=new Map();
for(const root of [pack,adr]){
  for (const name of fs.readdirSync(root,{recursive:true})){
    if (!name.endsWith('.md')) continue;
    const dest='.agents/skills/'+(root===pack?'matt/':'adr/')+name.replaceAll('\\','/');
    skills.set(dest,fs.readFileSync(join(root,name)));
  }
}
const skillList=[...skills].filter(([name])=>name.endsWith('/SKILL.md')).map(([path,data])=>({path,bytes:data.length,sha256:hash(data)}));
if(!skillList.length) throw Error('Missing skills');
const arms=(process.env.TRIAL_ARMS||'AAABBBCCC').split('');
for(let i=arms.length-1;i>0;i--){const j=randomInt(i+1);[arms[i],arms[j]]=[arms[j],arms[i]]}
const trials=arms.map(arm=>({arm,id:randomBytes(5).toString('hex')}));
const common=new Set();
for (const t of trials) {
  const dir=join(lab,t.id);
  fs.mkdirSync(dir);
  git(dir,'init','--quiet','-b','trial');
  for(const name of [...src,...(t.arm==='A'?docs:t.arm==='B'?p.B:[])]){
    put(join(dir,name),fs.readFileSync(join(exportsDir,name)));
  }
  if(t.arm==='A') for(const [name,data] of skills) put(join(dir,name),data);
  else put(join(dir,'AGENTS.md'),p.minimal+(t.arm==='B'?'\n'+p.domain:'')+'\n');
  git(dir,'-c','core.autocrlf=false','add','--force','--','.');
  git(dir,'-c','user.name=Trial','-c','user.email=trial@example.invalid','commit','--quiet','-m','Input');
  if (git(dir,'status','--porcelain').length) throw Error('Dirty trial');
  t.commit=git(dir,'rev-parse','HEAD').toString().trim();
  t.tree=git(dir,'rev-parse','HEAD^{tree}').toString().trim();
  t.common=hash(git(dir,'ls-tree','-r','HEAD','--',...src));
  common.add(t.common);
}
if(common.size!==1) throw Error('Non-text difference');
put(join(lab,'key.json'),JSON.stringify({trials,skillList},null,2));
console.log('Frozen inputs',trials.length,'skill entries',skillList.length,'identical non-text',common.size);
const broker=JSON.parse(fs.readFileSync('audit/protocol-broker.json'));
const task=p.task.split(' Only local read commands')[0];
async function turn(dir,stage,prompt){
  const filename=dir+'.'+stage;
  const stdout=fs.openSync(filename+'.jsonl','wx'),stderr=fs.openSync(filename+'.stderr','wx');
  const child=spawn('codex.exe',[...options,'-C',dir,'-'],{cwd:dir,stdio:['pipe',stdout,stderr],windowsHide:true});
  child.stdin.end(prompt);
  const code=await new Promise((ok,fail)=>{child.on('error',fail);child.on('close',ok)});
  fs.closeSync(stdout);fs.closeSync(stderr);
  const events=fs.readFileSync(filename+'.jsonl','utf8').trim().split(/\r?\n/).map(x=>JSON.parse(x));
  const tools=events.filter(e=>e.item && !['agent_message','error','reasoning'].includes(e.item.type));
  const end=events.find(e=>e.type==='turn.completed');
  if(code||!end||tools.length||git(dir,'status','--porcelain').length) throw Error(stage+' invalid. Exit '+code+', tools '+tools.map(e=>e.item.type));
  return {answer:events.findLast(e=>e.type==='item.completed'&&e.item.phase==='final_answer')?.item.text??'',
    usage:end.usage,thread:events[0].thread_id,promptSha:hash(prompt),logSha:hash(fs.readFileSync(filename+'.jsonl'))};
}
const queue=[...trials];
async function actor(){
 while(queue.length){
  const t=queue.shift(),dir=join(lab,t.id);
  try{
    const names=git(dir,'ls-files').toString().trim().split('\n');
    const select=await turn(dir,'select',[broker.select,task,names.join('\n')].join('\n\n'));
    let request;
    try{request=JSON.parse(select.answer)}catch{request=[]}
    const opened=[],denied=[],input=[];
    let bytes=0;
    for(const name of new Set(Array.isArray(request)?request.slice(0,12):[])){
      if(!names.includes(name)){denied.push(name);continue}
      const content=git(dir,'show','HEAD:'+name);
      if(bytes+content.length>210000){denied.push(name);continue}
      opened.push({path:name,bytes:content.length,sha256:hash(content)});
      bytes+=content.length;
      input.push({path:name,content:content.toString()});
    }
    const build=await turn(dir,'build',[broker.build,task,JSON.stringify({request,denied,input})].join('\n\n'));
    put(dir+'.record',JSON.stringify({select,opened,denied,build}));
    console.log(t.id,opened.length,build.answer.length);
  }catch(e){console.error(t.id,e.message)}
 }
}
await Promise.all([actor(),actor(),actor()]);

import {evidenceAt, migrationGates, trackerErrors, reviewMetrics, checkNetwork} from './evidence.mjs';
import {execFileSync} from 'node:child_process';
import {readFileSync, readdirSync} from 'node:fs';
import {posix, join} from 'node:path';
import {fileURLToPath} from 'node:url';
import {checkSpecs} from './check-specs.mjs';

export const root = fileURLToPath(new URL('../', import.meta.url));
const read = file => readFileSync(join(root,file),'utf8').replaceAll('\r','');
const git = (...args) => execFileSync('git',args,{cwd:root,encoding:'utf8'}).trimEnd();

export function checkPaths(paths,load=read) {
  const failures=[], files=new Set(paths);
  for (const path of paths.filter(f=>f.endsWith('.md'))) {
    if (/^docs\/(?:missions\/|M\d+-)|^M\d+-/.test(path)) failures.push(path+' → livrables/');
    const doc=load(path).replace(/^\x60\x60\x60[^]*?^\x60\x60\x60/gm,'');
    for (const [,url] of doc.matchAll(/\]\(([^)\s]+)\)/g)) {
      if (/^(?:[a-z]+:|#)/i.test(url)) continue;
      const link=posix.join(posix.dirname(path), decodeURIComponent(url.split(/[?#]/)[0]));
      if (!files.has(link)&&!paths.some(f=>f.startsWith(link.replace(/\/$/,'')+'/'))) {
        failures.push(path+' → '+url);
      }
    }
  }
  for(let n=1;n<=10;n++){
    const specs=paths.filter(f=>f.startsWith('spec/M'+n+'-')&&f.endsWith('.spec.md'));
    if(specs.length!==1) failures.push('M'+n+' : une spécification attendue');
    else if(!load('spec/README.md').includes('('+posix.basename(specs[0])+')') ||
      !load(specs[0]).includes('bloc-competences.md#')) failures.push('M'+n+' : index ou compétence');
  }
  return failures;
}

function dateISO(value) {
  const months='janvier février mars avril mai juin juillet août septembre octobre novembre décembre'.split(' ');
  return value.replace(/(\d{1,2}) ([a-zéû]+) (\d{4})/gu,(_,d,m,y)=>
    [y,String(1+months.indexOf(m)).padStart(2,'0'),d.padStart(2,'0')].join('-'));
}

export function checkAdr(index,records) {
  const errors=[], seen=new Set(),ids=new Set();
  for(const row of index.split('\n').filter(l=>l.startsWith('| ['))){
    const [,label,,status,date]=row.split('|').map(v=>v.trim());
    const [,id,file]=label.match(/^\[(\d{4}) .+\]\((ADR-\d{4}-.+\.md)\)$/)??[];
    const doc=records[file];
    if(!doc||!id||!file.startsWith('ADR-'+id+'-')||ids.has(id)||!doc.startsWith('# ADR-'+id+' ')){
      errors.push('Index ADR : '+label); continue;
    }
    ids.add(id); seen.add(file);
    const line=dateISO(doc.split('\n').find(l=>l.startsWith('**Statut**'))??'').toLowerCase();
    if(!/^(Proposé|Accepté le \d{4}-\d\d-\d\d|Remplacé)$/.test(status) ||
      !line.includes(status.toLowerCase())||!date||!line.endsWith(date)) errors.push(file+' : statut ou date');
    const sections=doc.replace(/<!--[^]*?-->/g,'').split(/^## /m).slice(1);
    for(const prefix of ['Contexte','Options','Décision','Conséquences','Validation','Références']){
      const section=sections.find(s=>s.startsWith(prefix));
      const body=section?.split('\n').slice(1).join('\n').trim();
      if(!body) errors.push(file+' : '+prefix);
      if(prefix==='Options'&&body?.split('\n').filter(l=>l.startsWith('|')).slice(2)
        .filter(l=>l.split('|').slice(1,-1).filter(c=>c.trim()).length>=3).length<2) errors.push(file+' : alternatives');
      if(prefix==='Décision'&&!section?.split('\n')[0].includes('justification')) errors.push(file+' : justification');
    }
    if(status==='Remplacé'&&!Object.keys(records).some(f=>f!==file&&doc.includes('('+f+')')&&records[f].includes('('+file+')')))
      errors.push(file+' : remplacement sans référence réciproque');
  }
  for (const name of Object.keys(records)) if(!seen.has(name))errors.push(name+' absent de l’index');
  return errors;
}

export function checkSubject(subject,issue) {
  // GitHub ajoute le numéro de PR après le ticket lors d’une fusion squash.
  subject=subject.replace(/( #\d+) \(#\d+\)$/,'$1');
  return /^[a-z]+(?:\([^)]+\))?!?: \S/.test(subject) &&
    (!subject.includes('#')||/ #\d+$/.test(subject)) && (!issue||subject.endsWith(' #'+issue));
}

export function checkLog(log) {
  const dates=new Set(), errors=[];
  for(const row of log.split('\n').filter(l=>/^\| \d/.test(l))){
    const [,date,summary]=row.split('|').map(x=>x.trim());
    if(!/^\d{4}-\d\d-\d\d$/.test(dateISO(date))||dates.has(date)||!summary) errors.push('Chronologie : '+date);
    dates.add(date);
  }
  if(!dates.size)errors.push('Chronologie vide');
  return errors;
}

export function checkRepo() {
  const paths=git('ls-files','-z').split('\0').filter(Boolean);
  const records=Object.fromEntries(readdirSync(join(root,'docs/adr')).filter(f=>/^ADR-.*\.md$/.test(f))
    .map(f=>[f,read('docs/adr/'+f)]));
  const errors=[...checkPaths(paths),...checkAdr(read('docs/adr/README.md'),records),
    ...checkLog(read('docs/chronologie.md')),...checkSpecs(root), ...evidenceAt(root),
    ...checkNetwork(read('livrables/M10-plan-reseau.md'),read('docs/roles-et-taches.md'),
      read('livrables/M10-vms/powershell/M10-configurer-ad.ps1'),
      read('livrables/M10-vms/bash/Configurer-Linux.sh'),read('livrables/M10-vms/README.md'))];
  const base=process.env.CHECK_BASE;
  if(base&&/^[a-f0-9]{40}$/.test(base)&&!/^0+$/.test(base)){
    for(const subject of git('log','--no-merges','--format=%s',base+'..HEAD').split('\n').filter(Boolean))
      if(!checkSubject(subject)) errors.push('Commit : '+subject);
  }
  return errors;
}
if (process.argv[1]===fileURLToPath(import.meta.url)) {
  const [mode,file]=process.argv.slice(2);
  const data=file?JSON.parse(readFileSync(file,'utf8')):null;
  if(mode && (!['--metrics','--migration','--tracker'].includes(mode)||!file))throw Error('node tools/check.mjs [--metrics|--migration|--tracker fichier.json]');
  const errors=mode==='--metrics'?reviewMetrics(data):mode==='--migration'?migrationGates(data??{}):
    mode==='--tracker'?trackerErrors(data.issues,data.cards):checkRepo();
  if(errors.length){console.error(errors.join('\n'));process.exitCode=1;}
  else console.log('OK · contrôles terminés');
}

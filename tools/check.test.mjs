import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {join} from 'node:path';
import {root, checkLog, checkSubject, checkPaths, checkAdr} from './check.mjs';
import {checkEvidence,migrationGates,trackerErrors,reviewMetrics,checkNetwork} from './evidence.mjs';

test('publication et liens locaux',()=>{
  const errors=checkPaths(['docs/M1-guide.md'],()=> '[guide](absent.md)');
  assert.ok(errors.some(e=>e.endsWith('absent.md')));
  assert.ok(errors.some(e=>e.endsWith('livrables/')));
  assert.ok(checkSubject('docs(m10): consigner la recette #20',20));
  assert.ok(checkSubject('docs(m10): préparer le routeur #30 (#35)',30));
  assert.ok(!checkSubject('docs(m10): préparer le routeur #30 (#35)',35));
  assert.ok(!checkSubject('docs(m10): essai #2 à valider',2));
  assert.ok(!checkSubject('docs: essai',20));
  assert.ok(!checkSubject('essai'));
  const day='| 17 décembre 2026 | Mesure. |\n';
  assert.deepEqual(checkLog(day),[]);
  assert.equal(checkLog(day+day).length,1);
});
test('ADR, état et alternatives',()=>{
  const file='ADR-0002-virtualisation.md';
  const read=f=>readFileSync(join(root,'docs/adr',f),'utf8').replaceAll('\r','');
  const index=read('README.md').split('\n').find(l=>l.includes(file));
  const doc=read(file);
  assert.deepEqual(checkAdr(index,{[file]:doc}),[]);
  assert.ok(checkAdr(index.replace('Accepté','Proposé'),{[file]:doc}).length);
  assert.ok(checkAdr(index,{[file]:doc.replace(/^\| .+$/gm,'')}).length);
  assert.ok(checkAdr(index,{[file]:doc.replace('## Conséquences','## Autre')}).length);
  assert.ok(checkAdr('',{[file]:doc}).length);
});
test('les validations de terrain restent distinctes des essais hors ligne',()=>{
  const data={localConsole:true,native:999,hostInterface:'vmbr0.60',firewallTrunkHeld:true,
    switchTagged:[10,20,30,40,50,60],afterMigration:{management:'10.20.60.3:8006',reachable:true},
    clientVlan:20,serverPortVlan:20,resolver:'10.20.20.10',fqdn:'Serv2K-25-HP.ad.valdore-services.fr',
    answers:['10.20.20.10']};
  assert.deepEqual(migrationGates(data),[]);
  assert.equal(migrationGates({}).length,4);
  for(const field of Object.keys(data)){
    const missing={...data}; delete missing[field];
    assert.ok(migrationGates(missing).length,field);
  }
  for(const patch of [{native:60},{clientVlan:10},{answers:['10.20.20.10','10.20.60.3']},
    {localConsole:false},{hostInterface:'vmbr0'},{firewallTrunkHeld:false},{switchTagged:[10,20]}]){
    assert.ok(migrationGates({...data,...patch}).length);
  }
});
test('sources, priorité, preuve, plan et VLAN',()=>{
  const read=name=>readFileSync(join(root,'livrables',name),'utf8').replaceAll('\r','');
  assert.deepEqual(checkEvidence(read),[]);
  for(const [mission,pattern,to] of [
    ['M2',/^R\d+\..+$/gm,''],['M8',/^\| G3 \| .+$/m,''],['M9',/Non commencées \| Aucune/,'Validée | Aucune'],
    ['M10-plan-deploiement',/^\| 11 .+$/m,'| 11 |'],['M10-plan-reseau',/10\.20\.20\.0\/24/,'10.20.60.0/24']]){
    assert.ok(checkEvidence(name=>name.startsWith(mission)?read(name).replace(pattern,to):read(name)).length,mission);
  }
});
test('une seule carte, le bon lien, le même état et une étiquette connue',()=>{
  const issue={number:2,title:'Test',state:'closed',body:'spec/M2-test.spec.md',labels:['ready-for-human']};
  const card={name:'#2 Test',desc:'https://github.com/RavenJB/SAE-S7/issues/2',list:{name:'Terminé'}};
  assert.deepEqual(trackerErrors([issue],[card]),[]);
  for(const cards of [[],[card,card],[{...card,list:{name:'En cours'}}],[{...card,desc:card.desc+'4'}]])
    assert.ok(trackerErrors([issue],cards).length);
  assert.ok(trackerErrors([{...issue,labels:[]}],[card]).length);
});

test('bornes de la grille et sauvegarde traversant minuit',()=>{
  const perf={mission:'M4',loads:['VPN','partages'],idle:0,before:10,after:8,unit:'ms',
    backupStartHour:20,backupStartMinute:0,backupDurationMinutes:660};
  const item={date:'2026-12-17',auteur:'A',symptome:'a',cause:'b',action:'c',verification:'d'};
  const ops={mission:'M5',incidents:[item,item,item]};
  const training={mission:'M6',employeePages:2,sessionMinutes:10};
  for(const record of [perf,ops,training,{...training,videoSeconds:180},
    {mission:'M1',summaryPages:2},{mission:'M3',reviewMinutes:10},{mission:'M7',sessions:1},
    {mission:'M9',updateMinutes:5}]) assert.deepEqual(reviewMetrics(record),[]);
  for(const record of [{...perf,backupStartMinute:1},{...perf,loads:['VPN','VPN']},
    {...ops,incidents:[item,item,{...item,cause:''}]},{...training,videoSeconds:181},
    {mission:'M1',summaryPages:3},{mission:'M7',sessions:0}])assert.ok(reviewMetrics(record).length);
});

test('un écart entre invité et plan ou une copie obsolète du DHCP est détecté',()=>{
  const read=f=>readFileSync(join(root,'livrables',f),'utf8');
  const args=[read('M10-plan-reseau.md'),'',read('M10-vms/powershell/M10-configurer-ad.ps1'),
    read('M10-vms/bash/Configurer-Linux.sh'),read('M10-vms/README.md')];
  assert.deepEqual(checkNetwork(...args),[]);
  assert.ok(checkNetwork(...args.with(1,'Étendue `10.20.10.50–250`')).length);
  assert.ok(checkNetwork(...args.with(3,args[3].replace('10.20.20.21/24','10.20.20.99/24'))).length);
});

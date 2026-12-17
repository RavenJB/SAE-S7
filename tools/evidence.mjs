import {readFileSync} from 'node:fs';
import {join} from 'node:path';

export function checkEvidence(read) {
  const errors=[];
  const table=(s,pattern)=>s.split('\n').filter(l=>pattern.test(l))
    .map(l=>l.split('|').slice(1,-1).map(c=>c.trim()));
  const m2=read('M2-dossier-documentaire.md');
  const references=[...m2.matchAll(/^R(\d+)\. (.+)$/gm)];
  if (references.length<15||new Set(references.map(m=>m[1])).size!==references.length)
    errors.push('M2 : nombre ou doublon de références');
  for(const [,id,body] of references) {
    if(!/https?:\/\/\S+/.test(body)||!/\b20\d\d\b/.test(body))
      errors.push('M2 : URL ou année absente de R'+id);
  }
  for(const name of ['Réseau','Identité','Sécurité','Stockage','Supervision','Messagerie']){
    const s=m2.split(/^## /m).find(s=>s.startsWith(name));
    if(!s||!/^R\d+\. /m.test(s)) errors.push('M2 : références manquantes, '+name);
  }
  const m8=read('M8-analyse-risques.md');
  const priorities=new Map(table(m8,/^\| G[123] \|/).map(([g,...v])=>[g,v]));
  const risks=table(m8,/^\| M8-\d+/);
  if(risks.length<5||priorities.size!==3) errors.push('M8 : risques ou matrice incomplets');
  for(const [name,,severity,likelihood,priority] of risks){
    const value=priorities.get(severity?.slice(0,2))?.[Number(likelihood?.[1])-1];
    if(!/^V[123]\b/.test(likelihood)||!/^P[123]$/.test(priority)||value!==priority)
      errors.push('M8 : cotation incohérente pour '+name);
  }
  const states=table(read('M9-suivi-client.md'),/^\| .+\| .+\| .+\| .+\|$/);
  for(const [item,,state,proof] of states)
    if(/^validée?s?$/i.test(state)&&(!proof||/^(aucune?|à fournir|—|-)$/i.test(proof)))
      errors.push('M9 : validation sans preuve pour '+item);
  const plan=table(read('M10-plan-deploiement.md'),/^\| \d\d /);
  if(!plan.length)errors.push('M10 : plan sans étape');
  const ids=new Set();
  for(const row of plan){
    const num=row[0].slice(0,2);
    if(row.length!==5||row.some(c=>!c)||!/^\d+ h/.test(row[3])||ids.has(num))
      errors.push('M10 : étape incomplète ou dupliquée '+num);
    ids.add(num);
  }
  const network=read('M10-plan-reseau.md');
  for(const n of [10,20,30,40,50,60]){
    const cidr='10.20.'+n+'.0/'+(n<=20?24:27);
    const rows=table(network,/^\| \d+ \|/).filter(r=>r[0]===String(n));
    if(rows.length!==1||rows[0][2]!=='\x60'+cidr+'\x60'||rows[0][3]!=='\x6010.20.'+n+'.1\x60')
      errors.push('M10 : VLAN ou passerelle '+n);
  }
  return errors;
}

export function evidenceAt(root) {
  return checkEvidence(name=>readFileSync(join(root,'livrables',name),'utf8').replaceAll('\r',''));
}

// Contrat pour un relevé de terrain. Aucune opération sur le commutateur.
export function migrationGates(observed={}) {
  const checks=[
    ['console de secours',observed.localConsole===true],
    ['coordination du trunk',observed.native===999&&observed.hostInterface==='vmbr0.60'
      &&observed.firewallTrunkHeld===true&&observed.switchTagged?.includes(60)===true],
    ['gestion après migration',observed.afterMigration?.management==='10.20.60.3:8006'
      &&observed.afterMigration?.reachable===true],
    ['DNS du serveur physique depuis le VLAN 20',observed.clientVlan===20&&observed.serverPortVlan===20
      &&observed.resolver==='10.20.20.10'&&observed.fqdn?.toLowerCase()==='serv2k-25-hp.ad.valdore-services.fr'
      &&Array.isArray(observed.answers)&&observed.answers.length===1&&observed.answers[0]==='10.20.20.10']
  ];
  return checks.filter(([,ok])=>!ok).map(([reason])=>reason);
}

export const triage = new Set(['needs-triage','needs-info','ready-for-agent','ready-for-human','wontfix']);
export function trackerErrors(issues,cards) {
  const errors=[];
  for(const {number,title,state,labels,body} of issues){
    const matches=cards.filter(c=>c.name.startsWith('#'+number+' '));
    if(!labels.some(l=>triage.has(l.name??l))) errors.push('#'+number+' étiquette');
    if(!/spec\/M\d+-[\w-]+\.spec\.md/.test(body)) errors.push('#'+number+' spécification');
    const card=matches[0];
    if(matches.length!==1||card.name!=='#'+number+' '+title.trim()||
      !card.desc.match(new RegExp('github\\.com/RavenJB/SAE-S7/issues/'+number+'(?![0-9])')))
      errors.push('#'+number+' carte ou lien');
    if(card&&(!['À faire','En cours','À valider','Terminé'].includes(card.list.name)||
      (card.list.name==='Terminé')!==(state.toLowerCase()==='closed')))errors.push('#'+number+' état');
  }
  return errors;
}

export function reviewMetrics(data) {
  const errors=[];
  if (!data || !Object.keys(data).length) return ['relevé vide'];
  const count=(field,lo,hi)=>{
    const value=data[field];
    if(!Number.isInteger(value)||value<lo||value>hi)errors.push(field);
  };
  switch (data.mission) {
    case 'M1': count('summaryPages',1,2); break;
    case 'M3': count('reviewMinutes',10,10); break;
    case 'M4': {
      if(!Array.isArray(data.loads)||new Set(data.loads).size<2||data.loads.some(s=>typeof s!=='string'||!s.trim()))
        errors.push('loads');
      for(const field of ['idle','before','after']) if(!Number.isFinite(data[field])) errors.push(field);
      if(!data.unit?.trim())errors.push('unit');
      count('backupStartHour',0,23);
      count('backupStartMinute',0,59);
      count('backupDurationMinutes',1,660);
      const hour=data.backupStartHour;
      const start=(hour<7?hour+24:hour)*60+data.backupStartMinute;
      if(start<1200||start+data.backupDurationMinutes>31*60)errors.push('fenêtre 20 h–7 h');
      break;
    }
    case 'M5': {
      const records=data.incidents;
      if(!Array.isArray(records)||records.length<3||records.length>5)errors.push('incidents');
      else for(const record of records)
        for(const key of ['date','auteur','symptome','cause','action','verification'])
          if(typeof record?.[key]!=='string'||!record[key].trim()) errors.push('incident : '+key);
      break;
    }
    case 'M6':
      count('employeePages',2,4); count('sessionMinutes',10,10);
      if ('videoSeconds' in data) count('videoSeconds',1,180);
      break;
    case 'M7': count('sessions',1,Number.MAX_SAFE_INTEGER);break;
    case 'M9': count('updateMinutes',5,5);break;
    default: errors.push('mission inconnue');
  }
  return errors;
}

export function checkNetwork(plan,roles,ad,linux,guide) {
  const errors=[];
  const row=tag=>plan.split('\n').find(l=>l.startsWith('| '+tag+' |'))||'';
  if(!row(10).includes('10.20.10.50')||!row(10).includes('10.20.10.199'))errors.push('M10 : baux clients');
  if(!row(20).includes('10.20.20.10')||!ad.includes("$serverIp = '10.20.20.10'")||
      !ad.includes("'Serv2K-25-HP'"))errors.push('M10 : identité AD');
  for(const [,host,address] of linux.matchAll(/^\s+([A-Z-]+01)\)\s+address=(10\.20\.(\d+)\.\d+)\/\d+/gm)){
    const segment=row(Number(address.split('.')[2]));
    if(!segment.includes(host)||!segment.includes(address))errors.push(host+' : divergence plan / invité');
  }
  if(!row(60).includes('10.20.60.3')||!guide.includes('vmbr0.60')||!/natif 999/.test(guide))
    errors.push('M10 : migration du VLAN de gestion');
  for(const line of roles.split('\n')){
    if(/^\s*- \*\*Où\*\*.*\bVM\b.*\b10\.20\.\d+\.\d+/.test(line)||/vmbr[12]\x60|Étendue \x6010\.20\./.test(line))
      errors.push('Rôles : référencer le plan au lieu de dupliquer ce raccordement — '+line.slice(0,62));
  }
  return errors;
}

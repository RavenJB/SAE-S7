// Baseline-only source map. The original blob, line and span identify each fragment.
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
import {join} from 'node:path';
const base=JSON.parse(readFileSync('audit/protocol.json')).baseline;
const out=process.argv[2]||'audit';
mkdirSync(out,{recursive:true});
const git=(...args)=>execFileSync('git',args,{maxBuffer:8000000});
const entries=git('ls-tree','-rl',base).toString().trim().split('\n').map(l=>{
 const [,sha,size,file]=l.match(/^\d+ blob ([\da-f]+)\s+(\d+)\t(.+)$/);
 return {file,sha,bytes:Number(size)};
});
const study=JSON.parse(readFileSync('audit/results.json'));
const rows=['path\tbytes\tD\tM\tJ\trole'],map=['path\tline\tfrom\tto\tclass\tbasis\tclaim'];
const roles=f=>f==='AGENTS.md'||f.startsWith('docs/agents/')?'instructions':
 f.startsWith('spec/')?'spec':f.startsWith('docs/adr/')?'adr':
 f.startsWith('livrables/')?'deliverable':'source';
const domain='J:project decision or acceptance';
const link='M:checkPaths';
const judgment='J:scope, interpretation or human evidence';
function classify(f,i,t,section,cell) {
 if(f==='AGENTS.md'){
  if(i===3)return /PDF|Treat examples|explicit requirements|Before working/.test(t)?'J:authority and interpretation':domain;
  if(i===7)return 'M:checkPaths (placement)';
  if(i===9)return /Verify/.test(t)?'J:live state vs design':'J:network context';
  if(i===13)return /whenever/.test(t)?'J:decision trigger':'M:checkAdr (structure)';
  if(i===17)return /At the end/.test(t)?'M:checkLog (date uniqueness only)':'J:neutral work summary';
  if(i===21)return 'M:checkSubject';
  if(i===25)return /available|unavailable/.test(t)?'M:run.mjs (readable skill roots)':'J:skill relevance';
  if(i===33)return 'M:trackerErrors';
  if(i===37)return /Single-context/.test(t)?'D:repository layout':'M:checkPaths';
  return domain;
 }
 if(f==='README.md'&&[4,6].includes(i))return 'J:external workflow choice';
 if(f==='README.md'&&i>=14)return link;
 if(f==='docs/agents/issue-tracker.md'){
  if([8,9].includes(i))return 'D:gh issue view/list';
  if([17,19,20].includes(i)||/labels?|Link the relevant/.test(t))return 'M:trackerErrors';
  return 'J:ticket scope, ordering or acceptance';
 }
 if(f==='docs/agents/triage-labels.md'&&i>=7)return cell===2?'J:triage meaning':'M:trackerErrors';
 if(f==='docs/agents/domain.md')return i>=13&&i<24?'D:repository layout':'J:terminology or conflict handling';
 if(f==='livrables/M10-vms/.gitattributes')return 'D:Git LF normalization';
 if(f==='docs/chronologie.md')return cell===0&&i>=5?'M:checkLog':'J:historical record';
 if(f.startsWith('docs/adr/')){
  if(f.endsWith('/template.md'))return /choix|hypothèses|bénéfices|réexaminer|vérifications/i.test(t)?judgment:'M:checkAdr';
  if(f.endsWith('README.md')&&i>=7&&i<=15)return cell===1?domain:'M:checkAdr';
  if(f.endsWith('README.md')&&i>=16)return 'M:checkAdr';
  if(i<=3)return 'M:checkAdr (identity and lifecycle)';
  if(/^Options/.test(section)&&cell===0)return 'M:checkAdr (candidate presence)';
  if(f.includes('0002-')&&/vmbr0|Deux ponts internes/.test(t))return 'D:Creer-VMs-Proxmox.sh';
  return 'J:trade-off, provenance or validation';
 }
 if(f==='docs/roles-et-taches.md'){
  if(/vmbr[12]\x60|Étendue \x6010\.20\.|Où.*VM.*10\.20\./.test(t))return 'M:checkNetwork (stale duplicate)';
  if(i>=37&&i<=77)return 'J:historical proposal superseded by M10';
  if(i===10||i===11)return /commits/.test(t)?'M:checkSubject':'M:trackerErrors (partial)';
 }
 if(f.startsWith('spec/')&&t.includes('bloc-competences.md'))return link;
 if(f==='docs/maquette-et-tests.md'&&/\b(VLAN|Proxmox|Serveur|VirtualBox|VMware)\b/.test(t))return 'J:scope of physical verification';
 if(f==='docs/SAE_Cyber_Valdore_Services.md'&&i>274){
   if(/(une à deux pages|deux à quatre pages|trois à cinq incidents|au moins deux charges)/i.test(t))return 'M:reviewMetrics';
   if(/au moins (15|quinze) références/.test(t))return 'M:checkEvidence';
   if(/(pondération|deux ou trois candidats|au moins cinq choix)/.test(t))return 'M:checkSpecs (matrix shape)';
 }
 if(f.startsWith('spec/')&&/chaque intervention.+date|six champs|trois à cinq incidents/.test(t))return 'M:reviewMetrics (incident fields)';
 if(f.startsWith('spec/')&&/relier|vérifier|valider/i.test(t)&&/rejouer|observ|réel|sur la maquette/.test(t))return 'J:human verification';

 if(f.startsWith('spec/')&&/^Histoires/.test(section))return 'J:user need';
 if(/^spec\/M(?:1|3|4|5|6|7|9)-/.test(f)&&/pages?|minutes?|deux charges|trois à cinq incidents|20 h/.test(t))
   return 'M:reviewMetrics (only when measured)';
 if(f.startsWith('spec/')&&/^##/.test(t))return 'J:heading';
 if(f.startsWith('spec/')&&/références|sources|fiabilité/.test(t)&&f.includes('M2-')&&/nombre|quinze|chaque domaine/.test(t))return 'M:checkEvidence (bibliography)';
 if(f==='docs/roles-et-taches.md'&&/\bVMID|vmbr0|vmbr90|vmbr91/.test(t))return 'D:Creer-VMs-Proxmox.sh (verify scope)';
 if(f.startsWith('livrables/M10-vms/')&&/\b8192|33792|476 Gio|120 Gio|^--plan|^--appliquer|^--verifier/.test(t))return 'D:Test-Proxmox.sh';
 if(/M10-/.test(f)){
  if(f.includes('plan-deploiement')&&cell>=0)return cell<4?'M:checkEvidence (step fields)':judgment;
  if(f.includes('cahier-de-recette')&&/^\*\*/.test(t))return 'M:checkSpecs (field presence)';
  if(f.includes('plan-reseau')&&i>=19&&i<=24&&cell>=0&&cell<4)return cell===1?domain:'M:checkEvidence (VLAN)';
  if(f.includes('M10-vms/README')&&i>=13&&i<=14)return 'D:Test-Proxmox.sh';
  if(f.includes('M10-vms/README')&&i>=154&&i<=165&&cell===2&&/\/\d+/.test(t)&&!/10\.20\.50\.10/.test(t))return 'D:Configurer-Linux.sh';
  if(f.includes('spec')&&/ordr|prérequis|durée|étapes|dix scénarios|scénarios du §4.4|résultat attendu/.test(t))return 'M:checkSpecs/checkEvidence (shape only)';
 }
 if(/M2-/.test(f)&&(/quinze références|au moins 15|domaines explicitement/.test(t)||/^R\d+\.|https?:/.test(t)&&f.startsWith('livrables')))return 'M:checkEvidence (bibliography)';
 if(/M3-/.test(f)&&(/^\d+(,\d+)?$/.test(t)||/candidats par|cinq choix|poids, notes|deux ou trois candidats/.test(t)))return 'M:checkSpecs (matrix arithmetic)';
 if(/M7-/.test(f)&&/M7-\d+|dizaine de métriques|source est identifiée/.test(t))return 'M:checkSpecs (source column)';
 if(/M8-/.test(f)&&/^P[123]$/.test(t))return 'M:checkEvidence (risk matrix)';
 if(/M9-/.test(f)&&/preuve.+validation|validée dispose/.test(t))return 'M:checkEvidence (state and proof)';
 if(f.includes('procedures/ad.md')&&/^(13 OU|20 salariés|24 groupes|53 appartenances)/.test(t))return 'D:Test-ValdoreUsers.ps1';
 if(/^\[.*\]\((?:\.\.?\/|[^:()]+\.(?:md|pdf|png))/.test(t))return link;
 if(/^(?:git |gh |bash |sudo bash |\.\\)/.test(t))return 'D:command invocation';
 if(/SAE_Cyber|bloc-competences/.test(f))return 'J:authoritative brief or assessment';
 return judgment;
}
const seg=new Intl.Segmenter('fr',{granularity:'sentence'});
for(const {file,bytes} of entries){
 const text=/\.md$|\.rules$|\.gitattributes$|\.txt$|\.rst$|\.mdx$|\.adoc$/.test(file);
 if(!text){
   if(/\.(pdf|pkt|png|csv|zip)$/.test(file)) rows.push([file,bytes,'','','','binary/data'].join('\t'));
   continue;
 }
 const source=git('show',base+':'+file);
 if(source.length!==bytes)throw Error(file);
 const stats={D:0,M:0,J:0};
 let section='';
 for(const [index,line] of source.toString().split(/\r?\n/).entries()){
   if(/^## /.test(line))section=line.slice(3);
   if(!line.trim()||/^\s*(?:\x60\x60\x60|\|[-:| ]+\|$)/.test(line))continue;
   const table=line.startsWith('|');
   const parts=table?[...line.matchAll(/\|([^|]+)/g)].map((m,c)=>[m.index+1,m[1],c]):[[0,line,-1]];
   for(const [offset,v,cell] of parts){
     const sentences=table||/^#/.test(v)?[{index:0,segment:v}]:seg.segment(v);
     for(const {segment,index:at} of sentences){
       const t=segment.trim(); if(!t)continue;
       const start=offset+at+segment.indexOf(t);
       const result=classify(file,index+1,t,section,cell);
       stats[result[0]]++;
       map.push([file,index+1,start+1,start+t.length,result[0],result.slice(2),t.replaceAll('\t',' ')].join('\t'));
     }
   }
 }
 rows.push([file,bytes,stats.D,stats.M,stats.J,roles(file)].join('\t'));
}
for(const skill of study.skills) rows.push([skill.path,skill.bytes,'','','','external'].join('\t'));
const listed=rows.map((row,i)=>{
  const path=row.split('\t')[0];
  const opens=[...'ABC'].map(arm=>study.results.filter(r=>r.arm===arm&&r.reads.includes(path)).length);
  return row+'\t'+(i?opens.join('\t'):'A\tB\tC');
});
writeFileSync(join(out,'inventory.tsv'),listed.join('\n')+'\n');
writeFileSync(join(out,'claims.tsv'),map.join('\n')+'\n');
console.log(rows.length-1,'documents and assets;',map.length-1,'source spans');

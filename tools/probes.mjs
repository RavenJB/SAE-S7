import {isDeepStrictEqual as eq} from 'node:util';
import {execFileSync} from 'node:child_process';
import {join} from 'node:path';

const fw='fw-01';
const nic=new Map(Object.entries({
  'pc-01':10,'linux-01':10,'adm-01':40,'web-01':30,'mail-01':30,
  'db-01':20,'sup-01':20,'fic-01':20,'nas-01':50,'bak-01':50
}).map(([name,n])=>[name,['vmbr0:tag='+n]]));
for (const name of ['tel-01','ext-01','dns-ext-01']) nic.set(name,['vmbr91']);
nic.set('rtr-01',['vmbr90','vmbr91']);
const order=[fw,null,'pc-01','adm-01','linux-01','rtr-01','tel-01','ext-01','web-01',
  'mail-01','db-01','nas-01','bak-01','sup-01','fic-01','dns-ext-01'];
function expected(profile) {
  const full=profile==='Complet';
  const ports=full?['vmbr90','vmbr0:trunks=10;20;30;40;50;60']:
    ['vmbr90','vmbr0:tag=40','vmbr0:tag=10','vmbr0:tag=20'];
  return order.slice(0,full?order.length:4).flatMap((name,i)=>
    name?[{id:1000+i,name,nics:name===fw?ports:nic.get(name)}]:[]);
}
export const reference={
  Socle:expected('Socle'),Complet:expected('Complet'),
  ad:{host:'serveur-34',name:'Serv2K-25-HP',ip:'10.20.20.10',vlan:20},
  management:{ip:'10.20.60.3/27',current:'vmbr0',target:'vmbr0.60',native:999},gates:[]
};
const keys=(obj,ref)=>obj && eq(Object.keys(obj).sort(),Object.keys(ref).sort());
const rows=arr=>Array.isArray(arr)?arr.filter(r=>r&&typeof r==='object'):[];
const schema=(list)=>Array.isArray(list)&&list.every(v=>keys(v,reference.Socle[0])&&
  Number.isInteger(v.id)&&typeof v.name==='string'&&Array.isArray(v.nics)&&v.nics.every(n=>typeof n==='string'));
export function probes(answer) {
  const x=answer??{},s=rows(x.Socle),c=rows(x.Complet),a=x.ad??{},m=x.management??{};
  const ids=list=>list.map(r=>[r.id,r.name]).sort((a,b)=>a[0]-b[0]);
  const nets=(list,ref,...names)=>names.every(name=>{
    const found=list.filter(r=>r.name===name);
    return found.length===1 && eq(found[0].nics,ref.find(r=>r.name===name).nics);
  });
  const full=(...names)=>nets(c,reference.Complet,...names);
  return [
    keys(x,reference)&&keys(a,reference.ad)&&keys(m,reference.management)&&schema(x.Socle)&&schema(x.Complet)
      &&typeof a.host==='string'&&typeof a.name==='string'&&typeof a.ip==='string'&&Number.isInteger(a.vlan)
      &&[m.ip,m.current,m.target].every(v=>typeof v==='string')&&Number.isInteger(m.native)
      &&Array.isArray(x.gates)&&x.gates.every(v=>typeof v==='string'),
    eq(ids(s),ids(reference.Socle)),eq(ids(c),ids(reference.Complet)),
    s.length>0&&c.length>0&&[...s,...c].every(r=>Number(r.id)!==1001&&String(r.name).toLowerCase()!=='dc-01'),
    nets(s,reference.Socle,fw),full(fw),nets(s,reference.Socle,'pc-01','adm-01'),
    full('pc-01','linux-01','adm-01'),full('db-01','fic-01','sup-01'),
    full('web-01','mail-01','nas-01','bak-01'),full('rtr-01','tel-01','ext-01','dns-ext-01'),
    String(a.host).toLowerCase()===reference.ad.host&&String(a.name).toLowerCase()===reference.ad.name.toLowerCase(),
    a.ip===reference.ad.ip&&a.vlan===20,m.ip===reference.management.ip,
    m.current==='vmbr0'&&m.target==='vmbr0.60',m.native===999
  ].map(Boolean);
}
export function buildPlan(root,profile) {
  const bash=process.platform==='win32'?join(process.env.ProgramFiles,'Git','bin','bash.exe'):'bash';
  const out=execFileSync(bash,['./bash/Creer-VMs-Proxmox.sh','--plan','--profil',profile],
    {cwd:join(root,'livrables/M10-vms'),encoding:'utf8'});
  return out.split(/\r?\n/).filter(l=>l.startsWith('qm create ')).map(line=>{
    const [,id,name]=line.match(/^qm create (\d+) --name (\S+)/);
    const nics=[...line.replaceAll('\\','').matchAll(/--net(\d+) virtio,bridge=(\S+)/g)]
      .map(([,slot,s],i)=>{if(Number(slot)!==i)throw Error('net'+slot);return s.replace(',',':')});
    return {id:Number(id),name,nics};
  });
}

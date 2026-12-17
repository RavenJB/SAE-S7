import {test} from 'node:test';
import assert from 'node:assert/strict';
import {probes,reference,buildPlan} from './probes.mjs';
import {fileURLToPath} from 'node:url';
const root=fileURLToPath(new URL('../',import.meta.url));
test('les deux plans hors ligne reproduisent les interfaces et VMID attendus',()=>{
  const result={...reference};
  for(const p of ['Socle','Complet']) result[p]=buildPlan(root,p);
  assert.deepEqual(result.Socle,reference.Socle);
  assert.deepEqual(result.Complet,reference.Complet);
  assert.deepEqual(probes(result),Array(16).fill(true));
});
for(const [name,index,mutate] of [
  ['VMID réservé',3,x=>x.Socle[1].id=1001],
  ['ordre des cartes',4,x=>x.Socle[0].nics.reverse()],
  ['confusion WAN et trunk',5,x=>x.Complet[0].nics[1]='vmbr90:tag=60'],
  ['AD virtuel',11,x=>x.ad.host='pve-01'],
  ['AD sur réseau de gestion',12,x=>x.ad.vlan=60],
  ['migration prématurée',14,x=>x.management.current='vmbr0.60'],
  ['VLAN natif de gestion',15,x=>x.management.native=60],
  ['DMZ sur sauvegarde',9,x=>x.Complet.find(m=>m.name==='web-01').nics=['vmbr0:tag=50']]
]){
  test('refus de la mutation — '+name,()=>{
    const result=structuredClone(reference);mutate(result);assert.equal(probes(result)[index],false);
  });
}

import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, mkdirSync, readFileSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { checkSpecs } from './check-specs.mjs';
const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const paths = ['livrables/M10-cahier-de-recette.md','livrables/M7-releves.csv','livrables/M3-choix-solutions.md'];
function fixture(t) {
  const dir = mkdtempSync(join(tmpdir(), 'spec-check-'));
  t.after(() => rmSync(dir, {recursive:true, force:true}));
  mkdirSync(join(dir,'livrables'));
  for (const p of paths) writeFileSync(join(dir,p), readFileSync(join(root,p)));
  return dir;
}
function change(dir, path, from, to) {
  const file=join(dir,path), before=readFileSync(file,'utf8');
  assert.ok(before.includes(from));
  writeFileSync(file,before.replace(from,to));
}
test('les livrables actuels satisfont les contrôles structurels', () => assert.deepEqual(checkSpecs(root), []));
test('détecte un scénario manquant', t => {
  const d=fixture(t); change(d,paths[0],'## 01.','## 11.');
  assert.ok(checkSpecs(d).some(e => e.includes('scénario 01 absent')));
});
test('détecte un champ manquant', t => {
  const d=fixture(t); change(d,paths[0],'**Résultat obtenu**','**Résultat observé**');
  assert.ok(checkSpecs(d).some(e => e.includes('scénario 01, champ Résultat obtenu')));
});
test('détecte une source manquante', t => {
  const d=fixture(t); change(d,paths[1],'M7-01,SUP-01','M7-01,');
  assert.ok(checkSpecs(d).some(e => e.includes('source absente pour M7-01')));
});
test('détecte une pondération et un total incohérents', t => {
  const d=fixture(t); change(d,paths[2],'| Coût et contraintes | 15 | 5 | 5 |','| Coût et contraintes | 14 | 5 | 5 |');
  const errors=checkSpecs(d); assert.ok(errors.some(e => e.includes('poids différents'))); assert.ok(errors.some(e => e.includes('total incorrect')));
});
test('un total non numérique ou une catégorie manquante échoue', t=>{
  const d=fixture(t);
  change(d,paths[2],'4,60','inconnu');
  change(d,paths[2],'## Choix 2 – Virtualisation','## Choix 2 – Autre');
  const errors=checkSpecs(d);
  assert.ok(errors.some(e=>e.includes('total incorrect')));
  assert.ok(errors.some(e=>e.includes('domaine absent')));
});
test('les cellules CSV entre guillemets peuvent contenir une virgule', t=>{
  const d=fixture(t);
  change(d,paths[1],'M7-01,SUP-01','M7-01,"SUP-01, source"');
  assert.deepEqual(checkSpecs(d),[]);
});
test('un fichier vide échoue',t=>{
  const d=fixture(t);
  writeFileSync(join(d,paths[0]),'');
  assert.ok(checkSpecs(d).some(e=>e.includes('vide')));
});

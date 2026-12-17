import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

// Contrôles de structure : ils ne démontrent ni l'exécution ni la pertinence métier.
export function checkSpecs(root) {
  const errors = [];
  function read(path) {
    try {
      const content=readFileSync(join(root,path),'utf8').replaceAll('\r','');
      if(!content.trim()) errors.push(path+' : fichier vide');
      return content;
    }
    catch (e) { errors.push(`${path}: lecture impossible (${e.code})`); return ''; }
  }
  const path = 'livrables/M10-cahier-de-recette.md';
  const recipe = read(path);
  if (recipe) {
    const sections = [...recipe.matchAll(/^## (\d{2})\. ([^\n]+)\n([\s\S]*?)(?=^## |$(?![\s\S]))/gm)];
    const ids = sections.map(m => m[1]);
    for (let n = 1; n <= 10; n++) {
      const id = String(n).padStart(2, '0');
      if (ids.filter(x => x === id).length !== 1) errors.push(`${path}: scénario ${id} absent ou dupliqué`);
    }
    for (const [, id, , body] of sections) {
      if (!/^(0[1-9]|10)$/.test(id)) errors.push(`${path}: scénario inattendu ${id}`);
      for (const field of ['Étapes', 'Résultat attendu', 'Preuves à garder', 'Résultat obtenu']) {
        const match = body.match(new RegExp(`\\*\\*${field}\\*\\*([^\\n]*)(?:\\n([^\\n]*))?`));
        if (!match || !(match[1].replace(/^[\s·:]+/, '').trim() || (field === 'Étapes' && /^\d+\.\s+\S/m.test(body)))) errors.push(`${path}: scénario ${id}, champ ${field} absent ou vide`);
      }
    }
  }
  const csvPath = 'livrables/M7-releves.csv';
  const csv = read(csvPath);
  if (csv) {
    const rows = csv.trimEnd().split('\n').map(line => {
      const fields=[];
      let field='', quoted=false;
      for(let i=0;i<line.length;i++){
        const c=line[i];
        if(c==='"'&&quoted&&line[i+1]==='"'){ field+=c; i++; }
        else if(c==='"') quoted=!quoted;
        else if(c===','&&!quoted){ fields.push(field);field=''; }
        else field+=c;
      }
      if(quoted) errors.push(csvPath+' : guillemets non fermés');
      return [...fields,field];
    });
    const header = rows.shift();
    const idIndex = header.indexOf('indicateur'), sourceIndex = header.indexOf('source');
    if (idIndex < 0 || sourceIndex < 0) errors.push(`${csvPath}: colonnes indicateur ou source absentes`);
    else {
      for (let n = 1; n <= 10; n++) {
        const id = `M7-${String(n).padStart(2, '0')}`;
        const matches = rows.filter(row => row[idIndex] === id);
        if (!matches.length) errors.push(`${csvPath}: indicateur ${id} absent`);
        else if (matches.some(row => !row[sourceIndex]?.trim())) errors.push(`${csvPath}: source absente pour ${id}`);
      }
      for (const row of rows) if (row.length !== header.length) errors.push(`${csvPath}: nombre de colonnes incorrect`);
    }
  }
  const m3path = 'livrables/M3-choix-solutions.md';
  const m3 = read(m3path);
  if (m3) {
    const sections = [...m3.matchAll(/^## Choix (\d+) [^\n]*\n([\s\S]*?)(?=^## |$(?![\s\S]))/gm)];
    const titles=sections.map(m=>m[0].split('\n')[0]);
    for(const category of [/pare-feu/i,/virtualisation/i,/NAS.*sauvegarde/i,/supervision/i,
        /messagerie|échange|proxy|extranet|linux/i]){
      if(!titles.some(t=>category.test(t))) errors.push(m3path+' : domaine absent '+category);
    }
    if(new Set(sections.map(m=>m[1])).size!==sections.length) errors.push(m3path+' : choix dupliqué');
    if (sections.length < 5) errors.push(`${m3path}: moins de cinq comparaisons`);
    for (const [, id, body] of sections) {
      const lines = body.split('\n').filter(line => /^\|/.test(line));
      const rows = lines.map(line => line.split('|').slice(1, -1).map(s => s.trim()));
      const header = rows[0], total = rows.find(row => /^Total pondéré/i.test(row[0]));
      if (!header || header.length < 4 || header.length > 5 || !total) { errors.push(`${m3path}: choix ${id}, matrice ou candidats invalides`); continue; }
      const data = rows.slice(2).filter(row => row !== total && /^\d+$/.test(row[1]));
      const weights = data.map(row => Number(row[1]));
      if (weights.reduce((a,b) => a+b, 0) !== 100) errors.push(`${m3path}: choix ${id}, poids différents de 100`);
      for (let col = 2; col < header.length; col++) {
        const scores = data.map(row => Number(row[col]?.replace(',', '.')));
        if (scores.some(n => !Number.isInteger(n) || n < 1 || n > 5)) { errors.push(`${m3path}: choix ${id}, notes invalides`); continue; }
        const expected = scores.reduce((sum, score, i) => sum + score * weights[i], 0) / 100;
        const actual=Number(total[col]?.replace(',', '.'));
        if (!Number.isFinite(actual)||Math.abs(expected-actual)>0.001) errors.push(`${m3path}: choix ${id}, total incorrect pour ${header[col]}`);
      }
    }
  }
  return errors;
}
if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const errors = checkSpecs(process.argv[2] || process.cwd());
  if (errors.length) { console.error(errors.join('\n')); process.exitCode = 1; }
  else console.log('Contrôles structurels réussis.');
}

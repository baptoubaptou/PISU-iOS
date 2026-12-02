"""Build native resources from the three supplied source PDFs, without changing HTML."""
import json,copy,fitz,hashlib
from pathlib import Path
R=Path(__file__).resolve().parents[1];data=R/'PISUApp/PISU/Resources/Data';pdfs=R/'PISUApp/PISU/Resources/PDFs'
manifest=json.loads((R/'output/maquettes/protocoles-index.json').read_text())
base=json.loads((R/'output/maquettes/amu-calculators-index.json').read_text())
refs=json.loads((R/'output/maquettes/references-index.json').read_text())
def rule(label,value,kind='fixed',unit='mg',**kw):return dict(label=label,value=value,kind=kind,unit=unit,**kw)
def drug(id,title,rules,**kw):return dict(id=id,title=title,rules=rules,**kw)
# Reuse the reviewed link resolver only, without executing its HTML build.
ns={'__file__':str(R/'scripts/build_interactive_protocol_pages.py')}
exec((R/'scripts/build_interactive_protocol_pages.py').read_text().split('pages={};variants={}')[0],ns)
for level in [1,2,3]:
 source=R/f'output/maquettes/sources/mulot-niveau-{level}.pdf';doc=fitz.open(source);dest=pdfs/f'level-{level}';dest.mkdir(exist_ok=True)
 catalog=copy.deepcopy(base)
 # Exact source boundaries: subsequent injection is >3 years, not >=3 years.
 for r in catalog['douleur-traumatique|child']['drugs'][1]['rules']:
  if r.get('ageGte')==36:r.pop('ageGte');r['ageGt']=36;r['label']=r['label'].replace('≥ 3','> 3')
 if level>=2:
  catalog['respiratoire|adult']['drugs'] += [drug('isosorbide','Dinitrate d’isosorbide · Risordan',[rule('Branche expectorations mousseuses · PAS > 110 mmHg · toutes les 5 min',3,route='IVD')],cumulativeCap=10),drug('trinitrine','Trinitrine · Natispray',[rule('Échec VVP · PAS > 110 mmHg · 1 bouffée',.3,route='Sublinguale')])]
  catalog['convulsions|adult']['drugs'].append(drug('midazolam','Midazolam',[rule('Échec VVP',10,route='IM')]))
  for pop in ['adult','child']:
   e=catalog[f'douleur-traumatique|{pop}'];ket=.3 if level==2 else .25
   labels=['Brûlure, fracture ou mobilisation complexe · branche avec midazolam']
   if level==3:labels.append('EVA > 30 · branche kétamine seule')
   e['drugs'].append(drug('ketamine','Kétamine',[rule(('Après PMU · âge ≥ 1 an · ' if pop=='child' else '')+label,ket,kind='perkg',cap=50,**({'ageGte':12} if pop=='child' else {}),note=('Une seule fois.' if level==2 and pop=='adult' else '')+' Voie et conditions : vérifier la branche du PDF.') for label in labels]))
   mids=[rule('Branche kétamine + midazolam · âge ≤ 60 ans',.02,kind='perkg',cap=2,ageLte=720),rule('Branche kétamine + midazolam · âge > 60 ans · demi-dose',.01,kind='perkg',cap=1,ageGt=720)] if pop=='adult' else [rule('Après PMU · âge ≥ 1 an · branche kétamine + midazolam',.01,kind='perkg',cap=2,ageGte=12)]
   e['drugs'].append(drug('midazolam','Midazolam',mids,note='Surveillance permanente de la fréquence respiratoire ; BAVU et oxygène à proximité immédiate.'))
   if pop=='adult':
    morph=next(d for d in e['drugs'] if d['id']=='morphine');morph.pop('cumulativeCap',None)
    morph['rules']=[rule('Branche avec plafond total 10 mg',.05,kind='perkg',route='IVDL' if level==2 else 'IVD',cumulativeCap=10),rule('Branche associée · EVA > 60 · plafond total 20 mg',.05,kind='perkg',route='IVD',cumulativeCap=20)]
    morph['note']='Branches alternatives : saisir le cumul réellement administré ; les plafonds 10 et 20 mg ne s’additionnent pas.'
   else:
    morph=next(d for d in e['drugs'] if d['id']=='morphine');morph['rules'].append(rule('Branche faible dose · selon PDF / PMU',.025,kind='perkg',route='IVDL',ageGte=12,note='Maximum 3 injections au total.'))
  if level==3:
   tx=next(d for d in catalog['damage-control|child']['drugs'] if d['id']=='tranexamique')
   for r in tx['rules']:r['dilutionVolume']=100
 for pop in ['adult','child']:
  child=pop=='child'
  catalog[f'hypoglycemie|{pop}']=dict(drugs=[drug('glucose30','Glucose 30 % · G30 %',[rule('Déglutition impossible · IVDL',1.5 if child else 20,kind='perkg' if child else 'fixed',unit='mL',cap=20,route='IVDL')]),drug('glucose10' if child else 'glucose5','Glucose 10 % · G10 %' if child else 'Glucose 5 % · G5 %',[rule('Sur une heure' if child else 'Garde-veine / débit lent',5 if child else 250,kind='perkg' if child else 'fixed',unit='mL',**({'minutes':60} if child else {}))])],note='Branche parentérale : vérifier la déglutition et les contrôles glycémiques dans le PDF.',links=[],sourcePages=[82,83] if child else [36,37])
 for entry in catalog.values():entry['sourceLevel']=level
 # Dedicated ACR calculator has all situations visible simultaneously.
 for pop in ['adult','child']:
  child=pop=='child';drugs=[drug('adrenaline','Adrénaline',[rule('Choc non conseillé · dès que possible ; puis toutes les deux analyses si absence de tracé et pouls',.01 if child else 1,kind='perkg' if child else 'fixed',cap=1,route='IVD',**({'concentration':.1} if child else {})),rule('Choc conseillé · 3e et 5e choc ; puis toutes les 4 min si persistance des CEE',.01 if child else 1,kind='perkg' if child else 'fixed',cap=1,route='IVD',**({'concentration':.1} if child else {}))]),drug('amiodarone','Amiodarone · Cordarone',[rule('3e choc',5 if child else 300,kind='perkg' if child else 'fixed',cap=300,route='IVD',**({'concentration':10} if child else {})),rule('5e choc',5 if child else 150,kind='perkg' if child else 'fixed',cap=150,route='IVD',**({'concentration':10} if child else {}))],note='Deux premiers CEE : préparer les seringues sans injection. Adulte : ne pas déduire un volume final de la seule taille de seringue.'),drug('hydroxocobalamine','Hydroxocobalamine · Cyanokit',[rule('ACR dans un contexte d’intoxication aux fumées',140 if child else 10000,kind='perkg' if child else 'fixed',cap=10000,route='IVL',minutes=15)],note='Le volume et le débit nécessitent la concentration réellement préparée.'),drug('nacl' if child else 'isofundine','NaCl 0,9 %' if child else 'Isofundine',[rule('ACR traumatique · 2e VVP · sur 10 min',20 if child else 500,kind='perkg' if child else 'fixed',unit='mL',minutes=10,flow=True)])]
  catalog[f'acr|{pop}']=dict(drugs=drugs,note='Situations alternatives selon le PDF. Aucune administration automatique.',links=[],sourcePages=[64,65] if child else [20,21],sourceLevel=level)
 for p in manifest['catalog']:
  for pop in ['adult','child']:
   if pop not in p:continue
   v=p[pop];out=fitz.open()
   for page in v['pages']:out.insert_pdf(doc,from_page=page-1,to_page=page-1)
   out.save(dest/f'{v["key"]}.pdf',garbage=4,deflate=True)
 ref=copy.deepcopy(refs)
 for strength,rcp,date in [('5','63121232','13/02/2019'),('10','62266004','15/01/2020'),('30','63051200','19/05/2026')]:
  ref.append(dict(id='glucose'+strength,title='Glucose '+strength+' %',alias='Lavoisier',category='pharma',sections=[dict(title='Contre-indications',items=['Allergie au maïs.','Glycémie élevée et non maîtrisée.','Diabète en situation de décompensation.','Intolérance au glucose déjà connue, notamment lors d’un stress métabolique, d’un choc aigu ou d’un collapsus.','État comateux hyperosmolaire.','Taux de lactate sanguin excessif.','Acidose d’origine métabolique.','Surcharge hydrique ; les volumes importants peuvent notamment être contre-indiqués en présence d’hyperhydratation, de défaillance cardiaque aiguë ou d’œdème pulmonaire.'])],extra=[],note=f'Référence reprise de la maquette : Lavoisier, RCP 4.3 du {date}, https://base-donnees-publique.medicaments.gouv.fr/medicament/{rcp}/extrait . Vérifier la spécialité administrée. Ces CI ne signifient pas que tout diabète contre-indique le traitement d’une hypoglycémie. Ne pas utiliser cette solution seule pour hydrater ou réhydrater, faute d’électrolytes.'))
 if level==3:
  k=next(r for r in ref if r['id']=='ketamine');k['extra']=[];k['note']='Niveau 3 : kétamine 0,25 mg/kg, maximum 50 mg adulte et enfant. Se reporter à la branche du protocole ; tableau du PDF source page 158.'
 (data/f'references-level-{level}.json').write_text(json.dumps(ref,ensure_ascii=False,indent=2))
 (data/f'amu-calculators-level-{level}.json').write_text(json.dumps(catalog,ensure_ascii=False,indent=2))
 links=[]
 for p in manifest['catalog']:
  for pop in ['adult','child']:
   if pop not in p:continue
   v=p[pop]
   for number in v['pages']:
    page=doc[number-1]
    for link in page.get_links():
     if link.get('kind')!=fitz.LINK_GOTO:continue
     rect=link['from']&page.rect
     if rect.y0>page.rect.height*.96:continue
     label=page.get_text(clip=rect).strip().replace('\n',' ');target=ns['resolve'](link.get('page',-1)+1,label,pop)
     if target:links.append(dict(sourcePage=number,sourceVariant=v['key'],rect=list(rect),target=target,label=label[:220]))
 (data/f'protocol-links-level-{level}.json').write_text(json.dumps(links,ensure_ascii=False))
 # Complete document for About and source inspection.
 import shutil
 shutil.copy2(source,pdfs/f'mulot-niveau-{level}.pdf')
 print('Niveau',level,len(catalog),'calculettes,',len(links),'renvois')

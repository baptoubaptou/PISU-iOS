from pathlib import Path
import fitz,json,base64,re
ROOT=Path(__file__).resolve().parents[1]
source=Path('/Users/baptistemiceli/Downloads/Diffusion protocoles/MULOT - Niveau 1 V1-1-9 ajout ft mequ.pdf')
pdf=fitz.open(source);outdir=ROOT/'output/maquettes/protocoles';outdir.mkdir(exist_ok=True)
# Page numbers are physical PDF pages (1-based). Blank divider pages 23, 34, 67 are omitted.
entries=[
('vvp','Voie veineuse périphérique',0,0,[17],[17]),
('acr','Arrêt cardio-respiratoire',1,1,[20,21],[64,65]),
('racs','Reprise d’une activité circulatoire spontanée',2,2,[22],[66]),
('respiratoire','Détresse respiratoire aiguë',3,3,[24,25],[68,69]),
('hemorragique','Choc hémorragique ou hypovolémique',4,5,[26,27],[72,73]),
('damage-control','Damage Control ressuscitation',5,6,[28,29],[74,75]),
('anaphylactique','Choc anaphylactique',6,7,[30,31],[76,77]),
('purpura','Purpura fulminans',7,8,[32,33],[78,79]),
('conscience','Troubles de la conscience',8,9,[35],[80]),
('hypoglycemie','Hypoglycémie',9,11,[36,37],[82,83]),
('agitation','Agitation aiguë',10,None,[38,39],None),
('benzodiazepines','Surdosage en benzodiazépines',11,None,[40,41],None),
('fumees','Intoxication aux fumées d’incendie',12,13,[42,43],[86,87]),
('opioides','Intoxication aux opioïdes',13,10,[44,45],[81]),
('convulsions','Convulsions généralisées',14,12,[46,47],[84,85]),
('douleur-non-traumatique','Douleur non traumatique / non thoracique',15,15,[48,49],[90]),
('douleur-traumatique','Douleur aiguë d’origine traumatique',16,14,[50,51],[88,89]),
('thoracique','Douleur thoracique',17,None,[52,53],None),
('brulure','Brûlure',18,17,[54,55],[92,93]),
('obstetrique','Prise en charge obstétricale',19,None,[56,57,58,59],None),
('nausees','Nausées, vomissements',20,None,[60,61],None),
('laryngee','Dyspnée laryngée',None,4,None,[70,71]),
('opioides-antalgie','Intoxication aux opioïdes après protocole douleur',None,16,None,[91])]
catalog=[];blobs={};manifest=[]
def extract(key,code,pages):
 doc=fitz.open()
 for n in pages:doc.insert_pdf(pdf,from_page=n-1,to_page=n-1)
 raw=doc.tobytes(garbage=4,deflate=True);name=key+'.pdf';(outdir/name).write_bytes(raw)
 for i,n in enumerate(pages):
  assert doc[i].get_text()==pdf[n-1].get_text(),key
  a=doc[i].get_pixmap().samples;b=pdf[n-1].get_pixmap().samples
  assert len(a)==len(b) and max(abs(x-y) for x,y in zip(a,b))<=1,key
 blobs[key]=base64.b64encode(raw).decode()
 manifest.append(dict(key=key,code=code,pages=pages,file='protocoles/'+name,pageCount=len(doc)))
 return dict(key=key,code=code,pages=pages)
for id,title,a,e,ap,ep in entries:
 item=dict(id=id,title=title,section='AMU')
 if id=='vvp':
  v=extract('00-AE','00 AE',ap);item.update(adult=v,child=v,shared=True)
 else:
  if ap:item['adult']=extract(f'{a:02d}-A',f'{a:02d} A',ap)
  if ep:item['child']=extract(f'{e:02d}-E',f'{e:02d} E',ep)
 catalog.append(item)
for i,(id,title,pages) in enumerate([('chaleur','Coup de chaleur',[96,97]),('enseveli','Enseveli',[98,99]),('suspension','Syndrome de suspension',[100,101]),('plongee','Accident de plongée',[102,103,104,105]),('feux','Feu de structures / forêt',[106,107])],1):
 catalog.append(dict(id=id,title=title,section='SSO',adult=extract(f'SSO-{i:02d}',f'SSO {i:02d}',pages)))
manifest_data=dict(source=str(source),catalog=catalog,documents=manifest,notes=['Pages séparatrices vides 23, 34 et 67 omises.','Import documentaire uniquement ; calculs disponibles pour l’hypoglycémie.'])
(ROOT/'output/maquettes/protocoles-index.json').write_text(json.dumps(manifest_data,ensure_ascii=False,indent=2))
html=ROOT/'output/maquettes/pisu-prototype.html';s=html.read_text()
catalog_line='const protocolCatalog='+json.dumps(catalog,ensure_ascii=False)+';'
pdf_line='const protocolPDFs='+json.dumps(blobs)+';'
if 'const protocolCatalog=' in s:
 s=re.sub(r'const protocolCatalog=[^\n]*',lambda m:catalog_line,s)
 s=re.sub(r'const protocolPDFs=[^\n]*',lambda m:pdf_line,s)
else:
 s=re.sub(r'const pdfData=[^\n]*',lambda m:catalog_line+'\n'+pdf_line+'\nconst pdfData={adult:protocolPDFs["09-A"],child:protocolPDFs["11-E"]};',s)

html.write_text(s)
print(f'{len(manifest)} documents, {sum(x["pageCount"] for x in manifest)} pages, {len(catalog)} entrées ; textes et rendus vérifiés pour toutes les pages.')

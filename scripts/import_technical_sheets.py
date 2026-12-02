from pathlib import Path
import fitz,json,base64,re
R=Path(__file__).resolve().parents[1];src=fitz.open('/Users/baptistemiceli/Downloads/Diffusion protocoles/MULOT - Niveau 1 V1-1-9 ajout ft mequ.pdf')
entries=[('Garrot artériel',[110]),('Exsufflation d’un pneumothorax',[111]),('Dispositif intra-osseux EZ-IO',[112,113]),('Dispositif supra-glottique',[114]),('Intubation · IADE uniquement',[115]),('Paramètres et matériels selon l’âge',[116,117]),('Triangle d’évaluation pédiatrique',[118]),('Désobstruction rhino-pharyngée',[119]),('Nouveau-né à la naissance',[120]),('Vitropression des taches purpuriques',[121]),('Antalgie par MEOPA',[122,123,124,125]),('Antidotes · seringues INEUROPE',[126,127]),('Test du FAST',[128]),('L’enfant maltraité',[129]),('Électrocardiogramme',[130,131]),('MULOT ISP / PSY',[132,133,134,135]),('Double défibrillation séquentielle',[136,137]),('Réchauffeur de perfusions MEQU',[138,139,140,141]),('Plastron chauffant Thermotrauma',[142,143]),('Otoscope Otoscreen',[144,145])]
folder=R/'output/maquettes/fiches-techniques';folder.mkdir(exist_ok=True);catalog=[]
for number,(title,pages) in enumerate(entries,1):
 doc=fitz.open()
 for n in pages:doc.insert_pdf(src,from_page=n-1,to_page=n-1)
 raw=doc.tobytes(garbage=4,deflate=True);id=f'ft-{number:02d}';(folder/(id+'.pdf')).write_bytes(raw)
 for i,n in enumerate(pages):
  assert doc[i].get_text()==src[n-1].get_text()
  a=doc[i].get_pixmap().samples;b=src[n-1].get_pixmap().samples
  assert len(a)==len(b) and max(abs(x-y) for x,y in zip(a,b))<=1
 catalog.append(dict(id=id,title=title,code=f'FT {number:02d}',pages=pages,pdf=base64.b64encode(raw).decode(),restriction='IADE uniquement' if number==5 else ''))
(R/'output/maquettes/fiches-techniques-index.json').write_text(json.dumps([{k:v for k,v in f.items() if k!='pdf'} for f in catalog],ensure_ascii=False,indent=2))
p=R/'output/maquettes/pisu-prototype.html';s=p.read_text();line='const technicalCatalog='+json.dumps(catalog,ensure_ascii=False)+';'
if 'const technicalCatalog=' in s:s=re.sub(r'const technicalCatalog=[^\n]*',lambda m:line,s)
else:
 marker='initializeCatalog();initializeBilans();initializeReferences();dashboard();renderProtocol();renderBurnTool();';assert marker in s;s=s.replace(marker,line+'\ninitializeCatalog();initializeBilans();initializeReferences();initializeTechnicalSheets();dashboard();renderProtocol();renderBurnTool();')
p.write_text(s)
print(f'{len(catalog)} fiches techniques, {sum(len(f[1]) for f in entries)} pages : textes et rendus comparés aux originaux.')

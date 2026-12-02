from pathlib import Path
import fitz,json,base64,re,unicodedata
R=Path(__file__).resolve().parents[1];source=fitz.open('/Users/baptistemiceli/Downloads/Diffusion protocoles/MULOT - Niveau 1 V1-1-9 ajout ft mequ.pdf')
protocols=json.loads((R/'output/maquettes/protocoles-index.json').read_text())['catalog'];technical=json.loads((R/'output/maquettes/fiches-techniques-index.json').read_text());refs=json.loads((R/'output/maquettes/references-index.json').read_text());page_variants={}
for protocol in protocols:
 for pop in ['adult','child']:
  if pop not in protocol:continue
  for n in protocol[pop]['pages']:page_variants.setdefault(n,[]).append(dict(id=protocol['id'],population=pop,key=protocol[pop]['key'],title=protocol['title']))
def normalized(s):return ''.join(c for c in unicodedata.normalize('NFD',s.lower()) if unicodedata.category(c)!='Mn')
def resolve(destination,label,pop):
 text=normalized(label)
 if destination<=15 and re.search(r'\bbilan',text):
  if 'obstetri' in text:return dict(type='bilan',id='obstetrical')
  if 'damage' in text:return dict(type='bilan',id='damage-control')
  if 'secondaire' in text:return dict(type='bilan',id='secondaire-'+('enfant' if pop=='child' else 'adulte'))
  if destination in [8,10,11]:return dict(type='bilan',id='primaire-'+('enfant' if pop=='child' else 'adulte'))
 for item in technical:
  if destination in item['pages']:return dict(type='technical',id=item['id'])
 if destination in page_variants:
  candidates=page_variants[destination];chosen=next((p for p in candidates if p['population']==pop),candidates[0]);protocol=next(p for p in protocols if p['id']==chosen['id'])
  if pop=='child' and chosen['population']=='adult' and 'adulte' not in text and 'child' in protocol:chosen=dict(id=protocol['id'],population='child',key=protocol['child']['key'],title=protocol['title']);destination=protocol['child']['pages'][0]
  return dict(type='protocol',id=chosen['id'],population=chosen['population'],page=destination)
 if destination in [8,9,10,11,12,13,14,15]:
  id='obstetrical' if destination in [12,13] else 'damage-control' if destination in [14,15] else ('secondaire-' if destination in [9,11] else 'primaire-')+('enfant' if pop=='child' else 'adulte')
  return dict(type='bilan',id=id)
 candidates=[r for r in refs if r['page']==destination]
 if len(candidates)==1:return dict(type='reference',id=candidates[0]['id'])
 matches=[]
 for r in candidates:
  aliases=[r['title']]+re.split(r'[·()]',r['alias'])
  for alias in aliases:
   alias=normalized(alias.strip())
   if len(alias)>3 and alias in text:matches.append((len(alias),r['id']))
 if matches:return dict(type='reference',id=max(matches)[1])
 return None
def area(r):return max(0,r.x1-r.x0)*max(0,r.y1-r.y0)
pages={};variants={};audits=[];count=0
for protocol in protocols:
 for pop in ['adult','child']:
  if pop not in protocol:continue
  variant=protocol[pop];vkey=variant['key']
  if vkey in variants:continue
  variants[vkey]=[]
  for number in variant['pages']:
   page=source[number-1];pageid='page-'+str(number);variants[vkey].append(pageid)
   if pageid not in pages:
    svg=page.get_svg_image(text_as_path=True)
    assert 'http://' not in svg.replace('http://www.w3.org/2000/svg','').replace('http://www.w3.org/1999/xlink','').replace('http://www.inkscape.org/namespaces/inkscape','')
    pages[pageid]=dict(number=number,width=page.rect.width,height=page.rect.height,image='data:image/svg+xml;base64,'+base64.b64encode(svg.encode()).decode(),links={})
   links=[]
   for link in page.get_links():
    if link.get('kind')!=fitz.LINK_GOTO:continue
    rect=link['from']&page.rect;label=page.get_text(clip=rect).strip().replace('\n',' ');destination=link.get('page',-1)+1
    target=resolve(destination,label,pop)
    if not target:continue
    # Footer links are navigation back to the PDF index, not clinical links.
    if rect.y0>page.rect.height*.96:continue
    duplicate=any(existing['target']==target and area(fitz.Rect(existing['rect'])&rect)/max(1,min(area(rect),area(fitz.Rect(existing['rect']))))>.8 for existing in links)
    if duplicate:continue
    links.append(dict(rect=list(rect),target=target,label=label[:220] or 'Ouvrir la ressource associée'))
   links.sort(key=lambda l:area(fitz.Rect(l['rect'])),reverse=True)
   pages[pageid]['links'][vkey]=links;count+=len(links)
   for link in links:audits.append(dict(sourcePage=number,sourceVariant=vkey,**link))
data=dict(pages=pages,variants=variants);(R/'output/maquettes/protocol-links-index.json').write_text(json.dumps(audits,ensure_ascii=False,indent=2));p=R/'output/maquettes/pisu-prototype.html';s=p.read_text();line='const interactiveProtocolPages='+json.dumps(data,ensure_ascii=False)+';'
if 'const interactiveProtocolPages=' in s:s=re.sub(r'const interactiveProtocolPages=[^\n]*',lambda m:line,s)
else:s=s.replace('initializeCatalog();initializeBilans();initializeReferences();initializeTechnicalSheets();openLogin();',line+'\ninitializeCatalog();initializeBilans();initializeReferences();initializeTechnicalSheets();openLogin();')
p.write_text(s);print(len(pages),'pages vectorielles,',len(variants),'documents,',count,'zones de liens intégrées.')

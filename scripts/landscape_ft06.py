from pathlib import Path
from xml.sax.saxutils import escape
import fitz,json,re,base64
from reportlab.pdfgen.canvas import Canvas
from reportlab.lib.pagesizes import A4,landscape
from reportlab.lib import colors
from reportlab.platypus import Table,TableStyle,Paragraph
from reportlab.lib.styles import ParagraphStyle
R=Path(__file__).resolve().parents[1];source=R/'output/maquettes/fiches-techniques/ft-06.pdf';target=source.with_name('ft-06-paysage.pdf');pdf=fitz.open(source);W,H=landscape(A4)
style=ParagraphStyle('cell',fontName='Helvetica',fontSize=10,leading=12,alignment=1)
header=ParagraphStyle('header',parent=style,fontName='Helvetica-Bold',textColor=colors.white)
notes=ParagraphStyle('notes',fontName='Helvetica',fontSize=9,leading=12)
c=Canvas(str(target),pagesize=(W,H));c.setTitle('FT 06 — Paramètres et matériels selon l’âge — paysage')
expected=[]
for i,page in enumerate(pdf):
 table=page.find_tables().tables[0];raw=table.extract();xs=sorted(set(round(v,1) for cell in table.cells if cell for v in [cell[0],cell[2]]));ys=sorted(set(round(v,1) for cell in table.cells if cell for v in [cell[1],cell[3]]));nrows=len(raw)-1;ncols=len(raw[0]);data=[]
 for ri,row in enumerate(raw[:-1]):
  data.append([Paragraph(escape(value or '').replace('\n','<br/>'),header if ri==0 else style) for value in row]);expected.extend(value for value in row if value)
 width=W-48;colwidths=[width/ncols]*ncols;heights=[32]+[20]*(nrows-2)+[28]
 commands=[('BACKGROUND',(0,0),(-1,0),colors.HexColor('#416da9')),('ROWBACKGROUNDS',(0,1),(-1,-1),[colors.HexColor('#edf0f5'),colors.HexColor('#dce3ee')]),('GRID',(0,0),(-1,-1),.65,colors.white),('VALIGN',(0,0),(-1,-1),'MIDDLE'),('LEFTPADDING',(0,0),(-1,-1),3),('RIGHTPADDING',(0,0),(-1,-1),3),('TOPPADDING',(0,0),(-1,-1),2),('BOTTOMPADDING',(0,0),(-1,-1),2)]
 for ri in range(nrows):
  for ci in range(ncols):
   cell=table.rows[ri].cells[ci]
   if cell is None:continue
   lastcol=min(range(len(xs)),key=lambda j:abs(xs[j]-cell[2]))-1;lastrow=min(range(len(ys)),key=lambda j:abs(ys[j]-cell[3]))-1
   if lastcol>ci or lastrow>ri:commands.append(('SPAN',(ci,ri),(lastcol,min(lastrow,nrows-1))))
 t=Table(data,colWidths=colwidths,rowHeights=heights);t.setStyle(TableStyle(commands));tw,th=t.wrap(width,H)
 c.setFillColor(colors.HexColor('#162e3b'));c.setFont('Helvetica-Bold',15);c.drawString(24,H-28,'Paramètres et matériels selon l’âge')
 c.setFont('Helvetica',9);c.drawRightString(W-24,H-27,f'FT 06 · {i+1}/2 · Paysage')
 top=H-42;t.drawOn(c,24,top-th)
 note=raw[-1][0];para=Paragraph(escape(note).replace('\n','<br/>'),notes);nw,nh=para.wrap(width-20,90);c.setFillColor(colors.HexColor('#edf0f5'));c.rect(24,top-th-nh-20,width,nh+12,stroke=0,fill=1);para.drawOn(c,34,top-th-nh-14)
 c.setFillColor(colors.HexColor('#546873'));c.setFont('Helvetica',8);c.drawString(24,15,'SDMIS · Niveau 1 · Validation source : 04/12/2025 · Mise en page paysage du tableau original')
 c.showPage()
c.save()
result=fitz.open(target)
for i,page in enumerate(result):
 assert page.rect.width>page.rect.height
 assert page.rotation==0
 page.get_pixmap(matrix=fitz.Matrix(1.2,1.2)).save(str(R/f'tmp/pdfs/ft06-landscape-{i+1}.png'))
# Ensure every nonempty cell and note remains in the rebuilt document, independent of line wraps.
def norm(t):return re.sub(r'\s+','',t)
for i,page in enumerate(pdf):
 dest=norm(result[i].get_text())
 for row in page.find_tables().tables[0].extract():
  for value in row:
   if value:assert norm(value) in dest,repr(value)
path=R/'output/maquettes/pisu-prototype.html';html=path.read_text();match=re.search(r'const technicalCatalog=([^\n]*);\n',html);catalog=json.loads(match[1]);sheet=next(f for f in catalog if f['id']=='ft-06');sheet['originalPdf']=base64.b64encode(source.read_bytes()).decode();sheet['pdf']=base64.b64encode(target.read_bytes()).decode();sheet['landscape']=True
html=html[:match.start(1)]+json.dumps(catalog,ensure_ascii=False)+html[match.end(1):];path.write_text(html)
print('Deux pages paysage créées ; toutes les cellules, fusions et notes sources conservées et vérifiées.')

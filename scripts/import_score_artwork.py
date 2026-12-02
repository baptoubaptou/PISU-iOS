"""Extract the six original pain-scale faces, without redrawing or changing their scoring."""
from pathlib import Path
import fitz, json
ROOT = Path(__file__).resolve().parents[1]
source = ROOT / 'output/maquettes/sources/mulot-niveau-1.pdf'
assets = ROOT / 'PISUApp/PISU/Resources/Assets.xcassets'
page = fitz.open(source)[149]
for value, center in zip([0, 2, 4, 6, 8, 10], [34.3, 78, 122.5, 167, 211.5, 255]):
    name = f'PainFace{value}'
    folder = assets / f'{name}.imageset'
    folder.mkdir(parents=True, exist_ok=True)
    page.get_pixmap(matrix=fitz.Matrix(6, 6), clip=fitz.Rect(center-19, 319, center+19, 365), alpha=False).save(folder / f'{name}.png')
    (folder / 'Contents.json').write_text(json.dumps({'images': [{'filename': f'{name}.png', 'idiom': 'universal'}], 'info': {'author': 'xcode', 'version': 1}}, indent=2))
name = 'PainFacesSource'
folder = assets / f'{name}.imageset'
folder.mkdir(parents=True, exist_ok=True)
page.get_pixmap(matrix=fitz.Matrix(4, 4), clip=fitz.Rect(15, 319, 277, 373), alpha=False).save(folder / f'{name}.png')
(folder / 'Contents.json').write_text(json.dumps({'images': [{'filename': f'{name}.png', 'idiom': 'universal'}], 'info': {'author': 'xcode', 'version': 1}}, indent=2))
print('Illustrations originales, page physique 150 : six visages et bandeau source.')

"""Build the portfolio artwork. Requires Python 3, pdfLaTeX, TikZ and Poppler."""
from pathlib import Path
import subprocess as sp
import os
import re
import tempfile

root = Path(__file__).resolve().parent
os.chdir(root)
pages = re.findall(r'\\input\{drawings/([^}]+)\.tex\}',Path('pages.tex').read_text())
output = root / 'rendered'
output.mkdir(exist_ok=True)
with tempfile.TemporaryDirectory() as tmp:
    pdf = Path(tmp)/'atlas.pdf'
    sp.run(['pdflatex','-interaction=nonstopmode','-halt-on-error',
            '-output-directory='+tmp,'atlas.tex'],check=True)
    metadata = sp.check_output(['pdfinfo',str(pdf)],text=True)
    assert int(re.search(r'Pages:\s+(\d+)',metadata)[1]) == len(pages)
    for i, name in enumerate(pages,1):
        info = sp.check_output(['pdfinfo','-f',str(i),'-l',str(i),str(pdf)],text=True)
        w,h = map(float,re.search(r'size:\s+([\d.]+) x ([\d.]+)',info).groups())
        dims = ((18,5.1) if name=='profile' else (8,3.8) if name.endswith('-card') else (16,5.4))
        if max(abs(x*2.54/72-y) for x,y in zip((w,h),dims))>.018:
            print('Check extent',name,w,h)
        sp.run(['pdftoppm','-singlefile','-f',str(i),'-l',str(i),'-r','310',
                '-png',str(pdf),str(output/name)],check=True)
    if os.getenv('ATLAS_PDF'):
        Path(os.environ['ATLAS_PDF']).write_bytes(pdf.read_bytes())

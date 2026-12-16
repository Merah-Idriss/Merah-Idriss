"""Rebuild engineering print PDFs from TikZ, using isolated TeX outputs."""
from pathlib import Path
import os
import re
import subprocess as sp
import tempfile

root = Path(__file__).resolve().parent
art = root.parent / 'illustrations'
drawings = {'wireless-chain':'chain','esprit':'esprit','mimo-link':'mimo',
            'dipole':'dipole','predistortion':'dpd','rician-estimation':'rician'}
names = re.findall(r'\\input\{drawings/([^}]+)\.tex\}',(art/'pages.tex').read_text())
with tempfile.TemporaryDirectory() as work:
    tmp = Path(work)
    if os.getenv('ATLAS_PDF'):
        (tmp/'atlas.pdf').write_bytes(Path(os.environ['ATLAS_PDF']).read_bytes())
    else:
        sp.run(['pdflatex','-halt-on-error','-interaction=nonstopmode',
                '-output-directory='+work,'atlas.tex'],cwd=art,check=True)
    env = dict(os.environ, TEXINPUTS=str(tmp)+os.pathsep+os.getenv('TEXINPUTS',''))
    for project,key in drawings.items():
        dest = root.parent.parent/'engineering'/project/'docs'
        dest.mkdir(exist_ok=True,parents=True)
        for tag in ['poster','slides']:
            if os.getenv("ONLY_TOURS") and tag=="poster": continue
            template = 'print' if tag=='poster' else 'walkthrough'
            subject = project if tag=='poster' else project+'-tour'
            if not (root/(subject+'.tex')).exists():
                continue
            config = (r'\def\subject{'+subject+r'}\def\folder{'+project+
                      r'}\def\fig{'+str(names.index(key)+1)+r'}\def\cover{'+
                      str(names.index(key+'-card')+1)+r'}\input{'+template+'.tex}')
            name = project+'-'+tag
            sp.run(['pdflatex','-interaction=nonstopmode','-halt-on-error',
                    '-output-directory='+work,'-jobname='+name,config],check=True,cwd=root,env=env)
            (dest/(name+'.pdf')).write_bytes((tmp/(name+'.pdf')).read_bytes())

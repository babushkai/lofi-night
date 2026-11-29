# SPDX-License-Identifier: CC0-1.0
"""Extrapolate the actual animation by one frame and compare to time zero."""
import csv
from pathlib import Path
import subprocess as sp
import os
src=Path(__file__).resolve().parent
os.chdir(src)
work=src/'work'
work.mkdir(exist_ok=True)
env=dict(os.environ,TMPDIR=str(work))
flags=sp.check_output(['pkg-config','--cflags','--libs','cairo'],text=True).split()
exe=str(work/'cycle-check')
sp.run(['clang++','-O3','-std=c++17','animate.cpp',*flags,'-o',exe],env=env,check=True)
rows=[]
for frame in sorted((src/'keyframes').glob('*.png')):
    plate=src/'layers/bedroom-clean.png' if frame.stem=='retro-apartment-window-dawn' else frame
    raw=str(work/'cycle-base.bgra')
    sp.run(['ffmpeg','-v','error','-y','-i',str(plate),'-vf','scale=1920:1080:flags=lanczos','-pix_fmt','bgra','-f','rawvideo',raw],check=True)
    def render(n): return sp.check_output([exe,frame.stem,raw,str(n)])
    a,b=render(0),render(300)
    pairs=[abs(x-y) for x,y in zip(a,b) if x!=y]
    rows.append([frame.stem,len(pairs),max(pairs,default=0),sum(pairs)/(1920*1080*3)])
Path(raw).unlink()
with (src/'cycle-check.csv').open('w') as f:
    w=csv.writer(f)
    w.writerow(['scene','different_channels_at_0_and_10_seconds','max_channel_delta','mean_abs_rgb_delta'])
    w.writerows(rows)

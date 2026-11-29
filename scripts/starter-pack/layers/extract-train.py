# SPDX-License-Identifier: CC0-1.0
"""Separate the painted train, replace its old footprint, and retain the catenary poles."""
from pathlib import Path
import subprocess as sp
src = Path(__file__).resolve().parents[1]
def png(name,width,height,data):
    sp.run(['ffmpeg','-v','error','-y','-f','rawvideo','-pixel_format','rgba','-video_size',f'{width}x{height}','-i','-','-frames:v','1',str(src/'layers'/name)],input=data,check=True)
w,h=1600,900
plate=bytearray(sp.check_output(['ffmpeg','-v','error','-i',str(src/'keyframes/retro-apartment-window-dawn.png'),'-vf',f'scale={w}:{h}:flags=lanczos','-pix_fmt','rgba','-f','rawvideo','-']))
left,right,top,bottom=762,1140,322,352
sprite=bytearray()
for y in range(top,bottom):
    for x in range(left,right):
        # Catenary uprights in front of the train are reconstructed from neighboring carriage paint.
        sample=x
        for pole in (895,1069):
            if abs(x-pole)<=3: sample=x+7
        pos=4*(y*w+sample)
        rgba=plate[pos:pos+4]
        roof=325-(2 if (826<x<863 or 971<x<1005) else 0)
        if x<770: roof+=max(0,770-x)
        rgba[3]=round(255*max(0,min(1,y-roof+.65,(bottom-y)*.8,(x-left)*.8)))
        sprite.extend(rgba)
png('commuter-train.png',right-left,bottom-top,sprite)
# Extend the existing skyline down through the vacated carriages.
for y in range(top,bottom):
    for x in range(left,right):
        i=4*(y*w+x)
        j=4*((top-2-min(4,(y-top)//6))*w+x)
        if any(abs(x-pole)<=2 for pole in (895,1069)): continue
        blend=min(1,(y-top+1)*.5,(x-left+1)*.6)
        for k in range(3):
            plate[i+k]=round(plate[i+k]*(1-blend)+plate[j+k]*blend)
png('bedroom-clean.png',w,h,plate)

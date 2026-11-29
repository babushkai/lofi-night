# SPDX-License-Identifier: CC0-1.0
"""Probe each stream and compare the decoded wrap step against ordinary adjacent steps."""
import csv, json, math, statistics, subprocess as sp
from pathlib import Path
root=Path(__file__).resolve().parents[1]
def grab(cmd): return sp.check_output(cmd)
def decode(path,fil,fmt):
    return grab(['ffmpeg','-v','error','-i',str(path),'-vf',fil,'-fps_mode','passthrough','-pix_fmt',fmt,'-f','rawvideo','-'])
def mae(a,b): return sum(abs(x-y) for x,y in zip(a,b))/len(a)
rows=[]
for key in sorted((root/'src/keyframes').glob('*.png')):
    path=root/(key.stem+'.mp4')
    result=json.loads(grab(['ffprobe','-v','error','-count_frames','-show_streams','-show_format','-of','json',str(path)]))
    v,=result['streams']
    assert (v['codec_name'],v['width'],v['height'],v['avg_frame_rate'],v['r_frame_rate'],v['nb_read_frames'])==('h264',1920,1080,'30/1','30/1','300')
    assert float(result['format']['duration'])==10 and path.stat().st_size<15000000
    # Read the actual encoded first frame in RGB and verify the full-size poster byte for byte.
    first=decode(path,'select=eq(n\\,0)','rgb24')
    poster=decode(path.with_suffix('.png'),'null','rgb24')
    assert len(first)==1920*1080*3 and first==poster
    raw=decode(path,'scale=256:144:flags=area','rgb24')
    step=256*144*3
    frames=[memoryview(raw)[i:i+step] for i in range(0,len(raw),step)]
    normal=[mae(frames[i],frames[i+1]) for i in range(0,299,5)]
    seam=mae(frames[-1],frames[0])
    rows.append([key.stem,path.stat().st_size,v['codec_name'],'1920x1080',30,10,300,0,'exact',round(seam,3),round(statistics.median(normal),3),round(max(normal),3),round(mae(frames[0],frames[30]),3)])
with (root/'src/verification.csv').open('w') as f:
    writer=csv.writer(f)
    writer.writerow(['scene','bytes','codec','dimensions','fps','seconds','frames','audio_streams','poster_rgb','seam_mae','ordinary_median_mae','ordinary_max_mae','first_second_mae'])
    writer.writerows(rows)

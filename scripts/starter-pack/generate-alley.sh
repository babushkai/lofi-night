#!/bin/bash
# SPDX-License-Identifier: CC0-1.0
# Original imagegen painting (keyframe.png) and procedural animation.
# Image generation prompt: Original illustration-story. Paint a 1920x1080 widescreen 16:9 full-bleed background painting for an animated lo-fi wallpaper: a rain-soaked narrow Tokyo lane seen quietly from standing height at midnight. Intimate asymmetrical composition: close at left a lived-in wooden izakaya with three warm vermilion ribbed paper lanterns under its eave and a short indigo noren, amber glimpses of an empty counter. Across the lane an old unbranded ivory drinks vending machine shedding mint-cyan light. Receding hand-lettered vertical enamel neon signs, pink '酒場', cyan '喫茶', amber '串焼'. Fine tangled sagging power lines cut the ink navy-purple opening of sky, a small recognizable Tokyo Tower in silhouette with faint red lights in distant mist. Bottom third rain-dark pavement, broken pools of liquid reflected color, quiet dark intervals. Anime background painting made with hand-layered gouache, loose lost edges, pigment granulation, subtle drybrush, individually observed chipped wood, plaster and mottled asphalt. Strong atmospheric perspective, luminous warm-cool contrast, moody at desktop viewing size, detailed without clutter. Rain visible in wet surfaces, leave airborne streaks for animation. No people, branding, signature, border, famous characters or existing artwork.
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ff=/opt/homebrew/bin/ffmpeg
"$ff" -v error -i keyframes/tokyo-night-alley.png -vf scale=1920:1080:flags=lanczos -pix_fmt rgb24 -f rawvideo "$tmp/base.rgb"
cat > "$tmp/animate.cpp" <<'CPP'
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <random>
#include <vector>
using namespace std;
constexpr int W=1920,H=1080,N=W*H;
constexpr double tau=6.283185307179586;
using Pixel=array<unsigned char,3>;
struct Region {int i, lamp; float weight;};
struct Drop {float x,y,len,alpha; int turns;};
struct Ring {float x,y,depth,phase; int turns;};
float clamp01(float v){return clamp(v,0.f,1.f);}
int main(int argc,char**argv){
 vector<Pixel> base(N), out(N);
 FILE* f=fopen(argv[1],"rb");
 if(!f || fread(base.data(),3,N,f)!=N) return 1;
 fclose(f);
 vector<Region> lights,water;
 // Lamp centers and falloff radii in fractions of the composition.
 const float masks[][4]={{.153,.187,.080,.162},{.29,.279,.054,.122},{.376,.351,.039,.10},
                         {.484,.142,.072,.178},{.608,.346,.040,.114},{.666,.434,.035,.100}};
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){
  float u=float(x)/W,v=float(y)/H;int i=y*W+x;
  for(int j=0;j<6;j++){
   auto m=masks[j];float a=(u-m[0])/m[2], b=(v-m[1])/m[3];
   float g=1-a*a-b*b;if(g>0)lights.push_back({i,j,g*g});
  }
  float d=clamp01((v-.618f)/.382f);
  float left=.728f-.365f*d, right=.779f+.33f*max(0.f,d-.49f)*2.f;
  float edge=clamp01(min(u-left,right-u)*55.f);
  if(edge>0 && d>0 && x>4 && x<W-5)water.push_back({i,0,edge*d});
 }
 mt19937 rng(37109);uniform_real_distribution<float> uniform(0,1);auto rnd=[&](){return uniform(rng);};
 vector<Drop> drops;vector<Ring> rings;
 for(int k=0;k<520;k++){float z=rnd(); drops.push_back({rnd()*W,rnd(),4+17*z,.045f+.105f*z,2+int(z*6)});}
 for(int k=0;k<115;k++){
  float d=.12f+.88f*rnd(), l=.74f-.365f*d,r=.774f+.60f*max(0.f,d-.49f);
  rings.push_back({(l+(r-l)*rnd())*W,(.618f+.382f*d)*H,d,rnd(),3+int(4*rnd())});
 }
 auto glint=[&](int x,int y,float a){
  if(x<0||x>=W||y<0||y>=H)return;
  auto &p=out[y*W+x];for(int c=0;c<3;c++)p[c]+=int((230-p[c])*a);
 };
 for(int frame=0;frame<300;frame++){
  double t=frame/300.,angle=t*tau;out=base;
  float pulse[6];
  for(int j=0;j<6;j++)pulse[j]=j<3 ? .038*sin(angle*(j+1)+j)+.011*sin(4*angle+j) :
   .028*sin(3*angle+j)-.085*pow(.5+.5*cos((j+4)*angle+j),12);
  for(auto s:lights)for(int c=0;c<3;c++)out[s.i][c]=min(255.f,base[s.i][c]*(1+s.weight*pulse[s.lamp]));
  float wave[H];for(int y=0;y<H;y++)wave[y]=1.8*sin(y*.139-angle*4)+.85*sin(y*.076+angle*3);
  for(auto s:water){
   float dx=s.weight*wave[s.i/W];int lo=int(floor(dx));float a=dx-lo;
   for(int c=0;c<3;c++)out[s.i][c]=round((1-a)*base[s.i+lo][c]+a*base[s.i+lo+1][c]);
  }
  for(auto r:rings){
   float p=fmod(r.phase+t*r.turns,1.),rx=(2+21*p)*r.depth,ry=rx*.16f;
   float opacity=.145f*sin(tau*.5*p)*r.depth;
   for(int j=0;j<64;j++){double theta=tau*j/64; if(j%21<4)continue;
    glint(round(r.x+rx*cos(theta)),round(r.y+ry*sin(theta)),opacity);}
  }
  for(auto drop:drops){
   float phase=fmod(drop.y+t*drop.turns,1.), y=phase*(H+54)-26, x=drop.x-phase*39;
   if(x<0)x+=W;
   for(int j=0;j<int(drop.len);j++){
    float xx=x+j*.036f;int ix=floor(xx);float a=drop.alpha*(1-j/drop.len);
    glint(ix,int(y)-j,a*(1-(xx-ix)));glint(ix+1,int(y)-j,a*(xx-ix));
   }
  }
  if(fwrite(out.data(),3,N,stdout)!=N)return 2;
 }
}
CPP
c++ -O3 -std=c++17 "$tmp/animate.cpp" -o "$tmp/animate"
"$tmp/animate" "$tmp/base.rgb" | "$ff" -v error -f rawvideo -pixel_format rgb24 -video_size 1920x1080 -framerate 30 -i - -an -vf scale=out_color_matrix=bt709 -c:v libx264 -preset fast -crf 17 -maxrate 9M -bufsize 10M -pix_fmt yuv420p -colorspace bt709 -color_trc bt709 -color_primaries bt709 -movflags +faststart -metadata 'comment=Original illustration and animation. CC0-1.0.' "$tmp/scene.mp4"
"$ff" -v error -i "$tmp/scene.mp4" -frames:v 1 "$tmp/poster.png"
mv "$tmp/scene.mp4" tokyo-night-alley.mp4
mv "$tmp/poster.png" tokyo-night-alley.png

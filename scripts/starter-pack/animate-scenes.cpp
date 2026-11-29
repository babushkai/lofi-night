// SPDX-License-Identifier: CC0-1.0
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <random>
#include <string>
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
 string scene=argv[2];
 bool train=scene=="last-train-platform", ramen=scene=="ramen-yatai", roof=scene=="rooftop-skyline", desk=scene=="window-desk-rain";
 vector<array<float,4>> masks;
 if(train) masks={{.555,.118,.055,.085},{.474,.343,.030,.044},{.045,.205,.036,.062},{.77,.505,.035,.047}};
 else if(ramen) masks={{.822,.35,.085,.23},{.437,.421,.043,.085},{.064,.33,.031,.15}};
 else if(roof){
   masks={{.211,.29,.032,.062},{.112,.41,.047,.074},{.70,.37,.025,.13}};
   for(auto b:vector<array<float,2>>{{.306,.297},{.353,.34},{.410,.354},{.472,.353},{.53,.333},{.592,.313},{.655,.275},{.845,.233},{.897,.2},{.962,.145}})
    masks.push_back({b[0],b[1],.018,.03});
 }
 else if(desk) masks={{.26,.364,.09,.075},{.38,.25,.031,.115},{.682,.381,.035,.040},{.795,.32,.029,.1}};
 else masks={{.111,.398,.038,.078},{.72,.10,.027,.046},{.77,.354,.025,.07},{.817,.425,.018,.05}};
 vector<unsigned char> wet(N),exposed(N);
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){
  float u=float(x)/W,v=float(y)/H;int i=y*W+x;
  for(int j=0;j<int(masks.size());j++){
   auto m=masks[j];float a=(u-m[0])/m[2], b=(v-m[1])/m[3];
   float g=1-a*a-b*b;if(g>0)lights.push_back({i,j,g*g});
  }
  // Painted floor boundaries, in normalized image coordinates. Allow a
  // narrow feather on the wet side and leave architectural edges stationary.
  float floor=2, rain=1;
  if(train){
   floor=max(.56f+(u-.445f)*.69f, .55f+(.448f-u)*8.f);
   if(u>.765f && u<.851f) floor=max(floor,.913f);
   if(u>.515f && u<.551f) floor=max(floor,.69f);
   rain=clamp01((v-(.99f-.895f*u))*65)*clamp01((u-.55f)*30);
   if((u>.779 && u<.82)||(u>.521 && u<.548))rain=0;
  } else if(ramen){
   floor=(u<.12f ? .64f : .64f+.65f*(u-.12f)); if(u>.405f) floor=2;
   rain=clamp01((.344f-u)*30);
  } else if(roof){
   floor=(u<.213f || u>.852f)?2 : u<.54f ? .794f : u<.67f ? .851f : .911f;
   rain=.64;
  } else if(desk){
   rain= u>.345f && u<.908f && v<.594f ? 1.f : 0.f;
  } else {
   floor=max(.546f+abs(u-.804f)*.56f,.925f-.39f*u);
   if(u>.605f)floor=.552f+abs(u-.808f)*.67f;
  }
  exposed[i]=round(255*rain);
  float depth=clamp01((v-floor)*24)*clamp01((v-.50f)*2);
  if(depth>0 && x>4 && x<W-5){water.push_back({i,0,depth});wet[i]=round(255*depth);}
 }
 mt19937 rng(37109);uniform_real_distribution<float> uniform(0,1);auto rnd=[&](){return uniform(rng);};
 vector<Drop> drops;vector<Ring> rings;
 for(int k=0;k<(desk?210:650);k++){float z=rnd(); drops.push_back({rnd()*W,rnd(),4+17*z,.045f+.105f*z,2+int(z*6)});}
 for(int k=0;k<900;k++){
  int x=int(rnd()*(W-1)),y=int(rnd()*(H-1));float depth=wet[y*W+x]/255.f;
  if(depth>.16f)rings.push_back({float(x),float(y),depth,rnd(),3+int(4*rnd())});
 }
 auto glint=[&](int x,int y,float a){
  if(x<0||x>=W||y<0||y>=H)return;
  auto &p=out[y*W+x];for(int c=0;c<3;c++)p[c]+=int((230-p[c])*a);
 };
 for(int frame=0;frame<300;frame++){
  double t=frame/300.,angle=t*tau;out=base;
  vector<float> pulse(masks.size());
  for(int j=0;j<int(masks.size());j++)pulse[j]=j<3 ? .038*sin(angle*(j+1)+j)+.011*sin(4*angle+j) :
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
  if(ramen || desk){
   // Two translucent steam filaments, widening and curling as they rise.
   int cx=round(W*(ramen?.721:.445)), rim=round(H*(ramen?.578:.646));
   int height=ramen?159:121;
   for(int h=1;h<height;h++){
    double z=double(h)/height;
    for(int strand=0;strand<2;strand++){
     double center=cx+(strand-.5)*(ramen?35:15)+z*(16*sin(6*z-angle+strand)+11*sin(10*z-2*angle+strand)+12);
     double width=(ramen?7:4)+12*z;
     double gain=(ramen?.12:.09)*pow(sin(z*3.14159),.85)*(.68+.32*sin(13*z-angle*2+strand));
     for(int x=int(center-2*width);x<=center+2*width;x++){
      double d=(x-center)/width;glint(x,rim-h,gain*exp(-d*d*1.8));
     }
    }
   }
  }
  for(auto drop:drops){
   float phase=fmod(drop.y+t*drop.turns,1.), y=phase*(H+54)-26, x=drop.x-phase*39;
   if(desk){
    // Sparse sliding beads leave a soft, tapering trail on the window.
    y=fmod(drop.y+t*(drop.turns>5?2:1),1.)*(H*.64)-26;
    x=drop.x+2*sin(y*.032+drop.x);
   }
   if(x<0)x+=W;
   if(y<0 || y>=H || x>=W)continue;
   float exposure=exposed[int(y)*W+int(x)]/255.f;
   if(!exposure)continue;
   for(int j=0;j<int(drop.len);j++){
    float xx=x+j*.036f;int ix=floor(xx);float a=exposure*drop.alpha*(desk?1.8f:1.1f)*(1-j/drop.len);
    glint(ix,int(y)-j,a*(1-(xx-ix)));glint(ix+1,int(y)-j,a*(xx-ix));
   }
  }
  if(fwrite(out.data(),3,N,stdout)!=N)return 2;
 }
}

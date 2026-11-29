// SPDX-License-Identifier: CC0-1.0
// Composition coordinates are in a 400 x 225 painting space.
#include <cairo.h>
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <random>
#include <string>
#include <vector>
using namespace std;
constexpr int W=1920,H=1080;
constexpr double S=4.8,PI=3.141592653589793,T=2*PI;
cairo_t *c; double t,a;
vector<unsigned char> base(W*H*4),out(base.size());
double wrap(double x){return x-floor(x);}
double sat(double x){return clamp(x,0.,1.);}
struct Seed{double x,y,z,q;}; vector<Seed> seeds;
void color(int rgb,double alpha=1){cairo_set_source_rgba(c,(rgb>>16)/255.,((rgb>>8)&255)/255.,(rgb&255)/255.,sat(alpha));}
void rect(double x,double y,double w,double h,int rgb,double opacity=1){color(rgb,opacity);cairo_rectangle(c,x,y,w,h);cairo_fill(c);}
void oval(double x,double y,double w,double h,int rgb,double opacity=1){
 cairo_save(c);cairo_translate(c,x,y);cairo_scale(c,w,h);cairo_arc(c,0,0,1,0,T);cairo_restore(c);color(rgb,opacity);cairo_fill(c);
}
void line(double x,double y,double u,double v,double width,int rgb,double op=1){color(rgb,op);cairo_set_line_width(c,width);cairo_move_to(c,x,y);cairo_line_to(c,u,v);cairo_stroke(c);}
void clip(double x,double y,double w,double h){cairo_rectangle(c,x,y,w,h);cairo_clip(c);}
void light(double x,double y,double rx,double ry,int rgb,double op){
 cairo_save(c);cairo_translate(c,x,y);cairo_scale(c,rx,ry);auto *g=cairo_pattern_create_radial(0,0,0,0,0,1);
 for(auto p:vector<pair<double,double>>{{0,1},{.28,.51},{.66,.13},{1,0}})
 cairo_pattern_add_color_stop_rgba(g,p.first,(rgb>>16)/255.,((rgb>>8)&255)/255.,(rgb&255)/255.,sat(op*p.second));
 cairo_set_source(c,g);cairo_rectangle(c,-1,-1,2,2);cairo_fill(c);cairo_pattern_destroy(g);cairo_restore(c);
}
cairo_surface_t *puff,*trainSprite;
void plume(double x,double y,double height,double width,double wind,int count){
 for(int i=0;i<count;i++){
  auto b=seeds[i];double z=wrap(t*(2+(i%2))+b.y), k=sin(PI*z);
  double cx=x+wind*z*z+width*(.48*sin(8*z-a+b.z)+.37*sin(14*z+a+b.q*3))*z+(b.x-.5)*width*.44;
  double cy=y-z*height,r=width*(.14+.94*z)*(.8+.4*b.z);
  cairo_save(c);cairo_translate(c,cx,cy);cairo_rotate(c,.42*sin(7*z+a+b.x*5));cairo_scale(c,r/40,r*.84/40);
  cairo_set_source_surface(c,puff,-40,-40);cairo_paint_with_alpha(c,.21*k);cairo_restore(c);
 }
}
void rain(int count,bool glass=false){
 for(int i=0;i<count;i++){
  auto b=seeds[i];double phase=wrap(b.y+t*(glass?1+i%2:3+i%5)), gust=sin(a+b.y*2);
  double y=phase*248-10, len=glass?2+6*b.z:2+9*b.z*b.z, x=wrap(b.x-(glass?.002:.063)*phase+.012*gust*(glass?.08:1))*410-5;
  if(glass)x+=.45*sin(y*.31+b.x*33);
  line(x,y,x+(glass?.12:len*(.11+.07*gust)),y-len,.09+.23*b.z,0xc7e8fa,.16+.3*b.z);
  if(glass)oval(x,y,.19+.19*b.z,.38+.22*b.z,0xecf9ff,.65);
 }
}
void ripples(double x,double y,double w,double h,int count){
 for(int i=0;i<count;i++){auto b=seeds[i];double z=wrap(b.x+t*(3+i%3)),scale=.35+.85*b.y;
 double cx=x+b.q*w,cy=y+b.y*h,r=(.2+4.4*z)*scale;
 cairo_save(c);cairo_translate(c,cx,cy);cairo_scale(c,1,.23);color(0xc4e7ec,.42*sin(PI*z));cairo_set_line_width(c,.47);cairo_arc(c,0,0,r,.1,5.3);cairo_stroke(c);cairo_restore(c);
 }
}
// Figure sprites read as flat stick figures against the paintings; keep scenes unpopulated.
constexpr bool kDrawFigures=false;
void walker(double x,double y,double h,int id,bool umbrella,bool reflection,int dir){
 if(!kDrawFigures) return;
 double step=sin(a*(7+id%3)+id*2),lift=cos(2*a*(7+id%3)+id*4);
 cairo_save(c);cairo_translate(c,x,y);cairo_scale(c,h/20*dir,h/20*(reflection?-.47:1));cairo_push_group(c);
 double hip=-8+.34*lift;
 for(int k:{-1,1}){double foot=k*step*2.9,knee=foot*.6+1.0;
 int shade=k<0?0x343449:0x202638;
 line(0,hip,knee,-4+max(0.,k*step)*.65,1.35,shade);
 line(knee,-4+max(0.,k*step)*.65,foot,-.65-max(0.,k*step)*.65,1.10,shade);line(foot,-.65-max(0.,k*step)*.65,foot+1,-.55-max(0.,k*step)*.65,.9,shade);}
 cairo_translate(c,0,.34*lift); oval(.24,-16.45,1.55,1.95,0x292637);
 color(id%3==0?0x414456:0x292d42);cairo_move_to(c,-1.55,-14.8);cairo_curve_to(c,-2.2,-13,-1.5,-11,-2.6,-7.1);cairo_line_to(c,2.1,-7.4);cairo_line_to(c,1.55,-13.8);cairo_close_path(c);cairo_fill(c);
 line(.2,-13.8,1.7,-11.4,1.22,0x35384a);line(1.7,-11.4,umbrella?3:1.6+step,-12,1,0x36394b);
 if(umbrella){line(3,-11.8,2,-20,.24,0xaaa3a5);int colors[]={0x794550,0x37485d,0x555168,0x577675,0x925348};
 color(colors[id%5]);cairo_move_to(c,-5.3,-18.5);cairo_curve_to(c,-3.5,-24,4.7,-25,8.6,-20);cairo_curve_to(c,5,-20.35,4,-19.45,2.5,-19.65);cairo_curve_to(c,-.2,-20,-2,-19.3,-5.3,-18.5);cairo_fill(c);
 color(0xede8ef,.11);cairo_move_to(c,-5.1,-18.7);cairo_curve_to(c,-3.6,-22.1,-.3,-22.6,1.4,-22.5);cairo_curve_to(c,-.3,-21.7,-1.1,-20.2,-1.6,-19.5);cairo_close_path(c);cairo_fill(c);
 line(-4.6,-19.1,-1.8,-21.5,.21,0xf7c5b4,.65);}
 cairo_pop_group_to_source(c);cairo_paint_with_alpha(c,reflection?.20:.97);cairo_restore(c);
}
// Bilinear texture advection with feathered boundaries keeps painted detail in moving cloth and water.
void warp(double x,double y,double w,double h,double amplitude,bool water){
 int l=max(2,int(x*S)),r=min(W-2,int((x+w)*S)),u=max(2,int(y*S)),b=min(H-2,int((y+h)*S));
 for(int j=u;j<b;j++){double v=(j/S-y)/h, wave=water?sin(j*.087-a*3)+.48*sin(j*.039+a*2):sin(v*5-a*2)+.43*sin(v*7+a);
 double dx=amplitude*S*wave*(water?sat(v*9):sin(PI*v)*sat(v*6));
 for(int i=l;i<r;i++){double edge=sat(min(i-l,r-i)/max(1.,w*S*.09));double source=clamp(i+dx*edge,0.,W-2.);int ix=int(source);double f=source-ix;
 auto *p=&out[(j*W+i)*4],*s=&base[(j*W+ix)*4];for(int k=0;k<3;k++)p[k]=s[k]+(s[k+4]-s[k])*f;}
 }
}
void aircraft(double y){double x=-10+420*wrap(t+.36);double v=y-5*x/400;oval(x,v,.45,.24,0xffdfaf,.82);light(x-1,v,2,1.3,0xff5853,pow(.5+.5*cos(5*a),16));}
void oldScene(const string&s){
 if(s=="konbini-corner"){
  for(int i=0;i<3;i++){double f=wrap(t+i*.31+.12),x=450-500*f,y=177+11*i+12*f;for(bool refl:{true,false})walker(x,y,33+9*i+5*f,i,true,refl,-1);}
  double g=sat(6*sin(a)),red=1-g;oval(287,21,3,2.8,0x3b292b);light(287,21,6,6,0xff3828,red);oval(287,21,1.65,1.75,0xff4b36,red);light(287,32.4,5,5,0x6bffc0,g);oval(287,32.4,1.65,1.75,0x80ffd0,g);rain(480);ripples(0,176,400,48,95);
 }else if(s=="last-train-platform"){
  for(int i=0;i<4;i++){double f=wrap(t+i*.25+.11),z=.06+.94*f*f;double y=121+139*z,x=182+96*z+i*2.4;
  cairo_save(c);cairo_push_group(c);for(bool refl:{true,false})walker(x,y,4+58*z,i,false,refl,1);cairo_pop_group_to_source(c);cairo_paint_with_alpha(c,sat(f*12)*sat((1-f)*22));cairo_restore(c);}
  cairo_save(c);clip(322,55,78,78);rain(465);cairo_restore(c);ripples(205,197,193,28,40);
 }else if(s=="ramen-yatai"){
  plume(287,132,68,21,-12,85);cairo_save(c);clip(0,0,125,225);rain(660);cairo_restore(c);ripples(0,159,113,66,70);light(327,80,25,39,0xff9539,.14+.13*cos(a*2));
 }else if(s=="rooftop-skyline"){
  cairo_save(c);cairo_move_to(c,155,0);cairo_line_to(c,400,0);cairo_line_to(c,400,48);cairo_line_to(c,150,61);cairo_close_path(c);cairo_clip(c);aircraft(20);for(int i=0;i<9;i++){auto b=seeds[i];double x=-80+560*wrap(t+b.x);light(x,17+22*b.y,44+26*b.z,4+4*b.q,0xadb6d1,.12);}
  cairo_restore(c);rain(380);ripples(96,197,183,28,45);for(int i=0;i<6;i++)light(121+23*i,65+14*sin(i*.72),3,3,0xffb35b,.52+.45*cos(2*a+i));
 }else if(s=="window-desk-rain"){
  cairo_save(c);clip(107,0,258,135);rain(485,true);cairo_restore(c);plume(176,147,47,9,-7,45);
 }else{
  double f=wrap(t+.43),z=.1+.9*f*f;double x=298-67*z,y=144+91*z;
  cairo_save(c);cairo_push_group(c);for(bool refl:{true,false})walker(x,y,3+33*z,3,true,refl,-1);cairo_pop_group_to_source(c);cairo_paint_with_alpha(c,sat(f*12)*sat((1-f)*16));cairo_restore(c);
  rain(790);ripples(201,197,122,28,70);light(194,27,13,28,0xff5b99,.20+.18*sin(a*3)-.13*pow(cos(a*7),12));light(244,77,10,22,0x4cffed,.25+.20*sin(a*2));
 }
}
void snow(){
 for(int layer=0;layer<3;layer++)for(int i=0;i<390-layer*106;i++){
 auto b=seeds[i+layer*395];double z=wrap(b.y+t*(1+layer)),wind=sin(a+b.z*4+z*4);
 double x=wrap(b.x+.109*z+.031*wind+.025*sin(a*2+b.q*5))*414-7,y=z*239-7;
 double r=(.15+layer*.24)*(.6+b.q);
 oval(x,y,r,r*(.88+.2*b.z),0xf7faff,.45+.15*layer);
 if(layer==2)light(x,y,r*2.5,r*2.4,0xf1f9ff,.32);
 }
}
void petals(){
 for(int i=0;i<117;i++){auto b=seeds[i];double z=wrap(b.y+t*(1+i%2)),x=wrap(b.x+.23*z+.042*sin(a+b.z*6+z*8))*418-9,y=z*243-9;
 double size=.32+1.13*b.q*b.q;
 cairo_save(c);cairo_translate(c,x,y);cairo_rotate(c,sin(2*a+b.x*9)*1.4+z*4);
 cairo_scale(c,size,size*(.2+.8*abs(cos(3*a+b.z*21))));
 color(i%3?0xffc5df:0xffe7ed,.70+.26*b.q);cairo_move_to(c,-1.5,0);cairo_curve_to(c,-.65,-1.0,.8,-.92,1.35,-.24);cairo_line_to(c,1.13,0);cairo_line_to(c,1.42,.13);cairo_curve_to(c,.7,1.1,-.7,.85,-1.5,0);cairo_fill(c);cairo_restore(c);}
}
void cityCrowd(){
 for(int row=0;row<5;row++)for(int j=-1;j<=5;j++){
 int dir=row%2?-1:1;double spacing=94+row*5,x=(j+t*dir)*spacing+row*19;
 if(x< -9||x>409)continue;
 double y=139+row*14+(x-200)*(.014*(row-2)),h=9+row*5.6;
 for(bool refl:{true,false})walker(x,y,h,row,true,refl,dir);}
}
void cars(){
 for(int j=0;j<12;j++){bool toward=j%2;double p=wrap((toward?t:-t)+j*.173),z=p*p;
 // Quadratic approximation to the painted road, with two separate lane centers.
 double mid=247-149*p+110*z,x=mid+(toward?-32:36)*z+(j%3-1)*10*z;
 double y=85+168*z,h=.26+9.8*z,w=h*2.2;
 if(y>236)continue;
 int lamp=toward?0xc6f2ff:0xff4339;
 cairo_save(c);cairo_translate(c,x,y);
 for(int side:{-1,1}){double lx=side*w*.37;light(lx,3.8*h,w*.4,4.6*h,lamp,.49);
 for(int k=0;k<5;k++){double offset=sin(a*4+j+k)*.14*h;oval(lx+offset,(1.4+k*.95)*h,w*(.22-k*.023),.11*h,lamp,.32-k*.04);}}
 color(toward?0x233944:0x263441);cairo_move_to(c,-w*.52,0);cairo_line_to(c,-w*.48,-h*.55);cairo_line_to(c,-w*.33,-h*.68);cairo_line_to(c,-w*.23,-h*1.05);cairo_line_to(c,w*.27,-h*1.03);cairo_line_to(c,w*.39,-h*.61);cairo_line_to(c,w*.5,-h*.48);cairo_line_to(c,w*.51,0);cairo_close_path(c);cairo_fill(c);
 rect(-w*.22,-h*.88,w*.46,h*.24,0x497078);for(int side:{-1,1}){double lx=side*w*.37;light(lx,-h*.35,w*.72,h*.9,lamp,.73);oval(lx,-h*.35,w*.096,h*.087,lamp);}
 cairo_restore(c);}
}
void distantTrain(){
 cairo_save(c);clip(129,79,155.7,10);
 // Keep the foreground electrical masts over the passing cars.
 for(auto span:vector<pair<double,double>>{{129,145.2},{146.2,177.1},{178.2,223.2},{224.6,266.7},{268.1,284.7}}){
 cairo_save(c);clip(span.first,79,span.second-span.first,10);
 double x=33+253*wrap(t+.35);cairo_translate(c,x,80.5);cairo_scale(c,.25,.25);
 cairo_set_source_surface(c,trainSprite,0,0);cairo_paint(c);cairo_restore(c);}
 cairo_restore(c);
}
void newScene(const string&s){
 if(s=="snowy-shrine-lanterns"){light(34,134,12,15,0xffc66d,.29+.21*sin(3*a));light(158,133,7,8,0xffbd65,.3+.20*sin(2*a));snow();}
 if(s=="shibuya-scramble-dusk"){
  light(82,48,45,29,0x76ffdf,.26+.22*sin(a*2));light(329,51,44,30,0xb6c5ff,.24+.22*cos(a*2));cityCrowd();}
 if(s=="golden-gai-neon"){
  // Darken the actual sign faces so bright lettering can visibly go out.
  rect(168.5,29,18.3,28.4,0x292049,.43*pow(.5+.5*cos(a*2),3));
  rect(180.3,72,16.4,17.1,0x361039,.54*pow(.5+.5*cos(a*3+.4),4)*(.6+.4*cos(11*a)));
  rect(257,49,15,28,0x282d58,.36*pow(.5+.5*cos(2*a+2),3));
  int signs[][4]={{141,27,22,25},{179,46,10,16},{189,80,10,11},{298,26,16,26},{267,67,11,14},{317,114,20,20}};
  for(int j=0;j<6;j++){auto m=signs[j];double pulse=.5+.5*sin(2*a-j);if(j==2)pulse*=1-.96*pow(.5+.5*cos(13*a),12);
  light(m[0],m[1],m[2]*1.48,m[3]*1.35,j%2?0xfa589f:0xffca83,pulse*.52);
  }plume(43,173,77,23,18,95);plume(29,180,58,11,6,32);}
 if(s=="riverside-sakura-night"){petals();ripples(70,166,254,58,56);}
 if(s=="highway-overpass-rain"){cars();rain(830);ripples(9,169,383,56,78);}
 if(s=="retro-apartment-window-dawn"){distantTrain();for(int i=0;i<23;i++){auto b=seeds[i];double z=wrap(t+b.x);oval(94+196*z,70+78*b.y+4*sin(a+b.z*6),.21,.20,0xffe3a7,.64*sin(PI*z));}}
}
// Project an interval of the painted carriage side back onto the track plane.
// Equal distances along the track are equally spaced in reciprocal screen depth.
void passingCarriages(){
 constexpr double vp=174, horizon=124, nearD=vp-60, farD=vp-96;
 const double period=1/farD-1/nearD;
 for(int x=0;x<int(164*S);x++){
  double u=x/S,d=vp-u,phase=wrap((1/d-1/nearD)/period-3*t+.16);
  double sd=1/(1/nearD+phase*period),sx=(vp-sd)*S;
  double top=horizon-.575*d, bottom=horizon+.92*d;
  int ix=int(sx);double fx=sx-ix;
  for(int y=max(0,int(top*S));y<min(H,int(bottom*S));y++){
   double sy=horizon*S+(y-horizon*S)*sd/d;
   int iy=clamp(int(sy),0,H-2);double fy=sat(sy-iy);
   auto *p=&out[(y*W+x)*4],*q=&base[(iy*W+ix)*4];
   double mix=sat((y/S-top)/1.25)*sat((bottom-y/S)/1.4)*sat((164-u)/10);
   for(int k=0;k<3;k++){double c0=q[k]+fx*(q[4+k]-q[k]);
    double c1=q[W*4+k]+fx*(q[W*4+4+k]-q[W*4+k]);
    p[k]+=mix*((c0+fy*(c1-c0))-p[k]);}
  }
 }
}
void deformations(const string&s){
 if(s=="last-train-platform")passingCarriages();
 if(s=="shibuya-scramble-dusk"){
  // The left billboard recedes in perspective. Move only the printed color field.
  for(int x=int(43*S);x<int(149*S);x++){
   double u=(x/S-43)/106,top=3+33*u,bottom=61+17*u;
   for(int y=int(top*S);y<int(bottom*S);y++){
    double v=(y/S-top)/(bottom-top);
    double d=S*3.8*sin(PI*u)*sin(PI*v)*sin(a*2+v*5+u*3);
    double sx=x+d;int ix=floor(sx);double f=sx-ix;
    for(int k=0;k<3;k++)out[(y*W+x)*4+k]=base[(y*W+ix)*4+k]*(1-f)+base[(y*W+ix+1)*4+k]*f;
   }
  }
 }
 if(s=="golden-gai-neon"){warp(15,34,68,73,1.1,false);warp(295,89,41,46,1.1,false);}
 if(s=="retro-apartment-window-dawn"){
  // The ginger tail lies across the sill. Move its tip, keeping the root pinned.
  for(int y=int(138*S);y<int(148*S);y++)for(int x=int(131*S);x<int(154*S);x++){
   double u=(x/S-131)/23,v=(y/S-138)/10;
   double dy=S*.95*sin(PI*v)*sin(PI*u)*(1-u)*sin(a*2+u*4);
   int sy=floor(y+dy);double f=y+dy-sy;
   for(int ch=0;ch<3;ch++)out[(y*W+x)*4+ch]=base[(sy*W+x)*4+ch]*(1-f)+base[((sy+1)*W+x)*4+ch]*f;
  }
 }
 if(s=="window-desk-rain")warp(109,0,253,133,.53,false);
 if(s=="ramen-yatai")warp(182,69,109,37,2.8,false);
 if(s=="tokyo-night-alley"){warp(78,103,72,30,2.1,false);warp(220,186,100,39,1.25,true);}
 if(s=="rooftop-skyline"){warp(330,53,26,46,2.8,false);warp(361,48,24,37,2.3,false);warp(5,124,55,50,1.4,false);}
 if(s=="riverside-sakura-night")warp(0,170,400,55,2.3,true);
 if(s=="retro-apartment-window-dawn"){warp(82,108,52,45,1.55,false);warp(249,110,30,28,1.25,false);}
 if(s=="konbini-corner")warp(0,190,400,35,1.15,true);
}
int main(int argc,char**argv){
 if(argc<3)return 1;string scene=argv[1];FILE*f=fopen(argv[2],"rb");if(!f||fread(base.data(),1,base.size(),f)!=base.size())return 2;fclose(f);
 trainSprite=cairo_image_surface_create_from_png("layers/commuter-train.png");
 puff=cairo_image_surface_create_from_png("layers/vapor.png");if(cairo_surface_status(puff))return 3;
 mt19937 rng(1941);uniform_real_distribution<double> rand(0,1);for(int i=0;i<1400;i++)seeds.push_back({rand(rng),rand(rng),rand(rng),rand(rng)});
 auto surface=cairo_image_surface_create_for_data(out.data(),CAIRO_FORMAT_RGB24,W,H,W*4);c=cairo_create(surface);cairo_scale(c,S,S);cairo_set_line_cap(c,CAIRO_LINE_CAP_ROUND);
 bool old=scene=="konbini-corner"||scene=="last-train-platform"||scene=="ramen-yatai"||scene=="rooftop-skyline"||scene=="window-desk-rain"||scene=="tokyo-night-alley";
 // The optional single-frame argument permits independent cycle-closure validation.
 int start=argc>3?stoi(argv[3]):0,end=argc>3?start+1:300;
 for(int frame=start;frame<end;frame++){t=frame/300.;a=t*T;cairo_surface_flush(surface);memcpy(out.data(),base.data(),out.size());deformations(scene);cairo_surface_mark_dirty(surface);
 if(old)oldScene(scene);else newScene(scene);cairo_surface_flush(surface);if(fwrite(out.data(),1,out.size(),stdout)!=out.size())return 5;}
 cairo_destroy(c);cairo_surface_destroy(surface);cairo_surface_destroy(puff);
}

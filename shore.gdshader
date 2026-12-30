shader_type canvas_item;
render_mode unshaded;
uniform sampler2D nav : filter_nearest, repeat_disable;
uniform sampler2D seabed : filter_linear, repeat_disable;
uniform float magnification;
float noise_at(vec2 id){
 vec3 v=fract(vec3(id.xyx)*vec3(.1031,.1030,.0973));
 v+=dot(v,v.yzx+33.33);
 return fract((v.x+v.y)*v.z);
}
float water(vec2 p,vec2 size){
 float code=floor(texture(nav,(p+.5)/size).r*255.+.5);
 return float(code==1. || code==4. || code==8.);
}
float shore_field(vec2 p,vec2 size){
 vec2 base=floor(p-.5);
 vec2 f=fract(p-.5);
 float a=water(base,size), b=water(base+vec2(1,0),size);
 float c=water(base+vec2(0,1),size), d=water(base+1.,size);
 return mix(mix(a,b,f.x),mix(c,d,f.x),f.y);
}
// Smooth depth from neighboring cells, then quantize it into shallow-water bands.
float read_depth(vec2 p,vec2 size){
 vec2 a=floor(p-.5);
 vec2 f=fract(p-.5);
 float x=texture(seabed,(a+.5)/size).g;
 float y=texture(seabed,(a+vec2(1.5,.5))/size).g;
 float z=texture(seabed,(a+vec2(.5,1.5))/size).g;
 float w=texture(seabed,(a+1.5)/size).g;
 return mix(mix(x,y,f.x),mix(z,w,f.x),f.y);
}
void fragment(){
 vec4 albedo=texture(TEXTURE,UV);
 vec2 size=vec2(textureSize(nav,0));
 if(magnification>.09){
  vec2 pixel=floor(UV*size*16.);
  vec2 p=(pixel+.5)/16.;
  float n=noise_at(pixel);
  float band=noise_at(floor(pixel/3.));
  float ripple=noise_at(floor(pixel/vec2(5.,1.)));
  float field=shore_field(p,size);
  float d=field+.052*(n-.5)+.093*(band-.5)+.035*sin(p.y*8.+p.x*9.);
  vec3 tint=albedo.rgb;
  bool frost=UV.y<.233 || (UV.y<.37 && UV.x<.45);
  if(!frost && field<.10 && tint.b>.47 && tint.g>tint.r && tint.g>tint.b*.96){
   tint=mix(vec3(.62,.70,.34),vec3(.84,.78,.47),step(.5,band));
  }
  if(field>.002){
   float level=clamp((read_depth(p,size)-.16)*1.4,0.,1.);
   level=floor(level*14.+band*.45+n*.13)/14.;
   vec3 sea=mix(vec3(.008,.17,.28),vec3(.015,.53,.62),min(1.,level*1.6));
   sea=mix(sea,vec3(.1,.76,.76),max(0.,level-.625)*2.);
   if(field>.93){
    tint=sea;
    if(ripple>.958)tint+=vec3(.08,.15,.14);
    if(band>.88 && n>.75)tint+=.04;
   }else{
   bool north=frost;
   vec3 shingle=north?vec3(.68,.82,.87):vec3(.82,.65,.39);
   vec3 sand=north?vec3(.88,.96,.98):vec3(.99,.87,.58);
   if(d>.055)tint=shingle*.89;
   if(d>.14)tint=shingle;
   if(d>.27)tint=sand;
   if(d>.43)tint=shingle;
   if(d>.48)tint=vec3(.84,1.,.93);
   if(d>.56)tint=vec3(.26,.83,.79);
   if(d>.69)tint=vec3(.06,.64,.70);
   if(d>.81)tint=vec3(.04,.51,.64);
   if(d>.86)tint=mix(tint,sea,.46);
   if(d>.68 && ripple>.91)tint+=vec3(.21,.18,.12);
   tint+=.055*(band-.5)+.04*(n-.5);
   }
  }
  if(field<.002 && magnification>.5){
   float code=floor(texture(nav,(floor(p)+.5)/size).r*255.+.5);
   vec2 q=pixel+vec2(floor(pixel.y*.36),0.);
   float detail=noise_at(floor(q/vec2(7.,3.)));
   float patch=noise_at(floor(q/vec2(17.,9.)));
   // Sample the existing land palette at pixel-scale offsets to break up tile edges.
   vec2 warp=vec2(sin(p.y*5.7+p.x*2.),sin(p.x*6.2-p.y*3.9))*.09;
   warp+=vec2(band-.5,detail-.5)*.16;
   vec3 local_color=texture(seabed,(p+warp)/size).rgb;
   vec3 base=mix(tint,local_color,.82);
   vec3 ground=floor(base*38.+.5)/38.+vec3(.04*(patch-.5)+.026*(band-.5));
   if(code==2.){
    float shelf=noise_at(floor(q/vec2(12.,2.)));
    ground+=vec3(.05,.035,.018)*(floor(4.*shelf)-1.5);
    if(n>.965)ground=mix(ground,vec3(.98,1.,1.),.74);
   }else if(code==3.){
    float dune=fract((pixel.y+floor(2.5*sin(pixel.x*.18+pixel.y*.05)))/10.);
    ground+=vec3(.065,.058,.032)*((step(.8,dune)-step(dune,.1))*.64+detail-.5);
    if(n>.976)ground*=.86;
   }else if(code==6.){
    float ledge=noise_at(floor(q/vec2(5.,4.)));
    float ridge=fract((pixel.y+floor(.67*pixel.x)+floor(3.*sin(pixel.x*.29))+floor(band*2.))/17.);
    ground*=.915+.045*floor(ledge*5.);
    ground+=vec3(.09,.087,.073)*(step(.78,ridge)-step(ridge,.18));
    if(detail>.8 && ripple>.6)ground+=vec3(.10,.095,.075);
    if(band<.15)ground*=.85;
   }else{
    ground+=vec3(.065,.065,.032)*(floor(detail*3.)-1.)*.5;
    vec2 local=mod(pixel,vec2(7.,6.));
    float clump=noise_at(floor(pixel/vec2(7.,6.)));
    if(clump>.68){
     if(local.y==4. && local.x>1. && local.x<6.)ground*=.86;
     if((local.x==3. && local.y==2.) || (local.y==3. && (local.x==2. || local.x==4.)))ground+=vec3(.1,.105,.032);
    }
    if(code==7.){
     if(band<.23)ground*=.84;
     if(ripple>.88)ground+=vec3(.089,.095,.023);
    }else if(n>.993)ground+=vec3(.18,.13,.065);
   }
   tint=mix(tint,ground,smoothstep(.5,1.44,magnification));
  }
  albedo.rgb=mix(albedo.rgb,tint,smoothstep(.09,.41,magnification));
 }
 COLOR=albedo;
}

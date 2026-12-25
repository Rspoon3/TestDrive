float breeze(float2 p, float a) {
    float phase = a - p.x*6.3 + p.y*1.7;
    return 0.63*sin(phase) + 0.28*sin(2*phase+2.3) + 0.14*sin(5*phase + p.y*31);
}

float crown(float2 p, float2 center, float2 radius) {
    float2 d = (p-center)/radius;
    return 1.0 - smoothstep(0.68, 1.0, dot(d,d));
}

float3 foliage(texture2d<float> photo, float2 p, float a, float3 base) {
    float canopy = max(crown(p, float2(0.484,0.154),float2(0.142,0.131)),
                       crown(p, float2(0.368,0.277),float2(0.109,0.106)));
    canopy = max(canopy, crown(p,float2(0.614,0.387),float2(0.102,0.093)));
    canopy = max(canopy, crown(p,float2(0.04,0.105),float2(0.14,0.27)));
    canopy = max(canopy, crown(p,float2(0.944,0.237),float2(0.085,0.176)));
    if (canopy <= 0) return base;

    float wind = breeze(p,a);
    float3 leafColor = base;
    float2 grid = float2(121,54);
    for (int layer = 0; layer < 3; layer++) {
        float2 q = p*grid + float(layer)*0.43;
        float2 cell = floor(q);
        for (int i = -1; i <= 1; i++) {
            float2 id = cell + float2(i,0);
            float seed = hash(id + float(layer)*13.1);
            float2 root = (id + float2(0.5,0.45) - float(layer)*0.43)/grid;
            float3 pigment = photo.sample(surface, root, level(1.15)).rgb;
            float green = smoothstep(0.055,0.22,pigment.g-pigment.b) * smoothstep(-0.12,0.01,pigment.g-pigment.r);
            float flutter = wind + 0.17*sin(6*a + seed*tau + root.x*36);
            float yaw = (seed-0.5)*1.5 + 0.48*flutter;
            float tilt = seed*3 + 0.51*flutter;
            float2 direction = float2(cos(yaw),sin(yaw));
            float2 pos = q - id - float2(0.5,0.45) - float2(0.72*wind,0.17*flutter);
            float u = dot(pos,direction)/(0.36+0.24*seed);
            float v = dot(pos,float2(-direction.y,direction.x))/(0.12+0.16*abs(cos(tilt)));
            float mask = (1-smoothstep(0.6,1.6,u*u+abs(v))) * green * canopy;
            float3 n = normalize(float3(sin(tilt),-0.5 + 0.4*v,cos(tilt)));
            float light = 0.88+0.52*dot(n,normalize(float3(-0.6,-0.78,0.28)));
            leafColor = mix(leafColor,pigment*light,mask*0.89);
        }
    }
    return leafColor;
}

float3 grass(float3 base, float2 p, float2 root, float height, float a) {
    float2 q = (p-root)*float2(2.23,-1.0)/height;
    if (abs(q.x)>1.15 || q.y<0 || q.y>1.1) return base;
    float wind = breeze(root, a);
    for (int i=0; i<32; i++) {
        float k = hash(float2(i,10.73));
        float s = hash(float2(i,root.x));
        float t = q.y/(0.38+0.64*s);
        float bend = (k-0.5)*1.65;
        float center = (k-0.5)*0.24 + (bend + wind*0.23) * t*t + bend*t*0.28;
        float w = 0.033*(1-t);
        float alpha = (1-smoothstep(w,w+0.030,abs(center-q.x))) * smoothstep(0.0,0.15,t) * (1-smoothstep(0.8,1.0,t));
        float3 blade = mix(float3(0.23,0.32,0.032),float3(0.97,0.9,0.34),s*t);
        base = mix(base,blade,alpha*0.92);
    }
    return base;
}

float3 pond(texture2d<float> photo, float2 p, float a, float3 base) {
    float z = (p.y-0.743)*3.9;
    float2 uv = float2(p.x*2.23,log(1.0+z)*1.52);
    float2 slope = 0;
    for (int i=0; i<7; i++) {
        float seed = hash(float2(i,45));
        float2 direction = normalize(float2((seed - 0.5)*0.93,1));
        float k = 38.0 + 19.0*float(i);
        float phase = dot(uv,direction)*k - a*(2.0+float(i%4)) + seed*6.28;
        slope += direction * (cos(phase) * 0.056);
    }
    float3 normal = normalize(float3(slope.x,1.0,slope.y));
    float3 ray = reflect(normalize(float3((p.x-0.5)*0.56,-0.24-z*0.13,1.0)),normal);
    float2 hit = float2(p.x + 0.10*(ray.x - (p.x-0.5)*0.56),0.743 - z*(0.08+0.42*ray.y));
    float3 reflection = photo.sample(surface, hit, level(2.6)).rgb;
    float glint = pow(max(0.0,dot(ray,normalize(float3(-0.17,0.57,0.94)))),270.0);
    float3 light = float3(1,0.84,0.43)*glint*0.54;
    float fresnel = pow(1.0-saturate(ray.y),4.0);
    float3 diffuse = photo.sample(surface,p,level(4.6)).rgb;
    float lantern = gaussian((hit.x-0.296)*81.0)*gaussian((hit.y-0.497)*12);
    float3 water = mix(base,diffuse,0.63) * (0.67+0.16*fresnel-0.54*slope.y)
                 + reflection*(0.32+0.3*fresnel) + light + lantern*float3(0.89,0.5,0.024);
    return mix(base,water,smoothstep(0.0,0.21,z));
}

float3 radiance(texture2d<float> photo, float2 uv, float cycle) {
    float2 p = float2(0.003 + uv.x*0.959,uv.y);
    float a = tau*cycle;
    float3 c = photo.sample(surface,p,level(1.75)).rgb;
    if (p.y>0.743) return pond(photo,p,a,c);
    c = foliage(photo,p,a,c);
    c = grass(c,p,float2(0.242,0.662),0.105,a);
    c = grass(c,p,float2(0.352,0.602),0.1,a);
    c = grass(c,p,float2(0.619,0.66),0.086,a);
    float2 d = (p-float2(0.296,0.497))*float2(2.23,1);
    c += exp(-dot(d,d)*370)*float3(0.07,0.046,0.015)*(0.7+0.3*sin(a*2.0));
    return c;
}

kernel void leaves(texture2d<float> photo [[texture(0)]], texture2d<float, access::write> output [[texture(1)]],
                   constant uint2& size [[buffer(0)]], uint2 gid [[thread_position_in_grid]]) {
    float2 uv = (float2(gid) + 0.5) / float2(size);
    float3 color = radiance(photo, uv, 0);
    float2 p = (uv - float2(0.493, 0.23)) / float2(0.246, 0.232);
    float alpha = (1.0 - smoothstep(0.75, 1.0, length(p))) * smoothstep(0.02, 0.17, color.g - color.b);
    output.write(float4(color * alpha, alpha), gid);
}

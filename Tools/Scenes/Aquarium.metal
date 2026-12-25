float caustics(float2 uv, float a) {
    float2 p = uv*float2(27,16);
    p += float2(sin(p.y*1.8 + a*2.0), cos(p.x-a)) * 0.55;
    float waves = sin(p.x + a) + sin(p.y*1.7 - 2*a) + sin(p.x + p.y + a*2);
    return gaussian(waves*3.4);
}

float3 grassBed(float3 base, float2 p, float2 root, float height, float t) {
    float2 q = (p-root) * float2(2.14,-1) / height;
    if (q.y < 0 || q.y > 1 || abs(q.x)>1.05) return base;
    for (int i=0;i<28;i++) {
        float k = hash(float2(i,root.x));
        float s = hash(float2(i,8.7));
        float h = q.y/(0.42+s*0.58);
        float current = sin(2*t + root.x*6.0 + s - h*2.0)*0.108 + 0.052*sin(3*t+root.y*21.0-h);
        float x = (k-0.5)*(0.55+1.15*h*h) + current*h*h;
        float width = 0.026 * (1-h);
        float blade = (1-smoothstep(width,width+0.025,abs(x-q.x)))*smoothstep(0.0,0.28,h)*(1-smoothstep(0.85,1.0,h));
        float3 green = mix(float3(0.06,0.21,0.035),float3(0.59,0.86,0.15),k*s*h);
        base = mix(base,green,0.81*blade);
    }
    return base;
}

float3 radiance(texture2d<float> photo, float2 uv, float cycle) {
    float a = tau*cycle;
    float3 c = photo.sample(surface,uv,level(2.1)).rgb;
    float beam = uv.x + uv.y*0.28 + 0.018*sin(3*a+uv.y*2);
    float light = pow(0.5+0.5*cos(beam*48+sin(a*2+beam*22)),3.0);
    c += float3(0.065,0.12,0.125)*light*gaussian((beam-0.63)*3.8)*(1-uv.y);
    c = grassBed(c,uv,float2(0.28,0.703),0.18,a);
    c = grassBed(c,uv,float2(0.819,0.763),0.238,a);
    c = grassBed(c,uv,float2(0.918,0.566),0.205,a);
    c *= 0.98+0.23*caustics(uv,a)*smoothstep(0.55,0.84,uv.y);
    for (int i=0;i<38;i++) {
        float k = hash(float2(i,23));
        float d = hash(float2(i,7));
        float rise = fract(k + cycle*float(2+i%3));
        float x = (i%3==0 ? 0.726 : 0.312) + (d-0.5)*0.041 + 0.012*sin(9*rise+8*k+a) + 0.009*rise;
        float2 q = (uv-float2(x,0.73-rise*0.76))*float2(2.14,1.0);
        float r = 0.002 + 0.008*k*k;
        if (abs(q.y)>r*1.7 || abs(q.x)>r*1.7) continue;
        float ring = gaussian((length(q)-r)*460);
        float2 glint = (q + r*float2(0.36,0.48))*375;
        c += float3(0.81,0.98,1.0) * (0.21*ring+0.44*exp(-dot(glint,glint))) * smoothstep(0.0,0.13,rise);
    }
    return c;
}

struct Fish {
    float4 position [[position]];
    float2 uv;
    float2 tileUV;
    float3 tint;
    float depth;
    uint species [[flat]];
};

vertex Fish swim(uint vertexID [[vertex_id]], uint instance [[instance_id]],
                 constant uint4 &layout [[buffer(0)]]) {
    uint frame = instance/24;
    uint id = (instance/2)%12;
    bool angel = id >= 10;
    float side = instance%2==0 ? 1 : -1;
    uint2 grid = layout.zw;
    uint square = vertexID/6;
    constexpr uint2 corners[6] = {{0,0},{1,0},{0,1},{0,1},{1,0},{1,1}};
    uint corner = side > 0 ? vertexID%6 : 5-vertexID%6;
    float2 uv = float2(uint2(square%grid.x,square/grid.x) + corners[corner])/float2(grid);
    float cycle = float(frame)/float(layout.x*layout.y);
    float t = tau*cycle;
    float k = hash(float2(id,5.4));
    float beat = t*(angel ? 10.0 : 16.0) + k*tau + 0.61*sin(3*t+k*5);
    float2 center;
    float width, yaw, pitch, depth;
    if (angel) {
        bool near = id==11;
        float a = t + (near ? 1.37 : 5.22) + 0.21*sin(2*t+id);
        float z = sin(a);
        center = float2((near ? 251 : 199) + (near ? 85 : 109)*cos(a),
                        (near ? 100 : 68) + 9*sin(2*a+id) + 7*z);
        yaw = atan2(-0.32*cos(a),sin(a));
        pitch = 0.042*cos(2*a+id) + 0.026*cos(a);
        width = (near ? 106 : 75)*(1+0.11*z);
        depth = (near ? 0.04 : 0.24) + 0.065*(1-z);
    } else {
        bool right = id<6;
        float run = fract(cycle + float(id%6)*0.080 + (right ? 0.12 : 0.73));
        center.x = mix(-38.0,518.0,right ? run : 1-run) + 6*sin(t*3 + 8*k);
        center.y = (right ? 131 : 52) + 16*sin(id*2.6) + 12*cos(run*tau+0.52*id) + 2*sin(t*5+k*tau);
        width = 27.0+17.0*k;
        yaw = (right ? 3.14159 : 0.0) + 0.20*cos(t*3+k*5);
        pitch = 0.076*sin(run*tau+id);
        depth = 0.12 + (1.0-k)*0.26;
    }

    // Project two curved flanks around an articulated spine. The traveling bend grows towards the tail.
    float2 pivot = angel ? float2(0.355,0.415) : float2(0.40,0.50);
    float2 radii = angel ? float2(0.263,0.205) : float2(0.39,0.113);
    float2 scaled = (uv-pivot)/radii;
    float thickness = (angel ? 0.069 : 0.063)*sqrt(saturate(1.0-dot(scaled,scaled)));
    float length = uv.x-pivot.x;
    float2 spine = 0;
    float bend = yaw;
    for (int j=0;j<5;j++) {
        float s = length*(float(j)+0.5)/5;
        bend = yaw + 0.065*sin(beat) + 0.92*smoothstep(0.04,0.58,s)*sin(beat-5.4*s);
        spine += float2(cos(bend),sin(bend))*length*0.2;
    }
    spine += side*thickness*float2(-sin(bend),cos(bend));
    float fin = smoothstep(0.14,0.52,abs(uv.y-pivot.y));
    float lift = (uv.y-pivot.y)*(angel ? 1.0 : 0.50) + 0.03*sin(beat-3*length)*fin;
    float2 pos = center + float2(spine.x + lift*pitch*cos(yaw),lift - length*pitch + 0.09*spine.y)*width;
    float2 tileUV = pos/float2(480,224);
    float2 target = (float2(frame%layout.x,frame/layout.x) + tileUV)/float2(layout.xy);
    float shine = 1.12 - uv.y*0.26 + 0.06*sin(beat+uv.x*5);
    float3 tint = id==10 ? float3(0.85,1,1.12) : float3(1,1,1);
    return {float4(target*float2(2,-2)+float2(-1,1),0,1),uv,tileUV,tint*shine,depth,uint(angel)};
}

fragment float4 scales(Fish in [[stage_in]], texture2d<float> angel [[texture(0)]],
                       texture2d<float> tetra [[texture(1)]]) {
    if (any(in.tileUV<0.0) || any(in.tileUV>1.0)) discard_fragment();
    float4 sample = in.species ? angel.sample(surface,in.uv) : tetra.sample(surface,in.uv);
    float3 haze = float3(0.025,0.37,0.38);
    float3 pigment = min(sample.rgb*in.tint,float3(sample.a));
    return float4(mix(pigment, haze*sample.a, in.depth),sample.a);
}

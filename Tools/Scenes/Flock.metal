#include <metal_stdlib>
using namespace metal;

struct Pose {
    float4 centerAndSize;
    float4 directionAndWing;
};

float stroke(float2 p, float2 a, float2 b, float start, float end) {
    float2 axis = b-a;
    float t = saturate(dot(p-a, axis)/max(0.0001, dot(axis,axis)));
    float d = length(p-a-t*axis) - mix(start,end,t);
    return 1.0-smoothstep(-0.48,0.48,d);
}

float2 project(float3 v) {
    return float2(v.x, v.y - 0.24*v.z);
}

float silhouette(float2 p, float3 forward, float flap, float span) {
    float3 right = normalize(cross(float3(0,1,0),forward));
    float3 up = cross(right,forward);
    float2 f = project(forward)*span;
    float2 r = project(right*0.90 - up*0.436)*span;
    float2 u = project(up*0.90 + right*0.436)*span;
    float w = span*0.088;
    float mask = stroke(p, -0.49*f, 0.3*f, w*0.57, w);
    mask = max(mask,stroke(p,0.27*f,0.57*f,w*0.91,0.05));
    for (int side = -1; side <= 1; side += 2) {
        float2 wing = float(side)*r;
        float2 wrist = 0.16*f + 0.45*wing + (flap*0.43 + 0.09)*u;
        float2 outer = -0.025*f + (0.76-0.15*abs(flap))*wing + flap*0.73*u;
        float2 tip = -0.37*f + (1.05-0.33*abs(flap))*wing + (flap*0.93-0.09)*u;
        mask = max(mask,stroke(p,0.04*f,wrist,w*1.02,w*1.23));
        mask = max(mask,stroke(p,wrist,outer,w*1.23,w*0.79));
        mask = max(mask,stroke(p,outer,tip,w*0.8,0.015));
        mask = max(mask,stroke(p,-0.36*f,-0.7*f+0.125*wing,w*0.63,0.08));
    }
    return mask;
}

kernel void render(texture2d<float, access::write> output [[texture(1)]],
                   constant uint2& tileSize [[buffer(0)]], device const Pose *birds [[buffer(1)]],
                   constant uint& count [[buffer(2)]], uint2 gid [[thread_position_in_grid]]) {
    uint2 grid = uint2(output.get_width(), output.get_height())/tileSize;
    uint2 cell = gid / tileSize;
    uint frame = cell.y*grid.x + cell.x;
    float angle = 6.2831853*float(frame)/float(grid.x*grid.y);
    float2 uv = (float2(gid % tileSize) + 0.5) / float2(tileSize);
    float2 px = uv * float2(480,224);
    float4 color = 0;
    float light = sin(uv.x*14+angle) * cos(uv.y*8-angle);
    float mist = smoothstep(0.56,0.82,uv.y + 0.034*light + 0.018*sin(uv.x*35-angle));
    for (uint i=0; i<count; ++i) {
        Pose bird = birds[frame*count+i];
        float3 pos = bird.centerAndSize.xyz;
        float perspective = 315.0/(315.0+pos.z);
        float2 center = float2(227,95) + project(pos)*float2(0.85,1.07)*perspective;
        float span = 9.35*perspective*bird.centerAndSize.w;
        float2 d = px-center;
        if (dot(d,d)>span*span*2.1) continue;
        float mask = silhouette(d,bird.directionAndWing.xyz,bird.directionAndWing.w,span);
        float haze = smoothstep(-115.0,155.0,pos.z);
        float3 feathers = mix(float3(0.061,0.058,0.085),float3(0.22,0.195,0.25),haze);
        float rim = 0.11*saturate(-d.x/span)*saturate(-d.y/span+0.5);
        feathers += float3(1,0.6,0.19)*rim;
        float alpha = mask*(0.99 - 0.29*haze)*(1.0-0.84*mist);
        color = mix(color, float4(feathers,1), alpha);
    }
    output.write(color, gid);
}

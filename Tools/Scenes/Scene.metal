#include <metal_stdlib>
using namespace metal;

constant float tau = 6.28318530718;
constexpr sampler surface(coord::normalized, address::clamp_to_edge, filter::linear, mip_filter::linear);

float3 radiance(texture2d<float> photo, float2 uv, float cycle);

kernel void render(texture2d<float> photo [[texture(0)]], texture2d<float, access::write> output [[texture(1)]],
                   constant uint2& tileSize [[buffer(0)]], uint2 gid [[thread_position_in_grid]]) {
    uint2 grid = uint2(output.get_width(), output.get_height()) / tileSize;
    uint2 tile = gid / tileSize;
    float cycle = float(tile.x + tile.y * grid.x) / float(grid.x * grid.y);
    float2 uv = (float2(gid % tileSize) + 0.5) / float2(tileSize);
    float3 c = radiance(photo, uv, cycle);
    output.write(float4(c, 1), gid);
}

float hash(float2 p) {
    float3 q = fract(p.xyx * float3(0.1031, 0.11369, 0.13787));
    q += dot(q, q.yzx + 19.19);
    return fract((q.x + q.y) * q.z);
}

float gaussian(float x) { return exp(-x*x); }

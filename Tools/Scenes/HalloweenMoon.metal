#ifndef CLOUD_BAND
#define CLOUD_BAND 0.0
#endif
constant float2 moonCenter = float2(0.497, 0.47);
constant float moonScale = 0.60;

// Wrap the weather field along the wind axis so the clouds keep traveling through the loop.
float moonNoise(float3 p, float period) {
    float3 f = fract(p);
    f = f*f*(3.0 - 2.0*f);
    float3 cell = floor(p);
    float2 x = cell.x + float2(0,1);
    x -= period * floor(x / period);
    float2 slices;
    for (int i = 0; i < 2; ++i) {
        float2 q = (cell.z + i)*float2(17, 53) + float2(0, cell.y);
        float2 a = q + float2(x.x, 0), b = q + float2(x.y, 0);
        slices[i] = mix(mix(hash(a),hash(b),f.x),
                        mix(hash(a+float2(0,1)),hash(b+float2(0,1)),f.x), f.y);
    }
    return mix(slices.x, slices.y, f.z);
}

float vaporDensity(float3 p, float edge) {
    float n = 0.57*moonNoise(p, 6.0);
    n += 0.26*moonNoise(2.0*p+3.41, 12.0);
    n += 0.12*moonNoise(4.0*p+7.53, 24.0);
    n += 0.05*moonNoise(8.0*p+6.12, 48.0);
    return smoothstep(0.30, 0.72, n + edge);
}

float4 cloudBank(float2 uv, float cycle, float band) {
    float2 toMoon = (moonCenter - uv)*float2(2.14,1);
    float radius = length(toMoon);
    float sides = smoothstep(0.12, 0.52, abs(uv.x-0.5));
    float frequency = mix(1.78, 1.16, band);
    float wind = uv.x * frequency - cycle;
    float wave = 0.041*sin(tau*(wind+0.21*band)) + 0.03*cos(tau*2.0*wind);
    float y = uv.y + wave;
    float high = (0.41-y)*1.12 + sides*0.13;
    float low = (y-0.56)*1.3 + sides*0.16;
    float wisp = 0.11 - abs(y - 0.49 - 0.05*sin(tau*wind))*1.38;
    float billow = moonNoise(float3(wind*6.0, y*6.4, 5*band),6.0) - 0.5;
    float gap = cos(tau*(wind - moonCenter.x*frequency + 0.12 + band*0.04 + 0.17*billow + 0.21*(y-0.5)));
    float edge = min(mix(max(high,wisp),low,band),0.24) + 0.19*billow;
    edge -= 0.35*smoothstep(0.61,1.0,gap)*gaussian((y-0.46)*3.2);
    edge += 0.18*smoothstep(-0.12,0.64,-gap)*gaussian((y-0.45)*3.8);
    if (edge < -0.70) return float4(0);

    float3 p = float3(6.0*wind, y*9.4, 15.0*band);
    p.z += 0.2*sin(tau*cycle+band);
    p.y += 0.71*moonNoise(p*0.5, 3.0);
    float3 light = normalize(float3(toMoon, 0.24));
    float halo = exp(-3.7*max(radius-0.17,0.0));
    float3 rim = mix(float3(0.25,0.32,0.39),float3(0.79,0.86,0.90),halo);
    float3 shade = mix(float3(0.094,0.134,0.17),float3(0.035,0.052,0.069),band);
    shade *= 0.96 + 0.52*billow;
    float transmission = 1.0;
    float3 scattered = 0.0;
    for (int i = 0; i < 7; ++i) {
        float z = float(i)/6.0;
        float3 q = p + float3(0.05,0.13,1.3)*z;
        float density = vaporDensity(q,edge - 1.22*(z-0.5)*(z-0.5));
        float shadow = vaporDensity(q + 0.37*light, edge - 0.14);
        float extinction = exp(-density*(0.87 + 0.36*band));
        float silver = exp(-shadow*3.8)*(0.40+0.47*halo);
        scattered += transmission*(1.0-extinction)*(shade + silver*rim);
        transmission *= extinction;
    }
    return float4(scattered, 1.0-transmission);
}

float3 radiance(texture2d<float> photo, float2 uv, float cycle) {
    float2 lunarUV = float2(0.497,0.488) + (uv - moonCenter)/moonScale;
    float radius = length((uv - moonCenter)*float2(2.14,1));
    float light = dot(photo.sample(surface,lunarUV,level(2.45)).rgb, float3(0.32,0.58,0.10));
    float3 moon = float3(0.92,0.955,1.0)*pow(light,0.78)*1.08;
    float3 sky = float3(0.018,0.04,0.073) + float3(0.19,0.25,0.31)*exp(-6*max(0.0,radius-0.20));
    sky = mix(sky,moon,1.0-smoothstep(0.204,0.216,radius));
    return sky;
}

kernel void clouds(texture2d<float, access::write> output [[texture(1)]],
                   constant uint2& size [[buffer(0)]], uint2 gid [[thread_position_in_grid]]) {
    float2 uv = (float2(gid) + 0.5) / float2(size);
    output.write(cloudBank(uv, 0.0, CLOUD_BAND), gid);
}

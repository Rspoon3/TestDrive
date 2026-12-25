// Tile the vertical lattice so buoyant eddies flow continuously through the loop boundary.
float noise3(float3 p) {
    float3 i = floor(p), t = fract(p);
    t = t * t * (3.0 - 2.0 * t);
    float2 v;
    for (int k = 0; k < 2; k++) {
        float2 q = float2(i.x + 71.0 * (i.z + k), i.y);
        float a = q.y - 16.0 * floor(q.y / 16.0);
        float b = a == 15 ? 0 : a + 1;
        v[k] = mix(mix(hash(float2(q.x,a)),hash(float2(q.x+1,a)),t.x),
                   mix(hash(float2(q.x,b)),hash(float2(q.x+1,b)),t.x),t.y);
    }
    return mix(v.x, v.y, t.z) * 2.0 - 1.0;
}

float turbulence(float3 p) {
    return noise3(p) * 0.62 + noise3(p*2.0 + 8.5) * 0.28 + noise3(p*4.0) * 0.13 + noise3(p*8.0) * 0.06;
}

float3 plume(float2 uv, float height, float cycle, float depth, float scale) {
    if (height < -0.055 || height > 0.68 * scale) return 0;
    float h = max(height, 0.0) / scale;
    float3 p = float3(uv.x * 26.0, uv.y * 5.2 + cycle * 16, depth);
    p.z += 0.45 * sin(tau * cycle + uv.y * 6);
    float curl = turbulence(p * float3(0.41,1,1) + 9.5);
    p.x += curl * (0.71 + 1.29 * h);
    p.y += noise3(p + 4.1) * 0.3;
    float x = uv.x + curl * (0.027 + h * 0.108) + h * 0.034*sin(12*uv.y+depth+cycle*tau*2);
    x += 0.012*sin(x*27.0+tau*cycle*3.0+depth) + h*0.04*sin(cycle*tau);
    float fuel = 0.16 * gaussian((x - 0.263) * 61) + 0.27 * gaussian((x - 0.352) * 44)
               + 0.34 * gaussian((x - 0.423) * 52) + 0.48 * gaussian((x - 0.484) * 36)
               + 0.40 * gaussian((x - 0.545) * 39) + 0.21 * gaussian((x - 0.594) * 50)
               + 0.31 * gaussian((x - 0.657) * 49) + 0.17 * gaussian((x - 0.72) * 63);
    fuel *= 0.86 + 0.25*sin(uv.x*53.0+depth+tau*cycle*2) + 0.18*sin(31*uv.x + tau*cycle*5);
    float eddy = turbulence(p);
    float flame = fuel * (0.82 + eddy * 1.07) - h;
    float rim = gaussian(flame * 29.0);
    float density = smoothstep(-0.036, 0.032, flame) * smoothstep(0.012, 0.12, fuel);
    float heat = max(0.0, flame * 2.6 + 0.38*rim + 0.52 - 0.93*h);
    float3 color = float3(2.6, 0.6, 0.045) * heat + float3(0.1, 0.65, 0.23)*heat*heat;
    float3 bloom = float3(0.65,0.18,0.02) * smoothstep(-0.18,0.1,flame)*smoothstep(0.0,0.24,fuel);
    return color * density * smoothstep(-0.017, 0.012, height) + bloom * smoothstep(-0.055,0.03,height);
}

float3 radiance(texture2d<float> photo, float2 uv, float t) {
    float x = uv.x, y = uv.y;
    float3 wood = photo.sample(surface, uv, level(1.8)).rgb;
    float a = t * tau;
    float flicker = 0.56*sin(a*5.0) + 0.29*sin(a*11.0+1.3) + 0.15*sin(a*16.0+2.0);
    float glow = gaussian((x-0.48)*3.7) * gaussian((y-0.46)*2.8);
    float ember = smoothstep(0.35,0.8,wood.r) * (1.0-smoothstep(0.25,0.66,wood.g));
    wood *= 0.93 + 0.14*flicker + 0.31*ember*noise3(float3(uv*18, 3.0*sin(a)));
    wood += float3(0.25,0.088,0.014)*glow*(1.0+0.42*flicker);

    float front = 0.97 - 0.955*x + 0.314*x*x;
    float rear = mix(0.656 - 0.48*x, front, smoothstep(0.464, 0.50, x));
    float3 light = plume(uv, rear - y, t, 0.24, 1.03) * smoothstep(0.22,0.44,x) * 0.93;
    light += plume(uv, front - y, t, 6.8, 0.81) * 0.84;
    light += plume(uv, front - y, t, 7.1, 0.55) * 0.77;
    float gap = 1.013 - 0.42*x;
    light += plume(uv, gap - y, t, 12.1, 0.55) * (gaussian((x-0.425)*42.0)+gaussian((x-0.59)*52.0));
    for (int i = 0; i < 12; ++i) {
        float p = fract(t * (1 + i%3) + hash(float2(i,3)));
        float2 start = float2(0.24 + hash(float2(i,12))*0.5,0.48);
        float2 pos = start + float2(0.027*sin(i*3.1+p*8.0), -p*0.55);
        float2 d = (uv-pos)*float2(960,200);
        light += float3(1.0,0.29,0.035)*exp(-dot(d,d))*sin(p*3.14159);
    }
    return 1.0 - (1.0 - wood) * exp(-light);
}

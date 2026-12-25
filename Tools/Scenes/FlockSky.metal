float vapor(float3 p) {
    float3 cell = floor(p);
    float3 f = fract(p);
    f = f*f*(3.0-2.0*f);
    float2 planes;
    for (int i = 0; i < 2; i++) {
        float2 q = cell.xy + (cell.z + float(i))*float2(37,61);
        planes[i] = mix(mix(hash(q), hash(q + float2(1,0)), f.x),
                        mix(hash(q + float2(0,1)), hash(q + 1), f.x), f.y);
    }
    return mix(planes.x, planes.y, f.z);
}

float3 radiance(texture2d<float> photo, float2 uv, float cycle) {
    float a = tau*cycle;
    float3 sky = photo.sample(surface,uv,level(1.88)).rgb;
    float leftBank = 1.0 - smoothstep(0.04,0.19,uv.x);
    float rightBank = smoothstep(0.76,0.94,uv.x);
    float cloud = max(smoothstep(0.60,0.69,uv.y),
                      max(leftBank*smoothstep(0.16,0.30,uv.y),rightBank*smoothstep(0.36,0.55,uv.y)));
    if (cloud <= 0.0) return sky;

    float nearBank = smoothstep(0.68,0.86,uv.y);
    float bank = max(leftBank,rightBank);
    float2 wind = float2(0.0045*sin(a+1.4),0);
    wind += bank*float2(0.005*sin(a+0.5),0.002*cos(a+0.5));
    wind = mix(wind,float2(0.014*sin(a),0.003*cos(a)),nearBank);
    wind *= smoothstep(0.0,0.045,min(uv.x,1.0-uv.x));
    float2 p = uv - wind*cloud;
    float3 color = photo.sample(surface,p,level(1.88)).rgb;

    float depth = max(nearBank,0.48*bank);
    float2 light = normalize((float2(0.259,0.434)-p)*float2(2.23,1));
    float3 air = float3(p*float2(19,10),0) + float3(cos(a),sin(a),sin(a+1.4))*0.48;
    float3 stepToSun = float3(light,0.36)*0.24;
    float extinction = 0;
    float scattering = 0;
    for (int i = 0; i < 5; i++) {
        float3 q = air + float3(0,0,float(i)*0.28);
        float density = vapor(q)*0.72 + vapor(q*2.83)*0.28;
        float opacity = smoothstep(0.41,0.81,density)*0.08*depth*cloud;
        float illumination = saturate(0.55 + 2.2*(density-vapor(q+stepToSun)));
        scattering += (1.0-extinction)*opacity*illumination;
        extinction += (1.0-extinction)*opacity;
    }
    float3 ambient = float3(0.47,0.39,0.52);
    float3 sunlight = float3(1.0,0.71,0.39);
    return mix(color,ambient,extinction) + scattering*sunlight;
}

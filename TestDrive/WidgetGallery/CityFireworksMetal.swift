import Foundation
import Metal

/// A burst is a single instanced draw. Evaluating each spark from its seed and age
/// makes playback independent of frame rate, including after the gallery scrolls.
nonisolated final class CityFireworksMetal {
    private let pipeline: MTLRenderPipelineState
    private let backdrop: MTLRenderPipelineState

    init(device: MTLDevice) throws {
        let library = try device.makeLibrary(source: Self.source, options: nil)
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: "sparkVertex")
        descriptor.fragmentFunction = library.makeFunction(name: "sparkFragment")
        let attachment = descriptor.colorAttachments[0]!
        attachment.pixelFormat = .bgra8Unorm
        attachment.isBlendingEnabled = true
        attachment.sourceRGBBlendFactor = .one
        attachment.destinationRGBBlendFactor = .oneMinusSourceColor
        attachment.sourceAlphaBlendFactor = .one
        attachment.destinationAlphaBlendFactor = .oneMinusSourceAlpha
        pipeline = try device.makeRenderPipelineState(descriptor: descriptor)
        descriptor.vertexFunction = library.makeFunction(name: "skylineVertex")
        descriptor.fragmentFunction = library.makeFunction(name: "skylineFragment")
        attachment.isBlendingEnabled = false
        backdrop = try device.makeRenderPipelineState(descriptor: descriptor)
    }

    func render(
        in encoder: MTLRenderCommandEncoder, size: CGSize, skyline: MTLTexture, time: Double
    ) {
        let viewport = SIMD2(Float(size.width), Float(size.height))
        var fraction = (viewport.x / viewport.y) * Float(skyline.height) / Float(skyline.width)
        encoder.setRenderPipelineState(backdrop)
        encoder.setVertexBytes(&fraction, length: MemoryLayout<Float>.size, index: 0)
        encoder.setFragmentTexture(skyline, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)

        let period = CityFireworks.period
        for reflected in [false, true] {
            let line = Int(size.height * (reflected ? CityFireworks.waterline : 0.70))
            encoder.setScissorRect(MTLScissorRect(
                x: 0, y: reflected ? line : 0, width: Int(size.width),
                height: reflected ? Int(size.height) - line : line
            ))
            for (index, event) in CityFireworks.bursts.enumerated() {
                let age = (time + period - event.time).truncatingRemainder(dividingBy: period)
                let center = reflected ? event.reflection(in: size) : event.center(in: size)
                draw(in: encoder, size: viewport, center: SIMD2(Float(center.x), Float(center.y)),
                     radius: Float(event.radius(in: size)), color: event.color,
                     age: Float(age), seed: index + 1, reflection: reflected)
            }
        }
    }

    func draw(
        in encoder: MTLRenderCommandEncoder, size: SIMD2<Float>, center: SIMD2<Float>,
        radius: Float, color: Int, age: Float, seed: Int, reflection: Bool = false
    ) {
        guard age >= 0, age < 3, radius > 0 else { return }
        var viewport = SIMD4(size.x, size.y, center.x, center.y)
        var burst = SIMD4(radius, age, Float(color), reflection ? Float(1) : 0)
        var seed = UInt32(truncatingIfNeeded: seed)
        encoder.setRenderPipelineState(pipeline)
        encoder.setVertexBytes(&viewport, length: MemoryLayout.size(ofValue: viewport), index: 0)
        encoder.setVertexBytes(&burst, length: MemoryLayout.size(ofValue: burst), index: 1)
        encoder.setVertexBytes(&seed, length: MemoryLayout.size(ofValue: seed), index: 2)
        let trails = color == 0 ? 200 : 112
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: 2 + trails * 12)
    }

    private static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct Skyline {
        float4 position [[position]];
        float2 uv;
    };

    vertex Skyline skylineVertex(uint id [[vertex_id]], constant float &fraction [[buffer(0)]]) {
        float2 uv = float2(id == 1 ? 2 : 0, id == 2 ? 2 : 0);
        float4 position = float4(uv * float2(2,-2) + float2(-1,1),0,1);
        uv.x = (uv.x - 0.5) * min(fraction, 1.0) + 0.5;
        return {position, uv};
    }

    fragment float4 skylineFragment(Skyline in [[stage_in]], texture2d<float> city [[texture(0)]]) {
        constexpr sampler s(filter::linear, address::clamp_to_edge);
        return float4(city.sample(s, in.uv).rgb, 1.0);
    }

    struct Spark {
        float4 position [[position]];
        float2 local;
        float4 tint;
    };

    float pick(uint key) {
        key = (key ^ (key >> 16)) * 0x7feb352du;
        key = (key ^ (key >> 15)) * 0x846ca68bu;
        return float(key ^ (key >> 16)) * 2.3283064e-10;
    }

    // MessageEffectsLab's white, rose, ice blue and lime shells.
    constant float3 outer[] = {{1,.97,.89}, {.99,.20,.38}, {.51,.81,.95}, {.62,.99,.03}};
    constant float3 inner[] = {{1,.87,.67}, {1,.27,.50}, {.56,.84,.96}, {.85,.94,.38}};

    float2 travel(float t, float2 velocity, float wind) {
        float2 drag = velocity * (1.0 - exp(-2.2*t));
        return drag + float2(wind * t, 0.097*t*t);
    }

    vertex Spark sparkVertex(uint vid [[vertex_id]], uint instance [[instance_id]],
                             constant float4 &viewport [[buffer(0)]],
                             constant float4 &burst [[buffer(1)]],
                             constant uint &seed [[buffer(2)]]) {
        float radius = burst.x, age = burst.y;
        uint palette = uint(burst.z);
        bool reflected = burst.w > 0;
        float2 q = float2((vid & 1u) ? 1 : -1, (vid & 2u) ? 1 : -1);
        float2 offset = 0, axis = float2(1,0), extent;
        float3 tint = outer[palette];
        float energy;

        if (instance < 2) {
            // Diffuse colored light behind the sparks and a short ignition flash.
            bool flash = instance == 1;
            float spread = 1.0 - exp(-3.0*age);
            extent = float2(radius * (flash ? 0.31 : 0.74 + 0.94*spread));
            energy = flash ? 1.4*exp(-16.0*age) : 0.21*exp(-1.8*age);
            if (flash) tint = mix(tint, float3(1.0), 0.7);
        } else {
            uint ray = (instance - 2)/12;
            uint part = (instance - 2)%12;
            uint key = seed*13171u + ray*43u;
            bool white = palette == 0;
            uint shell = white ? 100 : 64;
            bool inside = ray >= shell;
            float angle = 6.2831853 * (inside ? pick(key) :
                (float(ray)+pick(key)+0.5*float(seed%13u))/float(shell));
            float speed = 0.87 + 0.21*pick(key+1);
            if (inside) speed *= white ? 0.12 + 0.69*pick(key+2) : 0.48 + 0.11*pick(key+2);
            float2 velocity = float2(cos(angle),sin(angle))*speed;
            float wind = (pick(key+3)-0.5)*0.105;
            float lifetime = 1.23 + 1.33*pick(key+4);
            float t = age - 0.042*pick(key+5);
            float lag = white ? 0.027 : 0.014;
            float now = max(0.0,t-float(part)*lag);
            float2 head = travel(now,velocity,wind);
            float2 tail = travel(max(0.0,now-lag),velocity,wind);
            float2 delta = (head-tail)*radius;
            float shimmer = sin(17.0*age + pick(key+6)*40.0 + float(part)*1.8);
            float thickness = max(0.7, radius*0.007) * (0.74 + 0.52*pick(key+7));
            offset = (head+tail)*0.5*radius;
            float haze = smoothstep(0.48,1.8,now);
            offset += haze*thickness*float2(shimmer,sin(angle*7+age*3))*1.7;
            if (reflected) {
                float wave = 2.5*sin(offset.y*0.38 + age*12.0) + 3.7*shimmer;
                offset.x += wave*thickness;
                delta = float2(wave*thickness,-delta.y*0.15);
            }
            axis = length(delta) > 0.001 ? normalize(delta) : velocity/speed;
            float width = thickness * (part == 0 ? 3.8 : 2.3);
            extent = float2(length(delta)*0.98 + width, width);
            float fade = 1.0-smoothstep(lifetime*0.37,lifetime,now);
            float afterglow = exp(-float(part)*(white ? 0.18 : 0.39));
            float twinkle = 0.68 + 0.32*shimmer;
            energy = fade * afterglow * twinkle * (part == 0 ? 1.61 : 1.08);
            if (now <= 0 || energy < 0.009) return {float4(2,2,0,1), q, float4(0)};
            tint = inside ? inner[palette] : outer[palette];
            tint = mix(tint, float3(1), part == 0 ? 0.54*fade : 0.025);
        }
        if (reflected) {
            offset.y *= -0.15;
            extent.y *= 0.55;
            if (instance < 2) extent.y *= 0.28;
            energy *= 0.32;
        }
        float2 px = viewport.zw + offset + axis*q.x*extent.x + float2(-axis.y,axis.x)*q.y*extent.y;
        return {float4(px/viewport.xy*float2(2,-2)+float2(-1,1),0,1), q, float4(tint,energy)};
    }

    fragment float4 sparkFragment(Spark in [[stage_in]]) {
        float r2 = dot(in.local,in.local);
        float power = exp(-9.0*r2) + 0.16*exp(-3.8*r2);
        float alpha = saturate(power * in.tint.a);
        return float4(in.tint.rgb*alpha,alpha);
    }
    """
}

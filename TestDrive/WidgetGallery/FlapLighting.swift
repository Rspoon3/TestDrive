import Metal

/// The simulator, device and macOS lighting baker all use this shader. Compiling it once
/// at runtime also works on Xcode installations without the optional Metal toolchain.
nonisolated enum FlapLighting {
    static func pipeline(
        device: MTLDevice, format: MTLPixelFormat, fragment: String
    ) throws -> MTLRenderPipelineState {
        let library = try device.makeLibrary(source: source, options: nil)
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: "tileVertex")
        descriptor.fragmentFunction = library.makeFunction(name: fragment)
        descriptor.colorAttachments[0].pixelFormat = format
        return try device.makeRenderPipelineState(descriptor: descriptor)
    }

    private static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct Vertex {
        float4 position [[position]];
        float2 uv;
    };

    vertex Vertex tileVertex(uint id [[vertex_id]]) {
        float2 uv = float2(id == 1 ? 2 : 0, id == 2 ? 2 : 0);
        return {float4(uv * float2(2, -2) + float2(-1, 1), 0, 1), uv};
    }

    // Premultiplied lighting overlay. Keep the seam and the rounded corners clear.
    float4 lighting(float2 uv, float tilt) {
        float2 p = (uv - 0.5) * float2(46, 68);
        float2 d = abs(p) - float2(19, 30);
        float edge = 4 - length(max(d, 0.0)) - min(max(d.x, d.y), 0.0);
        float hinge = abs(p.y);
        float mask = smoothstep(0.0, 0.5, edge) * smoothstep(0.9, 1.2, hinge);

        float row = floor(uv.y * 204);
        float satin = 0.5 + 0.25 * sin(2.5 * row + uv.x * 5.0) + 0.25 * sin(3.7 * row);
        float band = hinge / 34.0 - p.x * 0.006 - (0.2 + 0.57 * tilt);
        float specular = exp(-band * band * 28.0);
        float bevel = 1.0 - smoothstep(0.1, 1.1, edge);
        float shine = (0.014 + 0.20 * tilt) * specular + 0.021 * satin;
        shine += p.y < 0 ? 0.14 * bevel : 0.0;
        float shade = 0.26 * exp(-0.5 * hinge) + 0.34 * tilt;
        shade += p.y > 0 ? 0.18 * bevel : 0.0;
        return mask * float4(float3(0.88, 0.94, 1.0) * shine, shine + shade * (1.0 - shine));
    }

    fragment float4 bakeLighting(Vertex in [[stage_in]], constant float &tilt [[buffer(0)]]) {
        return lighting(in.uv, tilt);
    }

    fragment float4 flipTile(Vertex in [[stage_in]], constant float &progress [[buffer(0)]],
                             texture2d<float> previous [[texture(0)]], texture2d<float> current [[texture(1)]]) {
        constexpr sampler linearSampler(filter::linear, address::clamp_to_edge);
        float2 uv = in.uv;
        bool top = uv.y < 0.5;
        bool outgoing = progress < 0.5;
        float depth = 0.10 * sinpi(progress);
        float height = abs(cospi(progress));

        // Invert the perspective projection of the leaf hinged at y = 0.5.
        float y = abs(uv.y - 0.5) * 2;
        float t = y / max(0.0001, height + y * depth);
        bool moving = top == outgoing && t <= 1.0;
        if (moving) {
            uv.x = (uv.x - 0.5) * (1.0 - depth * t) + 0.5;
            uv.y = 0.5 + (top ? -0.5 : 0.5) * t;
        }
        bool usePrevious = moving ? outgoing : !top;
        float4 face = usePrevious ? previous.sample(linearSampler, uv) : current.sample(linearSampler, uv);
        float4 light = lighting(uv, moving ? sinpi(progress) : 0.0);
        float3 rgb = face.rgb * (1.0 - light.a) + light.rgb * face.a;
        if (!moving) {
            float distance = abs(y - height / (1.0 - depth));
            rgb *= 1.0 - 3.0 * depth * exp(-5.0 * distance);
        }
        return float4(rgb, face.a);
    }
    """
}

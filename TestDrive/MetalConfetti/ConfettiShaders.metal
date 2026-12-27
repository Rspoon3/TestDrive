//
//  ConfettiShaders.metal
//  TestDrive
//

#include <metal_stdlib>
using namespace metal;

/// One piece of confetti. Must match `MetalConfettiParticle` in Swift field for field.
struct Particle {
    float4 color;
    float2 startOffset;
    float birth;
    float angle;
    float speed;
    float spin;
    float flipFrequency;
    float flipPhase;
    float swayAmplitude;
    float swayFrequency;
    float swayPhase;
    /// 0.5 for the background layer, 1 for the foreground.
    float scale;
    /// 0.5 for the background layer, 1 for the foreground.
    float opacity;
    /// 0.95 for the background layer, 1 for the foreground.
    float timeScale;
    /// 0 for a rectangle, 1 for a circle.
    float shape;
    float padding;
};

/// Per-frame values. Must match `MetalConfettiUniforms` in Swift field for field.
struct Uniforms {
    /// Size of the view, in points.
    float2 viewSize;
    /// Seconds since the burst started.
    float time;
    float lifetime;
    float fadeDuration;
    float drag;
    float terminalFallSpeed;
    float gravityRamp;
};

struct VertexOut {
    float4 position [[position]];
    /// Position inside the piece, from -1 to 1 on each axis.
    float2 local;
    float4 color;
    float shape [[flat]];
};

/// The corners of a quad, drawn as a triangle strip.
constant float2 kCorners[4] = { float2(-1, -1), float2(1, -1), float2(-1, 1), float2(1, 1) };

/// Places one quad per piece. Each piece's position is a closed-form function of time,
/// so the GPU computes every piece in parallel with no simulation state.
vertex VertexOut confettiVertex(
    uint vertexID [[vertex_id]],
    uint instanceID [[instance_id]],
    constant Particle *particles [[buffer(0)]],
    constant Uniforms &uniforms [[buffer(1)]]
) {
    Particle p = particles[instanceID];
    float2 corner = kCorners[vertexID];
    float age = (uniforms.time - p.birth) * p.timeScale;

    VertexOut out;
    out.local = corner;
    out.shape = p.shape;

    // Not emitted yet, or dead. Collapse every vertex to one point so nothing rasterizes.
    if (age < 0.0 || age > uniforms.lifetime) {
        out.position = float4(2, 2, 0, 1);
        out.color = float4(0);
        return out;
    }

    // The blast launches outward, then drag brings it to a stop.
    float blastDistance = p.speed / uniforms.drag * (1.0 - exp(-uniforms.drag * age));

    // Gravity ramps up smoothly toward a terminal fall speed, like paper in air.
    float fall = uniforms.terminalFallSpeed * (age - uniforms.gravityRamp * (1.0 - exp(-age / uniforms.gravityRamp)));

    // A slow sideways sway while falling.
    float sway = p.swayAmplitude * sin(2.0 * M_PI_F * p.swayFrequency * age + p.swayPhase) * min(age, 1.0);

    float2 center = uniforms.viewSize * 0.5;
    float2 position = center + p.startOffset
        + float2(cos(p.angle), sin(p.angle)) * blastDistance
        + float2(sway, fall);

    // Squash the piece vertically and spin it to fake a tumble.
    float flip = cos(2.0 * M_PI_F * p.flipFrequency * age * 2.0 + p.flipPhase);
    float2 halfSize = p.shape < 0.5 ? float2(8, 5) : float2(4.5, 4.5);
    float2 offset = corner * halfSize * p.scale;
    offset.y *= flip;

    float rotation = p.spin * age;
    float c = cos(rotation);
    float s = sin(rotation);
    offset = float2(offset.x * c - offset.y * s, offset.x * s + offset.y * c);
    position += offset;

    // Points, with y down, to clip space.
    out.position = float4(
        position.x / uniforms.viewSize.x * 2.0 - 1.0,
        1.0 - position.y / uniforms.viewSize.y * 2.0,
        0,
        1
    );

    float timeLeft = uniforms.lifetime - age;
    float alpha = min(1.0, timeLeft / uniforms.fadeDuration) * p.opacity;

    // Darken pieces that are edge-on so the tumble reads as light and shadow.
    float shade = mix(0.75, 1.0, abs(flip));
    out.color = float4(p.color.rgb * shade, alpha);
    return out;
}

/// Fills the quad, trimming circles with a soft edge. Output is premultiplied for the transparent layer.
fragment float4 confettiFragment(VertexOut in [[stage_in]]) {
    float alpha = in.color.a;
    if (in.shape > 0.5) {
        float distanceFromCenter = length(in.local);
        alpha *= 1.0 - smoothstep(0.85, 1.0, distanceFromCenter);
    }
    return float4(in.color.rgb * alpha, alpha);
}

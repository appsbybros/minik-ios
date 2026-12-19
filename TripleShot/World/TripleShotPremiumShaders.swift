import simd

// Port of the GLSL ES 1.00 sources in view/TripleShotPremiumRenderer.kt (TripleShotGame dd722e5), companion
// `VERTEX` (lines 311-315) and `FRAGMENT` (lines 316-384), translated statement by statement into the Metal Shading
// Language (spec 06 sections 4.7, 8 items 5-7 and 9.4). The library is compiled at run time from this string
// (`MTLDevice.makeLibrary(source:options:)`), like the Splash precedent.
// Matches Android f5bc7f9: ec35c84 added mode 10 (the "this is me" arrow over the controlled team player) and modes
// 11 / 12 (the teammates' deep-teal ring and my thicker ring, both with a dark edge).
// Matches Android 2ba5512 (1954eb9, ba178d9, 45f3262): `FRAGMENT` lines 367-450. New uniforms uGround (a court's own
// ground colour, alpha 1 = used) and uFloorEnd (how far down the picture the 1-on-1 floor reads, t = 1.1): mode 7
// fades that ground into the picture's sky beyond the scenery, and mode 2 clamps the 1-on-1 t to uFloorEnd.
// Matches Android fea74ed: `VERTEX` lines 438-455 and `FRAGMENT` lines 456-578.
//  - 33e7e87: the vertex function moves every vertex of a net (uNetCenter.w = 1, set per net by drawNets) with
//    game/NetReaction.displace (uNetPose: swing x / z, stretch, squeeze; uNetBall: ball y, bulge radius, bulge reach,
//    ball weight), statement by statement; uFlex still applies after it.
//  - 1dd9986: mode 2 lays the court picture like a real court around the baskets: the team floor through
//    game/TeamCourtFloor.pictureDz / pictureX (uTeamCourt: ring, end line, sideline, line keep; uTeamPaint: the
//    picture's end line, basket spot and half-court line dz and the basket spot x; uTeamSide: its sideline x at the
//    end line and at the half-court line), the 1-on-1 floor through game/OneOnOneCourtFloor.pictureDz / pictureX (t now
//    clamped to -0.2..uFloorEnd), both fading beyond the end line to the picture's plain floor colour (uTeamApron:
//    start, fade, sample depth). The picture lookup is the new `floorArt` helper (it takes the texture, the sampler
//    and the uniforms as parameters, MSL has no globals).
//
// The only intentional changes (marked PORT in the source):
//  - GL clip z ([-w, w]) is remapped to Metal's [0, w] in the vertex function: `z = (z + w) * 0.5`. The CPU keeps the
//    GL-convention matrices (gameplay uses them through project/screenGround) and the depth values stay identical.
//  - `exp(-pow(v, 2.0))` becomes `exp(-(v * v))`: GLSL ES leaves pow() with a negative base undefined (Adreno returns
//    v * v), MSL's pow is exp2(y * log2(x)) = NaN for v < 0. `pow(waves, 8.0)` (waves in [0, 1]) is written as squares
//    so a 1-ulp negative sine can never produce NaN either.
//  - `discard` is `discard_fragment()` followed by a dummy return (MSL needs a return value).
//  - Mode 7's `smoothstep(uHoop.y - 10.0, uHoop.y - 26.0, p.y)` (2ba5512) has its edges reversed, which both GLSL and
//    MSL leave undefined; it is written out as the Hermite formula the GL drivers compute (a fade with distance).
//  - GLSL swizzle compound assignments (`q.xz *= s`, `q.xz += v`) are written per component (`q.x *= s; q.z *= s`),
//    the same operations in the same order.
//  - The floor branch's court-line `marks`, `key` and `baseline` (and the `line()` helper) are computed by Android and
//    never used (dead code, spec 06 section 4.7 mode 2); they are left out.
//  - `precision mediump float` has no MSL equivalent; everything is fp32 (spec 06 section 8 item 19).
// Uniforms: GL's sticky glUniform state becomes one `TripleUniforms` value (mirrored below, same offsets) passed with
// setVertexBytes/setFragmentBytes at buffer index 1 for every draw. Vertex data: the interleaved stride-32 layout of
// TripleShotMesh (x, y, z, u, v, nx, ny, nz) through a vertex descriptor at buffer index 0.

/// The Swift mirror of the MSL `TripleUniforms` (272 bytes, same member offsets: vp 0, color 64, floorPhoto 80,
/// flex 96, hoop 104, time 112, court 116, team 120, spin 124, mode 128, floorEnd 132, ground 144, teamCourt 160,
/// teamPaint 176, teamSide 192, teamApron 208, netCenter 224, netPose 240, netBall 256). GL initialises every uniform
/// to 0 at link time; so does this value.
struct TripleUniforms {
    /// uVp (column-major, the Kotlin FloatArray order).
    var vp = simd_float4x4()
    /// uColor.
    var color = SIMD4<Float>(0, 0, 0, 0)
    /// uFloorPhoto.
    var floorPhoto = SIMD4<Float>(0, 0, 0, 0)
    /// uFlex.
    var flex = SIMD2<Float>(0, 0)
    /// uHoop (x, z).
    var hoop = SIMD2<Float>(0, 0)
    /// uTime.
    var time: Float = 0
    /// uCourt.
    var court: Float = 0
    /// uTeam.
    var team: Float = 0
    /// uSpin.
    var spin: Float = 0
    /// uMode.
    var mode: Int32 = 0
    /// uFloorEnd (2ba5512).
    var floorEnd: Float = 0
    var pad1: Int32 = 0
    var pad2: Int32 = 0
    /// uGround (2ba5512): rgb and a flag in alpha.
    var ground = SIMD4<Float>(0, 0, 0, 0)
    /// uTeamCourt (fea74ed): TeamCourtFloor RING_M, END_LINE_M, SIDELINE_M, LINE_KEEP_M.
    var teamCourt = SIMD4<Float>(0, 0, 0, 0)
    /// uTeamPaint (fea74ed): the court picture's endLineDz, ringDz, halfLineDz, ringX.
    var teamPaint = SIMD4<Float>(0, 0, 0, 0)
    /// uTeamSide (fea74ed): the court picture's sidelineX, sidelineXAtHalfLine.
    var teamSide = SIMD4<Float>(0, 0, 0, 0)
    /// uTeamApron (fea74ed): TeamCourtFloor APRON_START_M, APRON_FADE_M, APRON_SAMPLE_BEHIND_M.
    var teamApron = SIMD4<Float>(0, 0, 0, 0)
    /// uNetCenter (fea74ed): the net's rim centre; w = 1 while a net is drawn.
    var netCenter = SIMD4<Float>(0, 0, 0, 0)
    /// uNetPose (fea74ed): NetReaction.Pose swingX, swingZ, stretch, squeeze.
    var netPose = SIMD4<Float>(0, 0, 0, 0)
    /// uNetBall (fea74ed): ball y from the rim, NetReaction.BULGE_RADIUS_M, BULGE_REACH_M, ball weight.
    var netBall = SIMD4<Float>(0, 0, 0, 0)
}

enum TripleShotPremiumShaders {
    /// The vertex function (Kotlin `VERTEX`).
    static let VERTEX_FUNCTION = "tripleVertex"
    /// The fragment function (Kotlin `FRAGMENT`).
    static let FRAGMENT_FUNCTION = "tripleFragment"

    /// Both shaders, as one MSL library source.
    static let source = """
    #include <metal_stdlib>
    using namespace metal;

    // attribute vec3 aPosition; attribute vec2 aUv; attribute vec3 aNormal;
    struct TripleVertexIn {
        float3 position [[attribute(0)]];
        float2 uv [[attribute(1)]];
        float3 normal [[attribute(2)]];
    };

    // uniform mat4 uVp; uniform vec2 uFlex; uniform vec4 uColor; uniform int uMode; uniform float uTime;
    // uniform float uCourt; uniform float uTeam; uniform vec2 uHoop; uniform float uSpin; uniform vec4 uFloorPhoto;
    // uniform vec4 uGround; uniform float uFloorEnd; uniform vec4 uTeamCourt; uniform vec4 uTeamPaint;
    // uniform vec4 uTeamSide; uniform vec4 uTeamApron; uniform vec4 uNetCenter; uniform vec4 uNetPose;
    // uniform vec4 uNetBall;
    struct TripleUniforms {
        float4x4 vp;
        float4 color;
        float4 floorPhoto;
        float2 flex;
        float2 hoop;
        float time;
        float court;
        float team;
        float spin;
        int mode;
        float floorEnd;
        int pad1;
        int pad2;
        float4 ground;
        float4 teamCourt;
        float4 teamPaint;
        float4 teamSide;
        float4 teamApron;
        float4 netCenter;
        float4 netPose;
        float4 netBall;
    };

    // varying vec2 vUv; varying vec3 vWorld; varying vec3 vNormal;
    struct TripleVaryings {
        float4 position [[position]];
        float2 uv;
        float3 world;
        float3 normal;
    };

    vertex TripleVaryings tripleVertex(TripleVertexIn in [[stage_in]],
                                       constant TripleUniforms &u [[buffer(1)]]) {
        TripleVaryings o;
        o.uv = in.uv;
        o.world = in.position;
        o.normal = in.normal;
        float3 p = in.position;
        float w = clamp((3.35f - p.y) / 0.75f, 0.0f, 1.0f);
        if (u.netCenter.w > 0.5f) {
            // game/NetReaction.displace, statement by statement (net depth 0.75 m).
            float3 q = p - u.netCenter.xyz;
            float d = clamp(-q.y / 0.75f, 0.0f, 1.0f);
            float squeeze = 1.0f - u.netPose.w * d;
            q.x *= squeeze; q.z *= squeeze; // PORT: q.xz *= 1.0 - uNetPose.w * d
            q.y = q.y - u.netPose.z * d + dot(u.netPose.xy, u.netPose.xy) / 1.5f * d * d;
            float r = max(length(q.xz), 0.001f);
            float reach = (q.y - u.netBall.x) / u.netBall.z;
            float bump = u.netBall.w * exp(-reach * reach);
            float push = 1.0f + (max(1.0f, u.netBall.y / r) - 1.0f) * bump;
            q.x *= push; q.z *= push; // PORT: q.xz *= 1.0 + (max(1.0, uNetBall.y / r) - 1.0) * bump
            q.x += u.netPose.x * d * d; q.z += u.netPose.y * d * d; // PORT: q.xz += uNetPose.xy * d * d
            p = u.netCenter.xyz + q;
        }
        p.x += u.flex.x + u.flex.y * w * w;
        p.z += u.flex.y * 0.35f * w;
        float4 clip = u.vp * float4(p, 1.0f);
        clip.z = (clip.z + clip.w) * 0.5f; // PORT: GL clip z [-w, w] -> Metal [0, w]
        o.position = clip;
        return o;
    }

    // The court picture at picture x (metres) and t (TripleShotCourtFloorCalibration.pictureUv).
    float3 floorArt(texture2d<float> tex, sampler smp, constant TripleUniforms &u, float x, float t) {
        float ratio = u.floorPhoto.x / u.floorPhoto.y;
        float den = 1.0f + (ratio - 1.0f) * t;
        return tex.sample(smp, float2(0.5f + x / 16.0f * u.floorPhoto.x / den,
            (u.floorPhoto.z + (u.floorPhoto.w * ratio - u.floorPhoto.z) * t) / den)).rgb;
    }

    fragment float4 tripleFragment(TripleVaryings in [[stage_in]],
                                   constant TripleUniforms &u [[buffer(1)]],
                                   texture2d<float> tex [[texture(0)]],
                                   sampler smp [[sampler(0)]]) {
        if (u.mode == 8) {
            float3 sky = tex.sample(smp, float2(0.50f, 0.025f)).rgb;
            float3 upper = mix(sky * 0.65f, float3(0.07f, 0.075f, 0.16f), 0.35f);
            return float4(mix(upper, sky, clamp(in.uv.y, 0.0f, 1.0f)), 1.0f);
        }
        if (u.mode == 9) {
            float2 uv = in.uv;
            if (u.court > 0.5f) uv.x = 0.63f * (1.0f - abs(fract(in.uv.x * 2.5f + 0.19f) * 2.0f - 1.0f));
            float4 c = tex.sample(smp, uv);
            float bottom = u.court > 0.5f ? 0.56f : 0.18f;
            float fade = smoothstep(0.0f, 0.07f, in.uv.x) * (1.0f - smoothstep(0.93f, 1.0f, in.uv.x))
                * smoothstep(0.0f, 0.025f, in.uv.y) * (1.0f - smoothstep(bottom - 0.035f, bottom, in.uv.y));
            return float4(c.rgb * fade, c.a * fade);
        }
        if (u.mode == 1 || u.mode == 5) {
            float2 uv = in.uv;
            if (u.mode == 5) {
                float2 q = in.uv - 0.5f;
                // GLSL mat2(cos, -sin, sin, cos) is column-major: columns (cos, -sin) and (sin, cos).
                uv = float2x2(float2(cos(u.spin), -sin(u.spin)), float2(sin(u.spin), cos(u.spin))) * q + 0.5f;
                if (any(uv < float2(0.0f)) || any(uv > float2(1.0f))) {
                    discard_fragment(); // PORT: discard
                    return float4(0.0f);
                }
            }
            float4 c = tex.sample(smp, uv);
            if (c.a < 0.16f) {
                discard_fragment(); // PORT: discard
                return float4(0.0f);
            }
            float light = 1.0f;
            if (u.mode == 5) {
                float2 p = (in.uv - 0.5f) * 2.0f;
                light = 0.69f + 0.39f * sqrt(max(0.0f, 1.0f - dot(p, p))) - 0.10f * p.x;
            }
            return float4(c.rgb * u.color.rgb * light * u.color.a, c.a * u.color.a);
        }
        if (u.mode == 3 || u.mode == 4) {
            float2 p = (in.uv - 0.5f) * 2.0f;
            float r = dot(p, p);
            float alpha = u.mode == 3 ? (1.0f - smoothstep(0.05f, 1.0f, r))
                : smoothstep(0.68f, 0.79f, r) * (1.0f - smoothstep(0.86f, 1.0f, r));
            return float4(u.color.rgb * u.color.a * alpha, u.color.a * alpha);
        }
        if (u.mode == 10) {
            // Down-pointing arrow: a coloured triangle inside a dark outline.
            float2 p = in.uv;
            float hw = 0.46f * (0.93f - p.y) / 0.85f;
            float dx = abs(p.x - 0.5f);
            float outer = smoothstep(0.06f, 0.09f, p.y) * (1.0f - smoothstep(hw - 0.02f, hw + 0.01f, dx)) * step(p.y, 0.95f);
            float innerHalf = hw - 0.085f;
            float inner = smoothstep(0.15f, 0.18f, p.y) * (1.0f - smoothstep(innerHalf - 0.02f, innerHalf + 0.01f, dx))
                * step(p.y, 0.80f);
            if (outer < 0.01f) {
                discard_fragment(); // PORT: discard
                return float4(0.0f);
            }
            float3 c = mix(float3(0.02f, 0.05f, 0.07f), u.color.rgb, inner);
            return float4(c * outer * u.color.a, outer * u.color.a);
        }
        if (u.mode == 11 || u.mode == 12) {
            float2 p = (in.uv - 0.5f) * 2.0f;
            float r = length(p);
            // Ring band with a dark edge on both sides; mode 12 (me) is thicker.
            float inner = u.mode == 12 ? 0.56f : 0.70f;
            float band = smoothstep(inner, inner + 0.04f, r) * (1.0f - smoothstep(0.91f, 0.95f, r));
            float shell = smoothstep(inner - 0.08f, inner - 0.04f, r) * (1.0f - smoothstep(0.97f, 1.0f, r));
            float edge = max(shell - band, 0.0f) * 0.75f;
            float3 c = u.color.rgb * band + float3(0.02f, 0.04f, 0.06f) * edge;
            float alpha = (band + edge) * u.color.a;
            return float4(c * u.color.a, alpha);
        }
        if (u.mode == 6) {
            return u.color;
        }
        if (u.mode == 7) {
            float2 p = in.world.xz;
            float waves = sin(p.y * 10.0f + sin(p.x * 0.8f + u.time * 0.4f) * 2.0f - u.time * 0.9f) * 0.5f + 0.5f;
            float broad = sin(p.y * 0.6f + u.time * 0.15f) * 0.5f + 0.5f;
            float3 water = mix(float3(0.095f, 0.12f, 0.21f), float3(0.21f, 0.19f, 0.28f), broad);
            float s = (p.x - u.hoop.x - 5.0f) * 0.13f;
            float sunset = exp(-(s * s)); // PORT: exp(-pow(s, 2.0))
            float waves2 = waves * waves;
            float waves4 = waves2 * waves2;
            water += float3(0.30f, 0.12f, 0.05f) * sunset * (0.25f + 0.75f * (waves4 * waves4)); // PORT: pow(waves, 8.0)
            if (u.court > 0.5f) {
                float grass = sin(p.x * 13.7f + sin(p.y * 3.1f)) * sin(p.y * 17.3f + p.x * 2.7f);
                float patches = sin(p.x * 0.71f) * sin(p.y * 0.53f);
                water = float3(0.075f, 0.16f, 0.095f) + float3(0.018f, 0.027f, 0.009f) * grass
                    + float3(0.025f, 0.036f, 0.013f) * patches;
            }
            if (u.ground.a > 0.5f) {
                // A court with its own world colour (clouds, snow, grass, night): plain ground by the court,
                // fading beyond the scenery plane into the background sky so no sea shows above the scenery.
                float patches = sin(p.x * 0.71f) * sin(p.y * 0.53f);
                float3 sky = tex.sample(smp, float2(0.50f, 0.025f)).rgb;
                float3 horizon = mix(mix(sky * 0.65f, float3(0.07f, 0.075f, 0.16f), 0.35f), sky, 0.3f);
                // PORT: smoothstep(uHoop.y - 10.0, uHoop.y - 26.0, p.y) has edge0 > edge1 (undefined in GLSL and MSL);
                // written out as the formula GL drivers evaluate, so the ground fades out with distance as on Android.
                float edge0 = u.hoop.y - 10.0f;
                float edge1 = u.hoop.y - 26.0f;
                float distant = clamp((p.y - edge0) / (edge1 - edge0), 0.0f, 1.0f);
                distant = distant * distant * (3.0f - 2.0f * distant);
                water = mix(u.ground.rgb * (0.93f + 0.07f * patches), horizon, distant);
            }
            return float4(water, 1.0f);
        }
        if (u.mode == 2) {
            float2 p = in.world.xz;
            float grain = sin(p.x * 157.0f + p.y * 73.0f) * sin(p.y * 197.0f - p.x * 51.0f);
            float center = u.team > 0.5f ? 0.0f : u.hoop.x;
            // Reproject the photograph's unobstructed far half onto the flat floor.
            // Homogeneous UVs undo its baked perspective; the GPU camera supplies the new perspective.
            // Mirror that half for a full court, avoiding the baked near backboard entirely.
            float t;
            float px = p.x - center;
            if (u.team > 0.5f) {
                // game/TeamCourtFloor.pictureDz / pictureX: the painted court laid around the game's baskets,
                // its end line on the out-of-bounds line and its basket spot on the ring.
                float a = abs(p.y);
                float keep = u.teamCourt.y - u.teamCourt.w;
                float dz = a <= u.teamCourt.x ? u.teamPaint.y + (u.teamCourt.x - a) * (u.teamPaint.z - u.teamPaint.y) / u.teamCourt.x
                    : (a <= keep ? u.teamPaint.y - (a - u.teamCourt.x) * (u.teamPaint.y - (u.teamPaint.x + u.teamCourt.w)) / (keep - u.teamCourt.x)
                    : u.teamPaint.x + u.teamCourt.w - (a - keep));
                t = clamp((dz + 1.5f) / 12.3f, -0.2f, 1.1f);
                float side = mix(u.teamSide.x, u.teamSide.y, clamp((dz - u.teamPaint.x) / (u.teamPaint.z - u.teamPaint.x), 0.0f, 1.0f));
                px = u.teamPaint.w + p.x * side / u.teamCourt.z;
            } else {
                // game/OneOnOneCourtFloor: the same painted court around the 1-on-1 basket, real metres in front of it.
                float d = p.y - u.hoop.y;
                float keep1 = u.teamCourt.y - u.teamCourt.x - u.teamCourt.w;
                float dz = d >= 0.0f ? u.teamPaint.y + d
                    : (-d <= keep1 ? u.teamPaint.y + d * (u.teamPaint.y - (u.teamPaint.x + u.teamCourt.w)) / keep1
                    : u.teamPaint.x + u.teamCourt.w + (d + keep1));
                t = clamp((dz + 1.5f) / 12.3f, -0.2f, u.floorEnd);
                px = u.teamPaint.w + (p.x - center);
            }
            float3 art = floorArt(tex, smp, u, px, t);
            {
                // Beyond the end line: the picture's plain floor colour just behind its end line (apron01).
                float beyond = u.team > 0.5f ? abs(p.y) - u.teamCourt.y : -(p.y - u.hoop.y) - (u.teamCourt.y - u.teamCourt.x);
                float f = clamp((beyond - u.teamApron.x) / u.teamApron.y, 0.0f, 1.0f);
                if (f > 0.0f) {
                    float ta = clamp((u.teamPaint.x - u.teamApron.z + 1.5f) / 12.3f, -0.2f, 1.1f);
                    float w = u.teamSide.x;
                    float3 apron = (floorArt(tex, smp, u, u.teamPaint.w - w * 0.45f, ta) + floorArt(tex, smp, u, u.teamPaint.w + w * 0.45f, ta)
                        + floorArt(tex, smp, u, u.teamPaint.w - w * 0.7f, ta) + floorArt(tex, smp, u, u.teamPaint.w + w * 0.7f, ta)) * 0.25f;
                    art = mix(art, apron, f);
                }
            }
            float3 c = art * 0.94f + grain * 0.003f;
            float cyan = exp(-abs(p.x - center + 7.7f) * 0.90f);
            float magenta = exp(-abs(p.x - center - 7.7f) * 0.90f);
            c += float3(0.03f, 0.20f, 0.28f) * cyan + float3(0.23f, 0.015f, 0.18f) * magenta;
            // PORT: Android computes `key`, `baseline` and the court-line `marks` here and never uses them.
            if (u.court > 0.5f) {
                float3 forestArt = tex.sample(smp, float2(in.uv.x, 0.70f + in.uv.y * 0.29f)).rgb;
                c = forestArt * 0.98f;
            }
            float sx = p.x * 0.28f;
            float sz = (p.y + 7.0f) * 0.10f;
            float shine = exp(-(sx * sx) - (sz * sz)); // PORT: exp(-pow(sx, 2.0) - pow(sz, 2.0))
            c += float3(0.18f, 0.105f, 0.045f) * shine;
            return float4(c, 1.0f);
        }
        float light = 0.65f + 0.35f * max(0.0f, dot(normalize(in.normal), normalize(float3(-0.45f, 0.8f, 0.5f))));
        return float4(u.color.rgb * light * u.color.a, u.color.a);
    }
    """
}

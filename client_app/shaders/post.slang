// Ramshoot Industrial Works — Video Post Pass (Fullscreen Triangle).
//
// Upscales the scene target to the output with the linear-clamp sampler, applies the
// player's brightness as a display gamma and the screen grade, before the HUD draws.
// stream_a_id names the scene texture, param0 the sampler and param1 the f32 bits of
// 1 / brightness. Encoded black and white stay fixed; brightness 1 leaves every texel as
// sampled. stream_b_id and stream_c_id carry the f32 bits of the grade strength and the
// heartbeat pulse: a downed soldier's world drains of colour, dims and closes in at the
// edges, beating with the pulse. For live frames mode packs flash/low HP/suppression/smoke
// in ascending bytes, camera_buf_id holds relative bearing bits and frame_buf_id dust (unorm8).

import common;
import game_common;

[[vk::push_constant]]
ConstantBuffer<GamePush> g_pc;

ParameterBlock<BindlessHeap> g_heap;

struct PostVsOut {
    float4 clip_pos : SV_Position;
    float2 uv       : TEXCOORD0;
};

[shader("vertex")]
PostVsOut vs_post(uint vertex_id : SV_VertexID) {
    PostVsOut o;
    float2 pos = float2(
        (vertex_id == 1u) ? 3.0 : -1.0,
        (vertex_id == 2u) ? 3.0 : -1.0);
    o.clip_pos = float4(pos, 0.0, 1.0);
    o.uv = float2(0.5 + 0.5 * pos.x, 0.5 - 0.5 * pos.y);
    return o;
}

[shader("fragment")]
float4 fs_post(PostVsOut i) : SV_Target0 {
    float3 s = g_heap.textures[NonUniformResourceIndex(g_pc.stream_a_id)]
                   .Sample(g_heap.samplers[NonUniformResourceIndex(g_pc.param0)], i.uv).rgb;
    float gamma_inv = asfloat(g_pc.param1);
    float3 e = pow(srgb_encode(s), float3(gamma_inv, gamma_inv, gamma_inv));
    float3 c = srgb_decode(e);
    float strength = asfloat(g_pc.stream_b_id);
    if (strength > 0.0) {
        float pulse = asfloat(g_pc.stream_c_id);
        float luma = dot(c, float3(0.2126, 0.7152, 0.0722));
        c = lerp(c, float3(luma, luma, luma), 0.85 * strength);
        c *= lerp(1.0, 0.62, strength);
        float2 d = (i.uv - 0.5) * 2.0;
        float edge = smoothstep(0.35 - 0.12 * pulse, 1.3, length(d));
        float close = strength * edge * (0.78 + 0.22 * pulse);
        c = lerp(c, float3(0.045, 0.004, 0.004), close);
    } else if (g_pc.mode != 0u || g_pc.frame_buf_id != 0u) {
        float flash = float(g_pc.mode & 255u) / 255.0;
        float low = float((g_pc.mode >> 8u) & 255u) / 255.0;
        float pressure = float((g_pc.mode >> 16u) & 255u) / 255.0;
        float smoke = float(g_pc.mode >> 24u) / 255.0;
        float dust = float(g_pc.frame_buf_id) / 255.0;
        float2 d = (i.uv - 0.5) * 2.0;
        float r = length(d);
        float edge = smoothstep(0.38, 1.18, r);
        // No displacement or blur. Suppression leaves the central sight picture intact.
        float tunnel = pressure * edge;
        float luma = dot(c, float3(0.2126, 0.7152, 0.0722));
        c = lerp(c, luma.xxx, 0.22 * low + 0.17 * tunnel);
        c *= 1.0 - 0.35 * tunnel;
        float bearing = asfloat(g_pc.camera_buf_id);
        float facing = saturate(dot(d, float2(sin(bearing), -cos(bearing))) / max(r, 0.001));
        float hurt = flash * (0.08 + 0.52 * facing * facing);
        float beat = low * (0.10 + 0.19 * asfloat(g_pc.stream_c_id));
        c = lerp(c, float3(0.38, 0.004, 0.012), edge * (hurt + beat));
        c = lerp(c, float3(0.42, 0.34, 0.25), 0.38 * dust);
        c = lerp(c, float3(0.40, 0.42, 0.44), 0.56 * smoke);
    }
    return float4(c, 1.0);
}

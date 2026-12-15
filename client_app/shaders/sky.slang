// Ramshoot Industrial Works — Procedural Sunlit Sky Dome (Fullscreen Triangle).
//
// Horizon #BDD9E8 -> Zenith #427BC3 with pow(saturate(ray.y), 0.52),
// crisp warm #FFF0CF sun disc (0.00465 rad, 1px derivative AA) + subtle halo,
// scene-linear shoulder + stationary IGN output dither.

import common;
import game_common;

[[vk::push_constant]]
ConstantBuffer<GamePush> g_pc;

ParameterBlock<BindlessHeap> g_heap;

struct SkyVsOut {
    float4 clip_pos : SV_Position;
    float2 ndc_xy   : TEXCOORD0;
};

[shader("vertex")]
SkyVsOut vs_sky(uint vertex_id : SV_VertexID) {
    SkyVsOut o;
    float2 pos = float2(
        (vertex_id == 1u) ? 3.0 : -1.0,
        (vertex_id == 2u) ? 3.0 : -1.0);
    o.clip_pos = float4(pos, 0.0, 1.0);
    o.ndc_xy = pos;
    return o;
}

// Periodic, piecewise-linear profiles keep the ridgelines sharp across the azimuth seam.
float ridge_hash(float k) {
    float x = frac(k * .1031);
    x *= x + 33.33;
    return frac(x * (x + x));
}

float ridge(float azimuth, float peaks) {
    float u = frac(azimuth) * peaks;
    float cell = floor(u);
    return lerp(ridge_hash(cell), ridge_hash(cell + 1.0 >= peaks ? 0.0 : cell + 1.0), frac(u));
}

float3 horizon(float3 sky, float3 ray, FrameUbo160 frame) {
    float y = ray.y;
    float aa = max(fwidth(y), .00025);
    uint map_id = frame_map_id(frame);
    bool alpine = (map_id == 2u);
    bool night_yard = (map_id == 3u);
    float max_y = alpine ? .24 : .14;
    if (y < -.04 || y > max_y) return sky;
    float a = atan2(ray.z, ray.x) / 6.2831853;
    float high = ridge(a, 21) * .069 + ridge(a + .27, 57) * .027 + ridge(a, 173) * .012;
    float low = ridge(a + .61, 31) * .041 + ridge(a, 101) * .014;
    bool quarry = (map_id == 1u);
    float far_h = .024 + high;
    float near_h = .002 + low;
    float3 rock = float3(.105, .159, .218);
    if (quarry) {
        // Flat caps, terraced escarpments, and a second, lower bench.
        far_h = .028 + floor(min(.09, high * 1.25) * 70) / 70;
        near_h = .004 + floor(low * 90) / 90;
        rock = float3(.442, .286, .133);
    } else if (alpine) {
        // Distant Alpine mountains for scale: tall jagged ridges with snow-dusted upper faces.
        far_h = .048 + high * 1.65;
        near_h = .014 + low * 1.25;
        float snow = smoothstep(far_h - .022, far_h - .004, y);
        rock = lerp(float3(.125, .165, .225), float3(.78, .84, .90), snow * .65);
    } else if (night_yard) {
        // Industrial freight yard skyline: stepped warehouses, cranes, and rail stacks.
        far_h = .018 + high * .55;
        near_h = .006 + low * .45;
        float block = frac(a * 32);
        float site = ridge_hash(floor(frac(a) * 32));
        if (site > .35 && block < .76) {
            float roof = .024 + site * .018 + (block < .32 ? .010 : 0);
            if (abs(block - .16) < .014 || abs(block - .62) < .010) roof += .028;
            near_h = max(near_h, roof);
        }
        rock = float3(.055, .075, .110);
    } else {
        // Occasional stepped sheds and paired stacks on the valley floor.
        float block = frac(a * 24);
        float site = ridge_hash(floor(frac(a) * 24));
        if (site > .43 && block < .68) {
            float roof = .019 + site * .016 + (block < .37 ? .008 : 0);
            if (abs(block - .18) < .014 || abs(block - .24) < .012) roof += .026;
            near_h = max(near_h, roof);
        }
    }
    float3 stone = rock * sky_tint(frame);
    float3 mist = sky_horizon_for(frame);
    float3 layers = lerp(sky, lerp(stone, mist, .61), 1 - smoothstep(far_h-aa, far_h+aa, y));
    layers = lerp(layers, lerp(stone, mist, .34), 1 - smoothstep(near_h-aa, near_h+aa, y));
    return lerp(sky, layers, smoothstep(-.04, .002, y));
}

[shader("fragment")]
float4 fs_sky(SkyVsOut i) : SV_Target0 {
    CameraUbo256 cam = g_heap.buffers[NonUniformResourceIndex(g_pc.camera_buf_id)].Load<CameraUbo256>(0u);
    FrameUbo160 frame = g_heap.buffers[NonUniformResourceIndex(g_pc.frame_buf_id)].Load<FrameUbo160>(0u);

    float4 wp = mul(cam.inv_view_proj, float4(i.ndc_xy, 1.0, 1.0));
    float3 world_near = wp.xyz / wp.w;
    float3 ray = normalize(world_near - cam.cam_eye.xyz);

    bool night = frame_is_night(frame);
    float3 sky = horizon(eval_sky_gradient(ray, frame), ray, frame) + .13 * sun_haze(ray, frame);

    float3 L = frame.sun_dir_and_span.xyz;
    float angle = atan2(length(cross(ray, L)), dot(ray, L));
    float aa = max(fwidth(angle), 1.5e-4);
    float disc_r = night ? 0.0085 : 0.00465;
    float disc = 1.0 - smoothstep(disc_r - aa, disc_r + aa, angle);
    float glow = (night ? 0.065 : 0.045) * exp(-(angle * angle) / (night ? 0.0045 : 0.0016));
    float3 sun_col = night ? float3(0.68, 0.78, 0.96) : (sky_sun_linear() * sky_tint(frame));

    float3 rgb = lerp(sky, sun_col * (night ? 1.15 : 1.35), disc) + sun_col * glow;
    return float4(finish_opaque_srgb(rgb, i.clip_pos.xy), 1.0);
}

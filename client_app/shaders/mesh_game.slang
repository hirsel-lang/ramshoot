import common;
import game_common;

[[vk::push_constant]]
ConstantBuffer<GamePush> g_pc;

ParameterBlock<BindlessHeap> g_heap;

struct MeshSunVsOut {
    float4 clip_pos : SV_Position;
};

struct PosedVertex {
    float3 pos;
    float3 normal;
    uint swatch;
    uint role;
    float2 uv;
    uint mesh;
    float model_x;
    float2 belt;
};
struct AffineRows { float4 x; float4 y; float4 z; };
[ForceInline]
float3 transform(AffineRows rows, float4 p) {
    return float3(dot(rows.x,p),dot(rows.y,p),dot(rows.z,p));
}
[ForceInline]
PosedVertex posed_vertex(uint vertex, uint instance) {
    RWByteAddressBuffer verts = g_heap.buffers[NonUniformResourceIndex(g_pc.stream_a_id)];
    RWByteAddressBuffer actors = g_heap.buffers[NonUniformResourceIndex(g_pc.stream_b_id)];
    RWByteAddressBuffer joints = g_heap.buffers[NonUniformResourceIndex(g_pc.stream_c_id)];
    uint v = vertex * 32, a = instance * 96;
    uint tag = verts.Load(v+24), uv = verts.Load(v+28);
    uint jointId = tag & 255;
    AffineRows joint = joints.Load<AffineRows>((actors.Load(a+68) + jointId) * 48);
    AffineRows root = actors.Load<AffineRows>(a);
    PosedVertex o;
    o.mesh = actors.Load(a+64);
    float3 p = verts.Load<float3>(v);
    if (o.mesh == 15 && jointId == 2 && abs(p.x) > .25)
        p.z *= actors.Load<float>(a+84);
    float3 model = transform(joint,float4(p,1));
    o.model_x = model.x;
    o.belt = float2(p.y,model.z);
    o.pos = transform(root,float4(model,1));
    float3 n = transform(joint,float4(verts.Load<float3>(v+12),0));
    float3 x = float3(root.x.x,root.y.x,root.z.x);
    float3 y = float3(root.x.y,root.y.y,root.z.y);
    float3 z = float3(root.x.z,root.y.z,root.z.z);
    o.normal = normalize(n.x * cross(y,z) + n.y * cross(z,x) + n.z * cross(x,y)) * sign(dot(x,cross(y,z)));
    o.swatch = (tag >> 8) & 255;
    o.role = (tag >> 16) & 255;
    o.uv = float2(uv & 65535,uv >> 16) / 65535.0;
    return o;
}
[shader("vertex")]
MeshSunVsOut vs_mesh_sun(uint vertex : SV_VertexID, uint instance : SV_VulkanInstanceID) {
    FrameUbo160 f = g_heap.buffers[NonUniformResourceIndex(g_pc.frame_buf_id)].Load<FrameUbo160>(0);
    MeshSunVsOut o;
    o.clip_pos = mul(f.light_vp,float4(posed_vertex(vertex,instance).pos,1));
    return o;
}

struct MeshMainVsOut {
    float4 clip_pos : SV_Position;
    float3 p_rel    : TEXCOORD0;
    nointerpolation float3 normal : TEXCOORD1;
    nointerpolation float3 albedo : COLOR0;
    float2 uv : TEXCOORD3;
    nointerpolation uint role : TEXCOORD4;
    nointerpolation uint glyph : TEXCOORD5;
    nointerpolation float aux : TEXCOORD6;
    nointerpolation uint   mode   : TEXCOORD2;
    // 1 on another soldier's body (rig models 0..3), 0 elsewhere: the Fresnel rim's gate.
    nointerpolation float  rim    : TEXCOORD7;
};

[shader("vertex")]
MeshMainVsOut vs_mesh_main(
    uint vertex_id   : SV_VertexID,
    uint instance_id : SV_VulkanInstanceID)
{
    MeshMainVsOut o;
    CameraUbo256 cam = g_heap.buffers[NonUniformResourceIndex(g_pc.camera_buf_id)].Load<CameraUbo256>(0);
    RWByteAddressBuffer actors = g_heap.buffers[NonUniformResourceIndex(g_pc.stream_b_id)];
    uint base = instance_id * 96;
    PosedVertex v = posed_vertex(vertex_id,instance_id);
    float3 p_rel = v.pos, n = v.normal;
    uint colors[8] = {actors.Load(base+48),actors.Load(base+52),0xff393228,0xffd7eadf,
        0xff93adce,0xff272524,0xff898781,actors.Load(base+56)};
    uint color_rgba8 = colors[min(v.swatch,7u)];
    o.glyph = actors.Load(base+60) & 255;
    o.role = v.role;
    o.uv = v.role == 2 ? v.belt : v.uv;
    // Tread belts scroll by their own side's phase: aux0 the -x (left) belt, aux1 the +x belt.
    o.aux = actors.Load<float>(base + (v.role == 2 ? (v.model_x < 0 ? 80 : 84) : 92));
    o.clip_pos = mul(cam.view_proj, float4(p_rel, 1.0));
    if (g_pc.mode == 2u) {
        o.clip_pos = mul(cam.proj_view_space, float4(p_rel, 1));
        p_rel = cam.cam_eye.xyz + cam.cam_right.xyz * p_rel.x + cam.cam_up.xyz * p_rel.y - cam.cam_forward.xyz * p_rel.z;
        n = cam.cam_right.xyz * n.x + cam.cam_up.xyz * n.y - cam.cam_forward.xyz * n.z;
    }
    o.p_rel    = p_rel;
    o.normal   = n;
    o.albedo   = unpack_srgb_rgba8(color_rgba8).rgb;
    o.mode     = v.mesh == 16 ? 3 : g_pc.mode;
    o.rim      = (v.mesh <= 3u && g_pc.mode != 2u) ? 1.0 : 0.0;
    return o;
}

// A tank belt in metres: x is height above its wheel hub (-0.286..0.357), y runs along the hull
// (ends at +-3.04). Links follow a stadium round that loop; 50 links fit it exactly, so the
// bottom run holds still against the ground while the top run and ends carry the motion.
static const float BELT_MID = .0355, BELT_R = .3215, BELT_RUN = 2.7185;
static const float BELT_PITCH = (4 * BELT_RUN + 6.2831853 * BELT_R) / 50;
static const float BELT_BAND = .1, LINK_DUTY = .45;

float link_cover(float x) {
    return floor(x) * LINK_DUTY + max(frac(x) - (1 - LINK_DUTY),0);
}

float tread_shade(float2 belt, float phase, float blur) {
    float y = belt.x - BELT_MID, z = belt.y;
    float depth = BELT_R - length(float2(z - clamp(z,-BELT_RUN,BELT_RUN),y));
    float s = z > BELT_RUN ? BELT_RUN + BELT_R * atan2(z - BELT_RUN,-y)
        : z < -BELT_RUN ? 3 * BELT_RUN + 3.14159265 * BELT_R + BELT_R * atan2(-z - BELT_RUN,y)
        : y < 0 ? z : 2 * BELT_RUN + 3.14159265 * BELT_R - z;
    float t = frac(s / BELT_PITCH - phase), w = max(blur / BELT_PITCH,1e-3);
    // Box-filtered coverage settles on the mean once links shrink to a few pixels.
    float link = (link_cover(t + w * .5) - link_cover(t - w * .5)) / w;
    float band = smoothstep(BELT_BAND + blur,BELT_BAND - blur,depth);
    return lerp(.85,lerp(.6,2.0,link),band);
}

[shader("fragment")]
float4 fs_mesh_main(MeshMainVsOut i) : SV_Target0 {
    CameraUbo256 cam = g_heap.buffers[NonUniformResourceIndex(g_pc.camera_buf_id)].Load<CameraUbo256>(0u);
    FrameUbo160 frame = g_heap.buffers[NonUniformResourceIndex(g_pc.frame_buf_id)].Load<FrameUbo160>(0u);
    RWByteAddressBuffer roof_buf = g_heap.buffers[NonUniformResourceIndex(frame.counts_and_buf_ids1.z)];
    Texture2D<float4> shadow_tex = g_heap.textures[NonUniformResourceIndex(frame.tex_and_buf_ids0.x)];

    float3 n = normalize(i.normal);
    float3 p_abs = i.p_rel + frame.origin_and_time.xyz;
    float openness = eval_enclosure_openness(roof_buf, p_abs, n);
    bool night = frame_is_night(frame);
    float3 bounce = night
        ? lerp(float3(0.045, 0.056, 0.080), float3(0.115, 0.148, 0.215), openness)
        : lerp(float3(0.12, 0.088, 0.070), float3(0.42, 0.36, 0.30), openness);
    if (n.y < -0.5) {
        bounce *= 0.65;
    }

    float sun_vis = eval_sun_shadow(shadow_tex, frame, i.p_rel, n);
    float3 L = frame.sun_dir_and_span.xyz;
    float ndotl = dot(n, L);
    float sun_diff = sun_vis * smoothstep(0.0, 0.08, ndotl) * max(ndotl, 0.0);

    float3 albedo = i.albedo;
    if (i.role == 1 && i.glyph != 0) {
        uint digit = i.uv.x < .5 ? i.glyph / 10 : i.glyph % 10;
        float2 uv = (float2(64 * digit,144) + float2(frac(i.uv.x*2)*63,i.uv.y*95) + .5) / float2(1024,256);
        float sdf = g_heap.textures[NonUniformResourceIndex(frame.tex_and_buf_ids0.w)].SampleLevel(g_heap.samplers[NonUniformResourceIndex(g_pc.param0)],uv,0).r;
        float aa = max(fwidth(sdf)*.5,.015);
        albedo = lerp(albedo,srgb_decode(float3(1,.98,.93)),smoothstep(.5-aa,.5+aa,sdf));
    } else if (i.role == 2) {
        albedo *= tread_shade(i.uv,i.aux,fwidth(i.uv.x) + fwidth(i.uv.y));
    }
    if (i.mode == 3u) {
        float2 uv = abs(n.y) > max(abs(n.x),abs(n.z)) ? p_abs.xz : (abs(n.x) > abs(n.z) ? p_abs.zy : p_abs.xy);
        Trixel chip = surface_trixel(uv);
        albedo *= 1.0 + chip.fade * (.11 * chip.noise + (chip.noise > .94 ? .1 : 0.0));
    }
    float3 lit_rgb = albedo * (combat_light(g_heap.buffers[NonUniformResourceIndex(frame.tex_and_buf_ids0.y)],frame.counts_and_buf_ids1.x,i.p_rel,n,0) + bounce + sun_diff * frame.sun_color_and_intensity.rgb * frame.sun_color_and_intensity.w);

    if (i.mode == 2 && i.role == 3) lit_rgb += albedo * i.aux * 6;
    // Soldiers' silhouettes lift off the voxels: a view-angle Fresnel rim brightens faces turning
    // away from the eye, up to a 0.24 luminance boost at grazing faces, plus a little of their own
    // colour so a soldier in shadow still has an edge.
    if (i.rim > 0.5) {
        float3 V = normalize(cam.cam_eye.xyz - i.p_rel);
        float fres = pow(1.0 - saturate(abs(dot(n, V))), 2.0);
        lit_rgb = lit_rgb * (1.0 + 0.24 * fres) + albedo * ((night ? 0.08 : 0.05) * fres + (night ? 0.035 : 0.0));
    }
    // Viewmodel (mode == 2) skips distant aerial perspective fog.
    if (i.mode != 2u) {
        lit_rgb = apply_aerial_fog(lit_rgb, i.p_rel - cam.cam_eye.xyz, frame);
    }
    return float4(finish_opaque_srgb(lit_rgb, i.clip_pos.xy), 1.0);
}

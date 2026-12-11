diagnostic(off, derivative_uniformity);
requires immediate_address_space;
struct GamePush_std430_0
{
    @align(4) camera_buf_id_0 : u32,
    @align(4) frame_buf_id_0 : u32,
    @align(4) stream_a_id_0 : u32,
    @align(4) stream_b_id_0 : u32,
    @align(4) stream_c_id_0 : u32,
    @align(4) mode_0 : u32,
    @align(4) param0_0 : u32,
    @align(4) param1_0 : u32,
};

var<immediate> g_pc_0 : GamePush_std430_0;
@binding(1) @group(0) var<storage, read> hgfx_buf_base_0 : array<u32>;

@binding(0) @group(0) var<storage, read> hgfx_arena_0 : array<u32>;

@binding(2) @group(0) var<storage, read> hgfx_tex_slot_0 : array<u32>;

@binding(3) @group(0) var hgfx_t0_0 : texture_2d<f32>;

@binding(11) @group(0) var hgfx_s0_0 : sampler;

@binding(4) @group(0) var hgfx_t1_0 : texture_2d<f32>;

@binding(5) @group(0) var hgfx_t2_0 : texture_2d<f32>;

@binding(6) @group(0) var hgfx_t3_0 : texture_2d<f32>;

@binding(7) @group(0) var hgfx_t4_0 : texture_2d<f32>;

@binding(8) @group(0) var hgfx_t5_0 : texture_2d<f32>;

@binding(9) @group(0) var hgfx_t6_0 : texture_2d<f32>;

@binding(10) @group(0) var hgfx_t7_0 : texture_2d<f32>;

@binding(12) @group(0) var hgfx_s1_0 : sampler;

struct HgfxBuf_0
{
     base_0 : u32,
};

fn HgfxBuf_addr_0( this_0 : HgfxBuf_0,  off_0 : u32) -> u32
{
    var b_0 : u32;
    if((((this_0.base_0) & (u32(2147483648)))) != u32(0))
    {
        b_0 = hgfx_buf_base_0[i32(0)] + (((this_0.base_0) & (u32(2147483647))));
    }
    else
    {
        b_0 = this_0.base_0;
    }
    return b_0 + off_0;
}

fn HgfxBuf_Load_0( this_1 : HgfxBuf_0,  off_1 : u32) -> vec4<f32>
{
    var _S1 : u32 = HgfxBuf_addr_0(this_1, off_1);
    return vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S1)/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(12))/4]));
}

struct HgfxTex_0
{
     id_0 : u32,
};

fn HgfxTex_Load_0( this_2 : HgfxTex_0,  c_0 : vec3<i32>) -> vec4<f32>
{
    switch(hgfx_tex_slot_0[this_2.id_0])
    {
    case u32(0):
        {
            return (textureLoad((hgfx_t0_0), ((c_0)).xy, ((c_0)).z));
        }
    case u32(1):
        {
            return (textureLoad((hgfx_t1_0), ((c_0)).xy, ((c_0)).z));
        }
    case u32(2):
        {
            return (textureLoad((hgfx_t2_0), ((c_0)).xy, ((c_0)).z));
        }
    case u32(3):
        {
            return (textureLoad((hgfx_t3_0), ((c_0)).xy, ((c_0)).z));
        }
    case u32(4):
        {
            return (textureLoad((hgfx_t4_0), ((c_0)).xy, ((c_0)).z));
        }
    case u32(5):
        {
            return (textureLoad((hgfx_t5_0), ((c_0)).xy, ((c_0)).z));
        }
    case u32(6):
        {
            return (textureLoad((hgfx_t6_0), ((c_0)).xy, ((c_0)).z));
        }
    default :
        {
            return (textureLoad((hgfx_t7_0), ((c_0)).xy, ((c_0)).z));
        }
    }
}

struct HgfxSampler_0
{
     id_1 : u32,
};

fn HgfxTex_SampleLevel_0( this_3 : HgfxTex_0,  s_0 : HgfxSampler_0,  uv_0 : vec2<f32>,  lod_0 : f32) -> vec4<f32>
{
    if((s_0.id_1) == u32(0))
    {
        switch(hgfx_tex_slot_0[this_3.id_0])
        {
        case u32(0):
            {
                return (textureSampleLevel((hgfx_t0_0), (hgfx_s0_0), (uv_0), (lod_0)));
            }
        case u32(1):
            {
                return (textureSampleLevel((hgfx_t1_0), (hgfx_s0_0), (uv_0), (lod_0)));
            }
        case u32(2):
            {
                return (textureSampleLevel((hgfx_t2_0), (hgfx_s0_0), (uv_0), (lod_0)));
            }
        case u32(3):
            {
                return (textureSampleLevel((hgfx_t3_0), (hgfx_s0_0), (uv_0), (lod_0)));
            }
        case u32(4):
            {
                return (textureSampleLevel((hgfx_t4_0), (hgfx_s0_0), (uv_0), (lod_0)));
            }
        case u32(5):
            {
                return (textureSampleLevel((hgfx_t5_0), (hgfx_s0_0), (uv_0), (lod_0)));
            }
        case u32(6):
            {
                return (textureSampleLevel((hgfx_t6_0), (hgfx_s0_0), (uv_0), (lod_0)));
            }
        default :
            {
                return (textureSampleLevel((hgfx_t7_0), (hgfx_s0_0), (uv_0), (lod_0)));
            }
        }
    }
    switch(hgfx_tex_slot_0[this_3.id_0])
    {
    case u32(0):
        {
            return (textureSampleLevel((hgfx_t0_0), (hgfx_s1_0), (uv_0), (lod_0)));
        }
    case u32(1):
        {
            return (textureSampleLevel((hgfx_t1_0), (hgfx_s1_0), (uv_0), (lod_0)));
        }
    case u32(2):
        {
            return (textureSampleLevel((hgfx_t2_0), (hgfx_s1_0), (uv_0), (lod_0)));
        }
    case u32(3):
        {
            return (textureSampleLevel((hgfx_t3_0), (hgfx_s1_0), (uv_0), (lod_0)));
        }
    case u32(4):
        {
            return (textureSampleLevel((hgfx_t4_0), (hgfx_s1_0), (uv_0), (lod_0)));
        }
    case u32(5):
        {
            return (textureSampleLevel((hgfx_t5_0), (hgfx_s1_0), (uv_0), (lod_0)));
        }
    case u32(6):
        {
            return (textureSampleLevel((hgfx_t6_0), (hgfx_s1_0), (uv_0), (lod_0)));
        }
    default :
        {
            return (textureSampleLevel((hgfx_t7_0), (hgfx_s1_0), (uv_0), (lod_0)));
        }
    }
}

struct SdfDecal_0
{
     origin_0 : vec3<f32>,
     normal_offset_0 : f32,
     edge_u_0 : vec3<f32>,
     color_rgba_0 : u32,
     edge_v_0 : vec3<f32>,
     edge_threshold_0 : f32,
     uv_rect_0 : vec4<f32>,
     edge_softness_0 : f32,
     flags_0 : u32,
     pad0_0 : u32,
     pad1_0 : u32,
};

fn HgfxBuf_Load_1( this_4 : HgfxBuf_0,  off_2 : u32) -> SdfDecal_0
{
    var _S2 : u32 = HgfxBuf_addr_0(this_4, off_2);
    var _S3 : SdfDecal_0 = SdfDecal_0( vec3<f32>(bitcast<f32>(hgfx_arena_0[(_S2)/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(8))/4])), bitcast<f32>(hgfx_arena_0[(_S2 + u32(12))/4]), vec3<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(24))/4])), hgfx_arena_0[(_S2 + u32(28))/4], vec3<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(40))/4])), bitcast<f32>(hgfx_arena_0[(_S2 + u32(44))/4]), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(48))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(52))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(56))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(60))/4])), bitcast<f32>(hgfx_arena_0[(_S2 + u32(64))/4]), hgfx_arena_0[(_S2 + u32(68))/4], hgfx_arena_0[(_S2 + u32(72))/4], hgfx_arena_0[(_S2 + u32(76))/4] );
    return _S3;
}

fn firstbitlow_0( value_0 : u32) -> u32
{
    var _S4 : u32 = firstTrailingBit(value_0);
    return _S4;
}

fn HgfxTex_x24init_0( id_2 : u32) -> HgfxTex_0
{
    var _S5 : HgfxTex_0;
    _S5.id_0 = id_2;
    return _S5;
}

fn HgfxBuf_Load_2( this_5 : HgfxBuf_0,  off_3 : u32) -> u32
{
    return hgfx_arena_0[(HgfxBuf_addr_0(this_5, off_3))/4];
}

struct MaterialEntry16_0
{
     base_rgba8_0 : u32,
     bounce_rgba8_0 : u32,
     roughness_0 : f32,
     flags_1 : u32,
};

fn HgfxBuf_Load_3( this_6 : HgfxBuf_0,  off_4 : u32) -> MaterialEntry16_0
{
    var _S6 : u32 = HgfxBuf_addr_0(this_6, off_4);
    var _S7 : MaterialEntry16_0 = MaterialEntry16_0( hgfx_arena_0[(_S6)/4], hgfx_arena_0[(_S6 + u32(4))/4], bitcast<f32>(hgfx_arena_0[(_S6 + u32(8))/4]), hgfx_arena_0[(_S6 + u32(12))/4] );
    return _S7;
}

struct FrameUbo160_0
{
     light_vp_0 : mat4x4<f32>,
     origin_and_time_0 : vec4<f32>,
     sun_dir_and_span_0 : vec4<f32>,
     sun_color_and_intensity_0 : vec4<f32>,
     map_and_fog_0 : vec4<f32>,
     tex_and_buf_ids0_0 : vec4<u32>,
     counts_and_buf_ids1_0 : vec4<u32>,
};

fn HgfxBuf_Load_4( this_7 : HgfxBuf_0,  off_5 : u32) -> FrameUbo160_0
{
    var _S8 : u32 = HgfxBuf_addr_0(this_7, off_5);
    var _S9 : FrameUbo160_0 = FrameUbo160_0( mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S8)/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(48))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(52))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(24))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(40))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(56))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(12))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(28))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(44))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(60))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S8 + u32(64))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(68))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(72))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(76))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S8 + u32(80))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(84))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(88))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(92))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S8 + u32(96))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(100))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(104))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(108))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S8 + u32(112))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(116))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(120))/4]), bitcast<f32>(hgfx_arena_0[(_S8 + u32(124))/4])), vec4<u32>(hgfx_arena_0[(_S8 + u32(128))/4], hgfx_arena_0[(_S8 + u32(132))/4], hgfx_arena_0[(_S8 + u32(136))/4], hgfx_arena_0[(_S8 + u32(140))/4]), vec4<u32>(hgfx_arena_0[(_S8 + u32(144))/4], hgfx_arena_0[(_S8 + u32(148))/4], hgfx_arena_0[(_S8 + u32(152))/4], hgfx_arena_0[(_S8 + u32(156))/4]) );
    return _S9;
}

struct CameraUbo256_0
{
     view_proj_0 : mat4x4<f32>,
     inv_view_proj_0 : mat4x4<f32>,
     proj_view_space_0 : mat4x4<f32>,
     cam_right_0 : vec4<f32>,
     cam_up_0 : vec4<f32>,
     cam_forward_0 : vec4<f32>,
     cam_eye_0 : vec4<f32>,
};

fn HgfxBuf_Load_5( this_8 : HgfxBuf_0,  off_6 : u32) -> CameraUbo256_0
{
    var _S10 : u32 = HgfxBuf_addr_0(this_8, off_6);
    var _S11 : CameraUbo256_0 = CameraUbo256_0( mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S10)/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(48))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(52))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(24))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(40))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(56))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(12))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(28))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(44))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(60))/4])), mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S10 + u32(64))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(80))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(96))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(112))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(68))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(84))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(100))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(116))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(72))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(88))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(104))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(120))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(76))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(92))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(108))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(124))/4])), mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S10 + u32(128))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(144))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(160))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(176))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(132))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(148))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(164))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(180))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(136))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(152))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(168))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(184))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(140))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(156))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(172))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(188))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S10 + u32(192))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(196))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(200))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(204))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S10 + u32(208))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(212))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(216))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(220))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S10 + u32(224))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(228))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(232))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(236))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S10 + u32(240))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(244))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(248))/4]), bitcast<f32>(hgfx_arena_0[(_S10 + u32(252))/4])) );
    return _S11;
}

fn HgfxBuf_x24init_0( base_1 : u32) -> HgfxBuf_0
{
    var _S12 : HgfxBuf_0;
    _S12.base_0 = base_1;
    return _S12;
}

fn HgfxBufTable_operatorx5Bx5D_get_0( i_0 : u32) -> HgfxBuf_0
{
    return HgfxBuf_x24init_0(hgfx_buf_base_0[i_0]);
}

fn HgfxTexTable_operatorx5Bx5D_get_0( i_1 : u32) -> HgfxTex_0
{
    return HgfxTex_x24init_0(i_1);
}

fn HgfxSampler_x24init_0( id_3 : u32) -> HgfxSampler_0
{
    var _S13 : HgfxSampler_0;
    _S13.id_1 = id_3;
    return _S13;
}

fn HgfxSmpTable_operatorx5Bx5D_get_0( i_2 : u32) -> HgfxSampler_0
{
    return HgfxSampler_x24init_0(i_2);
}

struct pixelOutput_0
{
    @location(0) output_0 : vec4<f32>,
};

struct pixelInput_0
{
    @location(0) p_rel_0 : vec3<f32>,
    @interpolate(flat) @location(1) n_geo_0 : vec3<f32>,
    @location(2) corner_ao_0 : f32,
    @interpolate(flat) @location(3) mat_id_0 : u32,
};

struct Trixel_0
{
     center_0 : vec2<f32>,
     noise_0 : f32,
     fade_0 : f32,
};

@fragment
fn fs_voxel_main( _S14 : pixelInput_0, @builtin(position) clip_pos_0 : vec4<f32>) -> pixelOutput_0
{
    var _S15 : i32;
    var _S16 : bool;
    var _S17 : i32;
    var _S18 : bool;
    var _S19 : vec3<f32>;
    var _S20 : f32;
    var sum_0 : vec3<f32>;
    var cam_0 : CameraUbo256_0 = HgfxBuf_Load_5(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.camera_buf_id_0), u32(0));
    var frame_0 : FrameUbo160_0 = HgfxBuf_Load_4(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.frame_buf_id_0), u32(0));
    var mat_slot_0 : u32 = ((_S14.mat_id_0) & (u32(15)));
    var mat_0 : MaterialEntry16_0 = HgfxBuf_Load_3(HgfxBufTable_operatorx5Bx5D_get_0(frame_0.tex_and_buf_ids0_0.z), mat_slot_0 * u32(16));
    var _S21 : f32 = f32(((((mat_0.base_rgba8_0) >> (u32(8)))) & (u32(255)))) / 255.0f;
    var _S22 : f32 = f32(((((mat_0.base_rgba8_0) >> (u32(16)))) & (u32(255)))) / 255.0f;
    var _S23 : f32 = f32(((((mat_0.base_rgba8_0) >> (u32(24)))) & (u32(255)))) / 255.0f;
    var x_0 : f32 = saturate(f32(((((mat_0.base_rgba8_0) >> (u32(0)))) & (u32(255)))) / 255.0f);
    var bevel_w_0 : f32;
    if((x_0 <= 0.040449999272823334f))
    {
        bevel_w_0 = x_0 / 12.920000076293945f;
    }
    else
    {
        bevel_w_0 = pow((x_0 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_1 : f32 = saturate(_S21);
    var _S24 : f32;
    if((x_1 <= 0.040449999272823334f))
    {
        _S24 = x_1 / 12.920000076293945f;
    }
    else
    {
        _S24 = pow((x_1 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_2 : f32 = saturate(_S22);
    var _S25 : f32;
    if((x_2 <= 0.040449999272823334f))
    {
        _S25 = x_2 / 12.920000076293945f;
    }
    else
    {
        _S25 = pow((x_2 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var albedo_0 : vec3<f32> = vec4<f32>(vec3<f32>(bevel_w_0, _S24, _S25), _S23).xyz;
    var p_abs_0 : vec3<f32> = _S14.p_rel_0 + frame_0.origin_and_time_0.xyz;
    var _S26 : f32 = _S14.n_geo_0.y;
    var _S27 : f32 = abs(_S26);
    var t_u_0 : vec3<f32>;
    var t_v_0 : vec3<f32>;
    if((_S27 > 0.5f))
    {
        const _S28 : vec3<f32> = vec3<f32>(0.0f, 0.0f, 1.0f);
        t_u_0 = vec3<f32>(1.0f, 0.0f, 0.0f);
        t_v_0 = _S28;
    }
    else
    {
        if(((abs(_S14.n_geo_0.x)) > 0.5f))
        {
            const _S29 : vec3<f32> = vec3<f32>(0.0f, 1.0f, 0.0f);
            t_u_0 = vec3<f32>(0.0f, 0.0f, 1.0f);
            t_v_0 = _S29;
        }
        else
        {
            const _S30 : vec3<f32> = vec3<f32>(0.0f, 1.0f, 0.0f);
            t_u_0 = vec3<f32>(1.0f, 0.0f, 0.0f);
            t_v_0 = _S30;
        }
    }
    var _S31 : f32 = dot(p_abs_0, t_u_0);
    var _S32 : f32 = dot(p_abs_0, t_v_0);
    var face_uv_0 : vec2<f32> = vec2<f32>(_S31, _S32);
    var _S33 : vec3<f32> = vec3<f32>(2.0f);
    var _S34 : vec3<i32> = vec3<i32>(floor((p_abs_0 - _S14.n_geo_0 * vec3<f32>(0.0010000000474974513f)) * _S33));
    var _S35 : u32 = frame_0.counts_and_buf_ids1_0.y;
    var _S36 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(_S35);
    var _S37 : vec2<f32> = vec2<f32>(16.0f);
    var grid_0 : vec2<f32> = face_uv_0 * _S37;
    var _S38 : vec2<i32> = vec2<i32>(floor(grid_0));
    var _S39 : i32 = _S38.x;
    var _S40 : i32 = _S38.y;
    var flip_0 : bool = ((((_S39 ^ (_S40))) & (i32(1)))) != i32(0);
    var f_0 : vec2<f32> = fract(grid_0);
    var _S41 : f32 = f_0.y;
    if(flip_0)
    {
        bevel_w_0 = 1.0f - f_0.x;
    }
    else
    {
        bevel_w_0 = f_0.x;
    }
    var upper_0 : bool = (_S41 > bevel_w_0);
    var center_1 : vec2<f32>;
    var _S42 : vec2<f32>;
    if(upper_0)
    {
        _S42 = vec2<f32>(0.3333333432674408f, 0.66666668653488159f);
    }
    else
    {
        _S42 = vec2<f32>(0.66666668653488159f, 0.3333333432674408f);
    }
    center_1 = _S42;
    if(flip_0)
    {
        center_1[i32(0)] = 1.0f - center_1.x;
    }
    var h_0 : u32 = ((((u32(_S39) * u32(2654435769)) ^ ((u32(_S40) * u32(2246822507))))) ^ ((select(u32(0), u32(1), upper_0) * u32(3266489909))));
    var h_1 : u32 = ((h_0 ^ (((h_0 >> (u32(16))))))) * u32(2146121005);
    var h_2 : u32 = (h_1 ^ (((h_1 >> (u32(15))))));
    var tri_0 : Trixel_0;
    tri_0.center_0 = (vec2<f32>(_S38) + center_1) / _S37;
    tri_0.noise_0 = f32((h_2 & (u32(65535)))) / 32767.5f - 1.0f;
    tri_0.fade_0 = 1.0f - smoothstep(0.34999999403953552f, 1.1499999761581421f, max(length((fwidth((grid_0)))), 9.9999997473787516e-05f));
    var _S43 : Trixel_0 = tri_0;
    var bank_0 : bool;
    if(mat_slot_0 == u32(2))
    {
        var _S44 : f32 = p_abs_0.z;
        if((_S44 >= 56.0f))
        {
            bank_0 = (_S44 <= 57.0f);
        }
        else
        {
            bank_0 = false;
        }
        if(bank_0)
        {
            bank_0 = true;
        }
        else
        {
            if((_S44 >= 71.0f))
            {
                bank_0 = (_S44 <= 72.0f);
            }
            else
            {
                bank_0 = false;
            }
        }
    }
    else
    {
        bank_0 = false;
    }
    if(bank_0)
    {
        bank_0 = ((p_abs_0.y) <= 4.0f);
    }
    else
    {
        bank_0 = false;
    }
    var soil_0 : bool = mat_slot_0 == u32(1);
    var natural_0 : bool;
    if(soil_0)
    {
        natural_0 = true;
    }
    else
    {
        natural_0 = bank_0;
    }
    if(natural_0)
    {
        natural_0 = true;
    }
    else
    {
        natural_0 = mat_slot_0 == u32(7);
    }
    var jitter_0 : f32 = _S43.noise_0 * _S43.fade_0;
    var turf_0 : bool;
    if(soil_0)
    {
        turf_0 = true;
    }
    else
    {
        turf_0 = bank_0;
    }
    var albedo_1 : vec3<f32>;
    if(turf_0)
    {
        var _S45 : vec3<i32> = _S34 + vec3<i32>(i32(0), i32(1), i32(0));
        loop
        {
            loop
            {
                var _S46 : i32 = _S45.x;
                if((_S46 < i32(0)))
                {
                    turf_0 = true;
                }
                else
                {
                    turf_0 = (_S46 >= i32(256));
                }
                if(turf_0)
                {
                    turf_0 = true;
                }
                else
                {
                    turf_0 = ((_S45.y) < i32(0));
                }
                if(turf_0)
                {
                    turf_0 = true;
                }
                else
                {
                    turf_0 = ((_S45.y) >= i32(64));
                }
                if(turf_0)
                {
                    turf_0 = true;
                }
                else
                {
                    turf_0 = ((_S45.z) < i32(0));
                }
                if(turf_0)
                {
                    turf_0 = true;
                }
                else
                {
                    turf_0 = ((_S45.z) >= i32(256));
                }
                if(turf_0)
                {
                    turf_0 = false;
                    break;
                }
                var _S47 : u32 = u32(_S46);
                var _S48 : u32 = u32(_S45.y);
                var _S49 : u32 = u32(_S45.z);
                turf_0 = (((((HgfxBuf_Load_2(_S36, (((((((((_S47 >> (u32(5)))) + u32(8) * (((_S48 >> (u32(5)))) + u32(2) * ((_S49 >> (u32(5)))))) << (u32(10)))) | (((((_S48 & (u32(31)))) << (u32(5))))))) | (((_S47 & (u32(31))))))) * u32(4))) >> (((_S49 & (u32(31))))))) & (u32(1)))) != u32(0);
                break;
            }
            break;
        }
        var openTop_0 : bool = !turf_0;
        if(soil_0)
        {
            turf_0 = true;
        }
        else
        {
            turf_0 = ((p_abs_0.z) < 56.549999237060547f);
        }
        if(turf_0)
        {
            turf_0 = true;
        }
        else
        {
            turf_0 = ((p_abs_0.z) > 71.449996948242188f);
        }
        if(turf_0)
        {
            turf_0 = true;
        }
        else
        {
            turf_0 = ((fract(p_abs_0.x / 16.0f)) < 0.63999998569488525f);
        }
        var _S50 : bool;
        if(turf_0)
        {
            _S50 = (_S26 > 0.5f);
        }
        else
        {
            _S50 = false;
        }
        if(_S50)
        {
            bevel_w_0 = 1.0f;
        }
        else
        {
            bevel_w_0 = 0.0f;
        }
        if(turf_0)
        {
            turf_0 = (_S27 < 0.5f);
        }
        else
        {
            turf_0 = false;
        }
        if(turf_0)
        {
            turf_0 = openTop_0;
        }
        else
        {
            turf_0 = false;
        }
        if(turf_0)
        {
            if(((f32(_S34.y + i32(1)) * 0.5f - _S43.center_0.y) < ((2.5f + 0.5f * _S43.noise_0) / 16.0f)))
            {
                bevel_w_0 = _S43.fade_0;
            }
            else
            {
                bevel_w_0 = 0.0f;
            }
        }
        var x_3 : f32 = saturate(0.44999998807907104f);
        if((x_3 <= 0.040449999272823334f))
        {
            _S24 = x_3 / 12.920000076293945f;
        }
        else
        {
            _S24 = pow((x_3 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_4 : f32 = saturate(0.55000001192092896f);
        if((x_4 <= 0.040449999272823334f))
        {
            _S25 = x_4 / 12.920000076293945f;
        }
        else
        {
            _S25 = pow((x_4 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_5 : f32 = saturate(0.31000000238418579f);
        var _S51 : f32;
        if((x_5 <= 0.040449999272823334f))
        {
            _S51 = x_5 / 12.920000076293945f;
        }
        else
        {
            _S51 = pow((x_5 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        albedo_1 = mix(albedo_0, vec3<f32>(_S24, _S25, _S51), vec3<f32>(bevel_w_0));
    }
    else
    {
        albedo_1 = albedo_0;
    }
    var bounce_0 : vec3<f32>;
    if(natural_0)
    {
        bounce_0 = vec3<f32>(0.11999999731779099f, 0.10000000149011612f, 0.079999998211860657f);
    }
    else
    {
        bounce_0 = vec3<f32>(0.029999999329447746f, 0.027000000700354576f, 0.024000000208616257f);
    }
    var _S52 : vec3<f32> = vec3<f32>(1.0f);
    var albedo_2 : vec3<f32> = albedo_1 * (_S52 + vec3<f32>(jitter_0) * bounce_0);
    if(natural_0)
    {
        turf_0 = ((_S43.noise_0) > 0.93999999761581421f);
    }
    else
    {
        turf_0 = false;
    }
    if(turf_0)
    {
        albedo_1 = albedo_2 * vec3<f32>((1.0f + 0.10999999940395355f * _S43.fade_0));
    }
    else
    {
        albedo_1 = albedo_2;
    }
    if(!natural_0)
    {
        natural_0 = (((mat_0.flags_1) & (u32(5)))) != u32(0);
    }
    else
    {
        natural_0 = false;
    }
    if(natural_0)
    {
        natural_0 = ((_S43.fade_0) > 0.0f);
    }
    else
    {
        natural_0 = false;
    }
    var k_0 : i32;
    if(natural_0)
    {
        var offset_0 : vec2<f32> = fract(face_uv_0 * vec2<f32>(2.0f)) - vec2<f32>(0.5f);
        var _S53 : vec3<i32> = vec3<i32>(t_u_0);
        var _S54 : f32 = offset_0.x;
        if((_S54 < 0.0f))
        {
            k_0 = i32(-1);
        }
        else
        {
            k_0 = i32(1);
        }
        var du_0 : vec3<i32> = _S53 * vec3<i32>(k_0);
        var _S55 : vec3<i32> = vec3<i32>(t_v_0);
        var _S56 : f32 = offset_0.y;
        if((_S56 < 0.0f))
        {
            k_0 = i32(-1);
        }
        else
        {
            k_0 = i32(1);
        }
        var dv_0 : vec3<i32> = _S55 * vec3<i32>(k_0);
        var _S57 : vec3<i32> = _S34 + du_0;
        loop
        {
            loop
            {
                var _S58 : i32 = _S57.x;
                _S15 = _S58;
                var _S59 : bool = (_S58 < i32(0));
                _S16 = _S59;
                if(_S59)
                {
                    natural_0 = true;
                }
                else
                {
                    natural_0 = (_S58 >= i32(256));
                }
                if(natural_0)
                {
                    natural_0 = true;
                }
                else
                {
                    natural_0 = ((_S57.y) < i32(0));
                }
                if(natural_0)
                {
                    natural_0 = true;
                }
                else
                {
                    natural_0 = ((_S57.y) >= i32(64));
                }
                if(natural_0)
                {
                    natural_0 = true;
                }
                else
                {
                    natural_0 = ((_S57.z) < i32(0));
                }
                if(natural_0)
                {
                    natural_0 = true;
                }
                else
                {
                    natural_0 = ((_S57.z) >= i32(256));
                }
                if(natural_0)
                {
                    natural_0 = false;
                    break;
                }
                var _S60 : u32 = u32(_S58);
                var _S61 : u32 = u32(_S57.y);
                var _S62 : u32 = u32(_S57.z);
                natural_0 = (((((HgfxBuf_Load_2(_S36, u32(524288) + (((((((((_S60 >> (u32(5)))) + u32(8) * (((_S61 >> (u32(5)))) + u32(2) * ((_S62 >> (u32(5)))))) << (u32(10)))) | (((((_S61 & (u32(31)))) << (u32(5))))))) | (((_S60 & (u32(31))))))) * u32(4))) >> (((_S62 & (u32(31))))))) & (u32(1)))) != u32(0);
                break;
            }
            if(natural_0)
            {
                loop
                {
                    loop
                    {
                        if(_S16)
                        {
                            natural_0 = true;
                        }
                        else
                        {
                            natural_0 = (_S15 >= i32(256));
                        }
                        if(natural_0)
                        {
                            natural_0 = true;
                        }
                        else
                        {
                            natural_0 = ((_S57.y) < i32(0));
                        }
                        if(natural_0)
                        {
                            natural_0 = true;
                        }
                        else
                        {
                            natural_0 = ((_S57.y) >= i32(64));
                        }
                        if(natural_0)
                        {
                            natural_0 = true;
                        }
                        else
                        {
                            natural_0 = ((_S57.z) < i32(0));
                        }
                        if(natural_0)
                        {
                            natural_0 = true;
                        }
                        else
                        {
                            natural_0 = ((_S57.z) >= i32(256));
                        }
                        if(natural_0)
                        {
                            natural_0 = false;
                            break;
                        }
                        var _S63 : u32 = u32(_S15);
                        var _S64 : u32 = u32(_S57.y);
                        var _S65 : u32 = u32(_S57.z);
                        natural_0 = (((((HgfxBuf_Load_2(_S36, (((((((((_S63 >> (u32(5)))) + u32(8) * (((_S64 >> (u32(5)))) + u32(2) * ((_S65 >> (u32(5)))))) << (u32(10)))) | (((((_S64 & (u32(31)))) << (u32(5))))))) | (((_S63 & (u32(31))))))) * u32(4))) >> (((_S65 & (u32(31))))))) & (u32(1)))) != u32(0);
                        break;
                    }
                    break;
                }
                natural_0 = !natural_0;
            }
            else
            {
                natural_0 = false;
            }
            break;
        }
        if(natural_0)
        {
            bevel_w_0 = abs(_S54) * 2.0f;
        }
        else
        {
            bevel_w_0 = 0.0f;
        }
        var _S66 : vec3<i32> = _S34 + dv_0;
        loop
        {
            loop
            {
                var _S67 : i32 = _S66.x;
                _S17 = _S67;
                var _S68 : bool = (_S67 < i32(0));
                _S18 = _S68;
                if(_S68)
                {
                    natural_0 = true;
                }
                else
                {
                    natural_0 = (_S67 >= i32(256));
                }
                if(natural_0)
                {
                    natural_0 = true;
                }
                else
                {
                    natural_0 = ((_S66.y) < i32(0));
                }
                if(natural_0)
                {
                    natural_0 = true;
                }
                else
                {
                    natural_0 = ((_S66.y) >= i32(64));
                }
                if(natural_0)
                {
                    natural_0 = true;
                }
                else
                {
                    natural_0 = ((_S66.z) < i32(0));
                }
                if(natural_0)
                {
                    natural_0 = true;
                }
                else
                {
                    natural_0 = ((_S66.z) >= i32(256));
                }
                if(natural_0)
                {
                    natural_0 = false;
                    break;
                }
                var _S69 : u32 = u32(_S67);
                var _S70 : u32 = u32(_S66.y);
                var _S71 : u32 = u32(_S66.z);
                natural_0 = (((((HgfxBuf_Load_2(_S36, u32(524288) + (((((((((_S69 >> (u32(5)))) + u32(8) * (((_S70 >> (u32(5)))) + u32(2) * ((_S71 >> (u32(5)))))) << (u32(10)))) | (((((_S70 & (u32(31)))) << (u32(5))))))) | (((_S69 & (u32(31))))))) * u32(4))) >> (((_S71 & (u32(31))))))) & (u32(1)))) != u32(0);
                break;
            }
            if(natural_0)
            {
                loop
                {
                    loop
                    {
                        if(_S18)
                        {
                            natural_0 = true;
                        }
                        else
                        {
                            natural_0 = (_S17 >= i32(256));
                        }
                        if(natural_0)
                        {
                            natural_0 = true;
                        }
                        else
                        {
                            natural_0 = ((_S66.y) < i32(0));
                        }
                        if(natural_0)
                        {
                            natural_0 = true;
                        }
                        else
                        {
                            natural_0 = ((_S66.y) >= i32(64));
                        }
                        if(natural_0)
                        {
                            natural_0 = true;
                        }
                        else
                        {
                            natural_0 = ((_S66.z) < i32(0));
                        }
                        if(natural_0)
                        {
                            natural_0 = true;
                        }
                        else
                        {
                            natural_0 = ((_S66.z) >= i32(256));
                        }
                        if(natural_0)
                        {
                            natural_0 = false;
                            break;
                        }
                        var _S72 : u32 = u32(_S17);
                        var _S73 : u32 = u32(_S66.y);
                        var _S74 : u32 = u32(_S66.z);
                        natural_0 = (((((HgfxBuf_Load_2(_S36, (((((((((_S72 >> (u32(5)))) + u32(8) * (((_S73 >> (u32(5)))) + u32(2) * ((_S74 >> (u32(5)))))) << (u32(10)))) | (((((_S73 & (u32(31)))) << (u32(5))))))) | (((_S72 & (u32(31))))))) * u32(4))) >> (((_S74 & (u32(31))))))) & (u32(1)))) != u32(0);
                        break;
                    }
                    break;
                }
                natural_0 = !natural_0;
            }
            else
            {
                natural_0 = false;
            }
            break;
        }
        if(natural_0)
        {
            _S24 = abs(_S56) * 2.0f;
        }
        else
        {
            _S24 = 0.0f;
        }
        albedo_1 = albedo_1 * vec3<f32>((1.0f - 0.55000001192092896f * _S43.fade_0 * step(1.0499999523162842f - max(bevel_w_0, _S24) * 0.92000001668930054f, _S43.noise_0)));
    }
    if(!bank_0)
    {
        bank_0 = (((mat_0.flags_1) & (u32(1)))) != u32(0);
    }
    else
    {
        bank_0 = false;
    }
    if(bank_0)
    {
        const period_0 : vec2<f32> = vec2<f32>(2.4000000953674316f, 1.2000000476837158f);
        var cell_uv_0 : vec2<f32> = fract(face_uv_0 / period_0);
        var _S75 : vec2<f32> = vec2<f32>(0.5f);
        var d2_0 : vec2<f32> = (_S75 - abs(cell_uv_0 - _S75)) * period_0;
        var _S76 : vec2<f32> = max((fwidth((face_uv_0))), vec2<f32>(9.9999997473787516e-06f, 9.9999997473787516e-06f));
        var _S77 : f32 = _S76.x;
        var _S78 : f32 = _S76.y;
        var detail_fade_0 : f32 = smoothstep(2.5f, 5.0f, min(2.4000000953674316f / _S77, 1.2000000476837158f / _S78));
        var _S79 : f32 = max(0.5f * min(_S77, _S78), 9.9999997473787516e-05f);
        var local_m_0 : vec2<f32> = cell_uv_0 * period_0;
        const inset_0 : vec2<f32> = vec2<f32>(0.10000000149011612f, 0.10000000149011612f);
        var h_3 : f32 = fract(sin(dot(floor(face_uv_0 / period_0), vec2<f32>(127.09999847412109f, 311.70001220703125f))) * 43758.546875f) * 2.0f - 1.0f;
        var _S80 : f32 = 0.019999999552965164f * h_3;
        albedo_1 = albedo_1 * vec3<f32>(1.0f + _S80, 1.0f + 0.004999999888241291f * h_3, 1.0f - _S80) * vec3<f32>(((1.0f - 0.10000000149011612f * ((1.0f - smoothstep(0.0060000000521540642f - _S79, 0.0060000000521540642f + _S79, min(d2_0.x, d2_0.y))) * detail_fade_0)) * (1.0f - 0.37999999523162842f * ((1.0f - smoothstep(0.012000000104308128f - _S79, 0.012000000104308128f + _S79, length(min(abs(local_m_0 - inset_0), abs(local_m_0 - (period_0 - inset_0)))))) * detail_fade_0))));
    }
    else
    {
        if((((mat_0.flags_1) & (u32(2)))) != u32(0))
        {
            const period_1 : vec2<f32> = vec2<f32>(0.5f, 0.25f);
            var b_uv_0 : vec2<f32> = vec2<f32>(_S31 + 0.25f * fract(floor(_S32 / 0.25f) * 0.5f) * 2.0f, _S32);
            var _S81 : vec2<f32> = vec2<f32>(0.5f);
            var d2_1 : vec2<f32> = (_S81 - abs(fract(b_uv_0 / period_1) - _S81)) * period_1;
            var _S82 : f32 = min(d2_1.x, d2_1.y);
            var _S83 : vec2<f32> = max((fwidth((face_uv_0))), vec2<f32>(9.9999997473787516e-06f, 9.9999997473787516e-06f));
            var _S84 : f32 = max((fwidth((_S82))), 9.9999997473787516e-05f);
            albedo_1 = albedo_1 * vec3<f32>(((1.0f + 0.029999999329447746f * (fract(sin(dot(floor(b_uv_0 / period_1), vec2<f32>(91.699996948242188f, 241.30000305175781f))) * 43758.546875f) * 2.0f - 1.0f)) * (1.0f - 0.10000000149011612f * ((1.0f - smoothstep(0.0060000000521540642f - _S84, 0.0060000000521540642f + _S84, _S82)) * smoothstep(2.5f, 5.0f, min(0.5f / _S83.x, 0.25f / _S83.y))))));
        }
        else
        {
            if((((mat_0.flags_1) & (u32(4)))) != u32(0))
            {
                const period_2 : vec2<f32> = vec2<f32>(2.0f, 1.0f);
                var _S85 : vec2<f32> = vec2<f32>(0.5f);
                var d2_2 : vec2<f32> = (_S85 - abs(fract(face_uv_0 / period_2) - _S85)) * period_2;
                var _S86 : f32 = min(d2_2.x, d2_2.y);
                var _S87 : vec2<f32> = max((fwidth((face_uv_0))), vec2<f32>(9.9999997473787516e-06f, 9.9999997473787516e-06f));
                var _S88 : f32 = max((fwidth((_S86))), 9.9999997473787516e-05f);
                albedo_1 = albedo_1 * vec3<f32>((1.0f - 0.079999998211860657f * ((1.0f - smoothstep(0.004999999888241291f - _S88, 0.004999999888241291f + _S88, _S86)) * smoothstep(2.5f, 5.0f, min(2.0f / _S87.x, 1.0f / _S87.y)))));
            }
        }
    }
    var _S89 : i32 = _S34.x;
    if((_S89 >= i32(0)))
    {
        bank_0 = (_S89 < i32(256));
    }
    else
    {
        bank_0 = false;
    }
    if(bank_0)
    {
        bank_0 = ((_S34.y) >= i32(0));
    }
    else
    {
        bank_0 = false;
    }
    if(bank_0)
    {
        bank_0 = ((_S34.y) < i32(64));
    }
    else
    {
        bank_0 = false;
    }
    if(bank_0)
    {
        bank_0 = ((_S34.z) >= i32(0));
    }
    else
    {
        bank_0 = false;
    }
    if(bank_0)
    {
        bank_0 = ((_S34.z) < i32(256));
    }
    else
    {
        bank_0 = false;
    }
    if(bank_0)
    {
        bank_0 = (g_pc_0.stream_c_id_0) != u32(0);
    }
    else
    {
        bank_0 = false;
    }
    if(bank_0)
    {
        bank_0 = (frame_0.counts_and_buf_ids1_0.w) != u32(0);
    }
    else
    {
        bank_0 = false;
    }
    var j_0 : u32;
    if(bank_0)
    {
        var chunk_idx_0 : u32 = ((u32(_S89) >> (u32(5)))) + u32(8) * (((u32(_S34.y) >> (u32(5)))) + u32(2) * ((u32(_S34.z) >> (u32(5)))));
        var mask_0 : u32 = ((HgfxBuf_Load_2(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_c_id_0), chunk_idx_0 * u32(4))) & (u32(65535)));
        if(mask_0 != u32(0))
        {
            var _S90 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(frame_0.counts_and_buf_ids1_0.w);
            var _S91 : HgfxTex_0 = HgfxTexTable_operatorx5Bx5D_get_0(frame_0.tex_and_buf_ids0_0.w);
            var _S92 : HgfxSampler_0 = HgfxSmpTable_operatorx5Bx5D_get_0(g_pc_0.param0_0);
            j_0 = mask_0;
            loop
            {
                if(j_0 != u32(0))
                {
                }
                else
                {
                    break;
                }
                var mask_1 : u32 = (j_0 & ((j_0 - u32(1))));
                var d_0 : SdfDecal_0 = HgfxBuf_Load_1(_S90, firstbitlow_0(j_0) * u32(80));
                var dn_0 : vec3<f32> = normalize(cross(d_0.edge_u_0, d_0.edge_v_0));
                if(((dot(dn_0, _S14.n_geo_0)) > 0.99000000953674316f))
                {
                    var h_4 : vec3<f32> = _S14.p_rel_0 - d_0.origin_0;
                    if(((abs(dot(h_4, dn_0))) <= 0.0020000000949949026f))
                    {
                        var uu_0 : f32 = dot(h_4, d_0.edge_u_0) / max(dot(d_0.edge_u_0, d_0.edge_u_0), 9.99999997475242708e-07f);
                        var vv_0 : f32 = dot(h_4, d_0.edge_v_0) / max(dot(d_0.edge_v_0, d_0.edge_v_0), 9.99999997475242708e-07f);
                        if((uu_0 >= 0.0f))
                        {
                            bank_0 = (uu_0 <= 1.0f);
                        }
                        else
                        {
                            bank_0 = false;
                        }
                        if(bank_0)
                        {
                            natural_0 = (vv_0 >= 0.0f);
                        }
                        else
                        {
                            natural_0 = false;
                        }
                        if(natural_0)
                        {
                            turf_0 = (vv_0 <= 1.0f);
                        }
                        else
                        {
                            turf_0 = false;
                        }
                        if(turf_0)
                        {
                            var sdf_0 : f32 = HgfxTex_SampleLevel_0(_S91, _S92, vec2<f32>(mix(d_0.uv_rect_0.x, d_0.uv_rect_0.z, uu_0), mix(d_0.uv_rect_0.y, d_0.uv_rect_0.w, 1.0f - vv_0)), 0.0f).x;
                            var _S93 : f32 = max(0.75f * (fwidth((sdf_0))), 0.0039215688593685627f);
                            var cov_0 : f32 = smoothstep(d_0.edge_threshold_0 - _S93, d_0.edge_threshold_0 + _S93, sdf_0);
                            var _S94 : f32 = f32(((((d_0.color_rgba_0) >> (u32(8)))) & (u32(255)))) / 255.0f;
                            var _S95 : f32 = f32(((((d_0.color_rgba_0) >> (u32(16)))) & (u32(255)))) / 255.0f;
                            var _S96 : f32 = f32(((((d_0.color_rgba_0) >> (u32(24)))) & (u32(255)))) / 255.0f;
                            var x_6 : f32 = saturate(f32(((((d_0.color_rgba_0) >> (u32(0)))) & (u32(255)))) / 255.0f);
                            if((x_6 <= 0.040449999272823334f))
                            {
                                bevel_w_0 = x_6 / 12.920000076293945f;
                            }
                            else
                            {
                                bevel_w_0 = pow((x_6 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
                            }
                            var x_7 : f32 = saturate(_S94);
                            if((x_7 <= 0.040449999272823334f))
                            {
                                _S24 = x_7 / 12.920000076293945f;
                            }
                            else
                            {
                                _S24 = pow((x_7 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
                            }
                            var x_8 : f32 = saturate(_S95);
                            if((x_8 <= 0.040449999272823334f))
                            {
                                _S25 = x_8 / 12.920000076293945f;
                            }
                            else
                            {
                                _S25 = pow((x_8 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
                            }
                            var _S97 : vec4<f32> = vec4<f32>(vec3<f32>(bevel_w_0, _S24, _S25), _S96);
                            bounce_0 = mix(albedo_1, _S97.xyz, vec3<f32>((cov_0 * _S97.w)));
                        }
                        else
                        {
                            bounce_0 = albedo_1;
                        }
                    }
                    else
                    {
                        bounce_0 = albedo_1;
                    }
                    albedo_1 = bounce_0;
                }
                j_0 = mask_1;
            }
        }
    }
    var fu_0 : f32 = fract(_S31 * 2.0f) * 0.5f;
    var fv_0 : f32 = fract(_S32 * 2.0f) * 0.5f;
    var _S98 : bool = (fu_0 < 0.02199999988079071f);
    if(_S98)
    {
        bank_0 = true;
    }
    else
    {
        bank_0 = (fu_0 > 0.4779999852180481f);
    }
    if(bank_0)
    {
        bank_0 = true;
    }
    else
    {
        bank_0 = (fv_0 < 0.02199999988079071f);
    }
    if(bank_0)
    {
        bank_0 = true;
    }
    else
    {
        bank_0 = (fv_0 > 0.4779999852180481f);
    }
    var n_shade_0 : vec3<f32>;
    if(bank_0)
    {
        var _S99 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(_S35);
        var _S100 : vec3<i32> = vec3<i32>(round(_S14.n_geo_0));
        var _S101 : vec3<i32> = vec3<i32>(round(t_u_0));
        var _S102 : vec3<i32> = vec3<i32>(round(t_v_0));
        const bevel_dir_0 : vec3<f32> = vec3<f32>(0.0f, 0.0f, 0.0f);
        if(_S98)
        {
            var _S103 : vec3<i32> = _S34 - _S101;
            loop
            {
                loop
                {
                    var _S104 : i32 = _S103.x;
                    if((_S104 < i32(0)))
                    {
                        bank_0 = true;
                    }
                    else
                    {
                        bank_0 = (_S104 >= i32(256));
                    }
                    if(bank_0)
                    {
                        bank_0 = true;
                    }
                    else
                    {
                        bank_0 = ((_S103.y) < i32(0));
                    }
                    if(bank_0)
                    {
                        bank_0 = true;
                    }
                    else
                    {
                        bank_0 = ((_S103.y) >= i32(64));
                    }
                    if(bank_0)
                    {
                        bank_0 = true;
                    }
                    else
                    {
                        bank_0 = ((_S103.z) < i32(0));
                    }
                    if(bank_0)
                    {
                        bank_0 = true;
                    }
                    else
                    {
                        bank_0 = ((_S103.z) >= i32(256));
                    }
                    if(bank_0)
                    {
                        bank_0 = false;
                        break;
                    }
                    var _S105 : u32 = u32(_S104);
                    var _S106 : u32 = u32(_S103.y);
                    var _S107 : u32 = u32(_S103.z);
                    bank_0 = (((((HgfxBuf_Load_2(_S99, (((((((((_S105 >> (u32(5)))) + u32(8) * (((_S106 >> (u32(5)))) + u32(2) * ((_S107 >> (u32(5)))))) << (u32(10)))) | (((((_S106 & (u32(31)))) << (u32(5))))))) | (((_S105 & (u32(31))))))) * u32(4))) >> (((_S107 & (u32(31))))))) & (u32(1)))) != u32(0);
                    break;
                }
                break;
            }
            if(!bank_0)
            {
                var _S108 : vec3<i32> = _S103 + _S100;
                loop
                {
                    loop
                    {
                        var _S109 : i32 = _S108.x;
                        if((_S109 < i32(0)))
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = (_S109 >= i32(256));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S108.y) < i32(0));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S108.y) >= i32(64));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S108.z) < i32(0));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S108.z) >= i32(256));
                        }
                        if(bank_0)
                        {
                            bank_0 = false;
                            break;
                        }
                        var _S110 : u32 = u32(_S109);
                        var _S111 : u32 = u32(_S108.y);
                        var _S112 : u32 = u32(_S108.z);
                        bank_0 = (((((HgfxBuf_Load_2(_S99, (((((((((_S110 >> (u32(5)))) + u32(8) * (((_S111 >> (u32(5)))) + u32(2) * ((_S112 >> (u32(5)))))) << (u32(10)))) | (((((_S111 & (u32(31)))) << (u32(5))))))) | (((_S110 & (u32(31))))))) * u32(4))) >> (((_S112 & (u32(31))))))) & (u32(1)))) != u32(0);
                        break;
                    }
                    break;
                }
                bank_0 = !bank_0;
            }
            else
            {
                bank_0 = false;
            }
            if(bank_0)
            {
                var w_e_0 : f32 = saturate(1.0f - fu_0 / 0.02199999988079071f);
                var bevel_dir_1 : vec3<f32> = bevel_dir_0 - t_u_0 * vec3<f32>(w_e_0);
                bevel_w_0 = max(0.0f, w_e_0);
                bounce_0 = bevel_dir_1;
            }
            else
            {
                bevel_w_0 = 0.0f;
                bounce_0 = bevel_dir_0;
            }
        }
        else
        {
            if((fu_0 > 0.4779999852180481f))
            {
                var _S113 : vec3<i32> = _S34 + _S101;
                loop
                {
                    loop
                    {
                        var _S114 : i32 = _S113.x;
                        if((_S114 < i32(0)))
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = (_S114 >= i32(256));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S113.y) < i32(0));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S113.y) >= i32(64));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S113.z) < i32(0));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S113.z) >= i32(256));
                        }
                        if(bank_0)
                        {
                            bank_0 = false;
                            break;
                        }
                        var _S115 : u32 = u32(_S114);
                        var _S116 : u32 = u32(_S113.y);
                        var _S117 : u32 = u32(_S113.z);
                        bank_0 = (((((HgfxBuf_Load_2(_S99, (((((((((_S115 >> (u32(5)))) + u32(8) * (((_S116 >> (u32(5)))) + u32(2) * ((_S117 >> (u32(5)))))) << (u32(10)))) | (((((_S116 & (u32(31)))) << (u32(5))))))) | (((_S115 & (u32(31))))))) * u32(4))) >> (((_S117 & (u32(31))))))) & (u32(1)))) != u32(0);
                        break;
                    }
                    break;
                }
                if(!bank_0)
                {
                    var _S118 : vec3<i32> = _S113 + _S100;
                    loop
                    {
                        loop
                        {
                            var _S119 : i32 = _S118.x;
                            if((_S119 < i32(0)))
                            {
                                bank_0 = true;
                            }
                            else
                            {
                                bank_0 = (_S119 >= i32(256));
                            }
                            if(bank_0)
                            {
                                bank_0 = true;
                            }
                            else
                            {
                                bank_0 = ((_S118.y) < i32(0));
                            }
                            if(bank_0)
                            {
                                bank_0 = true;
                            }
                            else
                            {
                                bank_0 = ((_S118.y) >= i32(64));
                            }
                            if(bank_0)
                            {
                                bank_0 = true;
                            }
                            else
                            {
                                bank_0 = ((_S118.z) < i32(0));
                            }
                            if(bank_0)
                            {
                                bank_0 = true;
                            }
                            else
                            {
                                bank_0 = ((_S118.z) >= i32(256));
                            }
                            if(bank_0)
                            {
                                bank_0 = false;
                                break;
                            }
                            var _S120 : u32 = u32(_S119);
                            var _S121 : u32 = u32(_S118.y);
                            var _S122 : u32 = u32(_S118.z);
                            bank_0 = (((((HgfxBuf_Load_2(_S99, (((((((((_S120 >> (u32(5)))) + u32(8) * (((_S121 >> (u32(5)))) + u32(2) * ((_S122 >> (u32(5)))))) << (u32(10)))) | (((((_S121 & (u32(31)))) << (u32(5))))))) | (((_S120 & (u32(31))))))) * u32(4))) >> (((_S122 & (u32(31))))))) & (u32(1)))) != u32(0);
                            break;
                        }
                        break;
                    }
                    bank_0 = !bank_0;
                }
                else
                {
                    bank_0 = false;
                }
                if(bank_0)
                {
                    var w_e_1 : f32 = saturate(1.0f - (0.5f - fu_0) / 0.02199999988079071f);
                    var _S123 : vec3<f32> = t_u_0 * vec3<f32>(w_e_1);
                    bevel_w_0 = max(0.0f, w_e_1);
                    bounce_0 = _S123;
                }
                else
                {
                    bevel_w_0 = 0.0f;
                    bounce_0 = bevel_dir_0;
                }
            }
            else
            {
                bevel_w_0 = 0.0f;
                bounce_0 = bevel_dir_0;
            }
        }
        if((fv_0 < 0.02199999988079071f))
        {
            var _S124 : vec3<i32> = _S34 - _S102;
            loop
            {
                loop
                {
                    var _S125 : i32 = _S124.x;
                    if((_S125 < i32(0)))
                    {
                        bank_0 = true;
                    }
                    else
                    {
                        bank_0 = (_S125 >= i32(256));
                    }
                    if(bank_0)
                    {
                        bank_0 = true;
                    }
                    else
                    {
                        bank_0 = ((_S124.y) < i32(0));
                    }
                    if(bank_0)
                    {
                        bank_0 = true;
                    }
                    else
                    {
                        bank_0 = ((_S124.y) >= i32(64));
                    }
                    if(bank_0)
                    {
                        bank_0 = true;
                    }
                    else
                    {
                        bank_0 = ((_S124.z) < i32(0));
                    }
                    if(bank_0)
                    {
                        bank_0 = true;
                    }
                    else
                    {
                        bank_0 = ((_S124.z) >= i32(256));
                    }
                    if(bank_0)
                    {
                        bank_0 = false;
                        break;
                    }
                    var _S126 : u32 = u32(_S125);
                    var _S127 : u32 = u32(_S124.y);
                    var _S128 : u32 = u32(_S124.z);
                    bank_0 = (((((HgfxBuf_Load_2(_S99, (((((((((_S126 >> (u32(5)))) + u32(8) * (((_S127 >> (u32(5)))) + u32(2) * ((_S128 >> (u32(5)))))) << (u32(10)))) | (((((_S127 & (u32(31)))) << (u32(5))))))) | (((_S126 & (u32(31))))))) * u32(4))) >> (((_S128 & (u32(31))))))) & (u32(1)))) != u32(0);
                    break;
                }
                break;
            }
            if(!bank_0)
            {
                var _S129 : vec3<i32> = _S124 + _S100;
                loop
                {
                    loop
                    {
                        var _S130 : i32 = _S129.x;
                        if((_S130 < i32(0)))
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = (_S130 >= i32(256));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S129.y) < i32(0));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S129.y) >= i32(64));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S129.z) < i32(0));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S129.z) >= i32(256));
                        }
                        if(bank_0)
                        {
                            bank_0 = false;
                            break;
                        }
                        var _S131 : u32 = u32(_S130);
                        var _S132 : u32 = u32(_S129.y);
                        var _S133 : u32 = u32(_S129.z);
                        bank_0 = (((((HgfxBuf_Load_2(_S99, (((((((((_S131 >> (u32(5)))) + u32(8) * (((_S132 >> (u32(5)))) + u32(2) * ((_S133 >> (u32(5)))))) << (u32(10)))) | (((((_S132 & (u32(31)))) << (u32(5))))))) | (((_S131 & (u32(31))))))) * u32(4))) >> (((_S133 & (u32(31))))))) & (u32(1)))) != u32(0);
                        break;
                    }
                    break;
                }
                bank_0 = !bank_0;
            }
            else
            {
                bank_0 = false;
            }
            if(bank_0)
            {
                var w_e_2 : f32 = saturate(1.0f - fv_0 / 0.02199999988079071f);
                var bevel_dir_2 : vec3<f32> = bounce_0 - t_v_0 * vec3<f32>(w_e_2);
                bevel_w_0 = max(bevel_w_0, w_e_2);
                bounce_0 = bevel_dir_2;
            }
        }
        else
        {
            if((fv_0 > 0.4779999852180481f))
            {
                var _S134 : vec3<i32> = _S34 + _S102;
                loop
                {
                    loop
                    {
                        var _S135 : i32 = _S134.x;
                        if((_S135 < i32(0)))
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = (_S135 >= i32(256));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S134.y) < i32(0));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S134.y) >= i32(64));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S134.z) < i32(0));
                        }
                        if(bank_0)
                        {
                            bank_0 = true;
                        }
                        else
                        {
                            bank_0 = ((_S134.z) >= i32(256));
                        }
                        if(bank_0)
                        {
                            bank_0 = false;
                            break;
                        }
                        var _S136 : u32 = u32(_S135);
                        var _S137 : u32 = u32(_S134.y);
                        var _S138 : u32 = u32(_S134.z);
                        bank_0 = (((((HgfxBuf_Load_2(_S99, (((((((((_S136 >> (u32(5)))) + u32(8) * (((_S137 >> (u32(5)))) + u32(2) * ((_S138 >> (u32(5)))))) << (u32(10)))) | (((((_S137 & (u32(31)))) << (u32(5))))))) | (((_S136 & (u32(31))))))) * u32(4))) >> (((_S138 & (u32(31))))))) & (u32(1)))) != u32(0);
                        break;
                    }
                    break;
                }
                if(!bank_0)
                {
                    var _S139 : vec3<i32> = _S134 + _S100;
                    loop
                    {
                        loop
                        {
                            var _S140 : i32 = _S139.x;
                            if((_S140 < i32(0)))
                            {
                                bank_0 = true;
                            }
                            else
                            {
                                bank_0 = (_S140 >= i32(256));
                            }
                            if(bank_0)
                            {
                                bank_0 = true;
                            }
                            else
                            {
                                bank_0 = ((_S139.y) < i32(0));
                            }
                            if(bank_0)
                            {
                                bank_0 = true;
                            }
                            else
                            {
                                bank_0 = ((_S139.y) >= i32(64));
                            }
                            if(bank_0)
                            {
                                bank_0 = true;
                            }
                            else
                            {
                                bank_0 = ((_S139.z) < i32(0));
                            }
                            if(bank_0)
                            {
                                bank_0 = true;
                            }
                            else
                            {
                                bank_0 = ((_S139.z) >= i32(256));
                            }
                            if(bank_0)
                            {
                                bank_0 = false;
                                break;
                            }
                            var _S141 : u32 = u32(_S140);
                            var _S142 : u32 = u32(_S139.y);
                            var _S143 : u32 = u32(_S139.z);
                            bank_0 = (((((HgfxBuf_Load_2(_S99, (((((((((_S141 >> (u32(5)))) + u32(8) * (((_S142 >> (u32(5)))) + u32(2) * ((_S143 >> (u32(5)))))) << (u32(10)))) | (((((_S142 & (u32(31)))) << (u32(5))))))) | (((_S141 & (u32(31))))))) * u32(4))) >> (((_S143 & (u32(31))))))) & (u32(1)))) != u32(0);
                            break;
                        }
                        break;
                    }
                    bank_0 = !bank_0;
                }
                else
                {
                    bank_0 = false;
                }
                if(bank_0)
                {
                    var w_e_3 : f32 = saturate(1.0f - (0.5f - fv_0) / 0.02199999988079071f);
                    var bevel_dir_3 : vec3<f32> = bounce_0 + t_v_0 * vec3<f32>(w_e_3);
                    bevel_w_0 = max(bevel_w_0, w_e_3);
                    bounce_0 = bevel_dir_3;
                }
            }
        }
        if((bevel_w_0 > 0.0f))
        {
            var blen_0 : f32 = length(bounce_0);
            if((blen_0 > 9.9999997473787516e-05f))
            {
                var albedo_3 : vec3<f32> = albedo_1 * vec3<f32>((1.0f + 0.059999998658895493f * bevel_w_0));
                n_shade_0 = normalize(_S14.n_geo_0 + bounce_0 / vec3<f32>(blen_0) * vec3<f32>((0.52999997138977051f * bevel_w_0)));
                albedo_1 = albedo_3;
            }
            else
            {
                n_shade_0 = _S14.n_geo_0;
            }
        }
        else
        {
            n_shade_0 = _S14.n_geo_0;
        }
    }
    else
    {
        n_shade_0 = _S14.n_geo_0;
    }
    var _S144 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(frame_0.counts_and_buf_ids1_0.z);
    var _S145 : vec3<i32> = vec3<i32>(floor((p_abs_0 + _S14.n_geo_0 * vec3<f32>(0.05000000074505806f)) * _S33));
    var y_sample_0 : i32 = _S145.y;
    var _S146 : i32 = _S145.x;
    var _S147 : i32 = _S145.z;
    var _S148 : u32 = u32(clamp(_S147, i32(0), i32(255))) * u32(256);
    var _S149 : u32 = u32(clamp(_S146, i32(0), i32(255)));
    var byte_idx_0 : u32 = _S148 + _S149;
    if((i32(((((HgfxBuf_Load_2(_S144, ((byte_idx_0 >> (u32(2)))) * u32(4))) >> ((((byte_idx_0 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        bevel_w_0 = 1.0f;
    }
    else
    {
        bevel_w_0 = 0.0f;
    }
    var byte_idx_1 : u32 = _S148 + u32(clamp(_S146 + i32(2), i32(0), i32(255)));
    if((i32(((((HgfxBuf_Load_2(_S144, ((byte_idx_1 >> (u32(2)))) * u32(4))) >> ((((byte_idx_1 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        _S24 = 1.0f;
    }
    else
    {
        _S24 = 0.0f;
    }
    var open_0 : f32 = bevel_w_0 + _S24;
    var byte_idx_2 : u32 = _S148 + u32(clamp(_S146 - i32(2), i32(0), i32(255)));
    if((i32(((((HgfxBuf_Load_2(_S144, ((byte_idx_2 >> (u32(2)))) * u32(4))) >> ((((byte_idx_2 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        bevel_w_0 = 1.0f;
    }
    else
    {
        bevel_w_0 = 0.0f;
    }
    var open_1 : f32 = open_0 + bevel_w_0;
    var byte_idx_3 : u32 = u32(clamp(_S147 + i32(2), i32(0), i32(255))) * u32(256) + _S149;
    if((i32(((((HgfxBuf_Load_2(_S144, ((byte_idx_3 >> (u32(2)))) * u32(4))) >> ((((byte_idx_3 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        bevel_w_0 = 1.0f;
    }
    else
    {
        bevel_w_0 = 0.0f;
    }
    var open_2 : f32 = open_1 + bevel_w_0;
    var byte_idx_4 : u32 = u32(clamp(_S147 - i32(2), i32(0), i32(255))) * u32(256) + _S149;
    if((i32(((((HgfxBuf_Load_2(_S144, ((byte_idx_4 >> (u32(2)))) * u32(4))) >> ((((byte_idx_4 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        bevel_w_0 = 1.0f;
    }
    else
    {
        bevel_w_0 = 0.0f;
    }
    var _S150 : f32 = (open_2 + bevel_w_0) * 0.20000000298023224f;
    var bounce_1 : vec3<f32> = mix(vec3<f32>(0.10499999672174454f, 0.075000002980232239f, 0.057999998331069946f), vec3<f32>(0.41999998688697815f, 0.36000001430511475f, 0.30000001192092896f), vec3<f32>(_S150)) * vec3<f32>(mix(0.60000002384185791f, 1.0f, _S14.corner_ao_0));
    if((_S26 < -0.5f))
    {
        bounce_0 = bounce_1 * vec3<f32>(0.64999997615814209f);
    }
    else
    {
        bounce_0 = bounce_1;
    }
    var _S151 : HgfxTex_0 = HgfxTexTable_operatorx5Bx5D_get_0(frame_0.tex_and_buf_ids0_0.x);
    loop
    {
        var L_0 : vec3<f32> = frame_0.sun_dir_and_span_0.xyz;
        _S19 = L_0;
        var ndotl_geo_0 : f32 = dot(_S14.n_geo_0, L_0);
        _S20 = ndotl_geo_0;
        if((ndotl_geo_0 <= 0.0f))
        {
            bevel_w_0 = 0.0f;
            break;
        }
        var lp_0 : vec4<f32> = (((vec4<f32>(_S14.p_rel_0, 1.0f)) * (frame_0.light_vp_0)));
        var _S152 : f32 = 0.5f + 0.5f * lp_0.x;
        var _S153 : f32 = 0.5f - 0.5f * lp_0.y;
        var uv_1 : vec2<f32> = vec2<f32>(_S152, _S153);
        if((_S152 < 0.0f))
        {
            bank_0 = true;
        }
        else
        {
            bank_0 = (_S152 > 1.0f);
        }
        if(bank_0)
        {
            bank_0 = true;
        }
        else
        {
            bank_0 = (_S153 < 0.0f);
        }
        if(bank_0)
        {
            bank_0 = true;
        }
        else
        {
            bank_0 = (_S153 > 1.0f);
        }
        if(bank_0)
        {
            bank_0 = true;
        }
        else
        {
            bank_0 = ((lp_0.z) < 0.0f);
        }
        if(bank_0)
        {
            bank_0 = true;
        }
        else
        {
            bank_0 = ((lp_0.z) > 1.0f);
        }
        if(bank_0)
        {
            bevel_w_0 = 1.0f;
            break;
        }
        var inv_res_0 : f32 = frame_0.map_and_fog_0.y;
        var res_0 : f32 = 1.0f / max(inv_res_0, 9.99999997475242708e-07f);
        var _S154 : f32 = 224.0f * inv_res_0;
        var _S155 : f32 = 0.001500000013038516f / max(frame_0.sun_dir_and_span_0.w, 1.0f);
        var R_0 : vec3<f32> = normalize(cross(vec3<f32>(0.0f, 1.0f, 0.0f), L_0));
        var _S156 : vec3<f32> = cross(L_0, R_0);
        var _S157 : f32 = max(ndotl_geo_0, 0.079999998211860657f);
        var tex_pos_0 : vec2<f32> = uv_1 * vec2<f32>(res_0) - vec2<f32>(0.5f);
        var _S158 : vec2<i32> = vec2<i32>(floor(tex_pos_0));
        var f_1 : vec2<f32> = tex_pos_0 - vec2<f32>(_S158);
        var _S159 : i32 = i32(res_0) - i32(1);
        var vis_0 : array<f32, i32(4)>;
        k_0 = i32(0);
        loop
        {
            if((k_0 < i32(4)))
            {
            }
            else
            {
                break;
            }
            var ox_0 : i32 = (k_0 & (i32(1)));
            var oy_0 : i32 = (k_0 >> (u32(1)));
            var ij_0 : vec2<i32> = _S158 + vec2<i32>(ox_0, oy_0);
            if((any(((ij_0 < vec2<i32>(i32(0)))))))
            {
                bank_0 = true;
            }
            else
            {
                bank_0 = (any(((ij_0 > vec2<i32>(_S159)))));
            }
            if(bank_0)
            {
                vis_0[k_0] = 1.0f;
                k_0 = k_0 + i32(1);
                continue;
            }
            var q_0 : vec3<f32> = vec3<f32>(_S154) * (R_0 * vec3<f32>((f32(ox_0) - f_1.x)) - _S156 * vec3<f32>((f32(oy_0) - f_1.y)));
            var _S160 : i32 = k_0;
            if((((((vec4<f32>(_S14.p_rel_0 + q_0 - L_0 * vec3<f32>((dot(_S14.n_geo_0, q_0) / _S157)), 1.0f)) * (frame_0.light_vp_0))).z) <= (HgfxTex_Load_0(_S151, vec3<i32>(ij_0, i32(0))).x + _S155)))
            {
                bevel_w_0 = 1.0f;
            }
            else
            {
                bevel_w_0 = 0.0f;
            }
            vis_0[_S160] = bevel_w_0;
            k_0 = k_0 + i32(1);
        }
        var _S161 : f32 = f_1.x;
        bevel_w_0 = mix(mix(vis_0[i32(0)], vis_0[i32(1)], _S161), mix(vis_0[i32(2)], vis_0[i32(3)], _S161), f_1.y);
        break;
    }
    var sun_diff_0 : f32 = bevel_w_0 * smoothstep(0.0f, 0.079999998211860657f, _S20) * max(dot(n_shade_0, _S19), 0.0f);
    var _S162 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(frame_0.tex_and_buf_ids0_0.y);
    var _S163 : u32 = frame_0.counts_and_buf_ids1_0.x;
    loop
    {
        var _S164 : vec3<f32> = vec3<f32>(vec3<i32>(i32(0)));
        j_0 = u32(0);
        sum_0 = _S164;
        loop
        {
            if((j_0 < (min(_S163, u32(8)))))
            {
            }
            else
            {
                break;
            }
            var _S165 : u32 = j_0 * u32(32);
            var center_2 : vec4<f32> = HgfxBuf_Load_0(_S162, _S165);
            var delta_0 : vec3<f32> = center_2.xyz - _S14.p_rel_0;
            var d2_3 : f32 = dot(delta_0, delta_0);
            var _S166 : f32 = center_2.w;
            var u_0 : f32 = d2_3 / (_S166 * _S166);
            if((u_0 >= 1.0f))
            {
                j_0 = j_0 + u32(1);
                continue;
            }
            var color_0 : vec4<f32> = HgfxBuf_Load_0(_S162, _S165 + u32(16));
            var _S167 : vec3<f32> = vec3<f32>((1.0f - u_0 * u_0));
            sum_0 = sum_0 + color_0.xyz * vec3<f32>(color_0.w) * _S167 * _S167 / vec3<f32>(max(d2_3, 0.15999999642372131f)) * vec3<f32>(mix(saturate(dot(n_shade_0, delta_0 * vec3<f32>(inverseSqrt(max(d2_3, 9.9999997473787516e-06f))))), 1.0f, 0.0f));
            j_0 = j_0 + u32(1);
        }
        break;
    }
    var lit_rgb_0 : vec3<f32> = albedo_1 * (sum_0 + bounce_0 + vec3<f32>(sun_diff_0) * frame_0.sun_color_and_intensity_0.xyz * vec3<f32>(frame_0.sun_color_and_intensity_0.w));
    var _S168 : f32 = p_abs_0.z;
    if((_S168 >= 56.5f))
    {
        bank_0 = (_S168 <= 71.5f);
    }
    else
    {
        bank_0 = false;
    }
    if(bank_0)
    {
        bank_0 = ((p_abs_0.y) >= 2.2000000476837158f);
    }
    else
    {
        bank_0 = false;
    }
    if(bank_0)
    {
        bank_0 = ((p_abs_0.y) <= 2.5499999523162842f);
    }
    else
    {
        bank_0 = false;
    }
    if(bank_0)
    {
        bank_0 = (_S27 < 0.5f);
    }
    else
    {
        bank_0 = false;
    }
    if(bank_0)
    {
        bank_0 = (bevel_w_0 > 0.0f);
    }
    else
    {
        bank_0 = false;
    }
    var lit_rgb_1 : vec3<f32>;
    if(bank_0)
    {
        var t_0 : f32 = frame_0.origin_and_time_0.w;
        lit_rgb_1 = lit_rgb_0 + vec3<f32>(0.75f, 1.0f, 0.85000002384185791f) * vec3<f32>((0.039999999105930328f * pow(saturate(1.0f - abs(sin(4.0999999046325684f * p_abs_0.x + 0.69999998807907104f * t_0) + 0.63999998569488525f * sin(5.3000001907348633f * _S168 - 1.1000000238418579f * t_0))), 8.0f) * (1.0f - smoothstep(2.2000000476837158f, 2.5499999523162842f, p_abs_0.y)) * bevel_w_0));
    }
    else
    {
        lit_rgb_1 = lit_rgb_0;
    }
    var dist_0 : f32 = length(_S14.p_rel_0 - cam_0.cam_eye_0.xyz);
    var _S169 : f32 = frame_0.map_and_fog_0.w;
    var _S170 : f32 = min(0.2199999988079071f, 1.0f - exp(- _S169 * max(dist_0 - 20.0f, 0.0f)));
    var x_9 : f32 = saturate(0.74117648601531982f);
    if((x_9 <= 0.040449999272823334f))
    {
        bevel_w_0 = x_9 / 12.920000076293945f;
    }
    else
    {
        bevel_w_0 = pow((x_9 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_10 : f32 = saturate(0.85098040103912354f);
    if((x_10 <= 0.040449999272823334f))
    {
        _S24 = x_10 / 12.920000076293945f;
    }
    else
    {
        _S24 = pow((x_10 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_11 : f32 = saturate(0.90980392694473267f);
    if((x_11 <= 0.040449999272823334f))
    {
        _S25 = x_11 / 12.920000076293945f;
    }
    else
    {
        _S25 = pow((x_11 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S171 : vec2<f32> = clip_pos_0.xy;
    var _S172 : vec3<f32> = max(mix(lit_rgb_1, vec3<f32>(bevel_w_0, _S24, _S25), vec3<f32>(_S170)), vec3<f32>(0.0f, 0.0f, 0.0f));
    var _S173 : vec3<f32> = vec3<f32>(0.80000001192092896f);
    var _S174 : vec3<f32> = vec3<f32>(0.20000000298023224f);
    var compressed_0 : vec3<f32> = _S173 + _S174 * (_S52 - exp(- (_S172 - _S173) / _S174));
    var _S175 : f32 = _S172.x;
    if((_S175 <= 0.80000001192092896f))
    {
        bevel_w_0 = _S175;
    }
    else
    {
        bevel_w_0 = compressed_0.x;
    }
    var _S176 : f32 = _S172.y;
    if((_S176 <= 0.80000001192092896f))
    {
        _S24 = _S176;
    }
    else
    {
        _S24 = compressed_0.y;
    }
    var _S177 : f32 = _S172.z;
    if((_S177 <= 0.80000001192092896f))
    {
        _S25 = _S177;
    }
    else
    {
        _S25 = compressed_0.z;
    }
    var delta_1 : f32 = (fract(52.982917785644531f * fract(dot(floor(_S171), vec2<f32>(0.067110560834407806f, 0.0058371499180793762f)))) - 0.5f) / 255.0f;
    var x_12 : f32 = saturate(bevel_w_0);
    if((x_12 <= 0.0031308000907301903f))
    {
        bevel_w_0 = x_12 * 12.920000076293945f;
    }
    else
    {
        bevel_w_0 = 1.0549999475479126f * pow(x_12, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_13 : f32 = saturate(_S24);
    if((x_13 <= 0.0031308000907301903f))
    {
        _S24 = x_13 * 12.920000076293945f;
    }
    else
    {
        _S24 = 1.0549999475479126f * pow(x_13, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_14 : f32 = saturate(_S25);
    if((x_14 <= 0.0031308000907301903f))
    {
        _S25 = x_14 * 12.920000076293945f;
    }
    else
    {
        _S25 = 1.0549999475479126f * pow(x_14, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var _S178 : vec3<f32> = saturate(vec3<f32>(bevel_w_0, _S24, _S25) + vec3<f32>(delta_1));
    var x_15 : f32 = saturate(_S178.x);
    if((x_15 <= 0.040449999272823334f))
    {
        bevel_w_0 = x_15 / 12.920000076293945f;
    }
    else
    {
        bevel_w_0 = pow((x_15 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_16 : f32 = saturate(_S178.y);
    if((x_16 <= 0.040449999272823334f))
    {
        _S24 = x_16 / 12.920000076293945f;
    }
    else
    {
        _S24 = pow((x_16 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_17 : f32 = saturate(_S178.z);
    if((x_17 <= 0.040449999272823334f))
    {
        _S25 = x_17 / 12.920000076293945f;
    }
    else
    {
        _S25 = pow((x_17 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S179 : pixelOutput_0 = pixelOutput_0( vec4<f32>(vec3<f32>(bevel_w_0, _S24, _S25), 1.0f) );
    return _S179;
}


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

@binding(4) @group(0) var hgfx_t1_0 : texture_2d<f32>;

@binding(5) @group(0) var hgfx_t2_0 : texture_2d<f32>;

@binding(6) @group(0) var hgfx_t3_0 : texture_2d<f32>;

@binding(7) @group(0) var hgfx_t4_0 : texture_2d<f32>;

@binding(8) @group(0) var hgfx_t5_0 : texture_2d<f32>;

@binding(9) @group(0) var hgfx_t6_0 : texture_2d<f32>;

@binding(10) @group(0) var hgfx_t7_0 : texture_2d<f32>;

@binding(11) @group(0) var hgfx_s0_0 : sampler;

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

struct HgfxSampler_0
{
     id_1 : u32,
};

fn HgfxTex_SampleLevel_0( this_2 : HgfxTex_0,  s_0 : HgfxSampler_0,  uv_0 : vec2<f32>,  lod_0 : f32) -> vec4<f32>
{
    if((s_0.id_1) == u32(0))
    {
        switch(hgfx_tex_slot_0[this_2.id_0])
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
    switch(hgfx_tex_slot_0[this_2.id_0])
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

fn HgfxTex_Load_0( this_3 : HgfxTex_0,  c_0 : vec3<i32>) -> vec4<f32>
{
    switch(hgfx_tex_slot_0[this_3.id_0])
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

fn HgfxBuf_Load_1( this_4 : HgfxBuf_0,  off_2 : u32) -> u32
{
    return hgfx_arena_0[(HgfxBuf_addr_0(this_4, off_2))/4];
}

fn HgfxTex_x24init_0( id_2 : u32) -> HgfxTex_0
{
    var _S2 : HgfxTex_0;
    _S2.id_0 = id_2;
    return _S2;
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

fn HgfxBuf_Load_2( this_5 : HgfxBuf_0,  off_3 : u32) -> FrameUbo160_0
{
    var _S3 : u32 = HgfxBuf_addr_0(this_5, off_3);
    var _S4 : FrameUbo160_0 = FrameUbo160_0( mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S3)/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(48))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(52))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(24))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(40))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(56))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(12))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(28))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(44))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(60))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S3 + u32(64))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(68))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(72))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(76))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S3 + u32(80))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(84))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(88))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(92))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S3 + u32(96))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(100))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(104))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(108))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S3 + u32(112))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(116))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(120))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(124))/4])), vec4<u32>(hgfx_arena_0[(_S3 + u32(128))/4], hgfx_arena_0[(_S3 + u32(132))/4], hgfx_arena_0[(_S3 + u32(136))/4], hgfx_arena_0[(_S3 + u32(140))/4]), vec4<u32>(hgfx_arena_0[(_S3 + u32(144))/4], hgfx_arena_0[(_S3 + u32(148))/4], hgfx_arena_0[(_S3 + u32(152))/4], hgfx_arena_0[(_S3 + u32(156))/4]) );
    return _S4;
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

fn HgfxBuf_Load_3( this_6 : HgfxBuf_0,  off_4 : u32) -> CameraUbo256_0
{
    var _S5 : u32 = HgfxBuf_addr_0(this_6, off_4);
    var _S6 : CameraUbo256_0 = CameraUbo256_0( mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S5)/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(48))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(52))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(24))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(40))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(56))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(12))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(28))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(44))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(60))/4])), mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S5 + u32(64))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(80))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(96))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(112))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(68))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(84))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(100))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(116))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(72))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(88))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(104))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(120))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(76))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(92))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(108))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(124))/4])), mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S5 + u32(128))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(144))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(160))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(176))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(132))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(148))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(164))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(180))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(136))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(152))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(168))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(184))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(140))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(156))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(172))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(188))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S5 + u32(192))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(196))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(200))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(204))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S5 + u32(208))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(212))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(216))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(220))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S5 + u32(224))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(228))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(232))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(236))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S5 + u32(240))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(244))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(248))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(252))/4])) );
    return _S6;
}

fn HgfxBuf_x24init_0( base_1 : u32) -> HgfxBuf_0
{
    var _S7 : HgfxBuf_0;
    _S7.base_0 = base_1;
    return _S7;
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
    var _S8 : HgfxSampler_0;
    _S8.id_1 = id_3;
    return _S8;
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
    @interpolate(flat) @location(1) normal_0 : vec3<f32>,
    @interpolate(flat) @location(8) albedo_0 : vec3<f32>,
    @location(3) uv_1 : vec2<f32>,
    @interpolate(flat) @location(4) role_0 : u32,
    @interpolate(flat) @location(5) glyph_0 : u32,
    @interpolate(flat) @location(6) aux_0 : f32,
    @interpolate(flat) @location(2) mode_1 : u32,
    @interpolate(flat) @location(7) rim_0 : f32,
};

struct Trixel_0
{
     center_0 : vec2<f32>,
     noise_0 : f32,
     fade_0 : f32,
};

@fragment
fn fs_mesh_main( _S9 : pixelInput_0, @builtin(position) clip_pos_0 : vec4<f32>) -> pixelOutput_0
{
    var _S10 : f32;
    var _S11 : bool;
    var sum_0 : vec3<f32>;
    var cam_0 : CameraUbo256_0 = HgfxBuf_Load_3(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.camera_buf_id_0), u32(0));
    var frame_0 : FrameUbo160_0 = HgfxBuf_Load_2(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.frame_buf_id_0), u32(0));
    var _S12 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(frame_0.counts_and_buf_ids1_0.z);
    var _S13 : HgfxTex_0 = HgfxTexTable_operatorx5Bx5D_get_0(frame_0.tex_and_buf_ids0_0.x);
    var n_0 : vec3<f32> = normalize(_S9.normal_0);
    var p_abs_0 : vec3<f32> = _S9.p_rel_0 + frame_0.origin_and_time_0.xyz;
    var _S14 : vec3<i32> = vec3<i32>(floor((p_abs_0 + n_0 * vec3<f32>(0.05000000074505806f)) * vec3<f32>(2.0f)));
    var y_sample_0 : i32 = _S14.y;
    var _S15 : i32 = _S14.x;
    var _S16 : i32 = _S14.z;
    var _S17 : u32 = u32(clamp(_S16, i32(0), i32(255))) * u32(256);
    var _S18 : u32 = u32(clamp(_S15, i32(0), i32(255)));
    var byte_idx_0 : u32 = _S17 + _S18;
    var _S19 : f32;
    if((i32(((((HgfxBuf_Load_1(_S12, ((byte_idx_0 >> (u32(2)))) * u32(4))) >> ((((byte_idx_0 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        _S19 = 1.0f;
    }
    else
    {
        _S19 = 0.0f;
    }
    var byte_idx_1 : u32 = _S17 + u32(clamp(_S15 + i32(2), i32(0), i32(255)));
    var _S20 : f32;
    if((i32(((((HgfxBuf_Load_1(_S12, ((byte_idx_1 >> (u32(2)))) * u32(4))) >> ((((byte_idx_1 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        _S20 = 1.0f;
    }
    else
    {
        _S20 = 0.0f;
    }
    var open_0 : f32 = _S19 + _S20;
    var byte_idx_2 : u32 = _S17 + u32(clamp(_S15 - i32(2), i32(0), i32(255)));
    if((i32(((((HgfxBuf_Load_1(_S12, ((byte_idx_2 >> (u32(2)))) * u32(4))) >> ((((byte_idx_2 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        _S19 = 1.0f;
    }
    else
    {
        _S19 = 0.0f;
    }
    var open_1 : f32 = open_0 + _S19;
    var byte_idx_3 : u32 = u32(clamp(_S16 + i32(2), i32(0), i32(255))) * u32(256) + _S18;
    if((i32(((((HgfxBuf_Load_1(_S12, ((byte_idx_3 >> (u32(2)))) * u32(4))) >> ((((byte_idx_3 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        _S19 = 1.0f;
    }
    else
    {
        _S19 = 0.0f;
    }
    var open_2 : f32 = open_1 + _S19;
    var byte_idx_4 : u32 = u32(clamp(_S16 - i32(2), i32(0), i32(255))) * u32(256) + _S18;
    if((i32(((((HgfxBuf_Load_1(_S12, ((byte_idx_4 >> (u32(2)))) * u32(4))) >> ((((byte_idx_4 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        _S19 = 1.0f;
    }
    else
    {
        _S19 = 0.0f;
    }
    var _S21 : f32 = (open_2 + _S19) * 0.20000000298023224f;
    var bounce_0 : vec3<f32> = mix(vec3<f32>(0.11999999731779099f, 0.087999999523162842f, 0.070000000298023224f), vec3<f32>(0.41999998688697815f, 0.36000001430511475f, 0.30000001192092896f), vec3<f32>(_S21));
    var _S22 : f32 = n_0.y;
    var bounce_1 : vec3<f32>;
    if((_S22 < -0.5f))
    {
        bounce_1 = bounce_0 * vec3<f32>(0.64999997615814209f);
    }
    else
    {
        bounce_1 = bounce_0;
    }
    loop
    {
        var L_0 : vec3<f32> = frame_0.sun_dir_and_span_0.xyz;
        var ndotl_geo_0 : f32 = dot(n_0, L_0);
        _S10 = ndotl_geo_0;
        if((ndotl_geo_0 <= 0.0f))
        {
            _S19 = 0.0f;
            break;
        }
        var lp_0 : vec4<f32> = (((vec4<f32>(_S9.p_rel_0, 1.0f)) * (frame_0.light_vp_0)));
        var _S23 : f32 = 0.5f + 0.5f * lp_0.x;
        var _S24 : f32 = 0.5f - 0.5f * lp_0.y;
        var uv_2 : vec2<f32> = vec2<f32>(_S23, _S24);
        if((_S23 < 0.0f))
        {
            _S11 = true;
        }
        else
        {
            _S11 = (_S23 > 1.0f);
        }
        if(_S11)
        {
            _S11 = true;
        }
        else
        {
            _S11 = (_S24 < 0.0f);
        }
        if(_S11)
        {
            _S11 = true;
        }
        else
        {
            _S11 = (_S24 > 1.0f);
        }
        if(_S11)
        {
            _S11 = true;
        }
        else
        {
            _S11 = ((lp_0.z) < 0.0f);
        }
        if(_S11)
        {
            _S11 = true;
        }
        else
        {
            _S11 = ((lp_0.z) > 1.0f);
        }
        if(_S11)
        {
            _S19 = 1.0f;
            break;
        }
        var inv_res_0 : f32 = frame_0.map_and_fog_0.y;
        var res_0 : f32 = 1.0f / max(inv_res_0, 9.99999997475242708e-07f);
        var _S25 : f32 = 224.0f * inv_res_0;
        var _S26 : f32 = 0.001500000013038516f / max(frame_0.sun_dir_and_span_0.w, 1.0f);
        var R_0 : vec3<f32> = normalize(cross(vec3<f32>(0.0f, 1.0f, 0.0f), L_0));
        var _S27 : vec3<f32> = cross(L_0, R_0);
        var _S28 : f32 = max(ndotl_geo_0, 0.079999998211860657f);
        var tex_pos_0 : vec2<f32> = uv_2 * vec2<f32>(res_0) - vec2<f32>(0.5f);
        var _S29 : vec2<i32> = vec2<i32>(floor(tex_pos_0));
        var f_0 : vec2<f32> = tex_pos_0 - vec2<f32>(_S29);
        var _S30 : i32 = i32(res_0) - i32(1);
        var vis_0 : array<f32, i32(4)>;
        var k_0 : i32 = i32(0);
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
            var ij_0 : vec2<i32> = _S29 + vec2<i32>(ox_0, oy_0);
            if((any(((ij_0 < vec2<i32>(i32(0)))))))
            {
                _S11 = true;
            }
            else
            {
                _S11 = (any(((ij_0 > vec2<i32>(_S30)))));
            }
            if(_S11)
            {
                vis_0[k_0] = 1.0f;
                k_0 = k_0 + i32(1);
                continue;
            }
            var q_0 : vec3<f32> = vec3<f32>(_S25) * (R_0 * vec3<f32>((f32(ox_0) - f_0.x)) - _S27 * vec3<f32>((f32(oy_0) - f_0.y)));
            var _S31 : i32 = k_0;
            if((((((vec4<f32>(_S9.p_rel_0 + q_0 - L_0 * vec3<f32>((dot(n_0, q_0) / _S28)), 1.0f)) * (frame_0.light_vp_0))).z) <= (HgfxTex_Load_0(_S13, vec3<i32>(ij_0, i32(0))).x + _S26)))
            {
                _S19 = 1.0f;
            }
            else
            {
                _S19 = 0.0f;
            }
            vis_0[_S31] = _S19;
            k_0 = k_0 + i32(1);
        }
        var _S32 : f32 = f_0.x;
        _S19 = mix(mix(vis_0[i32(0)], vis_0[i32(1)], _S32), mix(vis_0[i32(2)], vis_0[i32(3)], _S32), f_0.y);
        break;
    }
    var sun_diff_0 : f32 = _S19 * smoothstep(0.0f, 0.079999998211860657f, _S10) * max(_S10, 0.0f);
    if((_S9.role_0) == u32(1))
    {
        _S11 = (_S9.glyph_0) != u32(0);
    }
    else
    {
        _S11 = false;
    }
    var _S33 : f32;
    var albedo_1 : vec3<f32>;
    var j_0 : u32;
    if(_S11)
    {
        var _S34 : f32 = _S9.uv_1.x;
        if((_S34 < 0.5f))
        {
            j_0 = _S9.glyph_0 / u32(10);
        }
        else
        {
            j_0 = _S9.glyph_0 % u32(10);
        }
        var uv_3 : vec2<f32> = (vec2<f32>(f32(u32(64) * j_0), 144.0f) + vec2<f32>(fract(_S34 * 2.0f) * 63.0f, _S9.uv_1.y * 95.0f) + vec2<f32>(0.5f)) / vec2<f32>(1024.0f, 256.0f);
        var _S35 : HgfxTex_0 = HgfxTexTable_operatorx5Bx5D_get_0(frame_0.tex_and_buf_ids0_0.w);
        var sdf_0 : f32 = HgfxTex_SampleLevel_0(_S35, HgfxSmpTable_operatorx5Bx5D_get_0(g_pc_0.param0_0), uv_3, 0.0f).x;
        var _S36 : f32 = max((fwidth((sdf_0))) * 0.5f, 0.014999999664723873f);
        var x_0 : f32 = saturate(1.0f);
        if((x_0 <= 0.040449999272823334f))
        {
            _S19 = x_0 / 12.920000076293945f;
        }
        else
        {
            _S19 = pow((x_0 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_1 : f32 = saturate(0.98000001907348633f);
        if((x_1 <= 0.040449999272823334f))
        {
            _S20 = x_1 / 12.920000076293945f;
        }
        else
        {
            _S20 = pow((x_1 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_2 : f32 = saturate(0.93000000715255737f);
        if((x_2 <= 0.040449999272823334f))
        {
            _S33 = x_2 / 12.920000076293945f;
        }
        else
        {
            _S33 = pow((x_2 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        albedo_1 = mix(_S9.albedo_0, vec3<f32>(_S19, _S20, _S33), vec3<f32>(smoothstep(0.5f - _S36, 0.5f + _S36, sdf_0)));
    }
    else
    {
        if((_S9.role_0) == u32(2))
        {
            albedo_1 = _S9.albedo_0 * vec3<f32>((0.77999997138977051f + 0.2199999988079071f * smoothstep(0.20000000298023224f, 0.34999999403953552f, fract(_S9.uv_1.x * 18.0f + _S9.aux_0))));
        }
        else
        {
            albedo_1 = _S9.albedo_0;
        }
    }
    if((_S9.mode_1) == u32(3))
    {
        var _S37 : f32 = abs(n_0.x);
        var _S38 : f32 = abs(n_0.z);
        var uv_4 : vec2<f32>;
        if(((abs(_S22)) > (max(_S37, _S38))))
        {
            uv_4 = p_abs_0.xz;
        }
        else
        {
            if((_S37 > _S38))
            {
                uv_4 = p_abs_0.zy;
            }
            else
            {
                uv_4 = p_abs_0.xy;
            }
        }
        var _S39 : vec2<f32> = vec2<f32>(16.0f);
        var grid_0 : vec2<f32> = uv_4 * _S39;
        var _S40 : vec2<i32> = vec2<i32>(floor(grid_0));
        var _S41 : i32 = _S40.x;
        var _S42 : i32 = _S40.y;
        var flip_0 : bool = ((((_S41 ^ (_S42))) & (i32(1)))) != i32(0);
        var f_1 : vec2<f32> = fract(grid_0);
        var _S43 : f32 = f_1.y;
        if(flip_0)
        {
            _S19 = 1.0f - f_1.x;
        }
        else
        {
            _S19 = f_1.x;
        }
        var upper_0 : bool = (_S43 > _S19);
        var center_1 : vec2<f32>;
        if(upper_0)
        {
            uv_4 = vec2<f32>(0.3333333432674408f, 0.66666668653488159f);
        }
        else
        {
            uv_4 = vec2<f32>(0.66666668653488159f, 0.3333333432674408f);
        }
        center_1 = uv_4;
        if(flip_0)
        {
            center_1[i32(0)] = 1.0f - center_1.x;
        }
        var h_0 : u32 = ((((u32(_S41) * u32(2654435769)) ^ ((u32(_S42) * u32(2246822507))))) ^ ((select(u32(0), u32(1), upper_0) * u32(3266489909))));
        var h_1 : u32 = ((h_0 ^ (((h_0 >> (u32(16))))))) * u32(2146121005);
        var h_2 : u32 = (h_1 ^ (((h_1 >> (u32(15))))));
        var tri_0 : Trixel_0;
        tri_0.center_0 = (vec2<f32>(_S40) + center_1) / _S39;
        tri_0.noise_0 = f32((h_2 & (u32(65535)))) / 32767.5f - 1.0f;
        tri_0.fade_0 = 1.0f - smoothstep(0.34999999403953552f, 1.1499999761581421f, max(length((fwidth((grid_0)))), 9.9999997473787516e-05f));
        var _S44 : Trixel_0 = tri_0;
        var _S45 : f32 = 0.10999999940395355f * _S44.noise_0;
        if(((_S44.noise_0) > 0.93999999761581421f))
        {
            _S19 = 0.10000000149011612f;
        }
        else
        {
            _S19 = 0.0f;
        }
        albedo_1 = albedo_1 * vec3<f32>((1.0f + _S44.fade_0 * (_S45 + _S19)));
    }
    var _S46 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(frame_0.tex_and_buf_ids0_0.y);
    var _S47 : u32 = frame_0.counts_and_buf_ids1_0.x;
    loop
    {
        var _S48 : vec3<f32> = vec3<f32>(vec3<i32>(i32(0)));
        j_0 = u32(0);
        sum_0 = _S48;
        loop
        {
            if((j_0 < (min(_S47, u32(8)))))
            {
            }
            else
            {
                break;
            }
            var _S49 : u32 = j_0 * u32(32);
            var center_2 : vec4<f32> = HgfxBuf_Load_0(_S46, _S49);
            var delta_0 : vec3<f32> = center_2.xyz - _S9.p_rel_0;
            var d2_0 : f32 = dot(delta_0, delta_0);
            var _S50 : f32 = center_2.w;
            var u_0 : f32 = d2_0 / (_S50 * _S50);
            if((u_0 >= 1.0f))
            {
                j_0 = j_0 + u32(1);
                continue;
            }
            var color_0 : vec4<f32> = HgfxBuf_Load_0(_S46, _S49 + u32(16));
            var _S51 : vec3<f32> = vec3<f32>((1.0f - u_0 * u_0));
            sum_0 = sum_0 + color_0.xyz * vec3<f32>(color_0.w) * _S51 * _S51 / vec3<f32>(max(d2_0, 0.15999999642372131f)) * vec3<f32>(mix(saturate(dot(n_0, delta_0 * vec3<f32>(inverseSqrt(max(d2_0, 9.9999997473787516e-06f))))), 1.0f, 0.0f));
            j_0 = j_0 + u32(1);
        }
        break;
    }
    var lit_rgb_0 : vec3<f32> = albedo_1 * (sum_0 + bounce_1 + vec3<f32>(sun_diff_0) * frame_0.sun_color_and_intensity_0.xyz * vec3<f32>(frame_0.sun_color_and_intensity_0.w));
    if((_S9.mode_1) == u32(2))
    {
        _S11 = (_S9.role_0) == u32(3);
    }
    else
    {
        _S11 = false;
    }
    var lit_rgb_1 : vec3<f32>;
    if(_S11)
    {
        lit_rgb_1 = lit_rgb_0 + albedo_1 * vec3<f32>(_S9.aux_0) * vec3<f32>(6.0f);
    }
    else
    {
        lit_rgb_1 = lit_rgb_0;
    }
    if(((_S9.rim_0) > 0.5f))
    {
        var fres_0 : f32 = pow(1.0f - saturate(abs(dot(n_0, normalize(cam_0.cam_eye_0.xyz - _S9.p_rel_0)))), 2.0f);
        lit_rgb_1 = lit_rgb_1 * vec3<f32>((1.0f + 0.23999999463558197f * fres_0)) + albedo_1 * vec3<f32>((0.05000000074505806f * fres_0));
    }
    if((_S9.mode_1) != u32(2))
    {
        var _S52 : f32 = min(0.2199999988079071f, 1.0f - exp(- frame_0.map_and_fog_0.w * max(length(_S9.p_rel_0 - cam_0.cam_eye_0.xyz) - 20.0f, 0.0f)));
        var x_3 : f32 = saturate(0.74117648601531982f);
        if((x_3 <= 0.040449999272823334f))
        {
            _S19 = x_3 / 12.920000076293945f;
        }
        else
        {
            _S19 = pow((x_3 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_4 : f32 = saturate(0.85098040103912354f);
        if((x_4 <= 0.040449999272823334f))
        {
            _S20 = x_4 / 12.920000076293945f;
        }
        else
        {
            _S20 = pow((x_4 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_5 : f32 = saturate(0.90980392694473267f);
        if((x_5 <= 0.040449999272823334f))
        {
            _S33 = x_5 / 12.920000076293945f;
        }
        else
        {
            _S33 = pow((x_5 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        lit_rgb_1 = mix(lit_rgb_1, vec3<f32>(_S19, _S20, _S33), vec3<f32>(_S52));
    }
    var _S53 : vec2<f32> = clip_pos_0.xy;
    var _S54 : vec3<f32> = max(lit_rgb_1, vec3<f32>(0.0f, 0.0f, 0.0f));
    var _S55 : vec3<f32> = vec3<f32>(0.80000001192092896f);
    var _S56 : vec3<f32> = vec3<f32>(0.20000000298023224f);
    var compressed_0 : vec3<f32> = _S55 + _S56 * (vec3<f32>(1.0f) - exp(- (_S54 - _S55) / _S56));
    var _S57 : f32 = _S54.x;
    if((_S57 <= 0.80000001192092896f))
    {
        _S19 = _S57;
    }
    else
    {
        _S19 = compressed_0.x;
    }
    var _S58 : f32 = _S54.y;
    if((_S58 <= 0.80000001192092896f))
    {
        _S20 = _S58;
    }
    else
    {
        _S20 = compressed_0.y;
    }
    var _S59 : f32 = _S54.z;
    if((_S59 <= 0.80000001192092896f))
    {
        _S33 = _S59;
    }
    else
    {
        _S33 = compressed_0.z;
    }
    var delta_1 : f32 = (fract(52.982917785644531f * fract(dot(floor(_S53), vec2<f32>(0.067110560834407806f, 0.0058371499180793762f)))) - 0.5f) / 255.0f;
    var x_6 : f32 = saturate(_S19);
    if((x_6 <= 0.0031308000907301903f))
    {
        _S19 = x_6 * 12.920000076293945f;
    }
    else
    {
        _S19 = 1.0549999475479126f * pow(x_6, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_7 : f32 = saturate(_S20);
    if((x_7 <= 0.0031308000907301903f))
    {
        _S20 = x_7 * 12.920000076293945f;
    }
    else
    {
        _S20 = 1.0549999475479126f * pow(x_7, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_8 : f32 = saturate(_S33);
    if((x_8 <= 0.0031308000907301903f))
    {
        _S33 = x_8 * 12.920000076293945f;
    }
    else
    {
        _S33 = 1.0549999475479126f * pow(x_8, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var _S60 : vec3<f32> = saturate(vec3<f32>(_S19, _S20, _S33) + vec3<f32>(delta_1));
    var x_9 : f32 = saturate(_S60.x);
    if((x_9 <= 0.040449999272823334f))
    {
        _S19 = x_9 / 12.920000076293945f;
    }
    else
    {
        _S19 = pow((x_9 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_10 : f32 = saturate(_S60.y);
    if((x_10 <= 0.040449999272823334f))
    {
        _S20 = x_10 / 12.920000076293945f;
    }
    else
    {
        _S20 = pow((x_10 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_11 : f32 = saturate(_S60.z);
    if((x_11 <= 0.040449999272823334f))
    {
        _S33 = x_11 / 12.920000076293945f;
    }
    else
    {
        _S33 = pow((x_11 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S61 : pixelOutput_0 = pixelOutput_0( vec4<f32>(vec3<f32>(_S19, _S20, _S33), 1.0f) );
    return _S61;
}


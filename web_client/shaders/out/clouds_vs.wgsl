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

struct CloudBox32_0
{
     center_0 : vec3<f32>,
     cluster_seed_0 : u32,
     half_extent_0 : vec3<f32>,
     shade_0 : u32,
};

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

fn HgfxBuf_Load_0( this_1 : HgfxBuf_0,  off_1 : u32) -> CloudBox32_0
{
    var _S1 : u32 = HgfxBuf_addr_0(this_1, off_1);
    var _S2 : CloudBox32_0 = CloudBox32_0( vec3<f32>(bitcast<f32>(hgfx_arena_0[(_S1)/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(8))/4])), hgfx_arena_0[(_S1 + u32(12))/4], vec3<f32>(bitcast<f32>(hgfx_arena_0[(_S1 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(24))/4])), hgfx_arena_0[(_S1 + u32(28))/4] );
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

fn HgfxBuf_Load_1( this_2 : HgfxBuf_0,  off_2 : u32) -> FrameUbo160_0
{
    var _S3 : u32 = HgfxBuf_addr_0(this_2, off_2);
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

fn HgfxBuf_Load_2( this_3 : HgfxBuf_0,  off_3 : u32) -> CameraUbo256_0
{
    var _S5 : u32 = HgfxBuf_addr_0(this_3, off_3);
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

struct CloudVsOut_0
{
    @builtin(position) clip_pos_0 : vec4<f32>,
    @location(0) normal_0 : vec3<f32>,
    @location(1) ray_dir_0 : vec3<f32>,
    @location(2) horiz_dist_0 : f32,
};

@vertex
fn vs_clouds(@builtin(vertex_index) vertex_id_0 : u32, @builtin(instance_index) instance_id_0 : u32) -> CloudVsOut_0
{
    var o_0 : CloudVsOut_0;
    var cam_0 : CameraUbo256_0 = HgfxBuf_Load_2(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.camera_buf_id_0), u32(0));
    var frame_0 : FrameUbo160_0 = HgfxBuf_Load_1(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.frame_buf_id_0), u32(0));
    var _S8 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_a_id_0);
    var face_0 : u32 = instance_id_0 % u32(6);
    var _S9 : bool;
    if(vertex_id_0 == u32(1))
    {
        _S9 = true;
    }
    else
    {
        _S9 = vertex_id_0 == u32(2);
    }
    var _S10 : i32;
    if(_S9)
    {
        _S10 = i32(1);
    }
    else
    {
        _S10 = i32(0);
    }
    var _S11 : f32 = f32(_S10);
    if((vertex_id_0 >= u32(2)))
    {
        _S10 = i32(1);
    }
    else
    {
        _S10 = i32(0);
    }
    var uv_0 : vec2<f32> = vec2<f32>(_S11, f32(_S10)) - vec2<f32>(0.5f);
    var side_0 : f32;
    if(((face_0 & (u32(1)))) != u32(0))
    {
        side_0 = 1.0f;
    }
    else
    {
        side_0 = -1.0f;
    }
    var _S12 : bool = (face_0 < u32(2));
    var v_nrm_0 : vec3<f32>;
    if(_S12)
    {
        v_nrm_0 = vec3<f32>(side_0, 0.0f, 0.0f);
    }
    else
    {
        if((face_0 < u32(4)))
        {
            v_nrm_0 = vec3<f32>(0.0f, side_0, 0.0f);
        }
        else
        {
            v_nrm_0 = vec3<f32>(0.0f, 0.0f, side_0);
        }
    }
    var _S13 : vec3<f32> = v_nrm_0 * vec3<f32>(0.5f);
    var _S14 : vec3<f32>;
    if(_S12)
    {
        _S14 = vec3<f32>(0.0f, uv_0);
    }
    else
    {
        if((face_0 < u32(4)))
        {
            _S14 = vec3<f32>(uv_0.x, 0.0f, uv_0.y);
        }
        else
        {
            _S14 = vec3<f32>(uv_0, 0.0f);
        }
    }
    var box_0 : CloudBox32_0 = HgfxBuf_Load_0(_S8, instance_id_0 / u32(6) * u32(32));
    var drift_0 : vec2<f32> = vec2<f32>(0.69999998807907104f, 0.11999999731779099f) * vec2<f32>(frame_0.origin_and_time_0.w);
    var eye_abs_0 : vec3<f32> = cam_0.cam_eye_0.xyz + frame_0.origin_and_time_0.xyz;
    var wrap_shift_0 : vec2<f32> = floor((eye_abs_0.xz - (vec2<f32>(f32(((box_0.cluster_seed_0) & (u32(65535)))) * 0.015625f, f32(((((box_0.cluster_seed_0) >> (u32(16)))) & (u32(65535)))) * 0.015625f) + drift_0) + vec2<f32>(512.0f)) * vec2<f32>(0.0009765625f)) * vec2<f32>(1024.0f);
    var delta_0 : vec3<f32> = vec3<f32>(box_0.center_0.x + drift_0.x + wrap_shift_0.x, box_0.center_0.y, box_0.center_0.z + drift_0.y + wrap_shift_0.y) + (_S13 + _S14) * (box_0.half_extent_0 * vec3<f32>(2.0f)) - eye_abs_0;
    var vz_0 : f32 = - dot(delta_0, cam_0.cam_forward_0.xyz);
    o_0.clip_pos_0 = vec4<f32>(dot(delta_0, cam_0.cam_right_0.xyz) * cam_0.proj_view_space_0[i32(0)][i32(0)], dot(delta_0, cam_0.cam_up_0.xyz) * cam_0.proj_view_space_0[i32(1)][i32(1)], vz_0 * 0.00050025014206767082f + 1.0005003213882446f, - vz_0);
    o_0.normal_0 = v_nrm_0;
    o_0.ray_dir_0 = delta_0;
    o_0.horiz_dist_0 = length(delta_0.xz);
    return o_0;
}


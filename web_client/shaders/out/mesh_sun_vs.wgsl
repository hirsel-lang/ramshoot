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

fn HgfxBuf_Load_0( this_1 : HgfxBuf_0,  off_1 : u32) -> f32
{
    return bitcast<f32>(hgfx_arena_0[(HgfxBuf_addr_0(this_1, off_1))/4]);
}

fn HgfxBuf_Load_1( this_2 : HgfxBuf_0,  off_2 : u32) -> vec3<f32>
{
    var _S1 : u32 = HgfxBuf_addr_0(this_2, off_2);
    return vec3<f32>(bitcast<f32>(hgfx_arena_0[(_S1)/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(8))/4]));
}

struct AffineRows_0
{
     x_0 : vec4<f32>,
     y_0 : vec4<f32>,
     z_0 : vec4<f32>,
};

fn HgfxBuf_Load_2( this_3 : HgfxBuf_0,  off_3 : u32) -> AffineRows_0
{
    var _S2 : u32 = HgfxBuf_addr_0(this_3, off_3);
    var _S3 : AffineRows_0 = AffineRows_0( vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S2)/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(12))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(24))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(28))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(40))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(44))/4])) );
    return _S3;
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

fn HgfxBuf_Load_3( this_4 : HgfxBuf_0,  off_4 : u32) -> FrameUbo160_0
{
    var _S4 : u32 = HgfxBuf_addr_0(this_4, off_4);
    var _S5 : FrameUbo160_0 = FrameUbo160_0( mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S4)/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(48))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(52))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(24))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(40))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(56))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(12))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(28))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(44))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(60))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S4 + u32(64))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(68))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(72))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(76))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S4 + u32(80))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(84))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(88))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(92))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S4 + u32(96))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(100))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(104))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(108))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S4 + u32(112))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(116))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(120))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(124))/4])), vec4<u32>(hgfx_arena_0[(_S4 + u32(128))/4], hgfx_arena_0[(_S4 + u32(132))/4], hgfx_arena_0[(_S4 + u32(136))/4], hgfx_arena_0[(_S4 + u32(140))/4]), vec4<u32>(hgfx_arena_0[(_S4 + u32(144))/4], hgfx_arena_0[(_S4 + u32(148))/4], hgfx_arena_0[(_S4 + u32(152))/4], hgfx_arena_0[(_S4 + u32(156))/4]) );
    return _S5;
}

fn HgfxBuf_x24init_0( base_1 : u32) -> HgfxBuf_0
{
    var _S6 : HgfxBuf_0;
    _S6.base_0 = base_1;
    return _S6;
}

fn HgfxBufTable_operatorx5Bx5D_get_0( i_0 : u32) -> HgfxBuf_0
{
    return HgfxBuf_x24init_0(hgfx_buf_base_0[i_0]);
}

fn HgfxBuf_Load_4( this_5 : HgfxBuf_0,  off_5 : u32) -> u32
{
    return hgfx_arena_0[(u32(i32(HgfxBuf_addr_0(this_5, off_5))))/4];
}

struct MeshSunVsOut_0
{
    @builtin(position) clip_pos_0 : vec4<f32>,
};

struct PosedVertex_0
{
     pos_0 : vec3<f32>,
     normal_0 : vec3<f32>,
     swatch_0 : u32,
     role_0 : u32,
     uv_0 : vec2<f32>,
     mesh_0 : u32,
};

@vertex
fn vs_mesh_sun(@builtin(vertex_index) vertex_0 : u32, @builtin(instance_index) instance_0 : u32) -> MeshSunVsOut_0
{
    var f_0 : FrameUbo160_0 = HgfxBuf_Load_3(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.frame_buf_id_0), u32(0));
    var o_0 : MeshSunVsOut_0;
    var _S7 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_a_id_0);
    var _S8 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_b_id_0);
    var v_0 : u32 = vertex_0 * u32(32);
    var a_0 : u32 = instance_0 * u32(96);
    var tag_0 : u32 = HgfxBuf_Load_4(_S7, v_0 + u32(24));
    var uv_1 : u32 = HgfxBuf_Load_4(_S7, v_0 + u32(28));
    var jointId_0 : u32 = (tag_0 & (u32(255)));
    var joint_0 : AffineRows_0 = HgfxBuf_Load_2(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_c_id_0), (HgfxBuf_Load_4(_S8, a_0 + u32(68)) + jointId_0) * u32(48));
    var root_0 : AffineRows_0 = HgfxBuf_Load_2(_S8, a_0);
    var o_1 : PosedVertex_0;
    var _S9 : u32 = HgfxBuf_Load_4(_S8, a_0 + u32(64));
    o_1.mesh_0 = _S9;
    var p_0 : vec3<f32> = HgfxBuf_Load_1(_S7, v_0);
    var _S10 : bool;
    if(_S9 == u32(15))
    {
        _S10 = jointId_0 == u32(2);
    }
    else
    {
        _S10 = false;
    }
    if(_S10)
    {
        _S10 = ((abs(p_0.x)) > 0.25f);
    }
    else
    {
        _S10 = false;
    }
    if(_S10)
    {
        p_0[i32(2)] = p_0[i32(2)] * HgfxBuf_Load_0(_S8, a_0 + u32(84));
    }
    var _S11 : vec4<f32> = vec4<f32>(p_0, 1.0f);
    var _S12 : vec4<f32> = vec4<f32>(vec3<f32>(dot(joint_0.x_0, _S11), dot(joint_0.y_0, _S11), dot(joint_0.z_0, _S11)), 1.0f);
    o_1.pos_0 = vec3<f32>(dot(root_0.x_0, _S12), dot(root_0.y_0, _S12), dot(root_0.z_0, _S12));
    var _S13 : vec4<f32> = vec4<f32>(HgfxBuf_Load_1(_S7, v_0 + u32(12)), 0.0f);
    var x_1 : vec3<f32> = vec3<f32>(root_0.x_0.x, root_0.y_0.x, root_0.z_0.x);
    var y_1 : vec3<f32> = vec3<f32>(root_0.x_0.y, root_0.y_0.y, root_0.z_0.y);
    var z_1 : vec3<f32> = vec3<f32>(root_0.x_0.z, root_0.y_0.z, root_0.z_0.z);
    var _S14 : vec3<f32> = cross(y_1, z_1);
    o_1.normal_0 = normalize(vec3<f32>(dot(joint_0.x_0, _S13)) * _S14 + vec3<f32>(dot(joint_0.y_0, _S13)) * cross(z_1, x_1) + vec3<f32>(dot(joint_0.z_0, _S13)) * cross(x_1, y_1)) * vec3<f32>(f32((i32(sign((dot(x_1, _S14)))))));
    o_1.swatch_0 = (((tag_0 >> (u32(8)))) & (u32(255)));
    o_1.role_0 = (((tag_0 >> (u32(16)))) & (u32(255)));
    o_1.uv_0 = vec2<f32>(f32((uv_1 & (u32(65535)))), f32((uv_1 >> (u32(16))))) / vec2<f32>(65535.0f);
    var _S15 : PosedVertex_0 = o_1;
    o_0.clip_pos_0 = (((vec4<f32>(_S15.pos_0, 1.0f)) * (f_0.light_vp_0)));
    return o_0;
}


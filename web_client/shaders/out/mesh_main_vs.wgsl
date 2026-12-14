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

fn HgfxBuf_Load_3( this_4 : HgfxBuf_0,  off_4 : u32) -> CameraUbo256_0
{
    var _S4 : u32 = HgfxBuf_addr_0(this_4, off_4);
    var _S5 : CameraUbo256_0 = CameraUbo256_0( mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S4)/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(48))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(52))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(24))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(40))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(56))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(12))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(28))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(44))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(60))/4])), mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S4 + u32(64))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(80))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(96))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(112))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(68))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(84))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(100))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(116))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(72))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(88))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(104))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(120))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(76))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(92))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(108))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(124))/4])), mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S4 + u32(128))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(144))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(160))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(176))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(132))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(148))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(164))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(180))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(136))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(152))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(168))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(184))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(140))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(156))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(172))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(188))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S4 + u32(192))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(196))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(200))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(204))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S4 + u32(208))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(212))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(216))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(220))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S4 + u32(224))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(228))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(232))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(236))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S4 + u32(240))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(244))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(248))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(252))/4])) );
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

struct MeshMainVsOut_0
{
    @builtin(position) clip_pos_0 : vec4<f32>,
    @location(0) p_rel_0 : vec3<f32>,
    @interpolate(flat) @location(1) normal_0 : vec3<f32>,
    @interpolate(flat) @location(8) albedo_0 : vec3<f32>,
    @location(3) uv_0 : vec2<f32>,
    @interpolate(flat) @location(4) role_0 : u32,
    @interpolate(flat) @location(5) glyph_0 : u32,
    @interpolate(flat) @location(6) aux_0 : f32,
    @interpolate(flat) @location(2) mode_1 : u32,
    @interpolate(flat) @location(7) rim_0 : f32,
};

struct PosedVertex_0
{
     pos_0 : vec3<f32>,
     normal_1 : vec3<f32>,
     swatch_0 : u32,
     role_1 : u32,
     uv_1 : vec2<f32>,
     mesh_0 : u32,
};

@vertex
fn vs_mesh_main(@builtin(vertex_index) vertex_id_0 : u32, @builtin(instance_index) instance_id_0 : u32) -> MeshMainVsOut_0
{
    var o_0 : MeshMainVsOut_0;
    var cam_0 : CameraUbo256_0 = HgfxBuf_Load_3(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.camera_buf_id_0), u32(0));
    var _S7 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_b_id_0);
    var base_2 : u32 = instance_id_0 * u32(96);
    var _S8 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_a_id_0);
    var _S9 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_b_id_0);
    var v_0 : u32 = vertex_id_0 * u32(32);
    var tag_0 : u32 = HgfxBuf_Load_4(_S8, v_0 + u32(24));
    var uv_2 : u32 = HgfxBuf_Load_4(_S8, v_0 + u32(28));
    var jointId_0 : u32 = (tag_0 & (u32(255)));
    var joint_0 : AffineRows_0 = HgfxBuf_Load_2(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_c_id_0), (HgfxBuf_Load_4(_S9, base_2 + u32(68)) + jointId_0) * u32(48));
    var root_0 : AffineRows_0 = HgfxBuf_Load_2(_S9, base_2);
    var o_1 : PosedVertex_0;
    var _S10 : u32 = HgfxBuf_Load_4(_S9, base_2 + u32(64));
    o_1.mesh_0 = _S10;
    var p_0 : vec3<f32> = HgfxBuf_Load_1(_S8, v_0);
    var _S11 : bool;
    if(_S10 == u32(15))
    {
        _S11 = jointId_0 == u32(2);
    }
    else
    {
        _S11 = false;
    }
    if(_S11)
    {
        _S11 = ((abs(p_0.x)) > 0.25f);
    }
    else
    {
        _S11 = false;
    }
    if(_S11)
    {
        p_0[i32(2)] = p_0[i32(2)] * HgfxBuf_Load_0(_S9, base_2 + u32(84));
    }
    var _S12 : vec4<f32> = vec4<f32>(p_0, 1.0f);
    var _S13 : vec4<f32> = vec4<f32>(vec3<f32>(dot(joint_0.x_0, _S12), dot(joint_0.y_0, _S12), dot(joint_0.z_0, _S12)), 1.0f);
    o_1.pos_0 = vec3<f32>(dot(root_0.x_0, _S13), dot(root_0.y_0, _S13), dot(root_0.z_0, _S13));
    var _S14 : vec4<f32> = vec4<f32>(HgfxBuf_Load_1(_S8, v_0 + u32(12)), 0.0f);
    var x_1 : vec3<f32> = vec3<f32>(root_0.x_0.x, root_0.y_0.x, root_0.z_0.x);
    var y_1 : vec3<f32> = vec3<f32>(root_0.x_0.y, root_0.y_0.y, root_0.z_0.y);
    var z_1 : vec3<f32> = vec3<f32>(root_0.x_0.z, root_0.y_0.z, root_0.z_0.z);
    var _S15 : vec3<f32> = cross(y_1, z_1);
    o_1.normal_1 = normalize(vec3<f32>(dot(joint_0.x_0, _S14)) * _S15 + vec3<f32>(dot(joint_0.y_0, _S14)) * cross(z_1, x_1) + vec3<f32>(dot(joint_0.z_0, _S14)) * cross(x_1, y_1)) * vec3<f32>(f32((i32(sign((dot(x_1, _S15)))))));
    o_1.swatch_0 = (((tag_0 >> (u32(8)))) & (u32(255)));
    o_1.role_1 = (((tag_0 >> (u32(16)))) & (u32(255)));
    o_1.uv_1 = vec2<f32>(f32((uv_2 & (u32(65535)))), f32((uv_2 >> (u32(16))))) / vec2<f32>(65535.0f);
    var _S16 : PosedVertex_0 = o_1;
    var colors_0 : array<u32, i32(8)> = array<u32, i32(8)>( HgfxBuf_Load_4(_S7, base_2 + u32(48)), HgfxBuf_Load_4(_S7, base_2 + u32(52)), u32(4281938472), u32(4292340447), u32(4287868366), u32(4280755492), u32(4287203201), HgfxBuf_Load_4(_S7, base_2 + u32(56)) );
    var _S17 : u32 = min(_S16.swatch_0, u32(7));
    o_0.glyph_0 = ((HgfxBuf_Load_4(_S7, base_2 + u32(60))) & (u32(255)));
    o_0.role_0 = _S16.role_1;
    o_0.uv_0 = _S16.uv_1;
    o_0.aux_0 = HgfxBuf_Load_0(_S7, base_2 + u32(92));
    var _S18 : vec4<f32> = vec4<f32>(_S16.pos_0, 1.0f);
    o_0.clip_pos_0 = (((_S18) * (cam_0.view_proj_0)));
    var p_rel_1 : vec3<f32>;
    var n_0 : vec3<f32>;
    if((g_pc_0.mode_0) == u32(2))
    {
        o_0.clip_pos_0 = (((_S18) * (cam_0.proj_view_space_0)));
        var _S19 : vec3<f32> = cam_0.cam_right_0.xyz;
        var _S20 : vec3<f32> = cam_0.cam_up_0.xyz;
        var _S21 : vec3<f32> = cam_0.cam_forward_0.xyz;
        var _S22 : vec3<f32> = _S19 * vec3<f32>(_S16.normal_1.x) + _S20 * vec3<f32>(_S16.normal_1.y) - _S21 * vec3<f32>(_S16.normal_1.z);
        p_rel_1 = cam_0.cam_eye_0.xyz + _S19 * vec3<f32>(_S16.pos_0.x) + _S20 * vec3<f32>(_S16.pos_0.y) - _S21 * vec3<f32>(_S16.pos_0.z);
        n_0 = _S22;
    }
    else
    {
        p_rel_1 = _S16.pos_0;
        n_0 = _S16.normal_1;
    }
    o_0.p_rel_0 = p_rel_1;
    o_0.normal_0 = n_0;
    var _S23 : f32 = f32(((((colors_0[_S17]) >> (u32(8)))) & (u32(255)))) / 255.0f;
    var _S24 : f32 = f32(((((colors_0[_S17]) >> (u32(16)))) & (u32(255)))) / 255.0f;
    var _S25 : f32 = f32(((((colors_0[_S17]) >> (u32(24)))) & (u32(255)))) / 255.0f;
    var x_2 : f32 = saturate(f32(((((colors_0[_S17]) >> (u32(0)))) & (u32(255)))) / 255.0f);
    var _S26 : f32;
    if((x_2 <= 0.040449999272823334f))
    {
        _S26 = x_2 / 12.920000076293945f;
    }
    else
    {
        _S26 = pow((x_2 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_3 : f32 = saturate(_S23);
    var _S27 : f32;
    if((x_3 <= 0.040449999272823334f))
    {
        _S27 = x_3 / 12.920000076293945f;
    }
    else
    {
        _S27 = pow((x_3 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_4 : f32 = saturate(_S24);
    var _S28 : f32;
    if((x_4 <= 0.040449999272823334f))
    {
        _S28 = x_4 / 12.920000076293945f;
    }
    else
    {
        _S28 = pow((x_4 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    o_0.albedo_0 = vec4<f32>(vec3<f32>(_S26, _S27, _S28), _S25).xyz;
    var _S29 : u32;
    if((_S16.mesh_0) == u32(16))
    {
        _S29 = u32(3);
    }
    else
    {
        _S29 = g_pc_0.mode_0;
    }
    o_0.mode_1 = _S29;
    if(((_S16.mesh_0) <= u32(3)))
    {
        _S11 = (g_pc_0.mode_0) != u32(2);
    }
    else
    {
        _S11 = false;
    }
    if(_S11)
    {
        _S26 = 1.0f;
    }
    else
    {
        _S26 = 0.0f;
    }
    o_0.rim_0 = _S26;
    return o_0;
}


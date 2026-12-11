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

fn HgfxBuf_Load_0( this_1 : HgfxBuf_0,  off_1 : u32) -> CameraUbo256_0
{
    var _S1 : u32 = HgfxBuf_addr_0(this_1, off_1);
    var _S2 : CameraUbo256_0 = CameraUbo256_0( mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S1)/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(48))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(52))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(24))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(40))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(56))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(12))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(28))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(44))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(60))/4])), mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S1 + u32(64))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(80))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(96))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(112))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(68))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(84))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(100))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(116))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(72))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(88))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(104))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(120))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(76))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(92))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(108))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(124))/4])), mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S1 + u32(128))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(144))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(160))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(176))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(132))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(148))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(164))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(180))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(136))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(152))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(168))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(184))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(140))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(156))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(172))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(188))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S1 + u32(192))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(196))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(200))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(204))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S1 + u32(208))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(212))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(216))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(220))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S1 + u32(224))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(228))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(232))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(236))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S1 + u32(240))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(244))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(248))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(252))/4])) );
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

fn HgfxBuf_Load_2( this_3 : HgfxBuf_0,  off_3 : u32) -> vec4<u32>
{
    var _S5 : u32 = HgfxBuf_addr_0(this_3, off_3);
    return vec4<u32>(hgfx_arena_0[(_S5)/4], hgfx_arena_0[(_S5 + u32(4))/4], hgfx_arena_0[(_S5 + u32(8))/4], hgfx_arena_0[(_S5 + u32(12))/4]);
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

struct GlassVsOut_0
{
    @builtin(position) clip_pos_0 : vec4<f32>,
    @location(0) p_rel_0 : vec3<f32>,
    @interpolate(flat) @location(1) n_geo_0 : vec3<f32>,
};

struct Quad8_0
{
     word0_0 : u32,
     word1_0 : u32,
};

@vertex
fn vs_glass(@builtin(vertex_index) vertex_id_0 : u32, @builtin(instance_index) instance_id_0 : u32) -> GlassVsOut_0
{
    var o_0 : GlassVsOut_0;
    var rec_0 : vec4<u32> = HgfxBuf_Load_2(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_a_id_0), instance_id_0 * u32(16));
    var q_0 : Quad8_0;
    q_0.word0_0 = rec_0.x;
    q_0.word1_0 = rec_0.y;
    var _S7 : u32 = rec_0.z;
    var _S8 : i32 = (i32((_S7 << (u32(16)))) >> (u32(16)));
    var _S9 : i32 = i32(rec_0.w);
    var _S10 : i32 = (i32(_S7) >> (u32(16)));
    var _S11 : f32 = HgfxBuf_Load_1(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.frame_buf_id_0), u32(0)).map_and_fog_0.z;
    var _S12 : u32 = (vertex_id_0 & (u32(3)));
    var x_0 : u32 = ((q_0.word0_0) & (u32(31)));
    var y_0 : u32 = ((((q_0.word0_0) >> (u32(5)))) & (u32(31)));
    var z_0 : u32 = ((((q_0.word0_0) >> (u32(10)))) & (u32(31)));
    var w_0 : u32 = (((((q_0.word0_0) >> (u32(15)))) & (u32(31)))) + u32(1);
    var h_0 : u32 = (((((q_0.word0_0) >> (u32(20)))) & (u32(31)))) + u32(1);
    var dir_0 : u32 = ((((q_0.word0_0) >> (u32(25)))) & (u32(7)));
    var flip_0 : u32;
    if((((((q_0.word1_0) & (u32(3)))) + (((((q_0.word1_0) >> (u32(4)))) & (u32(3))))) < ((((((q_0.word1_0) >> (u32(2)))) & (u32(3)))) + (((((q_0.word1_0) >> (u32(6)))) & (u32(3)))))))
    {
        flip_0 = u32(1);
    }
    else
    {
        flip_0 = u32(0);
    }
    var c_0 : u32 = ((_S12 + flip_0) & (u32(3)));
    var _S13 : bool;
    if(c_0 == u32(1))
    {
        _S13 = true;
    }
    else
    {
        _S13 = c_0 == u32(2);
    }
    var u_0 : f32;
    if(_S13)
    {
        u_0 = f32(w_0);
    }
    else
    {
        u_0 = 0.0f;
    }
    if(c_0 == u32(2))
    {
        _S13 = true;
    }
    else
    {
        _S13 = c_0 == u32(3);
    }
    var v_0 : f32;
    if(_S13)
    {
        v_0 = f32(h_0);
    }
    else
    {
        v_0 = 0.0f;
    }
    var base_2 : vec3<f32> = vec3<f32>(f32(_S8) + f32(x_0), f32(_S9) + f32(y_0), f32(_S10) + f32(z_0));
    var pos_0 : vec3<f32>;
    var normal_0 : vec3<f32>;
    if(dir_0 == u32(0))
    {
        const _S14 : vec3<f32> = vec3<f32>(0.0f, 1.0f, 0.0f);
        pos_0 = base_2 + vec3<f32>(u_0, 1.0f, v_0);
        normal_0 = _S14;
    }
    else
    {
        if(dir_0 == u32(1))
        {
            const _S15 : vec3<f32> = vec3<f32>(0.0f, -1.0f, 0.0f);
            pos_0 = base_2 + vec3<f32>(u_0, 0.0f, f32(h_0) - v_0);
            normal_0 = _S15;
        }
        else
        {
            if(dir_0 == u32(2))
            {
                const _S16 : vec3<f32> = vec3<f32>(1.0f, 0.0f, 0.0f);
                pos_0 = base_2 + vec3<f32>(1.0f, v_0, u_0);
                normal_0 = _S16;
            }
            else
            {
                if(dir_0 == u32(3))
                {
                    const _S17 : vec3<f32> = vec3<f32>(-1.0f, 0.0f, 0.0f);
                    pos_0 = base_2 + vec3<f32>(0.0f, v_0, f32(w_0) - u_0);
                    normal_0 = _S17;
                }
                else
                {
                    if(dir_0 == u32(4))
                    {
                        const _S18 : vec3<f32> = vec3<f32>(0.0f, 0.0f, 1.0f);
                        pos_0 = base_2 + vec3<f32>(u_0, v_0, 1.0f);
                        normal_0 = _S18;
                    }
                    else
                    {
                        const _S19 : vec3<f32> = vec3<f32>(0.0f, 0.0f, -1.0f);
                        pos_0 = base_2 + vec3<f32>(f32(w_0) - u_0, v_0, 0.0f);
                        normal_0 = _S19;
                    }
                }
            }
        }
    }
    var world_pos_0 : vec3<f32> = vec3<f32>(_S11) * pos_0;
    o_0.clip_pos_0 = (((vec4<f32>(world_pos_0, 1.0f)) * (HgfxBuf_Load_0(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.camera_buf_id_0), u32(0)).view_proj_0)));
    o_0.p_rel_0 = world_pos_0;
    o_0.n_geo_0 = normal_0;
    return o_0;
}


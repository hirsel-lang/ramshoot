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

fn HgfxBuf_Load_0( this_1 : HgfxBuf_0,  off_1 : u32) -> FrameUbo160_0
{
    var _S1 : u32 = HgfxBuf_addr_0(this_1, off_1);
    var _S2 : FrameUbo160_0 = FrameUbo160_0( mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S1)/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(48))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(52))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(24))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(40))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(56))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(12))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(28))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(44))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(60))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S1 + u32(64))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(68))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(72))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(76))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S1 + u32(80))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(84))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(88))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(92))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S1 + u32(96))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(100))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(104))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(108))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S1 + u32(112))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(116))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(120))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(124))/4])), vec4<u32>(hgfx_arena_0[(_S1 + u32(128))/4], hgfx_arena_0[(_S1 + u32(132))/4], hgfx_arena_0[(_S1 + u32(136))/4], hgfx_arena_0[(_S1 + u32(140))/4]), vec4<u32>(hgfx_arena_0[(_S1 + u32(144))/4], hgfx_arena_0[(_S1 + u32(148))/4], hgfx_arena_0[(_S1 + u32(152))/4], hgfx_arena_0[(_S1 + u32(156))/4]) );
    return _S2;
}

struct Quad8_0
{
     word0_0 : u32,
     word1_0 : u32,
};

fn HgfxBuf_Load_1( this_2 : HgfxBuf_0,  off_2 : u32) -> Quad8_0
{
    var _S3 : u32 = HgfxBuf_addr_0(this_2, off_2);
    var _S4 : Quad8_0 = Quad8_0( hgfx_arena_0[(_S3)/4], hgfx_arena_0[(_S3 + u32(4))/4] );
    return _S4;
}

struct BlockDesc_0
{
     aabb_min_0 : vec3<f32>,
     quad_offset_0 : u32,
     aabb_max_0 : vec3<f32>,
     quad_count_and_dir_0 : u32,
     chunk_origin_0 : vec3<i32>,
     flags_0 : u32,
};

fn HgfxBuf_Load_2( this_3 : HgfxBuf_0,  off_3 : u32) -> BlockDesc_0
{
    var _S5 : u32 = HgfxBuf_addr_0(this_3, off_3);
    var _S6 : BlockDesc_0 = BlockDesc_0( vec3<f32>(bitcast<f32>(hgfx_arena_0[(_S5)/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(8))/4])), hgfx_arena_0[(_S5 + u32(12))/4], vec3<f32>(bitcast<f32>(hgfx_arena_0[(_S5 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S5 + u32(24))/4])), hgfx_arena_0[(_S5 + u32(28))/4], vec3<i32>(bitcast<i32>(hgfx_arena_0[(_S5 + u32(32))/4]), bitcast<i32>(hgfx_arena_0[(_S5 + u32(36))/4]), bitcast<i32>(hgfx_arena_0[(_S5 + u32(40))/4])), hgfx_arena_0[(_S5 + u32(44))/4] );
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

struct SunVsOut_0
{
    @builtin(position) clip_pos_0 : vec4<f32>,
};

@vertex
fn vs_voxel_sun(@builtin(vertex_index) vertex_id_0 : u32, @builtin(instance_index) instance_id_0 : u32) -> SunVsOut_0
{
    var o_0 : SunVsOut_0;
    var block_idx_0 : u32 = (instance_id_0 >> (u32(6)));
    var local_quad_0 : u32 = (instance_id_0 & (u32(63)));
    var blk_0 : BlockDesc_0 = HgfxBuf_Load_2(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_a_id_0), block_idx_0 * u32(48));
    if((local_quad_0 >= (((blk_0.quad_count_and_dir_0) & (u32(255))))))
    {
        o_0.clip_pos_0 = vec4<f32>(0.0f, 0.0f, 0.0f, 1.0f);
        return o_0;
    }
    var quad_index_0 : u32 = blk_0.quad_offset_0 + local_quad_0;
    var q_0 : Quad8_0 = HgfxBuf_Load_1(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_b_id_0), quad_index_0 * u32(8));
    var frame_0 : FrameUbo160_0 = HgfxBuf_Load_0(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.frame_buf_id_0), u32(0));
    var _S8 : f32 = frame_0.map_and_fog_0.z;
    var _S9 : u32 = (vertex_id_0 & (u32(3)));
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
    var c_0 : u32 = ((_S9 + flip_0) & (u32(3)));
    var _S10 : bool;
    if(c_0 == u32(1))
    {
        _S10 = true;
    }
    else
    {
        _S10 = c_0 == u32(2);
    }
    var u_0 : f32;
    if(_S10)
    {
        u_0 = f32(w_0);
    }
    else
    {
        u_0 = 0.0f;
    }
    if(c_0 == u32(2))
    {
        _S10 = true;
    }
    else
    {
        _S10 = c_0 == u32(3);
    }
    var v_0 : f32;
    if(_S10)
    {
        v_0 = f32(h_0);
    }
    else
    {
        v_0 = 0.0f;
    }
    var base_2 : vec3<f32> = vec3<f32>(f32(blk_0.chunk_origin_0.x) + f32(x_0), f32(blk_0.chunk_origin_0.y) + f32(y_0), f32(blk_0.chunk_origin_0.z) + f32(z_0));
    var pos_0 : vec3<f32>;
    if(dir_0 == u32(0))
    {
        pos_0 = base_2 + vec3<f32>(u_0, 1.0f, v_0);
    }
    else
    {
        if(dir_0 == u32(1))
        {
            pos_0 = base_2 + vec3<f32>(u_0, 0.0f, f32(h_0) - v_0);
        }
        else
        {
            if(dir_0 == u32(2))
            {
                pos_0 = base_2 + vec3<f32>(1.0f, v_0, u_0);
            }
            else
            {
                if(dir_0 == u32(3))
                {
                    pos_0 = base_2 + vec3<f32>(0.0f, v_0, f32(w_0) - u_0);
                }
                else
                {
                    if(dir_0 == u32(4))
                    {
                        pos_0 = base_2 + vec3<f32>(u_0, v_0, 1.0f);
                    }
                    else
                    {
                        pos_0 = base_2 + vec3<f32>(f32(w_0) - u_0, v_0, 0.0f);
                    }
                }
            }
        }
    }
    o_0.clip_pos_0 = (((vec4<f32>(vec3<f32>(_S8) * pos_0, 1.0f)) * (frame_0.light_vp_0)));
    return o_0;
}


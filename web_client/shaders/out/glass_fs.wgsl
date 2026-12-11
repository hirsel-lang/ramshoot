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

fn HgfxBuf_Load_0( this_1 : HgfxBuf_0,  off_1 : u32) -> u32
{
    return hgfx_arena_0[(HgfxBuf_addr_0(this_1, off_1))/4];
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

fn HgfxTex_x24init_0( id_1 : u32) -> HgfxTex_0
{
    var _S1 : HgfxTex_0;
    _S1.id_0 = id_1;
    return _S1;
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

fn HgfxBuf_Load_1( this_3 : HgfxBuf_0,  off_2 : u32) -> FrameUbo160_0
{
    var _S2 : u32 = HgfxBuf_addr_0(this_3, off_2);
    var _S3 : FrameUbo160_0 = FrameUbo160_0( mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S2)/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(48))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(52))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(24))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(40))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(56))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(12))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(28))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(44))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(60))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(64))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(68))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(72))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(76))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(80))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(84))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(88))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(92))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(96))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(100))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(104))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(108))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(112))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(116))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(120))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(124))/4])), vec4<u32>(hgfx_arena_0[(_S2 + u32(128))/4], hgfx_arena_0[(_S2 + u32(132))/4], hgfx_arena_0[(_S2 + u32(136))/4], hgfx_arena_0[(_S2 + u32(140))/4]), vec4<u32>(hgfx_arena_0[(_S2 + u32(144))/4], hgfx_arena_0[(_S2 + u32(148))/4], hgfx_arena_0[(_S2 + u32(152))/4], hgfx_arena_0[(_S2 + u32(156))/4]) );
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

fn HgfxBuf_Load_2( this_4 : HgfxBuf_0,  off_3 : u32) -> CameraUbo256_0
{
    var _S4 : u32 = HgfxBuf_addr_0(this_4, off_3);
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

fn HgfxTexTable_operatorx5Bx5D_get_0( i_1 : u32) -> HgfxTex_0
{
    return HgfxTex_x24init_0(i_1);
}

struct pixelOutput_0
{
    @location(0) output_0 : vec4<f32>,
};

struct pixelInput_0
{
    @location(0) p_rel_0 : vec3<f32>,
    @interpolate(flat) @location(1) n_geo_0 : vec3<f32>,
};

@fragment
fn fs_glass( _S7 : pixelInput_0, @builtin(position) clip_pos_0 : vec4<f32>) -> pixelOutput_0
{
    var _S8 : f32;
    var _S9 : f32;
    var _S10 : f32;
    var _S11 : bool;
    var _S12 : f32;
    var _S13 : bool;
    var _S14 : f32;
    var _S15 : bool;
    var _S16 : f32;
    var _S17 : vec3<f32>;
    var cam_0 : CameraUbo256_0 = HgfxBuf_Load_2(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.camera_buf_id_0), u32(0));
    var frame_0 : FrameUbo160_0 = HgfxBuf_Load_1(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.frame_buf_id_0), u32(0));
    var _S18 : HgfxTex_0 = HgfxTexTable_operatorx5Bx5D_get_0(frame_0.tex_and_buf_ids0_0.x);
    var _S19 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(frame_0.counts_and_buf_ids1_0.z);
    var p_abs_0 : vec3<f32> = _S7.p_rel_0 + frame_0.origin_and_time_0.xyz;
    var to_eye_0 : vec3<f32> = cam_0.cam_eye_0.xyz - _S7.p_rel_0;
    var dist_0 : f32 = length(to_eye_0);
    var V_0 : vec3<f32> = to_eye_0 / vec3<f32>(max(dist_0, 9.9999997473787516e-05f));
    var L_0 : vec3<f32> = frame_0.sun_dir_and_span_0.xyz;
    var fresnel_0 : f32 = 0.039999999105930328f + 0.95999997854232788f * pow(1.0f - saturate(abs(dot(_S7.n_geo_0, V_0))), 5.0f);
    var _S20 : f32 = 1.0f - fresnel_0;
    var alpha_0 : f32 = 1.0f - 0.72000002861022949f * _S20;
    loop
    {
        var ndotl_geo_0 : f32 = dot(_S7.n_geo_0, L_0);
        _S8 = ndotl_geo_0;
        if((ndotl_geo_0 <= 0.0f))
        {
            _S9 = 0.0f;
            break;
        }
        var lp_0 : vec4<f32> = (((vec4<f32>(_S7.p_rel_0, 1.0f)) * (frame_0.light_vp_0)));
        var _S21 : f32 = 0.5f + 0.5f * lp_0.x;
        var _S22 : f32 = 0.5f - 0.5f * lp_0.y;
        var uv_0 : vec2<f32> = vec2<f32>(_S21, _S22);
        var _S23 : bool;
        if((_S21 < 0.0f))
        {
            _S23 = true;
        }
        else
        {
            _S23 = (_S21 > 1.0f);
        }
        if(_S23)
        {
            _S23 = true;
        }
        else
        {
            _S23 = (_S22 < 0.0f);
        }
        if(_S23)
        {
            _S23 = true;
        }
        else
        {
            _S23 = (_S22 > 1.0f);
        }
        if(_S23)
        {
            _S23 = true;
        }
        else
        {
            _S23 = ((lp_0.z) < 0.0f);
        }
        if(_S23)
        {
            _S23 = true;
        }
        else
        {
            _S23 = ((lp_0.z) > 1.0f);
        }
        if(_S23)
        {
            _S9 = 1.0f;
            break;
        }
        var inv_res_0 : f32 = frame_0.map_and_fog_0.y;
        var res_0 : f32 = 1.0f / max(inv_res_0, 9.99999997475242708e-07f);
        var _S24 : f32 = 224.0f * inv_res_0;
        var _S25 : f32 = 0.001500000013038516f / max(frame_0.sun_dir_and_span_0.w, 1.0f);
        var R_0 : vec3<f32> = normalize(cross(vec3<f32>(0.0f, 1.0f, 0.0f), L_0));
        var _S26 : vec3<f32> = cross(L_0, R_0);
        var _S27 : f32 = max(ndotl_geo_0, 0.079999998211860657f);
        var tex_pos_0 : vec2<f32> = uv_0 * vec2<f32>(res_0) - vec2<f32>(0.5f);
        var _S28 : vec2<i32> = vec2<i32>(floor(tex_pos_0));
        var f_0 : vec2<f32> = tex_pos_0 - vec2<f32>(_S28);
        var _S29 : i32 = i32(res_0) - i32(1);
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
            var ij_0 : vec2<i32> = _S28 + vec2<i32>(ox_0, oy_0);
            if((any(((ij_0 < vec2<i32>(i32(0)))))))
            {
                _S23 = true;
            }
            else
            {
                _S23 = (any(((ij_0 > vec2<i32>(_S29)))));
            }
            if(_S23)
            {
                vis_0[k_0] = 1.0f;
                k_0 = k_0 + i32(1);
                continue;
            }
            var q_0 : vec3<f32> = vec3<f32>(_S24) * (R_0 * vec3<f32>((f32(ox_0) - f_0.x)) - _S26 * vec3<f32>((f32(oy_0) - f_0.y)));
            var _S30 : i32 = k_0;
            if((((((vec4<f32>(_S7.p_rel_0 + q_0 - L_0 * vec3<f32>((dot(_S7.n_geo_0, q_0) / _S27)), 1.0f)) * (frame_0.light_vp_0))).z) <= (HgfxTex_Load_0(_S18, vec3<i32>(ij_0, i32(0))).x + _S25)))
            {
                _S9 = 1.0f;
            }
            else
            {
                _S9 = 0.0f;
            }
            vis_0[_S30] = _S9;
            k_0 = k_0 + i32(1);
        }
        var _S31 : f32 = f_0.x;
        _S9 = mix(mix(vis_0[i32(0)], vis_0[i32(1)], _S31), mix(vis_0[i32(2)], vis_0[i32(3)], _S31), f_0.y);
        break;
    }
    var _S32 : vec3<i32> = vec3<i32>(floor((p_abs_0 + _S7.n_geo_0 * vec3<f32>(0.05000000074505806f)) * vec3<f32>(2.0f)));
    var y_sample_0 : i32 = _S32.y;
    var _S33 : i32 = _S32.x;
    var _S34 : i32 = _S32.z;
    var _S35 : u32 = u32(clamp(_S34, i32(0), i32(255))) * u32(256);
    var _S36 : u32 = u32(clamp(_S33, i32(0), i32(255)));
    var byte_idx_0 : u32 = _S35 + _S36;
    var _S37 : f32;
    if((i32(((((HgfxBuf_Load_0(_S19, ((byte_idx_0 >> (u32(2)))) * u32(4))) >> ((((byte_idx_0 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        _S37 = 1.0f;
    }
    else
    {
        _S37 = 0.0f;
    }
    var byte_idx_1 : u32 = _S35 + u32(clamp(_S33 + i32(2), i32(0), i32(255)));
    var _S38 : f32;
    if((i32(((((HgfxBuf_Load_0(_S19, ((byte_idx_1 >> (u32(2)))) * u32(4))) >> ((((byte_idx_1 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        _S38 = 1.0f;
    }
    else
    {
        _S38 = 0.0f;
    }
    var open_0 : f32 = _S37 + _S38;
    var byte_idx_2 : u32 = _S35 + u32(clamp(_S33 - i32(2), i32(0), i32(255)));
    if((i32(((((HgfxBuf_Load_0(_S19, ((byte_idx_2 >> (u32(2)))) * u32(4))) >> ((((byte_idx_2 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        _S37 = 1.0f;
    }
    else
    {
        _S37 = 0.0f;
    }
    var open_1 : f32 = open_0 + _S37;
    var byte_idx_3 : u32 = u32(clamp(_S34 + i32(2), i32(0), i32(255))) * u32(256) + _S36;
    if((i32(((((HgfxBuf_Load_0(_S19, ((byte_idx_3 >> (u32(2)))) * u32(4))) >> ((((byte_idx_3 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        _S37 = 1.0f;
    }
    else
    {
        _S37 = 0.0f;
    }
    var open_2 : f32 = open_1 + _S37;
    var byte_idx_4 : u32 = u32(clamp(_S34 - i32(2), i32(0), i32(255))) * u32(256) + _S36;
    if((i32(((((HgfxBuf_Load_0(_S19, ((byte_idx_4 >> (u32(2)))) * u32(4))) >> ((((byte_idx_4 & (u32(3)))) * u32(8))))) & (u32(255)))) <= y_sample_0))
    {
        _S37 = 1.0f;
    }
    else
    {
        _S37 = 0.0f;
    }
    var _S39 : f32 = (open_2 + _S37) * 0.20000000298023224f;
    var _S40 : f32 = max(reflect(- V_0, _S7.n_geo_0).y, 0.019999999552965164f);
    loop
    {
        var x_0 : f32 = saturate(0.74117648601531982f);
        _S10 = x_0;
        var _S41 : bool = (x_0 <= 0.040449999272823334f);
        _S11 = _S41;
        if(_S41)
        {
            _S37 = x_0 / 12.920000076293945f;
        }
        else
        {
            _S37 = pow((x_0 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_1 : f32 = saturate(0.85098040103912354f);
        _S12 = x_1;
        var _S42 : bool = (x_1 <= 0.040449999272823334f);
        _S13 = _S42;
        if(_S42)
        {
            _S38 = x_1 / 12.920000076293945f;
        }
        else
        {
            _S38 = pow((x_1 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_2 : f32 = saturate(0.90980392694473267f);
        _S14 = x_2;
        var _S43 : bool = (x_2 <= 0.040449999272823334f);
        _S15 = _S43;
        if(_S43)
        {
            _S16 = x_2 / 12.920000076293945f;
        }
        else
        {
            _S16 = pow((x_2 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var _S44 : vec3<f32> = vec3<f32>(_S37, _S38, _S16);
        var x_3 : f32 = saturate(0.25882354378700256f);
        if((x_3 <= 0.040449999272823334f))
        {
            _S37 = x_3 / 12.920000076293945f;
        }
        else
        {
            _S37 = pow((x_3 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_4 : f32 = saturate(0.48235294222831726f);
        if((x_4 <= 0.040449999272823334f))
        {
            _S38 = x_4 / 12.920000076293945f;
        }
        else
        {
            _S38 = pow((x_4 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_5 : f32 = saturate(0.76470589637756348f);
        if((x_5 <= 0.040449999272823334f))
        {
            _S16 = x_5 / 12.920000076293945f;
        }
        else
        {
            _S16 = pow((x_5 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var _S45 : vec3<f32> = vec3<f32>(_S37, _S38, _S16);
        if((_S40 >= 0.0f))
        {
            _S17 = mix(_S44, _S45, vec3<f32>(pow(saturate(_S40), 0.51999998092651367f)));
            break;
        }
        _S17 = mix(_S44, _S44 * vec3<f32>(0.72000002861022949f), vec3<f32>(saturate(- _S40 * 3.0f)));
        break;
    }
    if(_S11)
    {
        _S37 = _S10 / 12.920000076293945f;
    }
    else
    {
        _S37 = pow((_S10 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    if(_S13)
    {
        _S38 = _S12 / 12.920000076293945f;
    }
    else
    {
        _S38 = pow((_S12 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    if(_S15)
    {
        _S16 = _S14 / 12.920000076293945f;
    }
    else
    {
        _S16 = pow((_S14 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var env_0 : vec3<f32> = mix(vec3<f32>(_S37, _S38, _S16) * vec3<f32>(0.15999999642372131f), _S17 * vec3<f32>((0.55000001192092896f + 0.44999998807907104f * _S9)), vec3<f32>(_S39));
    var x_6 : f32 = saturate(0.61960786581039429f);
    if((x_6 <= 0.040449999272823334f))
    {
        _S37 = x_6 / 12.920000076293945f;
    }
    else
    {
        _S37 = pow((x_6 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_7 : f32 = saturate(0.7607843279838562f);
    if((x_7 <= 0.040449999272823334f))
    {
        _S38 = x_7 / 12.920000076293945f;
    }
    else
    {
        _S38 = pow((x_7 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_8 : f32 = saturate(0.80000001192092896f);
    if((x_8 <= 0.040449999272823334f))
    {
        _S16 = x_8 / 12.920000076293945f;
    }
    else
    {
        _S16 = pow((x_8 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S46 : vec3<f32> = (vec3<f32>(_S37, _S38, _S16) * vec3<f32>((0.14000000059604645f + 0.2199999988079071f * _S39 + 0.30000001192092896f * _S9 * saturate(_S8))) * vec3<f32>((0.2800000011920929f * _S20)) + env_0 * vec3<f32>(fresnel_0) + frame_0.sun_color_and_intensity_0.xyz * vec3<f32>((0.89999997615814209f * _S9 * pow(saturate(dot(_S7.n_geo_0, normalize(L_0 + V_0))), 240.0f)))) / vec3<f32>(max(alpha_0, 0.0010000000474974513f));
    var _S47 : f32 = min(0.2199999988079071f, 1.0f - exp(- frame_0.map_and_fog_0.w * max(dist_0 - 20.0f, 0.0f)));
    if(_S11)
    {
        _S9 = _S10 / 12.920000076293945f;
    }
    else
    {
        _S9 = pow((_S10 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    if(_S13)
    {
        _S37 = _S12 / 12.920000076293945f;
    }
    else
    {
        _S37 = pow((_S12 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    if(_S15)
    {
        _S38 = _S14 / 12.920000076293945f;
    }
    else
    {
        _S38 = pow((_S14 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S48 : vec2<f32> = clip_pos_0.xy;
    var _S49 : vec3<f32> = max(mix(_S46, vec3<f32>(_S9, _S37, _S38), vec3<f32>(_S47)), vec3<f32>(0.0f, 0.0f, 0.0f));
    var _S50 : vec3<f32> = vec3<f32>(0.80000001192092896f);
    var _S51 : vec3<f32> = vec3<f32>(0.20000000298023224f);
    var compressed_0 : vec3<f32> = _S50 + _S51 * (vec3<f32>(1.0f) - exp(- (_S49 - _S50) / _S51));
    var _S52 : f32 = _S49.x;
    if((_S52 <= 0.80000001192092896f))
    {
        _S9 = _S52;
    }
    else
    {
        _S9 = compressed_0.x;
    }
    var _S53 : f32 = _S49.y;
    if((_S53 <= 0.80000001192092896f))
    {
        _S37 = _S53;
    }
    else
    {
        _S37 = compressed_0.y;
    }
    var _S54 : f32 = _S49.z;
    if((_S54 <= 0.80000001192092896f))
    {
        _S38 = _S54;
    }
    else
    {
        _S38 = compressed_0.z;
    }
    var delta_0 : f32 = (fract(52.982917785644531f * fract(dot(floor(_S48), vec2<f32>(0.067110560834407806f, 0.0058371499180793762f)))) - 0.5f) / 255.0f;
    var x_9 : f32 = saturate(_S9);
    if((x_9 <= 0.0031308000907301903f))
    {
        _S9 = x_9 * 12.920000076293945f;
    }
    else
    {
        _S9 = 1.0549999475479126f * pow(x_9, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_10 : f32 = saturate(_S37);
    if((x_10 <= 0.0031308000907301903f))
    {
        _S37 = x_10 * 12.920000076293945f;
    }
    else
    {
        _S37 = 1.0549999475479126f * pow(x_10, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_11 : f32 = saturate(_S38);
    if((x_11 <= 0.0031308000907301903f))
    {
        _S38 = x_11 * 12.920000076293945f;
    }
    else
    {
        _S38 = 1.0549999475479126f * pow(x_11, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var _S55 : vec3<f32> = saturate(vec3<f32>(_S9, _S37, _S38) + vec3<f32>(delta_0));
    var x_12 : f32 = saturate(_S55.x);
    if((x_12 <= 0.040449999272823334f))
    {
        _S9 = x_12 / 12.920000076293945f;
    }
    else
    {
        _S9 = pow((x_12 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_13 : f32 = saturate(_S55.y);
    if((x_13 <= 0.040449999272823334f))
    {
        _S37 = x_13 / 12.920000076293945f;
    }
    else
    {
        _S37 = pow((x_13 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_14 : f32 = saturate(_S55.z);
    if((x_14 <= 0.040449999272823334f))
    {
        _S38 = x_14 / 12.920000076293945f;
    }
    else
    {
        _S38 = pow((x_14 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S56 : pixelOutput_0 = pixelOutput_0( vec4<f32>(vec3<f32>(_S9, _S37, _S38), alpha_0) );
    return _S56;
}


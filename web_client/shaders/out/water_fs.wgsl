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
};

struct Trixel_0
{
     center_0 : vec2<f32>,
     noise_0 : f32,
     fade_0 : f32,
};

@fragment
fn fs_water( _S7 : pixelInput_0, @builtin(position) clip_pos_0 : vec4<f32>) -> pixelOutput_0
{
    var _S8 : bool;
    var d_wall_0 : f32;
    var _S9 : f32;
    var _S10 : bool;
    var _S11 : f32;
    var _S12 : bool;
    var _S13 : f32;
    var _S14 : bool;
    var rgb_0 : vec3<f32>;
    var _S15 : bool;
    var cam_0 : CameraUbo256_0 = HgfxBuf_Load_2(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.camera_buf_id_0), u32(0));
    var frame_0 : FrameUbo160_0 = HgfxBuf_Load_1(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.frame_buf_id_0), u32(0));
    var _S16 : HgfxTex_0 = HgfxTexTable_operatorx5Bx5D_get_0(frame_0.tex_and_buf_ids0_0.x);
    var _S17 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(frame_0.counts_and_buf_ids1_0.y);
    var p_abs_0 : vec3<f32> = _S7.p_rel_0 + frame_0.origin_and_time_0.xyz;
    var xz_0 : vec2<f32> = p_abs_0.xz;
    var t_0 : f32 = frame_0.origin_and_time_0.w;
    var _S18 : f32 = max(length((fwidth((xz_0)))), 9.9999997473787516e-05f);
    var d1_0 : vec2<f32> = normalize(vec2<f32>(1.0f, 0.25f));
    var d2_0 : vec2<f32> = normalize(vec2<f32>(0.20000000298023224f, 1.0f));
    var _S19 : f32 = 2.0f * _S18;
    var _S20 : f32 = 0.64999997615814209f * t_0;
    var _S21 : f32 = 0.38999998569488525f * t_0;
    var grad_0 : vec2<f32> = vec2<f32>((saturate(2.4000000953674316f / _S19 - 0.5f) * 0.062831848859786987f)) * d1_0 * vec2<f32>(cos(2.6179938316345215f * (dot(d1_0, xz_0) - _S20))) + vec2<f32>((saturate(0.85000002384185791f / _S19 - 0.5f) * 0.073919825255870819f)) * d2_0 * vec2<f32>(cos(7.3919825553894043f * (dot(d2_0, xz_0) - _S21)));
    var N_0 : vec3<f32> = normalize(vec3<f32>(- grad_0.x, 1.0f, - grad_0.y));
    var _S22 : vec3<f32> = cam_0.cam_eye_0.xyz;
    var V_0 : vec3<f32> = normalize(_S22 - _S7.p_rel_0);
    var L_0 : vec3<f32> = frame_0.sun_dir_and_span_0.xyz;
    const _S23 : vec3<f32> = vec3<f32>(0.0f, 1.0f, 0.0f);
    loop
    {
        var ndotl_geo_0 : f32 = dot(_S23, L_0);
        if((ndotl_geo_0 <= 0.0f))
        {
            d_wall_0 = 0.0f;
            break;
        }
        var lp_0 : vec4<f32> = (((vec4<f32>(_S7.p_rel_0, 1.0f)) * (frame_0.light_vp_0)));
        var _S24 : f32 = 0.5f + 0.5f * lp_0.x;
        var _S25 : f32 = 0.5f - 0.5f * lp_0.y;
        var uv_0 : vec2<f32> = vec2<f32>(_S24, _S25);
        if((_S24 < 0.0f))
        {
            _S8 = true;
        }
        else
        {
            _S8 = (_S24 > 1.0f);
        }
        if(_S8)
        {
            _S8 = true;
        }
        else
        {
            _S8 = (_S25 < 0.0f);
        }
        if(_S8)
        {
            _S8 = true;
        }
        else
        {
            _S8 = (_S25 > 1.0f);
        }
        if(_S8)
        {
            _S8 = true;
        }
        else
        {
            _S8 = ((lp_0.z) < 0.0f);
        }
        if(_S8)
        {
            _S8 = true;
        }
        else
        {
            _S8 = ((lp_0.z) > 1.0f);
        }
        if(_S8)
        {
            d_wall_0 = 1.0f;
            break;
        }
        var inv_res_0 : f32 = frame_0.map_and_fog_0.y;
        var res_0 : f32 = 1.0f / max(inv_res_0, 9.99999997475242708e-07f);
        var _S26 : f32 = 224.0f * inv_res_0;
        var _S27 : f32 = 0.001500000013038516f / max(frame_0.sun_dir_and_span_0.w, 1.0f);
        var R_0 : vec3<f32> = normalize(cross(_S23, L_0));
        var _S28 : vec3<f32> = cross(L_0, R_0);
        var _S29 : f32 = max(ndotl_geo_0, 0.079999998211860657f);
        var tex_pos_0 : vec2<f32> = uv_0 * vec2<f32>(res_0) - vec2<f32>(0.5f);
        var _S30 : vec2<i32> = vec2<i32>(floor(tex_pos_0));
        var f_0 : vec2<f32> = tex_pos_0 - vec2<f32>(_S30);
        var _S31 : i32 = i32(res_0) - i32(1);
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
            var ij_0 : vec2<i32> = _S30 + vec2<i32>(ox_0, oy_0);
            if((any(((ij_0 < vec2<i32>(i32(0)))))))
            {
                _S8 = true;
            }
            else
            {
                _S8 = (any(((ij_0 > vec2<i32>(_S31)))));
            }
            if(_S8)
            {
                vis_0[k_0] = 1.0f;
                k_0 = k_0 + i32(1);
                continue;
            }
            var q_0 : vec3<f32> = vec3<f32>(_S26) * (R_0 * vec3<f32>((f32(ox_0) - f_0.x)) - _S28 * vec3<f32>((f32(oy_0) - f_0.y)));
            var _S32 : i32 = k_0;
            if((((((vec4<f32>(_S7.p_rel_0 + q_0 - L_0 * vec3<f32>((dot(_S23, q_0) / _S29)), 1.0f)) * (frame_0.light_vp_0))).z) <= (HgfxTex_Load_0(_S16, vec3<i32>(ij_0, i32(0))).x + _S27)))
            {
                d_wall_0 = 1.0f;
            }
            else
            {
                d_wall_0 = 0.0f;
            }
            vis_0[_S32] = d_wall_0;
            k_0 = k_0 + i32(1);
        }
        var _S33 : f32 = f_0.x;
        d_wall_0 = mix(mix(vis_0[i32(0)], vis_0[i32(1)], _S33), mix(vis_0[i32(2)], vis_0[i32(3)], _S33), f_0.y);
        break;
    }
    var x_0 : f32 = saturate(0.13725490868091583f);
    var _S34 : f32;
    if((x_0 <= 0.040449999272823334f))
    {
        _S34 = x_0 / 12.920000076293945f;
    }
    else
    {
        _S34 = pow((x_0 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_1 : f32 = saturate(0.3490196168422699f);
    var _S35 : f32;
    if((x_1 <= 0.040449999272823334f))
    {
        _S35 = x_1 / 12.920000076293945f;
    }
    else
    {
        _S35 = pow((x_1 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_2 : f32 = saturate(0.36862745881080627f);
    var _S36 : f32;
    if((x_2 <= 0.040449999272823334f))
    {
        _S36 = x_2 / 12.920000076293945f;
    }
    else
    {
        _S36 = pow((x_2 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S37 : vec3<f32> = vec3<f32>(_S34, _S35, _S36);
    var x_3 : f32 = saturate(0.33725491166114807f);
    if((x_3 <= 0.040449999272823334f))
    {
        _S34 = x_3 / 12.920000076293945f;
    }
    else
    {
        _S34 = pow((x_3 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_4 : f32 = saturate(0.5058823823928833f);
    if((x_4 <= 0.040449999272823334f))
    {
        _S35 = x_4 / 12.920000076293945f;
    }
    else
    {
        _S35 = pow((x_4 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_5 : f32 = saturate(0.48235294222831726f);
    var _S38 : bool = (x_5 <= 0.040449999272823334f);
    if(_S38)
    {
        _S36 = x_5 / 12.920000076293945f;
    }
    else
    {
        _S36 = pow((x_5 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S39 : f32 = p_abs_0.z;
    var d_north_bank_0 : f32 = _S39 - 57.0f;
    var d_south_bank_0 : f32 = 71.0f - _S39;
    var shallow_w_0 : f32 = 1.0f - smoothstep(0.0f, 0.64999997615814209f, min(d_north_bank_0, d_south_bank_0));
    var water_base_0 : vec3<f32> = mix(_S37, vec3<f32>(_S34, _S35, _S36), vec3<f32>(shallow_w_0));
    var fresnel_0 : f32 = 0.019999999552965164f + 0.98000001907348633f * pow(1.0f - saturate(dot(V_0, N_0)), 5.0f);
    var _S40 : f32 = max(reflect(- V_0, N_0).y, 0.019999999552965164f);
    loop
    {
        var x_6 : f32 = saturate(0.74117648601531982f);
        _S9 = x_6;
        var _S41 : bool = (x_6 <= 0.040449999272823334f);
        _S10 = _S41;
        if(_S41)
        {
            _S34 = x_6 / 12.920000076293945f;
        }
        else
        {
            _S34 = pow((x_6 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_7 : f32 = saturate(0.85098040103912354f);
        _S11 = x_7;
        var _S42 : bool = (x_7 <= 0.040449999272823334f);
        _S12 = _S42;
        if(_S42)
        {
            _S35 = x_7 / 12.920000076293945f;
        }
        else
        {
            _S35 = pow((x_7 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_8 : f32 = saturate(0.90980392694473267f);
        _S13 = x_8;
        var _S43 : bool = (x_8 <= 0.040449999272823334f);
        _S14 = _S43;
        if(_S43)
        {
            _S36 = x_8 / 12.920000076293945f;
        }
        else
        {
            _S36 = pow((x_8 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var _S44 : vec3<f32> = vec3<f32>(_S34, _S35, _S36);
        var x_9 : f32 = saturate(0.25882354378700256f);
        if((x_9 <= 0.040449999272823334f))
        {
            _S34 = x_9 / 12.920000076293945f;
        }
        else
        {
            _S34 = pow((x_9 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        if(_S38)
        {
            _S35 = x_5 / 12.920000076293945f;
        }
        else
        {
            _S35 = pow((x_5 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_10 : f32 = saturate(0.76470589637756348f);
        if((x_10 <= 0.040449999272823334f))
        {
            _S36 = x_10 / 12.920000076293945f;
        }
        else
        {
            _S36 = pow((x_10 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var _S45 : vec3<f32> = vec3<f32>(_S34, _S35, _S36);
        if((_S40 >= 0.0f))
        {
            rgb_0 = mix(_S44, _S45, vec3<f32>(pow(saturate(_S40), 0.51999998092651367f)));
            break;
        }
        rgb_0 = mix(_S44, _S44 * vec3<f32>(0.72000002861022949f), vec3<f32>(saturate(- _S40 * 3.0f)));
        break;
    }
    var _S46 : vec3<f32> = vec3<f32>((0.55000001192092896f + 0.44999998807907104f * d_wall_0));
    var rgb_1 : vec3<f32> = mix(water_base_0 * _S46, rgb_0 * vec3<f32>((0.40000000596046448f + 0.60000002384185791f * d_wall_0)), vec3<f32>(fresnel_0));
    var H_0 : vec3<f32> = normalize(L_0 + V_0);
    var glint_0 : f32 = 0.64999997615814209f * d_wall_0 * pow(saturate(dot(N_0, H_0)), 96.0f);
    var drift_0 : vec2<f32> = vec2<f32>(0.20000000298023224f, 0.059999998658895493f) * vec2<f32>(t_0);
    var _S47 : vec2<f32> = xz_0 - drift_0;
    var _S48 : vec2<f32> = vec2<f32>(16.0f);
    var grid_0 : vec2<f32> = _S47 * _S48;
    var _S49 : vec2<i32> = vec2<i32>(floor(grid_0));
    var _S50 : i32 = _S49.x;
    var _S51 : i32 = _S49.y;
    var flip_0 : bool = ((((_S50 ^ (_S51))) & (i32(1)))) != i32(0);
    var f_1 : vec2<f32> = fract(grid_0);
    var _S52 : f32 = f_1.y;
    if(flip_0)
    {
        _S34 = 1.0f - f_1.x;
    }
    else
    {
        _S34 = f_1.x;
    }
    var upper_0 : bool = (_S52 > _S34);
    var center_1 : vec2<f32>;
    var _S53 : vec2<f32>;
    if(upper_0)
    {
        _S53 = vec2<f32>(0.3333333432674408f, 0.66666668653488159f);
    }
    else
    {
        _S53 = vec2<f32>(0.66666668653488159f, 0.3333333432674408f);
    }
    center_1 = _S53;
    if(flip_0)
    {
        center_1[i32(0)] = 1.0f - center_1.x;
    }
    var h_0 : u32 = ((((u32(_S50) * u32(2654435769)) ^ ((u32(_S51) * u32(2246822507))))) ^ ((select(u32(0), u32(1), upper_0) * u32(3266489909))));
    var h_1 : u32 = ((h_0 ^ (((h_0 >> (u32(16))))))) * u32(2146121005);
    var h_2 : u32 = (h_1 ^ (((h_1 >> (u32(15))))));
    var tri_0 : Trixel_0;
    tri_0.center_0 = (vec2<f32>(_S49) + center_1) / _S48;
    tri_0.noise_0 = f32((h_2 & (u32(65535)))) / 32767.5f - 1.0f;
    tri_0.fade_0 = 1.0f - smoothstep(0.34999999403953552f, 1.1499999761581421f, max(length((fwidth((grid_0)))), 9.9999997473787516e-05f));
    var _S54 : Trixel_0 = tri_0;
    var sampleXZ_0 : vec2<f32> = _S54.center_0 + drift_0;
    var cellGrad_0 : vec2<f32> = d1_0 * vec2<f32>(0.062831848859786987f) * vec2<f32>(cos(2.6179938316345215f * (dot(d1_0, sampleXZ_0) - _S20))) + d2_0 * vec2<f32>(0.073919825255870819f) * vec2<f32>(cos(7.3919825553894043f * (dot(d2_0, sampleXZ_0) - _S21)));
    var capillary_0 : vec2<f32> = vec2<f32>(0.44999998807907104f) * vec2<f32>(_S54.noise_0, fract(_S54.noise_0 * 19.170000076293945f) * 2.0f - 1.0f);
    var _S55 : f32 = xz_0.x;
    var _S56 : f32 = xz_0.y;
    var rgb_2 : vec3<f32> = rgb_1 + frame_0.sun_color_and_intensity_0.xyz * vec3<f32>(mix(glint_0, d_wall_0 * (0.64999997615814209f * pow(saturate(dot(normalize(vec3<f32>(- cellGrad_0.x + capillary_0.x, 1.0f, - cellGrad_0.y + capillary_0.y)), H_0)), 96.0f)), _S54.fade_0)) + vec3<f32>(0.75f, 1.0f, 0.81999999284744263f) * vec3<f32>((0.090000003576278687f * pow(saturate(1.0f - abs(sin(4.0999999046325684f * _S55 + 0.69999998807907104f * t_0) + 0.63999998569488525f * sin(5.3000001907348633f * _S56 - 1.1000000238418579f * t_0))), 8.0f) * (shallow_w_0 * (1.0f - smoothstep(0.10000000149011612f, 0.30000001192092896f, _S18))) * d_wall_0));
    var _S57 : f32 = p_abs_0.x * 2.0f;
    var vx_0 : i32 = i32(floor(_S57));
    var _S58 : f32 = _S39 * 2.0f;
    var vz_0 : i32 = i32(floor(_S58));
    if((d_north_bank_0 < 0.40000000596046448f))
    {
        loop
        {
            loop
            {
                if((vx_0 < i32(0)))
                {
                    _S8 = true;
                }
                else
                {
                    _S8 = (vx_0 >= i32(256));
                }
                if(_S8)
                {
                    _S8 = false;
                    break;
                }
                var _S59 : u32 = u32(vx_0);
                _S8 = (((((HgfxBuf_Load_0(_S17, (((((((((_S59 >> (u32(5)))) + u32(48)) << (u32(10)))) | (u32(128)))) | (((_S59 & (u32(31))))))) * u32(4))) >> (u32(17)))) & (u32(1)))) != u32(0);
                break;
            }
            break;
        }
        if(_S8)
        {
            d_wall_0 = min(10.0f, max(d_north_bank_0, 0.0f));
        }
        else
        {
            d_wall_0 = 10.0f;
        }
    }
    else
    {
        d_wall_0 = 10.0f;
    }
    if((d_south_bank_0 < 0.40000000596046448f))
    {
        loop
        {
            loop
            {
                if((vx_0 < i32(0)))
                {
                    _S8 = true;
                }
                else
                {
                    _S8 = (vx_0 >= i32(256));
                }
                if(_S8)
                {
                    _S8 = false;
                    break;
                }
                var _S60 : u32 = u32(vx_0);
                _S8 = (((((HgfxBuf_Load_0(_S17, (((((((((_S60 >> (u32(5)))) + u32(64)) << (u32(10)))) | (u32(128)))) | (((_S60 & (u32(31))))))) * u32(4))) >> (u32(14)))) & (u32(1)))) != u32(0);
                break;
            }
            break;
        }
        if(_S8)
        {
            d_wall_0 = min(d_wall_0, max(d_south_bank_0, 0.0f));
        }
    }
    var fx_0 : f32 = fract(_S57) * 0.5f;
    var fz_0 : f32 = fract(_S58) * 0.5f;
    var _S61 : i32 = vx_0 - i32(1);
    loop
    {
        loop
        {
            if((_S61 < i32(0)))
            {
                _S8 = true;
            }
            else
            {
                _S8 = (_S61 >= i32(256));
            }
            if(_S8)
            {
                _S8 = true;
            }
            else
            {
                _S8 = (vz_0 < i32(0));
            }
            if(_S8)
            {
                _S8 = true;
            }
            else
            {
                _S8 = (vz_0 >= i32(256));
            }
            if(_S8)
            {
                _S8 = false;
                break;
            }
            var _S62 : u32 = u32(_S61);
            var _S63 : u32 = u32(vz_0);
            _S8 = (((((HgfxBuf_Load_0(_S17, (((((((((_S62 >> (u32(5)))) + u32(8) * (u32(2) * ((_S63 >> (u32(5)))))) << (u32(10)))) | (u32(128)))) | (((_S62 & (u32(31))))))) * u32(4))) >> (((_S63 & (u32(31))))))) & (u32(1)))) != u32(0);
            break;
        }
        break;
    }
    if(_S8)
    {
        d_wall_0 = min(d_wall_0, fx_0);
    }
    var _S64 : i32 = vx_0 + i32(1);
    loop
    {
        loop
        {
            if((_S64 < i32(0)))
            {
                _S8 = true;
            }
            else
            {
                _S8 = (_S64 >= i32(256));
            }
            if(_S8)
            {
                _S8 = true;
            }
            else
            {
                _S8 = (vz_0 < i32(0));
            }
            if(_S8)
            {
                _S8 = true;
            }
            else
            {
                _S8 = (vz_0 >= i32(256));
            }
            if(_S8)
            {
                _S8 = false;
                break;
            }
            var _S65 : u32 = u32(_S64);
            var _S66 : u32 = u32(vz_0);
            _S8 = (((((HgfxBuf_Load_0(_S17, (((((((((_S65 >> (u32(5)))) + u32(8) * (u32(2) * ((_S66 >> (u32(5)))))) << (u32(10)))) | (u32(128)))) | (((_S65 & (u32(31))))))) * u32(4))) >> (((_S66 & (u32(31))))))) & (u32(1)))) != u32(0);
            break;
        }
        break;
    }
    if(_S8)
    {
        d_wall_0 = min(d_wall_0, 0.5f - fx_0);
    }
    var _S67 : i32 = vz_0 - i32(1);
    loop
    {
        loop
        {
            var _S68 : bool = (vx_0 < i32(0));
            _S15 = _S68;
            if(_S68)
            {
                _S8 = true;
            }
            else
            {
                _S8 = (vx_0 >= i32(256));
            }
            if(_S8)
            {
                _S8 = true;
            }
            else
            {
                _S8 = (_S67 < i32(0));
            }
            if(_S8)
            {
                _S8 = true;
            }
            else
            {
                _S8 = (_S67 >= i32(256));
            }
            if(_S8)
            {
                _S8 = false;
                break;
            }
            var _S69 : u32 = u32(vx_0);
            var _S70 : u32 = u32(_S67);
            _S8 = (((((HgfxBuf_Load_0(_S17, (((((((((_S69 >> (u32(5)))) + u32(8) * (u32(2) * ((_S70 >> (u32(5)))))) << (u32(10)))) | (u32(128)))) | (((_S69 & (u32(31))))))) * u32(4))) >> (((_S70 & (u32(31))))))) & (u32(1)))) != u32(0);
            break;
        }
        break;
    }
    if(_S8)
    {
        d_wall_0 = min(d_wall_0, fz_0);
    }
    var _S71 : i32 = vz_0 + i32(1);
    loop
    {
        loop
        {
            if(_S15)
            {
                _S8 = true;
            }
            else
            {
                _S8 = (vx_0 >= i32(256));
            }
            if(_S8)
            {
                _S8 = true;
            }
            else
            {
                _S8 = (_S71 < i32(0));
            }
            if(_S8)
            {
                _S8 = true;
            }
            else
            {
                _S8 = (_S71 >= i32(256));
            }
            if(_S8)
            {
                _S8 = false;
                break;
            }
            var _S72 : u32 = u32(vx_0);
            var _S73 : u32 = u32(_S71);
            _S8 = (((((HgfxBuf_Load_0(_S17, (((((((((_S72 >> (u32(5)))) + u32(8) * (u32(2) * ((_S73 >> (u32(5)))))) << (u32(10)))) | (u32(128)))) | (((_S72 & (u32(31))))))) * u32(4))) >> (((_S73 & (u32(31))))))) & (u32(1)))) != u32(0);
            break;
        }
        break;
    }
    if(_S8)
    {
        d_wall_0 = min(d_wall_0, 0.5f - fz_0);
    }
    if((d_wall_0 < 0.34999999403953552f))
    {
        var foam_0 : f32 = (1.0f - smoothstep(0.039999999105930328f, 0.31999999284744263f, d_wall_0)) * smoothstep(0.15000000596046448f, 0.55000001192092896f, sin(3.0999999046325684f * _S55 + 0.80000001192092896f * t_0) + 0.5f * sin(6.6999998092651367f * _S56 - 1.2999999523162842f * t_0)) * saturate(0.25f / max(_S18, 9.9999997473787516e-05f));
        var x_11 : f32 = saturate(0.7137255072593689f);
        if((x_11 <= 0.040449999272823334f))
        {
            d_wall_0 = x_11 / 12.920000076293945f;
        }
        else
        {
            d_wall_0 = pow((x_11 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_12 : f32 = saturate(0.80000001192092896f);
        if((x_12 <= 0.040449999272823334f))
        {
            _S34 = x_12 / 12.920000076293945f;
        }
        else
        {
            _S34 = pow((x_12 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_13 : f32 = saturate(0.7607843279838562f);
        if((x_13 <= 0.040449999272823334f))
        {
            _S35 = x_13 / 12.920000076293945f;
        }
        else
        {
            _S35 = pow((x_13 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        rgb_0 = mix(rgb_2, vec3<f32>(d_wall_0, _S34, _S35) * _S46, vec3<f32>((0.41999998688697815f * foam_0)));
    }
    else
    {
        rgb_0 = rgb_2;
    }
    var dist_0 : f32 = length(_S7.p_rel_0 - _S22);
    var _S74 : f32 = frame_0.map_and_fog_0.w;
    var _S75 : f32 = min(0.2199999988079071f, 1.0f - exp(- _S74 * max(dist_0 - 20.0f, 0.0f)));
    if(_S10)
    {
        d_wall_0 = _S9 / 12.920000076293945f;
    }
    else
    {
        d_wall_0 = pow((_S9 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    if(_S12)
    {
        _S34 = _S11 / 12.920000076293945f;
    }
    else
    {
        _S34 = pow((_S11 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    if(_S14)
    {
        _S35 = _S13 / 12.920000076293945f;
    }
    else
    {
        _S35 = pow((_S13 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S76 : vec2<f32> = clip_pos_0.xy;
    var _S77 : vec3<f32> = max(mix(rgb_0, vec3<f32>(d_wall_0, _S34, _S35), vec3<f32>(_S75)), vec3<f32>(0.0f, 0.0f, 0.0f));
    var _S78 : vec3<f32> = vec3<f32>(0.80000001192092896f);
    var _S79 : vec3<f32> = vec3<f32>(0.20000000298023224f);
    var compressed_0 : vec3<f32> = _S78 + _S79 * (vec3<f32>(1.0f) - exp(- (_S77 - _S78) / _S79));
    var _S80 : f32 = _S77.x;
    if((_S80 <= 0.80000001192092896f))
    {
        d_wall_0 = _S80;
    }
    else
    {
        d_wall_0 = compressed_0.x;
    }
    var _S81 : f32 = _S77.y;
    if((_S81 <= 0.80000001192092896f))
    {
        _S34 = _S81;
    }
    else
    {
        _S34 = compressed_0.y;
    }
    var _S82 : f32 = _S77.z;
    if((_S82 <= 0.80000001192092896f))
    {
        _S35 = _S82;
    }
    else
    {
        _S35 = compressed_0.z;
    }
    var delta_0 : f32 = (fract(52.982917785644531f * fract(dot(floor(_S76), vec2<f32>(0.067110560834407806f, 0.0058371499180793762f)))) - 0.5f) / 255.0f;
    var x_14 : f32 = saturate(d_wall_0);
    if((x_14 <= 0.0031308000907301903f))
    {
        d_wall_0 = x_14 * 12.920000076293945f;
    }
    else
    {
        d_wall_0 = 1.0549999475479126f * pow(x_14, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_15 : f32 = saturate(_S34);
    if((x_15 <= 0.0031308000907301903f))
    {
        _S34 = x_15 * 12.920000076293945f;
    }
    else
    {
        _S34 = 1.0549999475479126f * pow(x_15, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_16 : f32 = saturate(_S35);
    if((x_16 <= 0.0031308000907301903f))
    {
        _S35 = x_16 * 12.920000076293945f;
    }
    else
    {
        _S35 = 1.0549999475479126f * pow(x_16, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var _S83 : vec3<f32> = saturate(vec3<f32>(d_wall_0, _S34, _S35) + vec3<f32>(delta_0));
    var x_17 : f32 = saturate(_S83.x);
    if((x_17 <= 0.040449999272823334f))
    {
        d_wall_0 = x_17 / 12.920000076293945f;
    }
    else
    {
        d_wall_0 = pow((x_17 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_18 : f32 = saturate(_S83.y);
    if((x_18 <= 0.040449999272823334f))
    {
        _S34 = x_18 / 12.920000076293945f;
    }
    else
    {
        _S34 = pow((x_18 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_19 : f32 = saturate(_S83.z);
    if((x_19 <= 0.040449999272823334f))
    {
        _S35 = x_19 / 12.920000076293945f;
    }
    else
    {
        _S35 = pow((x_19 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S84 : pixelOutput_0 = pixelOutput_0( vec4<f32>(vec3<f32>(d_wall_0, _S34, _S35), 1.0f) );
    return _S84;
}


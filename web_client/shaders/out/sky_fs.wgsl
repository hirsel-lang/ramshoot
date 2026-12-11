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

fn HgfxBuf_Load_1( this_2 : HgfxBuf_0,  off_2 : u32) -> CameraUbo256_0
{
    var _S3 : u32 = HgfxBuf_addr_0(this_2, off_2);
    var _S4 : CameraUbo256_0 = CameraUbo256_0( mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S3)/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(48))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(52))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(24))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(40))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(56))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(12))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(28))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(44))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(60))/4])), mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S3 + u32(64))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(80))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(96))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(112))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(68))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(84))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(100))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(116))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(72))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(88))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(104))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(120))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(76))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(92))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(108))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(124))/4])), mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S3 + u32(128))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(144))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(160))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(176))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(132))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(148))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(164))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(180))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(136))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(152))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(168))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(184))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(140))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(156))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(172))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(188))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S3 + u32(192))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(196))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(200))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(204))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S3 + u32(208))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(212))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(216))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(220))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S3 + u32(224))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(228))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(232))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(236))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S3 + u32(240))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(244))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(248))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(252))/4])) );
    return _S4;
}

fn HgfxBuf_x24init_0( base_1 : u32) -> HgfxBuf_0
{
    var _S5 : HgfxBuf_0;
    _S5.base_0 = base_1;
    return _S5;
}

fn HgfxBufTable_operatorx5Bx5D_get_0( i_0 : u32) -> HgfxBuf_0
{
    return HgfxBuf_x24init_0(hgfx_buf_base_0[i_0]);
}

struct pixelOutput_0
{
    @location(0) output_0 : vec4<f32>,
};

struct pixelInput_0
{
    @location(0) ndc_xy_0 : vec2<f32>,
};

@fragment
fn fs_sky( _S6 : pixelInput_0, @builtin(position) clip_pos_0 : vec4<f32>) -> pixelOutput_0
{
    var _S7 : f32;
    var _S8 : f32;
    var _S9 : f32;
    var _S10 : vec3<f32>;
    var cam_0 : CameraUbo256_0 = HgfxBuf_Load_1(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.camera_buf_id_0), u32(0));
    var frame_0 : FrameUbo160_0 = HgfxBuf_Load_0(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.frame_buf_id_0), u32(0));
    var wp_0 : vec4<f32> = (((vec4<f32>(_S6.ndc_xy_0, 1.0f, 1.0f)) * (cam_0.inv_view_proj_0)));
    var ray_0 : vec3<f32> = normalize(wp_0.xyz / vec3<f32>(wp_0.w) - cam_0.cam_eye_0.xyz);
    loop
    {
        var x_0 : f32 = saturate(0.74117648601531982f);
        if((x_0 <= 0.040449999272823334f))
        {
            _S7 = x_0 / 12.920000076293945f;
        }
        else
        {
            _S7 = pow((x_0 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_1 : f32 = saturate(0.85098040103912354f);
        if((x_1 <= 0.040449999272823334f))
        {
            _S8 = x_1 / 12.920000076293945f;
        }
        else
        {
            _S8 = pow((x_1 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_2 : f32 = saturate(0.90980392694473267f);
        if((x_2 <= 0.040449999272823334f))
        {
            _S9 = x_2 / 12.920000076293945f;
        }
        else
        {
            _S9 = pow((x_2 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var _S11 : vec3<f32> = vec3<f32>(_S7, _S8, _S9);
        var x_3 : f32 = saturate(0.25882354378700256f);
        if((x_3 <= 0.040449999272823334f))
        {
            _S7 = x_3 / 12.920000076293945f;
        }
        else
        {
            _S7 = pow((x_3 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_4 : f32 = saturate(0.48235294222831726f);
        if((x_4 <= 0.040449999272823334f))
        {
            _S8 = x_4 / 12.920000076293945f;
        }
        else
        {
            _S8 = pow((x_4 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_5 : f32 = saturate(0.76470589637756348f);
        if((x_5 <= 0.040449999272823334f))
        {
            _S9 = x_5 / 12.920000076293945f;
        }
        else
        {
            _S9 = pow((x_5 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var _S12 : vec3<f32> = vec3<f32>(_S7, _S8, _S9);
        var _S13 : f32 = ray_0.y;
        if((_S13 >= 0.0f))
        {
            _S10 = mix(_S11, _S12, vec3<f32>(pow(saturate(_S13), 0.51999998092651367f)));
            break;
        }
        _S10 = mix(_S11, _S11 * vec3<f32>(0.72000002861022949f), vec3<f32>(saturate(- _S13 * 3.0f)));
        break;
    }
    var L_0 : vec3<f32> = frame_0.sun_dir_and_span_0.xyz;
    var angle_0 : f32 = atan2(length(cross(ray_0, L_0)), dot(ray_0, L_0));
    var _S14 : f32 = max((fwidth((angle_0))), 0.0001500000071246177f);
    var disc_0 : f32 = 1.0f - smoothstep(0.0046500000171363354f - _S14, 0.0046500000171363354f + _S14, angle_0);
    var glow_0 : f32 = 0.045000001788139343f * exp(- (angle_0 * angle_0) / 0.0015999999595806003f);
    var x_6 : f32 = saturate(1.0f);
    if((x_6 <= 0.040449999272823334f))
    {
        _S7 = x_6 / 12.920000076293945f;
    }
    else
    {
        _S7 = pow((x_6 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_7 : f32 = saturate(0.94117647409439087f);
    if((x_7 <= 0.040449999272823334f))
    {
        _S8 = x_7 / 12.920000076293945f;
    }
    else
    {
        _S8 = pow((x_7 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_8 : f32 = saturate(0.81176471710205078f);
    if((x_8 <= 0.040449999272823334f))
    {
        _S9 = x_8 / 12.920000076293945f;
    }
    else
    {
        _S9 = pow((x_8 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S15 : vec3<f32> = vec3<f32>(_S7, _S8, _S9);
    var _S16 : vec2<f32> = clip_pos_0.xy;
    var _S17 : vec3<f32> = max(mix(_S10, _S15 * vec3<f32>(1.3500000238418579f), vec3<f32>(disc_0)) + _S15 * vec3<f32>(glow_0), vec3<f32>(0.0f, 0.0f, 0.0f));
    var _S18 : vec3<f32> = vec3<f32>(0.80000001192092896f);
    var _S19 : vec3<f32> = vec3<f32>(0.20000000298023224f);
    var compressed_0 : vec3<f32> = _S18 + _S19 * (vec3<f32>(1.0f) - exp(- (_S17 - _S18) / _S19));
    var _S20 : f32 = _S17.x;
    if((_S20 <= 0.80000001192092896f))
    {
        _S7 = _S20;
    }
    else
    {
        _S7 = compressed_0.x;
    }
    var _S21 : f32 = _S17.y;
    if((_S21 <= 0.80000001192092896f))
    {
        _S8 = _S21;
    }
    else
    {
        _S8 = compressed_0.y;
    }
    var _S22 : f32 = _S17.z;
    if((_S22 <= 0.80000001192092896f))
    {
        _S9 = _S22;
    }
    else
    {
        _S9 = compressed_0.z;
    }
    var delta_0 : f32 = (fract(52.982917785644531f * fract(dot(floor(_S16), vec2<f32>(0.067110560834407806f, 0.0058371499180793762f)))) - 0.5f) / 255.0f;
    var x_9 : f32 = saturate(_S7);
    if((x_9 <= 0.0031308000907301903f))
    {
        _S7 = x_9 * 12.920000076293945f;
    }
    else
    {
        _S7 = 1.0549999475479126f * pow(x_9, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_10 : f32 = saturate(_S8);
    if((x_10 <= 0.0031308000907301903f))
    {
        _S8 = x_10 * 12.920000076293945f;
    }
    else
    {
        _S8 = 1.0549999475479126f * pow(x_10, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_11 : f32 = saturate(_S9);
    if((x_11 <= 0.0031308000907301903f))
    {
        _S9 = x_11 * 12.920000076293945f;
    }
    else
    {
        _S9 = 1.0549999475479126f * pow(x_11, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var _S23 : vec3<f32> = saturate(vec3<f32>(_S7, _S8, _S9) + vec3<f32>(delta_0));
    var x_12 : f32 = saturate(_S23.x);
    if((x_12 <= 0.040449999272823334f))
    {
        _S7 = x_12 / 12.920000076293945f;
    }
    else
    {
        _S7 = pow((x_12 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_13 : f32 = saturate(_S23.y);
    if((x_13 <= 0.040449999272823334f))
    {
        _S8 = x_13 / 12.920000076293945f;
    }
    else
    {
        _S8 = pow((x_13 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_14 : f32 = saturate(_S23.z);
    if((x_14 <= 0.040449999272823334f))
    {
        _S9 = x_14 / 12.920000076293945f;
    }
    else
    {
        _S9 = pow((x_14 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S24 : pixelOutput_0 = pixelOutput_0( vec4<f32>(vec3<f32>(_S7, _S8, _S9), 1.0f) );
    return _S24;
}


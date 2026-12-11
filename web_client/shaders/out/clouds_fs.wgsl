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

fn HgfxBuf_x24init_0( base_1 : u32) -> HgfxBuf_0
{
    var _S3 : HgfxBuf_0;
    _S3.base_0 = base_1;
    return _S3;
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
    @location(0) normal_0 : vec3<f32>,
    @location(1) ray_dir_0 : vec3<f32>,
    @location(2) horiz_dist_0 : f32,
};

@fragment
fn fs_clouds( _S4 : pixelInput_0, @builtin(position) clip_pos_0 : vec4<f32>) -> pixelOutput_0
{
    var _S5 : vec3<f32>;
    var n_0 : vec3<f32> = normalize(_S4.normal_0);
    var L_0 : vec3<f32> = HgfxBuf_Load_0(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.frame_buf_id_0), u32(0)).sun_dir_and_span_0.xyz;
    var x_0 : f32 = saturate(1.0f);
    var _S6 : f32;
    if((x_0 <= 0.040449999272823334f))
    {
        _S6 = x_0 / 12.920000076293945f;
    }
    else
    {
        _S6 = pow((x_0 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_1 : f32 = saturate(0.9686274528503418f);
    var _S7 : f32;
    if((x_1 <= 0.040449999272823334f))
    {
        _S7 = x_1 / 12.920000076293945f;
    }
    else
    {
        _S7 = pow((x_1 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_2 : f32 = saturate(0.90980392694473267f);
    var _S8 : bool = (x_2 <= 0.040449999272823334f);
    var _S9 : f32;
    if(_S8)
    {
        _S9 = x_2 / 12.920000076293945f;
    }
    else
    {
        _S9 = pow((x_2 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S10 : vec3<f32> = vec3<f32>(_S6, _S7, _S9);
    var x_3 : f32 = saturate(0.91372549533843994f);
    if((x_3 <= 0.040449999272823334f))
    {
        _S6 = x_3 / 12.920000076293945f;
    }
    else
    {
        _S6 = pow((x_3 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_4 : f32 = saturate(0.88235294818878174f);
    if((x_4 <= 0.040449999272823334f))
    {
        _S7 = x_4 / 12.920000076293945f;
    }
    else
    {
        _S7 = pow((x_4 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_5 : f32 = saturate(0.86274510622024536f);
    if((x_5 <= 0.040449999272823334f))
    {
        _S9 = x_5 / 12.920000076293945f;
    }
    else
    {
        _S9 = pow((x_5 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S11 : vec3<f32> = vec3<f32>(_S6, _S7, _S9);
    var x_6 : f32 = saturate(0.81960785388946533f);
    var _S12 : bool = (x_6 <= 0.040449999272823334f);
    if(_S12)
    {
        _S6 = x_6 / 12.920000076293945f;
    }
    else
    {
        _S6 = pow((x_6 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_7 : f32 = saturate(0.81176471710205078f);
    if((x_7 <= 0.040449999272823334f))
    {
        _S7 = x_7 / 12.920000076293945f;
    }
    else
    {
        _S7 = pow((x_7 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    if(_S12)
    {
        _S9 = x_6 / 12.920000076293945f;
    }
    else
    {
        _S9 = pow((x_6 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S13 : vec3<f32> = vec3<f32>(_S6, _S7, _S9);
    var _S14 : f32 = n_0.y;
    var cloud_rgb_0 : vec3<f32>;
    if((_S14 > 0.5f))
    {
        cloud_rgb_0 = _S10;
    }
    else
    {
        if((_S14 < -0.5f))
        {
            cloud_rgb_0 = _S13;
        }
        else
        {
            cloud_rgb_0 = mix(_S13, _S11, vec3<f32>((0.34999999403953552f + 0.64999997615814209f * (0.5f + 0.5f * dot(n_0, L_0)))));
        }
    }
    var fade_0 : f32 = smoothstep(410.0f, 480.0f, _S4.horiz_dist_0);
    var _S15 : vec3<f32> = normalize(_S4.ray_dir_0);
    loop
    {
        var x_8 : f32 = saturate(0.74117648601531982f);
        if((x_8 <= 0.040449999272823334f))
        {
            _S6 = x_8 / 12.920000076293945f;
        }
        else
        {
            _S6 = pow((x_8 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_9 : f32 = saturate(0.85098040103912354f);
        if((x_9 <= 0.040449999272823334f))
        {
            _S7 = x_9 / 12.920000076293945f;
        }
        else
        {
            _S7 = pow((x_9 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        if(_S8)
        {
            _S9 = x_2 / 12.920000076293945f;
        }
        else
        {
            _S9 = pow((x_2 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var _S16 : vec3<f32> = vec3<f32>(_S6, _S7, _S9);
        var x_10 : f32 = saturate(0.25882354378700256f);
        if((x_10 <= 0.040449999272823334f))
        {
            _S6 = x_10 / 12.920000076293945f;
        }
        else
        {
            _S6 = pow((x_10 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_11 : f32 = saturate(0.48235294222831726f);
        if((x_11 <= 0.040449999272823334f))
        {
            _S7 = x_11 / 12.920000076293945f;
        }
        else
        {
            _S7 = pow((x_11 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_12 : f32 = saturate(0.76470589637756348f);
        if((x_12 <= 0.040449999272823334f))
        {
            _S9 = x_12 / 12.920000076293945f;
        }
        else
        {
            _S9 = pow((x_12 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var _S17 : vec3<f32> = vec3<f32>(_S6, _S7, _S9);
        var _S18 : f32 = _S15.y;
        if((_S18 >= 0.0f))
        {
            _S5 = mix(_S16, _S17, vec3<f32>(pow(saturate(_S18), 0.51999998092651367f)));
            break;
        }
        _S5 = mix(_S16, _S16 * vec3<f32>(0.72000002861022949f), vec3<f32>(saturate(- _S18 * 3.0f)));
        break;
    }
    var rgb_0 : vec3<f32> = mix(cloud_rgb_0, _S5, vec3<f32>(fade_0));
    var _S19 : vec2<f32> = clip_pos_0.xy;
    var _S20 : vec3<f32> = max(rgb_0, vec3<f32>(0.0f, 0.0f, 0.0f));
    var _S21 : vec3<f32> = vec3<f32>(0.80000001192092896f);
    var _S22 : vec3<f32> = vec3<f32>(0.20000000298023224f);
    var compressed_0 : vec3<f32> = _S21 + _S22 * (vec3<f32>(1.0f) - exp(- (_S20 - _S21) / _S22));
    var _S23 : f32 = _S20.x;
    if((_S23 <= 0.80000001192092896f))
    {
        _S6 = _S23;
    }
    else
    {
        _S6 = compressed_0.x;
    }
    var _S24 : f32 = _S20.y;
    if((_S24 <= 0.80000001192092896f))
    {
        _S7 = _S24;
    }
    else
    {
        _S7 = compressed_0.y;
    }
    var _S25 : f32 = _S20.z;
    if((_S25 <= 0.80000001192092896f))
    {
        _S9 = _S25;
    }
    else
    {
        _S9 = compressed_0.z;
    }
    var delta_0 : f32 = (fract(52.982917785644531f * fract(dot(floor(_S19), vec2<f32>(0.067110560834407806f, 0.0058371499180793762f)))) - 0.5f) / 255.0f;
    var x_13 : f32 = saturate(_S6);
    if((x_13 <= 0.0031308000907301903f))
    {
        _S6 = x_13 * 12.920000076293945f;
    }
    else
    {
        _S6 = 1.0549999475479126f * pow(x_13, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_14 : f32 = saturate(_S7);
    if((x_14 <= 0.0031308000907301903f))
    {
        _S7 = x_14 * 12.920000076293945f;
    }
    else
    {
        _S7 = 1.0549999475479126f * pow(x_14, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_15 : f32 = saturate(_S9);
    if((x_15 <= 0.0031308000907301903f))
    {
        _S9 = x_15 * 12.920000076293945f;
    }
    else
    {
        _S9 = 1.0549999475479126f * pow(x_15, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var _S26 : vec3<f32> = saturate(vec3<f32>(_S6, _S7, _S9) + vec3<f32>(delta_0));
    var x_16 : f32 = saturate(_S26.x);
    if((x_16 <= 0.040449999272823334f))
    {
        _S6 = x_16 / 12.920000076293945f;
    }
    else
    {
        _S6 = pow((x_16 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_17 : f32 = saturate(_S26.y);
    if((x_17 <= 0.040449999272823334f))
    {
        _S7 = x_17 / 12.920000076293945f;
    }
    else
    {
        _S7 = pow((x_17 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_18 : f32 = saturate(_S26.z);
    if((x_18 <= 0.040449999272823334f))
    {
        _S9 = x_18 / 12.920000076293945f;
    }
    else
    {
        _S9 = pow((x_18 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S27 : pixelOutput_0 = pixelOutput_0( vec4<f32>(vec3<f32>(_S6, _S7, _S9), 1.0f) );
    return _S27;
}


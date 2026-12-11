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
@binding(2) @group(0) var<storage, read> hgfx_tex_slot_0 : array<u32>;

@binding(3) @group(0) var hgfx_t0_0 : texture_2d<f32>;

@binding(11) @group(0) var hgfx_s0_0 : sampler;

@binding(4) @group(0) var hgfx_t1_0 : texture_2d<f32>;

@binding(5) @group(0) var hgfx_t2_0 : texture_2d<f32>;

@binding(6) @group(0) var hgfx_t3_0 : texture_2d<f32>;

@binding(7) @group(0) var hgfx_t4_0 : texture_2d<f32>;

@binding(8) @group(0) var hgfx_t5_0 : texture_2d<f32>;

@binding(9) @group(0) var hgfx_t6_0 : texture_2d<f32>;

@binding(10) @group(0) var hgfx_t7_0 : texture_2d<f32>;

@binding(12) @group(0) var hgfx_s1_0 : sampler;

struct HgfxTex_0
{
     id_0 : u32,
};

struct HgfxSampler_0
{
     id_1 : u32,
};

fn HgfxTex_Sample_0( this_0 : HgfxTex_0,  s_0 : HgfxSampler_0,  uv_0 : vec2<f32>) -> vec4<f32>
{
    if((s_0.id_1) == u32(0))
    {
        switch(hgfx_tex_slot_0[this_0.id_0])
        {
        case u32(0):
            {
                return (textureSample((hgfx_t0_0), (hgfx_s0_0), (uv_0)));
            }
        case u32(1):
            {
                return (textureSample((hgfx_t1_0), (hgfx_s0_0), (uv_0)));
            }
        case u32(2):
            {
                return (textureSample((hgfx_t2_0), (hgfx_s0_0), (uv_0)));
            }
        case u32(3):
            {
                return (textureSample((hgfx_t3_0), (hgfx_s0_0), (uv_0)));
            }
        case u32(4):
            {
                return (textureSample((hgfx_t4_0), (hgfx_s0_0), (uv_0)));
            }
        case u32(5):
            {
                return (textureSample((hgfx_t5_0), (hgfx_s0_0), (uv_0)));
            }
        case u32(6):
            {
                return (textureSample((hgfx_t6_0), (hgfx_s0_0), (uv_0)));
            }
        default :
            {
                return (textureSample((hgfx_t7_0), (hgfx_s0_0), (uv_0)));
            }
        }
    }
    switch(hgfx_tex_slot_0[this_0.id_0])
    {
    case u32(0):
        {
            return (textureSample((hgfx_t0_0), (hgfx_s1_0), (uv_0)));
        }
    case u32(1):
        {
            return (textureSample((hgfx_t1_0), (hgfx_s1_0), (uv_0)));
        }
    case u32(2):
        {
            return (textureSample((hgfx_t2_0), (hgfx_s1_0), (uv_0)));
        }
    case u32(3):
        {
            return (textureSample((hgfx_t3_0), (hgfx_s1_0), (uv_0)));
        }
    case u32(4):
        {
            return (textureSample((hgfx_t4_0), (hgfx_s1_0), (uv_0)));
        }
    case u32(5):
        {
            return (textureSample((hgfx_t5_0), (hgfx_s1_0), (uv_0)));
        }
    case u32(6):
        {
            return (textureSample((hgfx_t6_0), (hgfx_s1_0), (uv_0)));
        }
    default :
        {
            return (textureSample((hgfx_t7_0), (hgfx_s1_0), (uv_0)));
        }
    }
}

fn HgfxTex_x24init_0( id_2 : u32) -> HgfxTex_0
{
    var _S1 : HgfxTex_0;
    _S1.id_0 = id_2;
    return _S1;
}

fn HgfxTexTable_operatorx5Bx5D_get_0( i_0 : u32) -> HgfxTex_0
{
    return HgfxTex_x24init_0(i_0);
}

fn HgfxSampler_x24init_0( id_3 : u32) -> HgfxSampler_0
{
    var _S2 : HgfxSampler_0;
    _S2.id_1 = id_3;
    return _S2;
}

fn HgfxSmpTable_operatorx5Bx5D_get_0( i_1 : u32) -> HgfxSampler_0
{
    return HgfxSampler_x24init_0(i_1);
}

struct pixelOutput_0
{
    @location(0) output_0 : vec4<f32>,
};

struct pixelInput_0
{
    @location(0) uv_1 : vec2<f32>,
};

@fragment
fn fs_post( _S3 : pixelInput_0, @builtin(position) clip_pos_0 : vec4<f32>) -> pixelOutput_0
{
    var _S4 : HgfxTex_0 = HgfxTexTable_operatorx5Bx5D_get_0(g_pc_0.stream_a_id_0);
    var s_1 : vec3<f32> = HgfxTex_Sample_0(_S4, HgfxSmpTable_operatorx5Bx5D_get_0(g_pc_0.param0_0), _S3.uv_1).xyz;
    var gamma_inv_0 : f32 = (bitcast<f32>((g_pc_0.param1_0)));
    var x_0 : f32 = saturate(s_1.x);
    var _S5 : f32;
    if((x_0 <= 0.0031308000907301903f))
    {
        _S5 = x_0 * 12.920000076293945f;
    }
    else
    {
        _S5 = 1.0549999475479126f * pow(x_0, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_1 : f32 = saturate(s_1.y);
    var _S6 : f32;
    if((x_1 <= 0.0031308000907301903f))
    {
        _S6 = x_1 * 12.920000076293945f;
    }
    else
    {
        _S6 = 1.0549999475479126f * pow(x_1, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_2 : f32 = saturate(s_1.z);
    var _S7 : f32;
    if((x_2 <= 0.0031308000907301903f))
    {
        _S7 = x_2 * 12.920000076293945f;
    }
    else
    {
        _S7 = 1.0549999475479126f * pow(x_2, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var e_0 : vec3<f32> = pow(vec3<f32>(_S5, _S6, _S7), vec3<f32>(gamma_inv_0, gamma_inv_0, gamma_inv_0));
    var x_3 : f32 = saturate(e_0.x);
    if((x_3 <= 0.040449999272823334f))
    {
        _S5 = x_3 / 12.920000076293945f;
    }
    else
    {
        _S5 = pow((x_3 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_4 : f32 = saturate(e_0.y);
    if((x_4 <= 0.040449999272823334f))
    {
        _S6 = x_4 / 12.920000076293945f;
    }
    else
    {
        _S6 = pow((x_4 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_5 : f32 = saturate(e_0.z);
    if((x_5 <= 0.040449999272823334f))
    {
        _S7 = x_5 / 12.920000076293945f;
    }
    else
    {
        _S7 = pow((x_5 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S8 : vec3<f32> = vec3<f32>(_S5, _S6, _S7);
    var strength_0 : f32 = (bitcast<f32>((g_pc_0.stream_b_id_0)));
    var c_0 : vec3<f32>;
    if((strength_0 > 0.0f))
    {
        var pulse_0 : f32 = (bitcast<f32>((g_pc_0.stream_c_id_0)));
        var luma_0 : f32 = dot(_S8, vec3<f32>(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
        c_0 = mix(mix(_S8, vec3<f32>(luma_0, luma_0, luma_0), vec3<f32>((0.85000002384185791f * strength_0))) * vec3<f32>(mix(1.0f, 0.62000000476837158f, strength_0)), vec3<f32>(0.045000001788139343f, 0.0040000001899898052f, 0.0040000001899898052f), vec3<f32>((strength_0 * smoothstep(0.34999999403953552f - 0.11999999731779099f * pulse_0, 1.2999999523162842f, length((_S3.uv_1 - vec2<f32>(0.5f)) * vec2<f32>(2.0f))) * (0.77999997138977051f + 0.2199999988079071f * pulse_0))));
    }
    else
    {
        c_0 = _S8;
    }
    var _S9 : pixelOutput_0 = pixelOutput_0( vec4<f32>(c_0, 1.0f) );
    return _S9;
}


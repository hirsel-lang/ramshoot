diagnostic(off, derivative_uniformity);
requires immediate_address_space;
struct UiPush_std430_0
{
    @align(4) vertex_buf_id_0 : u32,
    @align(4) texture_id_0 : u32,
    @align(4) sampler_id_0 : u32,
    @align(4) inv_screen_w_0 : f32,
    @align(4) inv_screen_h_0 : f32,
};

var<immediate> g_pc_0 : UiPush_std430_0;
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

fn ui_ring_0( offset_0 : vec2<f32>,  inner_color_0 : vec4<f32>,  outer_color_0 : vec4<f32>,  radii_0 : vec2<f32>) -> vec4<f32>
{
    var d_0 : f32 = length(offset_0);
    var _S3 : f32 = radii_0.x;
    var _S4 : f32 = radii_0.y;
    var t_0 : f32 = saturate((d_0 - _S3) / (_S4 - _S3));
    var cover_0 : f32 = saturate(0.5f + _S4 - d_0);
    var cover_1 : f32;
    if((_S3 > 0.0f))
    {
        cover_1 = cover_0 * saturate(0.5f + d_0 - _S3);
    }
    else
    {
        cover_1 = cover_0;
    }
    var c_0 : vec4<f32> = mix(inner_color_0, outer_color_0, vec4<f32>(t_0));
    return vec4<f32>(c_0.xyz, c_0.w * cover_1);
}

struct pixelOutput_0
{
    @location(0) output_0 : vec4<f32>,
};

struct pixelInput_0
{
    @location(0) uv_1 : vec2<f32>,
    @location(3) color_0 : vec4<f32>,
    @interpolate(flat) @location(1) mode_0 : u32,
    @interpolate(flat) @location(2) px_range_0 : f32,
    @interpolate(flat) @location(4) ring_inner_color_0 : vec4<f32>,
    @interpolate(flat) @location(5) ring_outer_color_0 : vec4<f32>,
    @interpolate(flat) @location(6) ring_radii_0 : vec2<f32>,
};

@fragment
fn fs_ui_srgb( _S5 : pixelInput_0, @builtin(position) pos_0 : vec4<f32>) -> pixelOutput_0
{
    var _S6 : HgfxTex_0 = HgfxTexTable_operatorx5Bx5D_get_0(g_pc_0.texture_id_0);
    var s_1 : vec4<f32> = HgfxTex_Sample_0(_S6, HgfxSmpTable_operatorx5Bx5D_get_0(g_pc_0.sampler_id_0), _S5.uv_1);
    var _S7 : f32;
    var _S8 : f32;
    var _S9 : f32;
    if((_S5.mode_0) == u32(3))
    {
        var ring_0 : vec4<f32> = ui_ring_0(_S5.uv_1, _S5.ring_inner_color_0, _S5.ring_outer_color_0, _S5.ring_radii_0);
        var _S10 : vec3<f32> = ring_0.xyz;
        var x_0 : f32 = saturate(_S10.x);
        if((x_0 <= 0.040449999272823334f))
        {
            _S7 = x_0 / 12.920000076293945f;
        }
        else
        {
            _S7 = pow((x_0 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_1 : f32 = saturate(_S10.y);
        if((x_1 <= 0.040449999272823334f))
        {
            _S8 = x_1 / 12.920000076293945f;
        }
        else
        {
            _S8 = pow((x_1 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_2 : f32 = saturate(_S10.z);
        if((x_2 <= 0.040449999272823334f))
        {
            _S9 = x_2 / 12.920000076293945f;
        }
        else
        {
            _S9 = pow((x_2 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var _S11 : pixelOutput_0 = pixelOutput_0( vec4<f32>(vec3<f32>(_S7, _S8, _S9), ring_0.w) );
        return _S11;
    }
    var _S12 : vec3<f32> = _S5.color_0.xyz;
    var x_3 : f32 = saturate(_S12.x);
    if((x_3 <= 0.040449999272823334f))
    {
        _S7 = x_3 / 12.920000076293945f;
    }
    else
    {
        _S7 = pow((x_3 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_4 : f32 = saturate(_S12.y);
    if((x_4 <= 0.040449999272823334f))
    {
        _S8 = x_4 / 12.920000076293945f;
    }
    else
    {
        _S8 = pow((x_4 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_5 : f32 = saturate(_S12.z);
    if((x_5 <= 0.040449999272823334f))
    {
        _S9 = x_5 / 12.920000076293945f;
    }
    else
    {
        _S9 = pow((x_5 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S13 : vec3<f32> = vec3<f32>(_S7, _S8, _S9);
    if((_S5.mode_0) != u32(1))
    {
        var _S14 : vec3<f32> = s_1.xyz;
        var x_6 : f32 = saturate(_S14.x);
        if((x_6 <= 0.040449999272823334f))
        {
            _S7 = x_6 / 12.920000076293945f;
        }
        else
        {
            _S7 = pow((x_6 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_7 : f32 = saturate(_S14.y);
        if((x_7 <= 0.040449999272823334f))
        {
            _S8 = x_7 / 12.920000076293945f;
        }
        else
        {
            _S8 = pow((x_7 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var x_8 : f32 = saturate(_S14.z);
        if((x_8 <= 0.040449999272823334f))
        {
            _S9 = x_8 / 12.920000076293945f;
        }
        else
        {
            _S9 = pow((x_8 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
        }
        var _S15 : pixelOutput_0 = pixelOutput_0( vec4<f32>(_S13 * vec3<f32>(_S7, _S8, _S9), _S5.color_0.w * s_1.w) );
        return _S15;
    }
    var w_0 : f32 = 0.5f / max(_S5.px_range_0, 1.0f);
    var _S16 : pixelOutput_0 = pixelOutput_0( vec4<f32>(_S13, _S5.color_0.w * smoothstep(0.5f - w_0, 0.5f + w_0, s_1.x)) );
    return _S16;
}


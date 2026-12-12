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

fn HgfxBuf_Load_0( this_1 : HgfxBuf_0,  off_1 : u32) -> vec4<f32>
{
    var _S1 : u32 = HgfxBuf_addr_0(this_1, off_1);
    return vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S1)/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(12))/4]));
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
    var _S2 : u32 = HgfxBuf_addr_0(this_2, off_2);
    var _S3 : CameraUbo256_0 = CameraUbo256_0( mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S2)/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(48))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(52))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(24))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(40))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(56))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(12))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(28))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(44))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(60))/4])), mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(64))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(80))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(96))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(112))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(68))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(84))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(100))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(116))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(72))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(88))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(104))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(120))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(76))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(92))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(108))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(124))/4])), mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(128))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(144))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(160))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(176))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(132))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(148))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(164))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(180))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(136))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(152))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(168))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(184))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(140))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(156))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(172))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(188))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(192))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(196))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(200))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(204))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(208))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(212))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(216))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(220))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(224))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(228))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(232))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(236))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S2 + u32(240))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(244))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(248))/4]), bitcast<f32>(hgfx_arena_0[(_S2 + u32(252))/4])) );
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

fn HgfxBuf_Load_2( this_3 : HgfxBuf_0,  off_3 : u32) -> FrameUbo160_0
{
    var _S4 : u32 = HgfxBuf_addr_0(this_3, off_3);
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

struct pixelOutput_0
{
    @location(0) output_0 : vec4<f32>,
};

struct pixelInput_0
{
    @location(0) uv_0 : vec2<f32>,
    @location(1) pos_0 : vec3<f32>,
    @interpolate(flat) @location(5) color_0 : vec4<f32>,
    @interpolate(flat) @location(2) kind_0 : u32,
    @interpolate(flat) @location(3) age_0 : f32,
    @interpolate(flat) @location(4) roll_0 : f32,
};

@fragment
fn fs_fx( _S7 : pixelInput_0, @builtin(position) clip_0 : vec4<f32>) -> pixelOutput_0
{
    var f_0 : FrameUbo160_0 = HgfxBuf_Load_2(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.frame_buf_id_0), u32(0));
    var cam_0 : CameraUbo256_0 = HgfxBuf_Load_1(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.camera_buf_id_0), u32(0));
    var radius_0 : f32 = length(_S7.uv_0);
    var alpha_0 : f32 = _S7.color_0.w;
    var rgb_0 : vec3<f32> = _S7.color_0.xyz;
    var rgb_1 : vec3<f32>;
    var alpha_1 : f32;
    if((_S7.kind_0) == u32(6))
    {
        var alpha_2 : f32 = alpha_0 * ((1.0f - smoothstep(0.93999999761581421f, 1.0f, radius_0)) * (0.15999999642372131f + 0.5f * radius_0 + 0.25f * cos(4.0f * atan2(_S7.uv_0.y, _S7.uv_0.x) + _S7.roll_0)));
        rgb_1 = rgb_0;
        alpha_1 = alpha_2;
    }
    else
    {
        if((_S7.kind_0) == u32(0))
        {
            var _S8 : f32 = abs(_S7.uv_0.x);
            var alpha_3 : f32 = alpha_0 * ((1.0f - smoothstep(0.55000001192092896f, 1.0f, _S8)) * (1.0f - _S7.age_0));
            rgb_1 = mix(vec3<f32>(1.0f, 0.94999998807907104f, 0.70999997854232788f), rgb_0, vec3<f32>(saturate(_S8 + _S7.age_0)));
            alpha_1 = alpha_3;
        }
        else
        {
            if((_S7.kind_0) == u32(1))
            {
                var _S9 : f32 = _S7.uv_0.y;
                var _S10 : f32 = abs(_S7.uv_0.x);
                var alpha_4 : f32 = alpha_0 * ((1.0f - smoothstep(0.44999998807907104f, 1.0f, _S10)) * smoothstep(1.0f, -0.34999999403953552f, _S9) * (1.0f - _S7.age_0));
                rgb_1 = mix(vec3<f32>(1.0f, 0.95999997854232788f, 0.77999997138977051f), rgb_0, vec3<f32>(saturate(_S10 * 0.69999998807907104f + (_S9 + 1.0f) * 0.44999998807907104f + _S7.age_0 * 0.5f)));
                alpha_1 = alpha_4;
            }
            else
            {
                if((_S7.kind_0) == u32(8))
                {
                    var n_0 : vec3<f32> = normalize(cross(dpdx(_S7.pos_0), dpdy(_S7.pos_0)));
                    var l_0 : vec3<f32> = f_0.sun_dir_and_span_0.xyz;
                    var glint_0 : f32 = pow(saturate(dot(reflect(- normalize(cam_0.cam_eye_0.xyz - _S7.pos_0), n_0), l_0)), 48.0f);
                    var _S11 : f32 = _S7.uv_0.x;
                    var _S12 : f32 = _S7.uv_0.y;
                    var alpha_5 : f32 = alpha_0 * ((1.0f - smoothstep(0.77999997138977051f, 0.89999997615814209f, abs(_S11) * 0.85000002384185791f + abs(_S12) + 0.34999999403953552f * _S11 * _S12)) * saturate((1.0f - _S7.age_0) * 4.0f));
                    var _S13 : f32 = saturate(alpha_5 + glint_0 * alpha_5 * 1.5f);
                    rgb_1 = rgb_0 * vec3<f32>((0.44999998807907104f + 0.34999999403953552f * abs(dot(n_0, l_0)))) + f_0.sun_color_and_intensity_0.xyz * vec3<f32>(glint_0) * vec3<f32>(1.6000000238418579f);
                    alpha_1 = _S13;
                }
                else
                {
                    if((_S7.kind_0) == u32(9))
                    {
                        var ang_0 : f32 = atan2(_S7.uv_0.y, _S7.uv_0.x);
                        var r_0 : f32 = radius_0 + (0.090000003576278687f * cos(5.0f * ang_0 + _S7.roll_0) + 0.059999998658895493f * cos(3.0f * ang_0 - _S7.roll_0 * 1.7000000476837158f));
                        var pit_0 : f32 = 1.0f - smoothstep(0.23999999463558197f, 0.46000000834465027f, r_0);
                        var alpha_6 : f32 = alpha_0 * (saturate(pit_0 + (1.0f - smoothstep(0.41999998688697815f, 0.93999999761581421f, r_0)) * 0.55000001192092896f) * saturate((1.0f - _S7.age_0) * 4.0f));
                        rgb_1 = mix(rgb_0 * vec3<f32>(1.3500000238418579f), rgb_0 * vec3<f32>(0.34999999403953552f), vec3<f32>(pit_0));
                        alpha_1 = alpha_6;
                    }
                    else
                    {
                        if((_S7.kind_0) == u32(12))
                        {
                            var ang_1 : f32 = atan2(_S7.uv_0.y, _S7.uv_0.x);
                            var r_1 : f32 = radius_0 + (0.12999999523162842f * cos(7.0f * ang_1 + _S7.roll_0) + 0.079999998211860657f * cos(11.0f * ang_1 - _S7.roll_0 * 1.3999999761581421f)) * smoothstep(0.20000000298023224f, 0.89999997615814209f, radius_0);
                            var alpha_7 : f32 = alpha_0 * ((1.0f - smoothstep(0.18000000715255737f, 0.98000001907348633f, r_1)) * saturate((1.0f - _S7.age_0) * 4.0f));
                            rgb_1 = rgb_0 * vec3<f32>((0.44999998807907104f + 0.55000001192092896f * smoothstep(0.15000000596046448f, 0.85000002384185791f, r_1)));
                            alpha_1 = alpha_7;
                        }
                        else
                        {
                            var _S14 : bool;
                            if((_S7.kind_0) == u32(3))
                            {
                                _S14 = true;
                            }
                            else
                            {
                                _S14 = (_S7.kind_0) == u32(4);
                            }
                            if(_S14)
                            {
                                var _S15 : f32 = _S7.uv_0.y;
                                var _S16 : f32 = _S7.uv_0.x;
                                var alpha_8 : f32 = alpha_0 * ((1.0f - smoothstep(0.62000000476837158f, 1.0f, radius_0 + 0.079999998211860657f * cos(6.0f * atan2(_S15, _S16) + _S7.roll_0))) * (1.0f - _S7.age_0));
                                var n_1 : vec3<f32> = normalize(- cam_0.cam_forward_0.xyz + cam_0.cam_right_0.xyz * vec3<f32>(_S16) + cam_0.cam_up_0.xyz * vec3<f32>(_S15));
                                var _S17 : f32 = 0.69999998807907104f + 0.30000001192092896f * saturate(dot(n_1, f_0.sun_dir_and_span_0.xyz));
                                var _S18 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(f_0.tex_and_buf_ids0_0.y);
                                var _S19 : u32 = f_0.counts_and_buf_ids1_0.x;
                                loop
                                {
                                    var _S20 : vec3<f32> = vec3<f32>(vec3<i32>(i32(0)));
                                    var j_0 : u32 = u32(0);
                                    rgb_1 = _S20;
                                    loop
                                    {
                                        if((j_0 < (min(_S19, u32(8)))))
                                        {
                                        }
                                        else
                                        {
                                            break;
                                        }
                                        var _S21 : u32 = j_0 * u32(32);
                                        var center_0 : vec4<f32> = HgfxBuf_Load_0(_S18, _S21);
                                        var delta_0 : vec3<f32> = center_0.xyz - _S7.pos_0;
                                        var d2_0 : f32 = dot(delta_0, delta_0);
                                        var _S22 : f32 = center_0.w;
                                        var u_0 : f32 = d2_0 / (_S22 * _S22);
                                        if((u_0 >= 1.0f))
                                        {
                                            j_0 = j_0 + u32(1);
                                            continue;
                                        }
                                        var color_1 : vec4<f32> = HgfxBuf_Load_0(_S18, _S21 + u32(16));
                                        var _S23 : vec3<f32> = vec3<f32>((1.0f - u_0 * u_0));
                                        rgb_1 = rgb_1 + color_1.xyz * vec3<f32>(color_1.w) * _S23 * _S23 / vec3<f32>(max(d2_0, 0.15999999642372131f)) * vec3<f32>(mix(saturate(dot(n_1, delta_0 * vec3<f32>(inverseSqrt(max(d2_0, 9.9999997473787516e-06f))))), 1.0f, 0.34999999403953552f));
                                        j_0 = j_0 + u32(1);
                                    }
                                    break;
                                }
                                rgb_1 = rgb_0 * (vec3<f32>(_S17) + rgb_1);
                                alpha_1 = alpha_8;
                            }
                            else
                            {
                                rgb_1 = rgb_0 * vec3<f32>((0.60000002384185791f + 0.40000000596046448f * abs(dot(normalize(cross(dpdx(_S7.pos_0), dpdy(_S7.pos_0))), f_0.sun_dir_and_span_0.xyz))));
                                alpha_1 = alpha_0;
                            }
                        }
                    }
                }
            }
        }
    }
    var _S24 : vec2<f32> = clip_0.xy;
    var _S25 : vec3<f32> = max(rgb_1, vec3<f32>(0.0f, 0.0f, 0.0f));
    var _S26 : vec3<f32> = vec3<f32>(0.80000001192092896f);
    var _S27 : vec3<f32> = vec3<f32>(0.20000000298023224f);
    var compressed_0 : vec3<f32> = _S26 + _S27 * (vec3<f32>(1.0f) - exp(- (_S25 - _S26) / _S27));
    var _S28 : f32 = _S25.x;
    var _S29 : f32;
    if((_S28 <= 0.80000001192092896f))
    {
        _S29 = _S28;
    }
    else
    {
        _S29 = compressed_0.x;
    }
    var _S30 : f32 = _S25.y;
    var _S31 : f32;
    if((_S30 <= 0.80000001192092896f))
    {
        _S31 = _S30;
    }
    else
    {
        _S31 = compressed_0.y;
    }
    var _S32 : f32 = _S25.z;
    var _S33 : f32;
    if((_S32 <= 0.80000001192092896f))
    {
        _S33 = _S32;
    }
    else
    {
        _S33 = compressed_0.z;
    }
    var delta_1 : f32 = (fract(52.982917785644531f * fract(dot(floor(_S24), vec2<f32>(0.067110560834407806f, 0.0058371499180793762f)))) - 0.5f) / 255.0f;
    var x_0 : f32 = saturate(_S29);
    if((x_0 <= 0.0031308000907301903f))
    {
        _S29 = x_0 * 12.920000076293945f;
    }
    else
    {
        _S29 = 1.0549999475479126f * pow(x_0, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_1 : f32 = saturate(_S31);
    if((x_1 <= 0.0031308000907301903f))
    {
        _S31 = x_1 * 12.920000076293945f;
    }
    else
    {
        _S31 = 1.0549999475479126f * pow(x_1, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var x_2 : f32 = saturate(_S33);
    if((x_2 <= 0.0031308000907301903f))
    {
        _S33 = x_2 * 12.920000076293945f;
    }
    else
    {
        _S33 = 1.0549999475479126f * pow(x_2, 0.4166666567325592f) - 0.054999999701976776f;
    }
    var _S34 : vec3<f32> = saturate(vec3<f32>(_S29, _S31, _S33) + vec3<f32>(delta_1));
    var x_3 : f32 = saturate(_S34.x);
    if((x_3 <= 0.040449999272823334f))
    {
        _S29 = x_3 / 12.920000076293945f;
    }
    else
    {
        _S29 = pow((x_3 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_4 : f32 = saturate(_S34.y);
    if((x_4 <= 0.040449999272823334f))
    {
        _S31 = x_4 / 12.920000076293945f;
    }
    else
    {
        _S31 = pow((x_4 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_5 : f32 = saturate(_S34.z);
    if((x_5 <= 0.040449999272823334f))
    {
        _S33 = x_5 / 12.920000076293945f;
    }
    else
    {
        _S33 = pow((x_5 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var _S35 : pixelOutput_0 = pixelOutput_0( vec4<f32>(vec3<f32>(_S29, _S31, _S33), saturate(alpha_1)) );
    return _S35;
}


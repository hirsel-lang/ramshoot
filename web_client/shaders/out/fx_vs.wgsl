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

fn HgfxBuf_Load_0( this_1 : HgfxBuf_0,  off_1 : u32) -> vec2<f32>
{
    var _S1 : u32 = HgfxBuf_addr_0(this_1, off_1);
    return vec2<f32>(bitcast<f32>(hgfx_arena_0[(_S1)/4]), bitcast<f32>(hgfx_arena_0[(_S1 + u32(4))/4]));
}

fn HgfxBuf_Load_1( this_2 : HgfxBuf_0,  off_2 : u32) -> vec4<u32>
{
    var _S2 : u32 = HgfxBuf_addr_0(this_2, off_2);
    return vec4<u32>(hgfx_arena_0[(_S2)/4], hgfx_arena_0[(_S2 + u32(4))/4], hgfx_arena_0[(_S2 + u32(8))/4], hgfx_arena_0[(_S2 + u32(12))/4]);
}

fn HgfxBuf_Load_2( this_3 : HgfxBuf_0,  off_3 : u32) -> vec4<f32>
{
    var _S3 : u32 = HgfxBuf_addr_0(this_3, off_3);
    return vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S3)/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S3 + u32(12))/4]));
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

fn HgfxBuf_Load_3( this_4 : HgfxBuf_0,  off_4 : u32) -> FrameUbo160_0
{
    var _S4 : u32 = HgfxBuf_addr_0(this_4, off_4);
    var _S5 : FrameUbo160_0 = FrameUbo160_0( mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S4)/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(48))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(52))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(24))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(40))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(56))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(12))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(28))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(44))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(60))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S4 + u32(64))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(68))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(72))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(76))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S4 + u32(80))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(84))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(88))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(92))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S4 + u32(96))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(100))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(104))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(108))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S4 + u32(112))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(116))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(120))/4]), bitcast<f32>(hgfx_arena_0[(_S4 + u32(124))/4])), vec4<u32>(hgfx_arena_0[(_S4 + u32(128))/4], hgfx_arena_0[(_S4 + u32(132))/4], hgfx_arena_0[(_S4 + u32(136))/4], hgfx_arena_0[(_S4 + u32(140))/4]), vec4<u32>(hgfx_arena_0[(_S4 + u32(144))/4], hgfx_arena_0[(_S4 + u32(148))/4], hgfx_arena_0[(_S4 + u32(152))/4], hgfx_arena_0[(_S4 + u32(156))/4]) );
    return _S5;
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

fn HgfxBuf_Load_4( this_5 : HgfxBuf_0,  off_5 : u32) -> CameraUbo256_0
{
    var _S6 : u32 = HgfxBuf_addr_0(this_5, off_5);
    var _S7 : CameraUbo256_0 = CameraUbo256_0( mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S6)/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(16))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(32))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(48))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(4))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(20))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(36))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(52))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(8))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(24))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(40))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(56))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(12))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(28))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(44))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(60))/4])), mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S6 + u32(64))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(80))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(96))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(112))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(68))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(84))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(100))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(116))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(72))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(88))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(104))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(120))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(76))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(92))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(108))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(124))/4])), mat4x4<f32>(bitcast<f32>(hgfx_arena_0[(_S6 + u32(128))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(144))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(160))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(176))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(132))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(148))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(164))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(180))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(136))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(152))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(168))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(184))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(140))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(156))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(172))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(188))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S6 + u32(192))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(196))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(200))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(204))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S6 + u32(208))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(212))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(216))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(220))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S6 + u32(224))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(228))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(232))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(236))/4])), vec4<f32>(bitcast<f32>(hgfx_arena_0[(_S6 + u32(240))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(244))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(248))/4]), bitcast<f32>(hgfx_arena_0[(_S6 + u32(252))/4])) );
    return _S7;
}

fn HgfxBuf_x24init_0( base_1 : u32) -> HgfxBuf_0
{
    var _S8 : HgfxBuf_0;
    _S8.base_0 = base_1;
    return _S8;
}

fn HgfxBufTable_operatorx5Bx5D_get_0( i_0 : u32) -> HgfxBuf_0
{
    return HgfxBuf_x24init_0(hgfx_buf_base_0[i_0]);
}

fn HgfxBuf_Load_5( this_6 : HgfxBuf_0,  off_6 : u32) -> u32
{
    return hgfx_arena_0[(u32(i32(HgfxBuf_addr_0(this_6, off_6))))/4];
}

struct FxVertex_0
{
    @builtin(position) clip_0 : vec4<f32>,
    @location(0) uv_0 : vec2<f32>,
    @location(1) pos_0 : vec3<f32>,
    @interpolate(flat) @location(5) color_0 : vec4<f32>,
    @interpolate(flat) @location(2) kind_0 : u32,
    @interpolate(flat) @location(3) age_0 : f32,
    @interpolate(flat) @location(4) roll_0 : f32,
};

@vertex
fn vs_fx(@builtin(vertex_index) vertex_0 : u32, @builtin(instance_index) inst_0 : u32) -> FxVertex_0
{
    var cam_0 : CameraUbo256_0 = HgfxBuf_Load_4(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.camera_buf_id_0), u32(0));
    var f_0 : FrameUbo160_0 = HgfxBuf_Load_3(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.frame_buf_id_0), u32(0));
    var solid_0 : bool = (g_pc_0.mode_0) == u32(1);
    var _S9 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_b_id_0);
    var _S10 : u32;
    if(solid_0)
    {
        _S10 = inst_0 / u32(6);
    }
    else
    {
        _S10 = inst_0;
    }
    var id_0 : u32 = HgfxBuf_Load_5(_S9, u32(4) * _S10);
    var _S11 : HgfxBuf_0 = HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_a_id_0);
    var off_7 : u32 = id_0 * u32(64);
    var birth_0 : vec4<f32> = HgfxBuf_Load_2(_S11, off_7);
    var velocity_0 : vec4<f32> = HgfxBuf_Load_2(_S11, off_7 + u32(16));
    var accel_0 : vec4<f32> = HgfxBuf_Load_2(_S11, off_7 + u32(32));
    var tags_0 : vec4<u32> = HgfxBuf_Load_1(_S11, off_7 + u32(48));
    var kind_1 : u32 = tags_0.y;
    var _S12 : f32 = velocity_0.w;
    var t_0 : f32 = clamp(f_0.origin_and_time_0.w - birth_0.w, 0.0f, _S12);
    var age_1 : f32 = t_0 / _S12;
    var size_0 : f32 = mix(accel_0.w, (bitcast<f32>((tags_0.w))), age_1);
    var _S13 : vec3<f32> = birth_0.xyz;
    var _S14 : vec3<f32> = velocity_0.xyz;
    var _S15 : vec3<f32> = accel_0.xyz;
    var _S16 : vec3<f32> = vec3<f32>(t_0);
    var center_0 : vec3<f32> = _S13 + _S16 * (_S14 + vec3<f32>((0.5f * t_0)) * _S15);
    var _S17 : bool;
    if(vertex_0 == u32(1))
    {
        _S17 = true;
    }
    else
    {
        _S17 = vertex_0 == u32(2);
    }
    var _S18 : i32;
    if(_S17)
    {
        _S18 = i32(1);
    }
    else
    {
        _S18 = i32(0);
    }
    var _S19 : f32 = f32(_S18);
    if((vertex_0 >= u32(2)))
    {
        _S18 = i32(1);
    }
    else
    {
        _S18 = i32(0);
    }
    var uv_1 : vec2<f32> = vec2<f32>(_S19, f32(_S18)) * vec2<f32>(2.0f) - vec2<f32>(1.0f);
    var right_0 : vec3<f32> = cam_0.cam_right_0.xyz;
    var up_0 : vec3<f32> = cam_0.cam_up_0.xyz;
    var _S20 : u32 = tags_0.z;
    var _S21 : f32 = f32((_S20 & (u32(255)))) * 0.024539999663829803f;
    var _S22 : bool = kind_1 == u32(9);
    if(_S22)
    {
        _S17 = true;
    }
    else
    {
        _S17 = kind_1 == u32(12);
    }
    var _S23 : f32;
    if(_S17)
    {
        _S23 = 0.0f;
    }
    else
    {
        if(solid_0)
        {
            _S23 = 15.0f;
        }
        else
        {
            _S23 = 0.60000002384185791f;
        }
        _S23 = t_0 * _S23;
    }
    var roll_1 : f32 = _S21 + _S23;
    var a_0 : vec3<f32>;
    var pos_1 : vec3<f32>;
    if(solid_0)
    {
        if(kind_1 == u32(5))
        {
            var bounce_0 : vec2<f32> = HgfxBuf_Load_0(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_c_id_0), id_0 * u32(8));
            var _S24 : f32 = bounce_0.y;
            if((_S24 >= 0.0f))
            {
                _S17 = (t_0 > _S24);
            }
            else
            {
                _S17 = false;
            }
            if(_S17)
            {
                var dt_0 : f32 = t_0 - _S24;
                var _S25 : f32 = bounce_0.x;
                var _S26 : f32 = accel_0.y;
                center_0[i32(1)] = max(_S25, _S25 - 0.2800000011920929f * (velocity_0.y + _S26 * _S24) * dt_0 + 0.5f * _S26 * dt_0 * dt_0);
            }
        }
        var face_0 : u32 = inst_0 % u32(6);
        if(((face_0 & (u32(1)))) != u32(0))
        {
            _S18 = i32(1);
        }
        else
        {
            _S18 = i32(-1);
        }
        var side_0 : f32 = f32(_S18);
        var local_0 : vec3<f32>;
        if((face_0 < u32(2)))
        {
            a_0 = vec3<f32>(side_0, uv_1);
        }
        else
        {
            if((face_0 < u32(4)))
            {
                a_0 = vec3<f32>(uv_1.x, side_0, uv_1.y);
            }
            else
            {
                a_0 = vec3<f32>(uv_1, side_0);
            }
        }
        var _S27 : vec3<f32> = a_0 * (vec3<f32>(0.47999998927116394f, 0.43000000715255737f, 1.7000000476837158f) * vec3<f32>(size_0));
        local_0 = _S27;
        var _S28 : f32 = _S27.x;
        var _S29 : f32 = cos(roll_1);
        var _S30 : f32 = _S27.y;
        var _S31 : f32 = sin(roll_1);
        var _S32 : vec2<f32> = vec2<f32>(_S28 * _S29 - _S30 * _S31, _S28 * _S31 + _S30 * _S29);
        local_0.x = _S32.x;
        local_0.y = _S32.y;
        var _S33 : f32 = roll_1 * 0.69999998807907104f;
        var _S34 : f32 = cos(_S33);
        var _S35 : f32 = sin(_S33);
        var _S36 : vec2<f32> = vec2<f32>(local_0.y * _S34 - local_0.z * _S35, local_0.y * _S35 + local_0.z * _S34);
        local_0.y = _S36.x;
        local_0.z = _S36.y;
        pos_1 = center_0 + local_0;
    }
    else
    {
        var b_1 : vec3<f32>;
        if(kind_1 == u32(8))
        {
            var contact_0 : vec2<f32> = HgfxBuf_Load_0(HgfxBufTable_operatorx5Bx5D_get_0(g_pc_0.stream_c_id_0), id_0 * u32(8));
            var spin_0 : f32 = f32((((_S20 >> (u32(8)))) & (u32(255)))) * 0.024539999663829803f;
            var _S37 : f32 = roll_1 * 9.0f + spin_0;
            var _S38 : f32 = sin(_S37);
            var _S39 : f32 = roll_1 * 6.0f;
            var a_1 : vec3<f32> = vec3<f32>(cos(_S37), _S38 * cos(_S39), _S38 * sin(_S39));
            var _S40 : f32 = sin(spin_0);
            var _S41 : f32 = cos(spin_0);
            var _S42 : vec3<f32> = normalize(cross(a_1, vec3<f32>(_S40, 0.60000002384185791f, _S41)));
            var _S43 : f32 = contact_0.y;
            if((_S43 >= 0.0f))
            {
                _S17 = (t_0 > _S43);
            }
            else
            {
                _S17 = false;
            }
            if(_S17)
            {
                var _S44 : vec3<f32> = _S13 + vec3<f32>(_S43) * (_S14 + vec3<f32>((0.5f * _S43)) * _S15);
                center_0 = _S44;
                var _S45 : vec2<f32> = _S44.xz + velocity_0.xz * vec2<f32>(0.059999998658895493f) * vec2<f32>((1.0f - exp(- (t_0 - _S43) * 9.0f)));
                center_0.x = _S45.x;
                center_0.z = _S45.y;
                center_0[i32(1)] = contact_0.x + 0.012000000104308128f;
                var _S46 : vec3<f32> = vec3<f32>(- _S40, 0.0f, _S41);
                a_0 = vec3<f32>(_S41, 0.0f, _S40);
                b_1 = _S46;
            }
            else
            {
                a_0 = a_1;
                b_1 = _S42;
            }
            pos_1 = center_0 + (a_0 * vec3<f32>(uv_1.x) + b_1 * vec3<f32>(uv_1.y)) * vec3<f32>(size_0);
        }
        else
        {
            if(kind_1 == u32(6))
            {
                _S17 = true;
            }
            else
            {
                _S17 = _S22;
            }
            if(_S17)
            {
                _S17 = true;
            }
            else
            {
                _S17 = kind_1 == u32(12);
            }
            if(_S17)
            {
                pos_1 = _S13 + (vec3<f32>(uv_1.x) * _S14 + vec3<f32>(uv_1.y) * _S15) * vec3<f32>(size_0);
            }
            else
            {
                if((kind_1 <= u32(1)))
                {
                    if(kind_1 == u32(1))
                    {
                        a_0 = _S14 + _S15 * _S16;
                    }
                    else
                    {
                        a_0 = _S14;
                    }
                    var axis_0 : vec3<f32> = normalize(a_0 + vec3<f32>(0.0f, 0.0f, 9.9999997473787516e-06f));
                    var across_0 : vec3<f32> = cross(cam_0.cam_forward_0.xyz, axis_0);
                    if(((dot(across_0, across_0)) < 9.9999997473787516e-05f))
                    {
                        b_1 = right_0;
                    }
                    else
                    {
                        b_1 = normalize(across_0);
                    }
                    var _S47 : bool = kind_1 == u32(0);
                    if(_S47)
                    {
                        _S17 = _S20 == u32(1);
                    }
                    else
                    {
                        _S17 = false;
                    }
                    if(_S17)
                    {
                        b_1 = cross(axis_0, b_1);
                    }
                    if(_S47)
                    {
                        var _S48 : f32 = uv_1.y;
                        var _S49 : vec3<f32> = vec3<f32>(size_0);
                        pos_1 = _S13 + axis_0 * vec3<f32>((_S48 + 1.0f)) * _S49 * vec3<f32>(2.7000000476837158f) + b_1 * vec3<f32>(uv_1.x) * _S49 * vec3<f32>((0.60000002384185791f - 0.41999998688697815f * _S48));
                    }
                    else
                    {
                        pos_1 = center_0 - axis_0 * vec3<f32>((uv_1.y + 1.0f)) * vec3<f32>(min(1.0f, length(a_0) * t_0 * 0.5f)) + b_1 * vec3<f32>(uv_1.x) * vec3<f32>(size_0);
                    }
                }
                else
                {
                    var _S50 : f32 = uv_1.x;
                    var _S51 : f32 = cos(roll_1);
                    var _S52 : f32 = uv_1.y;
                    var _S53 : f32 = sin(roll_1);
                    pos_1 = center_0 + (right_0 * vec3<f32>((_S50 * _S51 - _S52 * _S53)) + up_0 * vec3<f32>((_S50 * _S53 + _S52 * _S51))) * vec3<f32>(size_0);
                }
            }
        }
    }
    var o_0 : FxVertex_0;
    o_0.clip_0 = (((vec4<f32>(pos_1, 1.0f)) * (cam_0.view_proj_0)));
    o_0.uv_0 = uv_1;
    o_0.pos_0 = pos_1;
    var _S54 : u32 = tags_0.x;
    var _S55 : f32 = f32((((_S54 >> (u32(8)))) & (u32(255)))) / 255.0f;
    var _S56 : f32 = f32((((_S54 >> (u32(16)))) & (u32(255)))) / 255.0f;
    var _S57 : f32 = f32((((_S54 >> (u32(24)))) & (u32(255)))) / 255.0f;
    var x_0 : f32 = saturate(f32((((_S54 >> (u32(0)))) & (u32(255)))) / 255.0f);
    if((x_0 <= 0.040449999272823334f))
    {
        _S23 = x_0 / 12.920000076293945f;
    }
    else
    {
        _S23 = pow((x_0 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_1 : f32 = saturate(_S55);
    var _S58 : f32;
    if((x_1 <= 0.040449999272823334f))
    {
        _S58 = x_1 / 12.920000076293945f;
    }
    else
    {
        _S58 = pow((x_1 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    var x_2 : f32 = saturate(_S56);
    var _S59 : f32;
    if((x_2 <= 0.040449999272823334f))
    {
        _S59 = x_2 / 12.920000076293945f;
    }
    else
    {
        _S59 = pow((x_2 + 0.054999999701976776f) / 1.0549999475479126f, 2.4000000953674316f);
    }
    o_0.color_0 = vec4<f32>(vec3<f32>(_S23, _S58, _S59), _S57);
    o_0.kind_0 = kind_1;
    o_0.age_0 = age_1;
    o_0.roll_0 = roll_1;
    return o_0;
}


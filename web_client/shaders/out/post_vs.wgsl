diagnostic(off, derivative_uniformity);
struct PostVsOut_0
{
    @builtin(position) clip_pos_0 : vec4<f32>,
    @location(0) uv_0 : vec2<f32>,
};

@vertex
fn vs_post(@builtin(vertex_index) vertex_id_0 : u32) -> PostVsOut_0
{
    var o_0 : PostVsOut_0;
    var _S1 : f32;
    if(vertex_id_0 == u32(1))
    {
        _S1 = 3.0f;
    }
    else
    {
        _S1 = -1.0f;
    }
    var _S2 : f32;
    if(vertex_id_0 == u32(2))
    {
        _S2 = 3.0f;
    }
    else
    {
        _S2 = -1.0f;
    }
    o_0.clip_pos_0 = vec4<f32>(vec2<f32>(_S1, _S2), 0.0f, 1.0f);
    o_0.uv_0 = vec2<f32>(0.5f + 0.5f * _S1, 0.5f - 0.5f * _S2);
    return o_0;
}


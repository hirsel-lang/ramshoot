diagnostic(off, derivative_uniformity);
struct SkyVsOut_0
{
    @builtin(position) clip_pos_0 : vec4<f32>,
    @location(0) ndc_xy_0 : vec2<f32>,
};

@vertex
fn vs_sky(@builtin(vertex_index) vertex_id_0 : u32) -> SkyVsOut_0
{
    var o_0 : SkyVsOut_0;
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
    var pos_0 : vec2<f32> = vec2<f32>(_S1, _S2);
    o_0.clip_pos_0 = vec4<f32>(pos_0, 0.0f, 1.0f);
    o_0.ndc_xy_0 = pos_0;
    return o_0;
}


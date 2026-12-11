diagnostic(off, derivative_uniformity);
struct pixelOutput_0
{
    @location(0) output_0 : vec4<f32>,
};

@fragment
fn fs_sun_depth(@builtin(position) clip_pos_0 : vec4<f32>) -> pixelOutput_0
{
    var _S1 : pixelOutput_0 = pixelOutput_0( vec4<f32>(clip_pos_0.z, 0.0f, 0.0f, 1.0f) );
    return _S1;
}


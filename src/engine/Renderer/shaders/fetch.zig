//! texel fetch from a sampled image without a sampler, over its sample type (u32 or f32)

pub fn Image(comptime Sample: type) type {
    return @SpirvType(.{ .image = .{
        .usage = .{ .sampled = Sample },
        .format = .unknown,
        .dim = .@"2d",
        .depth = .not_depth,
        .access = .unknown,
        .arrayed = false,
        .multisampled = false,
    } });
}

pub fn texel(
    comptime Sample: type,
    img: *addrspace(.constant) Image(Sample),
    p: @Vector(2, i32),
) @Vector(4, Sample) {
    return asm volatile (
        \\%loaded = OpLoad %Image %img
        \\%ret    = OpImageFetch %Result %loaded %p Lod %lod
        : [ret] "" (-> @Vector(4, Sample)),
        : [Image] "t" (Image(Sample)),
          [img] "" (img),
          [Result] "t" (@Vector(4, Sample)),
          [p] "" (p),
          [lod] "" (@as(i32, 0)),
    );
}

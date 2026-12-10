//! texel fetch from a sampled uint image without a sampler

// FIXME: Image/texel and ImageF/texel_f are one type and one fn twice, differing only in the
// sample type: one Image(T) and texel(T, ...) over u32 and f32
pub const Image = @SpirvType(.{ .image = .{
    .usage = .{ .sampled = u32 },
    .format = .unknown,
    .dim = .@"2d",
    .depth = .not_depth,
    .access = .unknown,
    .arrayed = false,
    .multisampled = false,
} });

pub fn texel(img: *addrspace(.constant) Image, p: @Vector(2, i32)) @Vector(4, u32) {
    return asm volatile (
        \\%loaded = OpLoad %Image %img
        \\%ret    = OpImageFetch %Result %loaded %p Lod %lod
        : [ret] "" (-> @Vector(4, u32)),
        : [Image] "t" (Image),
          [img] "" (img),
          [Result] "t" (@Vector(4, u32)),
          [p] "" (p),
          [lod] "" (@as(i32, 0)),
    );
}

pub const ImageF = @SpirvType(.{ .image = .{
    .usage = .{ .sampled = f32 },
    .format = .unknown,
    .dim = .@"2d",
    .depth = .not_depth,
    .access = .unknown,
    .arrayed = false,
    .multisampled = false,
} });

pub fn texel_f(img: *addrspace(.constant) ImageF, p: @Vector(2, i32)) @Vector(4, f32) {
    return asm volatile (
        \\%loaded = OpLoad %Image %img
        \\%ret    = OpImageFetch %Result %loaded %p Lod %lod
        : [ret] "" (-> @Vector(4, f32)),
        : [Image] "t" (ImageF),
          [img] "" (img),
          [Result] "t" (@Vector(4, f32)),
          [p] "" (p),
          [lod] "" (@as(i32, 0)),
    );
}

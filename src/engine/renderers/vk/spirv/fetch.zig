// texel fetch from a sampled uint image, no sampler (OpImageFetch, lod 0).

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

// shadow pass: the height above its feet of the sprite pixel thrown onto this ground texel
// (r, art px / 255); clear pixels give 0, the max blend keeps the highest.
const std = @import("std");
const L = @import("layout.zig");
const sprite = @import("sprite.zig");

const uv_in = @extern(*addrspace(.input) @Vector(2, f32), .{
    .name = "uv",
    .decoration = .{ .location = 0 },
});
const org_in = @extern(*addrspace(.input) u32, .{
    .name = "org",
    .decoration = .{ .flat = 1 },
});
const quad_in = @extern(*addrspace(.input) u32, .{
    .name = "quad",
    .decoration = .{ .flat = 2 },
});
const origin_in = @extern(*addrspace(.input) @Vector(2, f32), .{
    .name = "origin",
    .decoration = .{ .flat = 3 },
});
const out = @extern(*addrspace(.output) @Vector(4, f32), .{
    .name = "shadow",
    .decoration = .{ .location = 0 },
});

export fn main() callconv(.{ .spirv_fragment = .{} }) void {
    const quad = quad_in.*;
    const p = uv_in.*;
    const x: i32 = @intFromFloat(@floor(p[0]));
    const y: i32 = @intFromFloat(@floor(p[1]));
    const at = sprite.sheet_pos(x, y, org_in.*, quad, origin_in.*);
    var index: u32 = 0;
    if (at != sprite.outside) index = sprite.sheet_index(at & 0xffff, at >> 16);
    var lift: f32 = 0;
    if (index != 0) lift = @floatFromInt(sprite.lift(y, quad));
    out.* = .{ lift / L.shadow_scale, 0, 0, 0 };
}

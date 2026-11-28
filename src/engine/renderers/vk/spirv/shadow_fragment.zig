// shadow pass: the sprite pixel thrown onto this ground texel as a key (height above its
// feet, its sprite's feet row; `sun.key`); clear pixels give 0, the max blend keeps the
// highest.
const std = @import("std");
const L = @import("layout.zig");
const sprite = @import("sprite.zig");
const sun = @import("sun.zig");
const pc = @import("push.zig").pc;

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
const feet_in = @extern(*addrspace(.input) f32, .{
    .name = "feet",
    .decoration = .{ .flat = 4 },
});
const out = @extern(*addrspace(.output) @Vector(4, f32), .{
    .name = "shadow",
    .decoration = .{ .location = 0 },
});

export fn main() callconv(.{ .spirv_fragment = .{} }) void {
    const quad = quad_in.*;
    const p = uv_in.*;
    if (L.get(L.Quad, "block", quad) != 0) {
        out.* = .{ block_key(p, org_in.*, origin_in.*), 0, 0, 0 };
        return;
    }
    const x: i32 = @intFromFloat(@floor(p[0]));
    const y: i32 = @intFromFloat(@floor(p[1]));
    const at = sprite.sheet_pos(x, y, org_in.*, quad, origin_in.*);
    var index: u32 = 0;
    if (at != sprite.outside) index = sprite.sheet_index(at & 0xffff, at >> 16);
    var k: f32 = 0;
    const flat = L.get(L.Quad, "flat", quad) != 0;
    const lift = sun.cast_lift(@floatFromInt(sprite.lift(y, quad)), flat);
    if (index != 0) k = sun.key(lift, feet_in.*);
    out.* = .{ k, 0, 0, 0 };
}

// a terrain block at ground point q: its highest point landing there, keyed by its foot row
// (the ground row of its cliff face pixels, so they skip it like a sprite skips itself)
fn block_key(q: @Vector(2, f32), b: u32, origin: @Vector(2, f32)) f32 {
    const bw: f32 = @floatFromInt(L.get(L.Block, "w", b));
    const bh: f32 = @floatFromInt(L.get(L.Block, "h", b));
    const top: f32 = @floatFromInt(L.get(L.Block, "top", b));
    const rect = [4]f32{ origin[0], origin[1], origin[0] + bw, origin[1] + bh };
    const h = sun.block_lift(.{ q[0], q[1] }, rect, top, pc.sun_shadow);
    return if (h < 0) 0.0 else sun.key(h, rect[3] - 1);
}

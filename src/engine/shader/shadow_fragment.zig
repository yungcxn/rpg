//! shadow pass fragment shader: writes the key and nearness of a thrown sprite pixel

const layout = @import("engine:shader/layout.zig");
const sprite = @import("engine:shader/sprite.zig");
const sun = @import("engine:shader/sun.zig");
const push = @import("engine:shader/push.zig");

const feet_in = @extern(*addrspace(.input) f32, .{
    .name = "feet",
    .decoration = .{ .flat = 4 },
});
const look_in = @extern(*addrspace(.input) u32, .{
    .name = "look",
    .decoration = .{ .flat = 5 },
});
const out = @extern(*addrspace(.output) @Vector(4, f32), .{
    .name = "shadow",
    .decoration = .{ .location = 0 },
});

export fn main() callconv(.{ .spirv_fragment = .{} }) void {
    const quad = sprite.quad_in.*;
    const p = sprite.uv_in.*;
    if (layout.get(layout.Quad, "block", quad) != 0) {
        out.* = block_texel(p, sprite.org_in.*, sprite.origin_in.*);
        return;
    }
    const x: i32 = @intFromFloat(@floor(p[0]));
    const y: i32 = @intFromFloat(@floor(p[1]));
    const at = sprite.sheet_pos(x, y, sprite.org_in.*, quad, sprite.origin_in.*);
    var index: u32 = 0;
    if (at != sprite.outside) index = sprite.sheet_index(at & 0xffff, at >> 16);
    const flat = layout.get(layout.Quad, "flat", quad) != 0;
    const up = sprite.lift(y, quad);
    const dip = layout.get(layout.Quad, "dip", quad);
    const lift = sun.cast_lift(@floatFromInt(up -% dip), flat);
    const thinned = sprite.thinned(look_in.*, quad, x, y);
    if (index == 0 or thinned or (dip > 0 and up <= dip)) {
        out.* = @splat(0);
        return;
    }
    out.* = .{ sun.key(lift, feet_in.*), sun.near_texel(lift), 0, 0 };
}

// a terrain block at ground point q: its highest point landing there, keyed by its foot row
// (the ground row of its cliff face pixels, so they skip it like a sprite skips itself),
// and the lowest (where the ray back to the sun enters it)
fn block_texel(q: @Vector(2, f32), b: u32, origin: @Vector(2, f32)) @Vector(4, f32) {
    const bw: f32 = @floatFromInt(layout.get(layout.Block, "w", b));
    const bh: f32 = @floatFromInt(layout.get(layout.Block, "h", b));
    const top: f32 = @floatFromInt(layout.get(layout.Block, "top", b));
    const rect = [4]f32{ origin[0], origin[1], origin[0] + bw, origin[1] + bh };
    const span = sun.block_span(.{ q[0], q[1] }, rect, top, push.pc.sun_shadow);
    if (span[1] < 0) return @splat(0);
    return .{ sun.key(span[1], rect[3] - 1), sun.near_texel(span[0]), 0, 0 };
}

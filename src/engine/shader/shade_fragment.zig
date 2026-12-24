//! scene pass fragment shader of the sprites that turn into shade: marks what lies under them

const gbuf = @import("engine:shader/gbuf.zig");
const sprite = @import("engine:shader/sprite.zig");

const tint_in = @extern(*addrspace(.input) u32, .{
    .name = "tint",
    .decoration = .{ .flat = 4 },
});
// set in what is drawn there already (Pipeline.zig Blend.bits)
const gbuf_out = @extern(*addrspace(.output) u32, .{
    .name = "gbuf",
    .decoration = .{ .location = 0 },
});

export fn main() callconv(.{ .spirv_fragment = .{} }) void {
    const p = sprite.uv_in.*;
    const x: i32 = @intFromFloat(@floor(p[0]));
    const y: i32 = @intFromFloat(@floor(p[1]));
    const quad = sprite.quad_in.*;
    const at = sprite.sheet_pos(x, y, sprite.org_in.*, quad, sprite.origin_in.*);
    var index: u32 = 0;
    if (at != sprite.outside) index = sprite.sheet_index(at & 0xffff, at >> 16);
    if (index == 0 or !sprite.faded(tint_in.*, quad, x, y)) {
        asm volatile ("OpDemoteToHelperInvocation");
        return;
    }
    gbuf_out.* = gbuf.put("shade", 1);
}

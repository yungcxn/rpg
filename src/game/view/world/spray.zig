//! the drops over the waterfalls' feet in view

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const Sorted = @import("engine:Sorted.zig");
const game_overworld = @import("../../overworld.zig");
const Drops = @import("../../overworld/Fall/Drops.zig");
const game_fx_particle = @import("../../fx/particle.zig");

/// two px a drop, for every drop of the land's falls at once
pub const max_sprites = blk: {
    var drops: usize = 0;
    for (game_overworld.built.sprays) |one| drops += one.count();
    break :blk 2 * drops;
};

pub fn add(sorted: *Sorted, tick: u32, cam: [2]f32, view: [2]f32) void {
    for (game_overworld.built.sprays) |one| {
        if (!in_view(one, cam, view)) continue;
        for (0..one.count()) |i| {
            const drop = one.drop(i, tick) orelse continue;
            for (0..drop.high) |up| {
                const x: f32 = @floatFromInt(drop.x);
                const y: f32 = @floatFromInt(drop.y - @as(i32, @intCast(up)));
                const dot = game_fx_particle.shape_cell(.dot, drop.color, false);
                const left = x - game_fx_particle.origin[0];
                const top = y - game_fx_particle.origin[1];
                sorted.add_keyed(cell.sprite(left, top, dot, 1, 1), @floatFromInt(one.foot));
            }
        }
    }
}

fn in_view(one: Drops, cam: [2]f32, view: [2]f32) bool {
    const left: f32 = @floatFromInt(one.left - Drops.aside_most);
    const right: f32 = @floatFromInt(one.right + Drops.aside_most);
    const top: f32 = @floatFromInt(one.foot - Drops.up_most);
    const foot: f32 = @floatFromInt(one.foot + layout.tile_px);
    return right > cam[0] and left < cam[0] + view[0] and foot > cam[1] and top < cam[1] + view[1];
}

test "drops are drawn where a fall is in view, none where none is" {
    var buffers: Sorted.Buffers(max_sprites, 1) = .{};
    const one = game_overworld.built.sprays[0];
    const view = [2]f32{ 320, 180 };
    const cam = [2]f32{ @floatFromInt(one.left), @floatFromInt(one.foot - 90) };
    var sorted = buffers.sorted();
    add(&sorted, 40, cam, view);
    try std.testing.expect(sorted.n > 0);
    var far = buffers.sorted();
    add(&far, 40, .{ 0, 0 }, .{ 16, 16 });
    try std.testing.expectEqual(0, far.n);
}

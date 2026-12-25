//! the small drawn things of a place's air: a particle's shape, a cell or a drawing of the sheet

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const cull = @import("engine:cull.zig");
const cell = @import("engine:sheet/cell.zig");
const Sorted = @import("engine:Sorted.zig");
const palette = @import("palette");
const ambience_place = @import("../../../world/ambience/place.zig");
const piece = @import("../../../overworld/woods/piece.zig");
const giant_shade = @import("../giant_shade.zig");
const game_fx_particle = @import("../../../fx/particle.zig");
const particle_kind = @import("../../../fx/particle/kind.zig");

const AirMark = @This();

sorted: *Sorted,
cam: [2]f32,
view: [2]f32,
/// so many more at most
room: usize,

/// null: the view does not come within `reach` px of the place
pub fn over(
    sorted: *Sorted,
    cam: [2]f32,
    view: [2]f32,
    box: ambience_place.Box,
    reach: f32,
    room: usize,
) ?AirMark {
    const left = @as(f32, @floatFromInt(box.left)) * layout.tile_px - reach;
    const top = @as(f32, @floatFromInt(box.top)) * layout.tile_px - reach;
    const right = @as(f32, @floatFromInt(box.right)) * layout.tile_px + reach;
    const bottom = @as(f32, @floatFromInt(box.bottom)) * layout.tile_px + reach;
    const is_seen = cam[0] < right and cam[0] + view[0] > left and
        cam[1] < bottom and cam[1] + view[1] > top;
    return if (is_seen) .{ .sorted = sorted, .cam = cam, .view = view, .room = room } else null;
}

pub const Look = struct {
    shape: particle_kind.Shape = .dot,
    color: palette.Color,
    flip: bool = false,
    light: enum { of_the_land, glows, its_own } = .of_the_land,
};

/// `at`: px on the ground, `up` over it; it is drawn behind what stands south of `at`
pub fn put(mark: *AirMark, look: Look, at: [2]f32, up: f32) void {
    mark.put_keyed(look, .{ at[0], at[1] - up }, at[1]);
}

/// `at` where it is drawn, `key` the row it is sorted by
pub fn put_keyed(mark: *AirMark, look: Look, at: [2]f32, key: f32) void {
    const glows = look.light == .glows;
    const drawn = placed(.{
        .cell = game_fx_particle.shape_cell(look.shape, look.color, glows),
        .middle = game_fx_particle.origin,
        .flip = look.flip,
    }, at);
    mark.add(if (look.light == .its_own) cell.unlit(drawn) else drawn, key);
}

/// a cell of the sheet, `middle` its px that lies at the spot
pub const Stamp = struct {
    cell: u32,
    middle: [2]f32,
    flip: bool = false,
    tint: palette.Tint = .none,
    /// its shape in this color alone
    paint: palette.Color = .clear,
};

pub fn stamp(mark: *AirMark, look: Stamp, at: [2]f32, key: f32) void {
    mark.add(placed(look, at), key);
}

fn placed(look: Stamp, at: [2]f32) layout.Sprite {
    var art: layout.Cell = @bitCast(look.cell);
    art.flip = look.flip;
    art.tint = @backingInt(look.tint);
    const across = if (look.flip) layout.tile_px - 1 - look.middle[0] else look.middle[0];
    const left = @round(at[0]) - across;
    const top = @round(at[1]) - look.middle[1];
    const plain = cell.flat(cell.sprite(left, top, @bitCast(art), 1, 1));
    return cell.tinted(plain, @backingInt(look.paint));
}

/// a drawing on the sheet, in tiles
pub const Art = struct { tx: u8, ty: u8, w: u8 = 1, h: u8 = 1 };

/// a drawing lit like the ground, `at` its top left
pub fn drawing(art: Art, at: [2]f32) layout.Sprite {
    const drawn = cell.at(art.tx, art.ty);
    return cell.flat(cell.sprite(@round(at[0]), @round(at[1]), drawn, art.w, art.h));
}

pub fn add(mark: *AirMark, sprite: layout.Sprite, key: f32) void {
    if (mark.room == 0 or !cull.flat_casts_in(sprite, mark.cam, mark.view)) return;
    mark.sorted.add_keyed(sprite, key);
    mark.room -= 1;
}

pub fn sees(mark: *const AirMark, x: f32, y: f32, around: f32) bool {
    return cull.near(x, y, around, mark.cam, mark.view);
}

/// what is at a giant's trunk thins with it as the giant's foot sinks out of the view
pub fn at_trunk(mark: *const AirMark, sprite: layout.Sprite, foot: f32) layout.Sprite {
    const bottom: i32 = @intFromFloat(@floor(mark.cam[1] + mark.view[1]));
    const up: i32 = @intFromFloat(foot - cull.bottom(sprite));
    return giant_shade.trunk(sprite, @intFromFloat(foot), up, bottom);
}

test "the view sees a place from so many px on, a mark in it, none past its room" {
    const t = std.testing;
    var buffers: Sorted.Buffers(4, 1) = .{};
    var sorted = buffers.sorted();
    const box: ambience_place.Box = .{ .left = 10, .top = 0, .right = 20, .bottom = 10 };
    const view = [2]f32{ 64, 64 };
    try t.expectEqual(null, AirMark.over(&sorted, .{ 0, 0 }, view, box, 96, 2));
    var mark = AirMark.over(&sorted, .{ 1, 0 }, view, box, 96, 2).?;
    const art: Art = .{ .tx = 0, .ty = 96, .w = 2 };
    mark.add(drawing(art, .{ 200, 10 }), 26);
    try t.expectEqual(0, sorted.n);
    for (0..3) |_| mark.add(drawing(art, .{ -20, 10 }), 26);
    try t.expectEqual(2, sorted.n);
}

test "what is at a trunk is whole while its foot is in view, and gone once the trunk is" {
    const foot = 400;
    const sprite = drawing(.{ .tx = 0, .ty = 96 }, .{ 0, foot - 80 });
    var mark: AirMark = .{
        .sorted = undefined,
        .cam = .{ 0, 220 },
        .view = .{ 320, 180 },
        .room = 0,
    };
    try std.testing.expectEqual(sprite, mark.at_trunk(sprite, foot));
    mark.cam[1] -= piece.giant_step;
    const gone: layout.Cell = @bitCast(mark.at_trunk(sprite, foot).cell);
    try std.testing.expect(gone.shimmer and gone.ticks == 0);
}

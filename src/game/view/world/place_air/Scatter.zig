//! small things strewn over the land by place and clock: the spots in view, their dice, their way

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const shader_hash = @import("engine:shader/hash.zig");
const cell = @import("engine:sheet/cell.zig");
const wind = @import("engine:shader/wind.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Site = @import("../../../overworld/things/Site.zig");
const land_pack = @import("../../../art/land/pack.zig");

const Scatter = @This();

sorted: *Sorted,
tick: u32,
cam: [2]f32,
view: [2]f32,
gusts: f32,

pub fn of(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) Scatter {
    return .{
        .sorted = sorted,
        .tick = game.tick,
        .cam = cam,
        .view = view,
        .gusts = game.weather_now().gusts(),
    };
}

pub fn roll(a: i32, b: i32, c: u32) u32 {
    const first = shader_hash.scramble(@as(u32, @bitCast(a)) *% 73856093 ^ c *% 83492791);
    return shader_hash.scramble(first ^ @as(u32, @bitCast(b)) *% 19349663);
}

/// 0 to 1 from the eight bits `at` on
pub fn share(bits: u32, at: u5) f32 {
    return @as(f32, @floatFromInt(bits >> at & 0xff)) / 0xff;
}

/// how strong it blows at a spot, 0 and up; it always blows west
pub fn pull(self: *const Scatter, tick: u32, x: f32, y: f32) f32 {
    return -wind.blow(tick, x, y, self.gusts);
}

/// a spot in each `wide` by `high` px of the land in view, `beside` px round it
pub const Spots = struct {
    from: [2]i32,
    to: [2]i32,
    at: [2]i32,

    pub fn next(self: *Spots) ?[2]i32 {
        if (self.at[1] > self.to[1]) return null;
        const here = self.at;
        self.at[0] += 1;
        if (self.at[0] > self.to[0]) self.at = .{ self.from[0], self.at[1] + 1 };
        return here;
    }
};

pub fn spots(self: *const Scatter, step: [2]i32, beside: f32) Spots {
    var from: [2]i32 = undefined;
    var to: [2]i32 = undefined;
    for (0..2) |i| {
        from[i] = @divFloor(@as(i32, @intFromFloat(self.cam[i] - beside)), step[i]);
        to[i] = @divFloor(@as(i32, @intFromFloat(self.cam[i] + self.view[i] + beside)), step[i]);
    }
    return .{ .from = from, .to = to, .at = from };
}

/// a drawn cell whose top left is at a whole px, on the ground or, with a key, among what stands
pub fn draw(self: *const Scatter, piece: land_pack.Piece, x: f32, y: f32, key: ?f32) void {
    const wide: f32 = @floatFromInt(@as(u32, piece.w) * layout.tile_px);
    const high: f32 = @floatFromInt(@as(u32, piece.h) * layout.tile_px);
    if (x + wide < self.cam[0] or x > self.cam[0] + self.view[0]) return;
    if (y + high < self.cam[1] or y > self.cam[1] + self.view[1]) return;
    // the sea comes over what lies flat, not over what is raised
    const sprite = Site.raised(cell.flat(Site.piece(piece, @round(x), @round(y))));
    if (key) |row| self.sorted.add_keyed(sprite, row) else self.sorted.add_ground(sprite);
}

test "air water: dice are the same every time, another spot or clock other ones" {
    const t = std.testing;
    try t.expectEqual(roll(3, -4, 5), roll(3, -4, 5));
    try t.expect(roll(3, -4, 5) != roll(-4, 3, 5));
    try t.expect(roll(3, -4, 5) != roll(3, -4, 6));
}

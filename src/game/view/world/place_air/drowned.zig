//! the drowned wood: the eyes of toads on the water, that go under as he comes near

const std = @import("std");
const quick = @import("engine:quick.zig");
const layout = @import("engine:shader/layout.zig");
const cull = @import("engine:cull.zig");
const Rng = @import("engine:Rng.zig");
const fixed = @import("engine:fixed.zig");
const wind = @import("engine:shader/wind.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const player_pace = @import("../../../player/pace.zig");
const game_overworld = @import("../../../overworld.zig");
const world_grid = @import("../../../world/grid.zig");
const place_drowned = @import("../../../world/ambience/place/drowned.zig");
const AirMark = @import("AirMark.zig");

// more than live in any view, five sprites each at most
pub const max_sprites = 64;

// px round its pool's middle a toad, or its ring, is drawn in
const reach = 24;

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    var mark = AirMark.over(sorted, cam, view, place_drowned.box, 0, max_sprites) orelse return;
    const him = fixed.to_float(game.player.feet_middle());
    for (0..place_drowned.pools.len) |i| {
        const middle = place_drowned.pool_middle(i);
        if (!place_drowned.toad.lives_in(i)) continue;
        if (cull.near(middle[0], middle[1], reach, cam, view)) eyes(&mark, game, middle, i, him);
    }
}

// ticks it stays in each as it comes up again, from under the water on
const comes_up = [_]struct { Eyes, u32 }{ .{ .shade, 26 }, .{ .gone, 34 }, .{ .low, 60 } };

const Eyes = enum(u8) { awake, shut, low, gone, shade };

const ring = struct {
    const stages = 7;
    // each stage stays a little longer than the one before it: fast, then slower
    const first = 5;
    const starts = 9;
    const wide = 48;

    fn stage(age: u32) ?u32 {
        var left = age;
        for (0..stages) |n| {
            const stays = first + @as(u32, @intCast(n));
            if (left < stays) return @intCast(n);
            left -= stays;
        }
        return null;
    }
};

// two eyes of a toad on the water. his foot comes too near: they go under, a ring runs out from
// there and breaks up. once he has stood for a while they come up again, slowly
fn eyes(mark: *AirMark, game: *const Game, middle: [2]f32, pool: usize, him: [2]f32) void {
    const tick = game.tick;
    const own = Rng.hash(@intCast(pool), 590);
    const sway = wind.blow(tick, middle[0], middle[1], 1);
    const phase: f32 = @floatFromInt(own % 7);
    const at = [2]f32{
        middle[0] + @round(1.5 * quick.sin(@as(f32, @floatFromInt(tick)) * 0.012 + phase) + sway),
        middle[1],
    };
    const off = [2]f32{ middle[0] - him[0], middle[1] - him[1] };
    const far = @sqrt(off[0] * off[0] + off[1] * off[1]);
    const stood = tick -% game.steps.at;
    const returns = place_drowned.toad.returns(pool);
    const is_back = stood >= returns and far > place_drowned.toad.too_near;
    const moves = @reduce(.Or, game.player.pos != game.player.prev_pos);
    if (is_back and !moves) {
        var left = stood - returns;
        for (comes_up) |step| {
            if (left < step[1]) return toad(mark, step[0], at);
            left -= step[1];
        }
    }
    if (far >= place_drowned.toad.wary or is_back and !moves) {
        if ((tick +% own % 400) % 400 < 9) return toad(mark, .shut, at);
        toad(mark, .awake, at);
        // its eyes give back what light there is, at night they are all one sees of it
        for ([_]f32{ -5, -3, 2, 4 }) |aside| {
            const glint: AirMark.Look = .{ .color = .sand, .light = .its_own };
            mark.put_keyed(glint, .{ at[0] + aside, at[1] - 4 }, at[1] + 0.1);
        }
        return;
    }
    const since = if (is_back)
        since_set_off(&game.player)
    else
        since_scared(&game.player, off, far);
    const age: u32 = @intFromFloat(@min(1000, since));
    switch (age) {
        0...4 => toad(mark, .low, at),
        5...8 => toad(mark, .gone, at),
        9...15 => toad(mark, .shade, at),
        else => {},
    }
    if (age < ring.starts) return;
    const stage = ring.stage(age - ring.starts) orelse return;
    const art: AirMark.Art = .{ .tx = @intCast(3 * stage), .ty = 97, .w = 3 };
    mark.add(AirMark.drawing(art, .{ middle[0] - ring.wide / 2, middle[1] - 8 }), middle[1]);
}

// ticks since he came within a toad's reach, `off` and `far` from him, on a straight way: the
// camera's lag behind him still holds the way he went, and by how much of it is left, when he
// stopped
fn since_scared(player: *const Player, off: [2]f32, far: f32) f32 {
    const lag = [2]f32{
        @as(f32, @floatFromInt(player.camera_lag.sub[0])) / fixed.one,
        @as(f32, @floatFromInt(player.camera_lag.sub[1])) / fixed.one,
    };
    const left = @sqrt(lag[0] * lag[0] + lag[1] * lag[1]);
    if (left < 0.02) return std.math.inf(f32);
    const walk = @as(f32, @floatFromInt(player_pace.walk_speed)) / fixed.one;
    const step = @as(f32, @floatFromInt(fixed.len(player.pos - player.prev_pos))) / fixed.one;
    const pace = if (step > 0) step else walk;
    const stood = if (step > 0) 0 else @max(0, quick.log(lag_settles * walk / left) / lag_fades);
    const ahead = (off[0] * lag[0] + off[1] * lag[1]) / left;
    const wary = place_drowned.toad.wary;
    const came = @sqrt(ahead * ahead + wary * wary - far * far) - ahead;
    return came / pace + stood;
}

// ticks since he set off from a stand, by how far the lag has grown
fn since_set_off(player: *const Player) f32 {
    const lag = [2]f32{
        @as(f32, @floatFromInt(player.camera_lag.sub[0])) / fixed.one,
        @as(f32, @floatFromInt(player.camera_lag.sub[1])) / fixed.one,
    };
    const step = @as(f32, @floatFromInt(fixed.len(player.pos - player.prev_pos))) / fixed.one;
    const share = @sqrt(lag[0] * lag[0] + lag[1] * lag[1]) / (lag_settles * @max(0.1, step));
    return @max(0, -quick.log(@max(0.001, 1 - share)) / lag_fades - 1);
}

// player/CameraLag.zig keeps nine tenths a tick: so many steps of a steady walk, and its fall
const lag_settles = 9.0;
const lag_fades = -@log(@as(f32, 0.9));

fn toad(mark: *AirMark, look: Eyes, at: [2]f32) void {
    const art: AirMark.Art = .{ .tx = @backingInt(look), .ty = 96 };
    mark.add(AirMark.drawing(art, .{ at[0] - 8, at[1] - 10 }), at[1]);
}

test "every pool is water in the land, and a view has room for all the toads in it" {
    const grids = game_overworld.grids;
    var game = Game.init();
    const view = [2]f32{ layout.max_view[0], layout.max_view[1] };
    for (place_drowned.pools, 0..) |pool, i| {
        const tile = @as(usize, pool[1]) * world_grid.w + pool[0];
        try std.testing.expect(grids.water.isSet(tile) or grids.shallow.isSet(tile));
        const middle = place_drowned.pool_middle(i);
        const cam = [2]f32{ middle[0] - view[0] / 2, middle[1] - view[1] / 2 };
        var buffers: Sorted.Buffers(max_sprites, 1) = .{};
        var sorted = buffers.sorted();
        add(&sorted, &game, cam, view);
        try std.testing.expect(sorted.n < max_sprites);
        if (place_drowned.toad.lives_in(i)) try std.testing.expect(sorted.n > 0);
    }
}

test "a ring runs out, never back, and is gone in about a second" {
    var last: u32 = 0;
    for (0..60) |age| {
        const now = ring.stage(@intCast(age)) orelse return std.testing.expect(age > 50);
        try std.testing.expect(now >= last);
        last = now;
    }
    return error.StaysTooLong;
}

test "a toad knows how long ago he came near, walking and after he stopped" {
    const t = std.testing;
    var player = Player.init(.{ 0, 0 });
    var off = [2]f32{ place_drowned.toad.wary + 80, 0 };
    for (0..100) |_| {
        player.prev_pos = player.pos;
        player.pos[0] += player_pace.walk_speed;
        player.camera_lag.follow(player.pos - player.prev_pos);
        off[0] -= 1;
    }
    try t.expectApproxEqAbs(20, since_scared(&player, off, off[0]), 1);
    player.prev_pos = player.pos;
    for (0..30) |_| player.camera_lag.follow(.{ 0, 0 });
    try t.expectApproxEqAbs(50, since_scared(&player, off, off[0]), 2);
    for (0..200) |_| player.camera_lag.follow(.{ 0, 0 });
    try t.expect(since_scared(&player, off, off[0]) > 60);
    for (0..13) |_| {
        player.prev_pos = player.pos;
        player.pos[0] -= player_pace.walk_speed;
        player.camera_lag.follow(player.pos - player.prev_pos);
    }
    try t.expectApproxEqAbs(12, since_set_off(&player), 1);
}

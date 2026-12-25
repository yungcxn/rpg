//! the drill below the ground: where he went in, the way he drew, where he may not go, the leaps

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const ease = @import("engine:ease.zig");
const game_overworld = @import("../../../overworld.zig");
const Scene = @import("../../Scene.zig");
const tide = @import("../../world/tide.zig");
const foe = @import("../foe.zig");
const fight_form_cyborg_drill = @import("../../../fight/form/cyborg/drill.zig");

const Burrow = @This();

pub const spots_most = 64;
const spot_px = 4;
/// ticks a spot of the way is seen after he passed
pub const spot_ticks = 80;
/// px between his middle and a big one's side: he comes up before it, never under it
pub const before_px = 18;
const aslant = 1.7;
/// the blade of light that runs the way he drew, from so long after he burst out
pub const blade_after = 10;
pub const blade_lap = 30;
pub const blade_life = 40;
pub const blade_share = 0.46;

/// px on the ground, the tick he was there
pub const Spot = struct { tick: u32 = 0, at: [2]f32 = .{ 0, 0 } };

// under the ground since that tick; null: he is not
since: ?u32 = null,
// the last way, `n` spots from the first on: longer than `spots_most` it loses its beginning
spots: [spots_most]Spot = @splat(.{}),
first: u8 = 0,
n: u8 = 0,
// px a tick he went last: the bit leans into it
heading: [2]f32 = .{ 0, 0 },
// of the light in its groove, from 0
level: u2 = 0,

pub fn enter(self: *Burrow, scene: Scene) void {
    self.since = scene.tick;
    self.first = 0;
    self.n = 0;
    self.heading = .{ 0, 0 };
    self.level = scene.player.gain;
    self.draws(scene);
}

pub fn leave(self: *Burrow) void {
    self.since = null;
}

/// spot `k` of the way, 0 the oldest
pub fn spot(self: *const Burrow, k: usize) Spot {
    return self.spots[(self.first + k) % spots_most];
}

/// water and boards are no earth: he goes neither down there nor on below
pub fn earth(scene: Scene) bool {
    const tile = game_overworld.tile_index(fixed.px(scene.player.feet_middle()));
    return game_overworld.grids.surface[tile] != .wood and !tide.slows(scene);
}

/// each tick below, after his step
pub fn step(self: *Burrow, scene: Scene) void {
    const player = scene.player;
    round_the_big(scene);
    keeps_to_earth(scene, player.prev_pos);
    const gone = fixed.to_float(player.pos - player.prev_pos);
    self.heading = gone;
    self.draws(scene);
}

/// a step from `from` off the earth is taken back; along its edge he slides, as along a wall
pub fn keeps_to_earth(scene: Scene, from: @Vector(2, i32)) void {
    const player = scene.player;
    if (earth(scene)) return;
    const step_to = player.pos - from;
    player.pos = from;
    // something else put him there: he may get off again
    if (!earth(scene)) return player.move_by(step_to, scene.solid);
    inline for (0..2) |axis| {
        const before = player.pos;
        var along: @Vector(2, i32) = .{ 0, 0 };
        along[axis] = step_to[axis];
        player.move_by(along, scene.solid);
        if (!earth(scene)) player.pos = before;
    }
}

fn draws(self: *Burrow, scene: Scene) void {
    const at = fixed.px_float(scene.player.feet_middle());
    if (self.n > 0) {
        const off = @as(@Vector(2, f32), at) - @as(@Vector(2, f32), self.spot(self.n - 1).at);
        if (@reduce(.Add, off * off) < spot_px * spot_px) return;
    }
    if (self.n == spots_most) {
        self.first = (self.first + 1) % spots_most;
        self.n -= 1;
    }
    self.spots[(self.first + self.n) % spots_most] = .{ .tick = scene.tick, .at = at };
    self.n += 1;
}

/// a big one's weight holds the earth: he is put round it
pub fn round_the_big(scene: Scene) void {
    const player = scene.player;
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or foe.light(mobs, i)) continue;
        const off = fixed.to_float(player.feet_middle() - mobs.feet(i)) *
            @Vector(2, f32){ 1, aslant };
        const near: f32 = @floatFromInt(@divTrunc(mobs.row(i).body[2], 2) + before_px);
        const far = @sqrt(@reduce(.Add, off * off));
        if (far >= near) continue;
        const back = fixed.to_float(player.dir.way() * @as(@Vector(2, i32), @splat(-fixed.one)));
        const line = if (far < 0.5) back else off / @as(@Vector(2, f32), @splat(far));
        const out = line * @as(@Vector(2, f32), @splat(near - far)) /
            @Vector(2, f32){ 1, aslant };
        player.move_by(fixed.from_floats(out), scene.solid);
    }
}

const hop_px = 9;
// px he is over the hole as it opens, how deep his hair is gone
const drops_from = 6;
const drops_to = 30;

/// px over the ground at a tick of the dive; below 0 he is that deep in it: he hangs over the hole
/// with the bit in it, then it takes him, faster and faster
pub fn dive_height(ticks: u32) f32 {
    const jumps = fight_form_cyborg_drill.jumps;
    if (ticks < jumps) return 0;
    const now: f32 = @floatFromInt(ticks - jumps);
    if (ticks < opens_at) return @floatCast(hop_px * trig.sin(now * hop_turn));
    const fallen: f32 = @floatFromInt(ticks - opens_at);
    const share = fallen / (fight_form_cyborg_drill.under - 1 - opens_at);
    return drops_from - drops_to * share * @sqrt(share);
}

// the hole is open so long before he is under, he drops straight into it
pub const opens_at = fight_form_cyborg_drill.under - 10;
// radians a tick: up, and down again as far as he drops from
const hop_turn = 2.41 / @as(f32, opens_at - fight_form_cyborg_drill.jumps);

/// out like a shot, he hangs, and drops; below 0 he is still in the ground
pub fn leap_height(ticks: u32, air: u32, high: f32) f32 {
    if (ticks >= air) return 0;
    const share = @as(f32, @floatFromInt(ticks + 2)) / @as(f32, @floatFromInt(air));
    const fall = @max(0, share - 0.6) / 0.4;
    const up = if (share < 0.6) ease.out(.quart, share / 0.6) else 1 - fall * fall;
    return high * @max(0, up) - 12 * (1 - @min(1, share * 5));
}

test "the dive ends under the ground, the leap starts there, stands highest halfway and lands" {
    const t = std.testing;
    try t.expect(dive_height(fight_form_cyborg_drill.jumps + 5) > 8);
    // no jump as the hole opens, he is seen falling for some ticks
    try t.expect(@abs(dive_height(opens_at) - dive_height(opens_at - 1)) < 2);
    try t.expect(dive_height(opens_at + 5) > -8);
    try t.expect(dive_height(fight_form_cyborg_drill.under - 1) < -20);
    for ([_]u32{ 32, 42 }) |air| {
        try t.expect(leap_height(0, air, 13) < 0);
        try t.expect(leap_height(air / 2, air, 13) > 12);
        try t.expect(leap_height(air - 1, air, 13) < 2);
        try t.expectEqual(0, leap_height(air, air, 13));
    }
}

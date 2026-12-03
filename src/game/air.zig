// what the air carries near the player, picked each tick from the world, the hour, the
// weather and the wind (`particles.wind_at`, the one wind the grass and crowns sway in):
// leaves let go of the crowns as a gust tips them, seed fluff drifts over the meadows,
// motes hang in the sun by day and the gusts blow streams of them across open ground. the
// crowns around and the ones tipping are handed on (`Crowns`): the leaves' rustle swells on
// the very tick they let go. every pick comes from the pool's tick seeded rng, so a replay
// sees the same air.
const std = @import("std");
const wind = @import("engine").wind;
const art = @import("art.zig");
const particles = @import("particles.zig");
const weather = @import("weather.zig");
const world_mod = @import("world.zig");

const Pool = particles.Pool;
const Kind = particles.Kind;
const tile_px = art.tile_px;

// the air leaves this much of the pool to what steps and hits throw
const room = particles.max - 64;
// half the view around the player, and a crown's width more for leaves drifting in
const view_half = [2]f32{ 160, 90 };
const crown_reach = [2]f32{ 192, 140 };
// a crown tips a px further each time its top leans a px more (`engine.wind.lean`, 1 px
// in a gust, 2 in a strong one, as the shaders sway it); each tip sheds `shed_most` leaves
// at most per unit of the wind's strength, at most `max_leaves` around
const shed_most = 4.0;
const max_leaves = 24;
// leaf colors, late summer going on autumn: lime and sand the most, orange and rust
const leaf_kinds = [_]Kind{
    .leaf_lime, .leaf_lime,   .leaf_lime,   .leaf_sand, .leaf_sand,
    .leaf_sand, .leaf_orange, .leaf_orange, .leaf_rust, .leaf_rust,
};
// a 2x4 crown from its top left: leaves start low in it (`start_y`), over a ground
// spot (`x`, `foot`) by the trunk's foot, so they sort with the tree like the drips. the
// dense forest's inner rims shed theirs on the open side of the band, from every other
// crown (a 2x4 prop every 2 tiles; the rest hide behind the rim)
const Crown = struct { x: [2]f32, foot: [2]f32 };
const start_y = [2]f32{ 20, 31 };
const lone: Crown = .{ .x = .{ 3, 29 }, .foot = .{ 56, 66 } };
const north_rim: Crown = .{ .x = .{ 3, 29 }, .foot = .{ 62, 70 } };
const west_rim: Crown = .{ .x = .{ 28, 42 }, .foot = .{ 58, 66 } };
const east_rim: Crown = .{ .x = .{ -10, 4 }, .foot = .{ 58, 66 } };
const prop_px = 2 * tile_px;
const rim_step = 2 * prop_px;
// seed fluff over a meadow by day: about once in `fluff_every` ticks while a meadow spot is
// within `meadow_reach`, in `fluff_box` around the player, at most `max_fluff`
const fluff_every = 30;
const max_fluff = 8;
const meadow_reach = [2]f32{ 180, 110 };
const fluff_box = [2]f32{ 150, 80 };
// motes in the sun: about one in `speck_every` ticks over open ground in the view, at most
// `max_specks` hanging (streams come on top, up to `max_blown`); fewer in fog; open ground
// is this many tiles from the forest band
const sun_hours = [2]f32{ 7.5, 18.5 };
const speck_every = 8;
const max_specks = 16;
const max_blown = 40;
const open_tiles = 2;
// at each change of the wind, `stream_spots` spots in the view (more in a windy spell);
// where the wind there just picked up to `stream_speed` px a tick (a gust leaning the
// grass west) a stream of motes sets off along it, a seed at its head now and then
const stream_spots = 1.0;
const windy_spots = 3.0;
const stream_speed = 0.35;
const stream_len = [2]u32{ 5, 9 };
// a crown is heard up to `heard_px` from its middle (every crown in reach), on the side it
// stands `side_px` off
const heard_px = 240.0;
const side_px = 96.0;

pub const Now = struct {
    tick: u32,
    // the player, the middle of the view
    at: [2]f32,
    hour: f32,
    weather: weather.State,
};

// the crowns around the listener this tick, for the leaves' rustle: how much of them is
// heard (each by how close, 0..1 a crown), how much of that the wind just tipped, and the
// side they stand on (-1..1)
pub const Crowns = struct { around: f32 = 0, tipped: f32 = 0, side: f32 = 0 };

pub fn spawn(p: *Pool, w: *const world_mod.World, now: Now) Crowns {
    const strength = now.weather.gusts();
    p.gusts = strength;
    const heard = crowns(p, w, now, strength);
    if (p.n >= room) return heard;
    const wet = now.weather.rain() > 0;
    const day = now.hour >= sun_hours[0] and now.hour < sun_hours[1];
    if (wet or !day) return heard;
    fluff(p, w, now, strength);
    specks(p, w, now, strength);
    if (now.tick % wind.wind_ticks == 0) streams(p, w, now, strength);
    return heard;
}

// the crown top at `at` just leaned a px further (the wind changes every `wind.wind_ticks`)
fn tips(tick: u32, at: [2]f32, strength: f32) bool {
    if (tick < wind.wind_ticks) return false;
    const before = wind.lean(particles.wind_at(tick - wind.wind_ticks, at, strength), 1, 2);
    return @abs(wind.lean(particles.wind_at(tick, at, strength), 1, 2)) > @abs(before);
}

// what the wind blows at `at` just picked up to `stream_speed`
fn picks_up(tick: u32, at: [2]f32, strength: f32) bool {
    if (tick < wind.wind_ticks) return false;
    const before = @abs(particles.blown(tick - wind.wind_ticks, at, strength));
    return before < stream_speed and @abs(particles.blown(tick, at, strength)) >= stream_speed;
}

fn close_by(a: [2]f32, b: [2]f32, box: [2]f32) bool {
    return @abs(a[0] - b[0]) < box[0] and @abs(a[1] - b[1]) < box[1];
}

const map = [2]f32{ world_mod.w * tile_px, world_mod.h * tile_px };

fn crown_leaf(k: Kind) bool {
    return switch (k) {
        .leaf_lime, .leaf_sand, .leaf_orange, .leaf_rust => true,
        else => false,
    };
}

fn leaves_in(p: *const Pool) usize {
    var n: usize = 0;
    for (p.kind[0..p.n]) |k| n += @intFromBool(crown_leaf(k));
    return n;
}

// the crowns in reach: heard every tick; on a change of the wind the ones it tips, which
// shed leaves while the pool has room for them
fn crowns(p: *Pool, w: *const world_mod.World, now: Now, strength: f32) Crowns {
    var heard: Crowns = .{};
    const step = now.tick % wind.wind_ticks == 0;
    const sheds = step and p.n < room and leaves_in(p) < max_leaves;
    const walk: Walk = .{ .now = now, .strength = strength, .step = step, .sheds = sheds };
    for (w.trees) |t| crown(p, &heard, walk, t, lone);
    const me = now.at;
    const band: f32 = world_mod.forest_band * tile_px;
    var x = @floor((me[0] - crown_reach[0]) / rim_step) * rim_step;
    while (x < me[0] + crown_reach[0]) : (x += rim_step) {
        if (x < band or x + prop_px > map[0] - band) continue;
        crown(p, &heard, walk, .{ x, 0 }, north_rim);
    }
    var y = @floor((me[1] - crown_reach[1]) / rim_step) * rim_step;
    while (y < me[1] + crown_reach[1]) : (y += rim_step) {
        if (y < 0 or y >= map[1] - band) continue;
        crown(p, &heard, walk, .{ band - prop_px, y }, west_rim);
        crown(p, &heard, walk, .{ map[0] - band, y }, east_rim);
    }
    if (heard.around > 0) heard.side /= heard.around;
    return heard;
}

// one walk over the crowns: whether the wind just changed and whether leaves may fall
const Walk = struct { now: Now, strength: f32, step: bool, sheds: bool };

// a crown with its top left at `t`: heard by how close it is; when the wind tips it, it
// lets go of a leaf or two
fn crown(p: *Pool, heard: *Crowns, walk: Walk, t: [2]f32, c: Crown) void {
    const middle = [2]f32{ t[0] + tile_px, t[1] + 3 * tile_px };
    if (!close_by(middle, walk.now.at, crown_reach)) return;
    const d = [2]f32{ middle[0] - walk.now.at[0], middle[1] - walk.now.at[1] };
    const away = std.math.clamp(1 - @sqrt(d[0] * d[0] + d[1] * d[1]) / heard_px, 0, 1);
    const near = away * away;
    heard.around += near;
    heard.side += near * std.math.clamp(d[0] / side_px, -1, 1);
    if (!walk.step or !tips(walk.now.tick, .{ t[0] + tile_px, t[1] }, walk.strength)) return;
    heard.tipped += near;
    if (walk.sheds) shed(p, walk.now, walk.strength, t, c);
}

fn shed(p: *Pool, now: Now, strength: f32, t: [2]f32, c: Crown) void {
    const n: u32 = @intFromFloat(p.range(0.5, shed_most * strength));
    for (0..n) |_| {
        const dx = p.range(c.x[0], c.x[1]);
        const at = [2]f32{ t[0] + dx, t[1] + p.range(c.foot[0], c.foot[1]) };
        const z = at[1] - t[1] - p.range(start_y[0], start_y[1]);
        const k = leaf_kinds[p.rand() % leaf_kinds.len];
        const v = particles.blown(now.tick, at, strength) * 0.5;
        p.emit(k, at, z, .{ v, p.range(-0.05, 0.05), 0 });
    }
}

// open ground: in the map, nothing standing there, clear of the forest band
fn open(w: *const world_mod.World, at: [2]f32) bool {
    if (at[0] < 0 or at[1] < 0 or at[0] >= map[0] or at[1] >= map[1]) return false;
    const tx: usize = @intFromFloat(at[0] / tile_px);
    const ty: usize = @intFromFloat(at[1] / tile_px);
    const i = ty * world_mod.w + tx;
    return !w.solid[i] and w.near[i][@backingInt(world_mod.Place.forest)] >= open_tiles;
}

fn in_view(p: *Pool, me: [2]f32, half: [2]f32) [2]f32 {
    return .{ me[0] + p.range(-half[0], half[0]), me[1] + p.range(-half[1], half[1]) };
}

fn fluff(p: *Pool, w: *const world_mod.World, now: Now, strength: f32) void {
    if (p.count(.mote) >= max_fluff) return;
    const meadow = for (w.fireflies) |a| {
        if (close_by(a, now.at, meadow_reach)) break true;
    } else false;
    if (!meadow or !p.chance(fluff_every)) return;
    const at = in_view(p, now.at, fluff_box);
    const v = [3]f32{ particles.blown(now.tick, at, strength), p.range(-0.03, 0.03), 0 };
    p.emit(.mote, at, p.range(5, 14), .{ v[0], v[1], p.range(-0.02, 0.02) });
}

fn specks(p: *Pool, w: *const world_mod.World, now: Now, strength: f32) void {
    const every: u32 = if (now.weather.of(.fog) > 0.5) 2 * speck_every else speck_every;
    if (!p.chance(every) or p.count(.speck) >= max_specks) return;
    const at = in_view(p, now.at, view_half);
    if (!open(w, at)) return;
    const v = particles.blown(now.tick, at, strength);
    p.emit(.speck, at, p.range(4, 16), .{ v, p.range(-0.02, 0.02), p.range(-0.01, 0.015) });
}

fn streams(p: *Pool, w: *const world_mod.World, now: Now, strength: f32) void {
    const spots: usize = @intFromFloat(stream_spots + windy_spots * now.weather.of(.windy));
    for (0..spots) |_| {
        const head = in_view(p, now.at, view_half);
        if (!open(w, head) or !picks_up(now.tick, head, strength)) continue;
        if (p.count(.speck) >= max_blown) return;
        const v = particles.blown(now.tick, head, strength);
        const back: f32 = if (v < 0) 1 else -1;
        const n = stream_len[0] + p.rand() % (stream_len[1] - stream_len[0] + 1);
        const z = p.range(4, 12);
        var x = head[0];
        for (0..n) |j| {
            const fj: f32 = @floatFromInt(j);
            const at = [2]f32{ x, head[1] + @sin(fj * 0.8) * 1.5 + p.range(-1, 1) };
            const vx = v * p.range(0.85, 1.15);
            p.emit(.speck, at, z + fj * 0.3, .{ vx, p.range(-0.02, 0.02), p.range(-0.01, 0.01) });
            x += back * p.range(2, 4);
        }
        if (p.chance(2) and p.count(.mote) < max_fluff) {
            p.emit(.mote, head, z + 2, .{ v, 0, 0 });
        }
    }
}

// what the air threw over `ticks` ticks at tile `tile`: leaves, motes, seeds, the most motes
// in one tick
const Seen = struct { leaves: usize = 0, specks: usize = 0, fluff: usize = 0, burst: usize = 0 };

fn seen(tile: [2]f32, hour: f32, wx: weather.State, ticks: u32) Seen {
    var p: Pool = .{};
    var out: Seen = .{};
    const at = [2]f32{ tile[0] * tile_px, tile[1] * tile_px };
    for (0..ticks) |i| {
        const tick: u32 = @intCast(i);
        p.seed(tick);
        p.step();
        const kept = p.n;
        const now: Now = .{ .tick = tick, .at = at, .hour = hour, .weather = wx };
        _ = spawn(&p, &world_mod.overworld, now);
        var motes: usize = 0;
        for (p.kind[kept..p.n]) |k| {
            out.leaves += @intFromBool(crown_leaf(k));
            motes += @intFromBool(k == .speck);
            out.fluff += @intFromBool(k == .mote);
        }
        out.specks += motes;
        out.burst = @max(out.burst, motes);
    }
    return out;
}

test "crowns shed leaves as gusts tip them, more in a windy spell, none far from trees" {
    const t = std.testing;
    // a minute under the lone tree at tile 44, 22; by the west forest; out in the middle
    const minute = 3600;
    const calm = seen(.{ 46, 27 }, 22, .{}, minute);
    const windy = seen(.{ 46, 27 }, 22, .{ .kind = .windy, .strength = 1 }, minute);
    try t.expect(calm.leaves >= 3);
    try t.expect(windy.leaves > calm.leaves * 2);
    try t.expect(seen(.{ 6, 30 }, 22, .{}, minute).leaves >= 3);
    try t.expectEqual(@as(usize, 0), seen(.{ 50, 40 }, 22, .{}, minute).leaves);
}

test "motes hang in the sun by day, the gusts blow streams of them; none at night or in rain" {
    const t = std.testing;
    const day = seen(.{ 46, 30 }, 11, .{}, 1200);
    try t.expect(day.specks >= 20);
    // a stream sets off: several motes in one tick
    const gusty = seen(.{ 46, 30 }, 11, .{ .kind = .windy, .strength = 1 }, 1200);
    try t.expect(gusty.burst >= stream_len[0] and gusty.specks > day.specks);
    try t.expectEqual(@as(usize, 0), seen(.{ 46, 30 }, 22, .{}, 1200).specks);
    const rain = seen(.{ 46, 30 }, 11, .{ .kind = .rain, .strength = 1 }, 1200);
    try t.expectEqual(@as(usize, 0), rain.specks + rain.fluff);
}

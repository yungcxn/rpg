//! what the air carries near the player: leaves, seed fluff and motes, picked each tick

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_fx_particle = @import("../fx/particle.zig");
const weather = @import("weather.zig");
const engine_particle = @import("engine:particle.zig");
const layout = @import("engine:shader/layout.zig");
const wind = @import("engine:shader/wind.zig");
const vecmath = @import("engine:vecmath.zig");
const particle_kind = @import("../fx/particle/kind.zig");
const world_ground = @import("ground.zig");
const world_grid = @import("grid.zig");

// the air leaves this much of the pool to what steps and hits throw
const room = game_fx_particle.max - 64;
// half the view around the player, and a crown's width more for leaves drifting in
const view_half = [2]f32{ 160, 90 };
const crown_reach = [2]f32{ 192, 140 };
// a crown tips a px further each time its top leans a px more (engine:shader/wind.zig lean:
// 1 px in a gust, 2 in a strong one); each tip sheds `shed_most` leaves at most per unit of
// the wind's strength, at most `max_leaves` around
const shed_most = 4.0;
const max_leaves = 24;
const shed_least = 0.5;
const lean_gust_px = 1;
const lean_strong_px = 2;
// a leaf drifts at this share of the wind there, and sways sideways up to `leaf_sway`
const leaf_wind_share = 0.5;
const leaf_sway = 0.05;
// a crown's middle from its top left: the trunk's column, the trunk's foot row
const crown_middle = [2]f32{ layout.tile_px, 3 * layout.tile_px };
// late summer going on autumn: lime and sand the most
const leaf_kinds = [_]particle_kind.Id{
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
const prop_px = 2 * layout.tile_px;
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
const fog_dense = 0.5;
const open_tiles = 2;
// at each change of the wind, `stream_spots` spots in the view (more in a windy spell);
// where the wind there just picked up to `stream_speed` px a tick (a gust leaning the
// grass west) a stream of motes sets off along it, a seed at its head now and then
const stream_spots = 1.0;
const windy_spots = 3.0;
const stream_speed = 0.35;
const stream_len = [2]u32{ 5, 9 };
const stream_wave_rate = 0.8;
const stream_wave_px = 1.5;
const stream_rise = 0.3;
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

// trees: the crown tops; meadows: the spots seed fluff rises from (the fireflies' by night)
pub const Land = struct {
    trees: []const [2]f32,
    solid: *const world_grid.Tiles.Solid,
    near: *const [world_grid.w * world_grid.h]world_ground.Near,
    meadows: []const [2]f32,
};

pub fn spawn(pool: *game_fx_particle.Pool, land: Land, now: Now) Crowns {
    const strength = now.weather.gusts();
    const heard = crowns(pool, land, now, strength);
    if (pool.n >= room) return heard;
    const wet = now.weather.rain() > 0;
    const day = now.hour >= sun_hours[0] and now.hour < sun_hours[1];
    if (wet or !day) return heard;
    fluff(pool, land, now, strength);
    specks(pool, land, now, strength);
    if (now.tick % wind.wind_ticks == 0) streams(pool, land, now, strength);
    return heard;
}

fn leans_further(tick: u32, at: [2]f32, strength: f32) bool {
    if (tick < wind.wind_ticks) return false;
    const before_wind =
        wind.blow(tick - wind.wind_ticks, at[0], at[1], strength);
    const before = wind.lean(before_wind, lean_gust_px, lean_strong_px);
    const now_wind = wind.blow(tick, at[0], at[1], strength);
    return @abs(wind.lean(now_wind, lean_gust_px, lean_strong_px)) > @abs(before);
}

fn picks_up(tick: u32, at: [2]f32, strength: f32) bool {
    if (tick < wind.wind_ticks) return false;
    const before =
        @abs(engine_particle.wind_speed_at(tick - wind.wind_ticks, at, strength));
    const after = @abs(engine_particle.wind_speed_at(tick, at, strength));
    return before < stream_speed and after >= stream_speed;
}

/// the trees (by y, the bake's bottom order) whose y may lie between `top` and `bottom`: a px
/// more each side, so a caller's own test decides the edges
pub fn trees_between(trees: []const [2]f32, top: f32, bottom: f32) []const [2]f32 {
    const after = trees[std.sort.partitionPoint([2]f32, trees, top - 1, above)..];
    return after[0..std.sort.partitionPoint([2]f32, after, bottom + 1, above)];
}

fn above(y: f32, spot: [2]f32) bool {
    return spot[1] < y;
}

fn close_by(a: [2]f32, b: [2]f32, box: [2]f32) bool {
    return @abs(a[0] - b[0]) < box[0] and @abs(a[1] - b[1]) < box[1];
}

const map =
    [2]f32{ world_grid.w * layout.tile_px, world_grid.h * layout.tile_px };

fn crown_leaf(kind: particle_kind.Id) bool {
    return switch (kind) {
        .leaf_lime, .leaf_sand, .leaf_orange, .leaf_rust => true,
        else => false,
    };
}

// the crowns in reach: heard every tick; on a change of the wind the ones it tips, which
// shed leaves while the pool has room for them
fn crowns(
    pool: *game_fx_particle.Pool,
    land: Land,
    now: Now,
    strength: f32,
) Crowns {
    var heard: Crowns = .{};
    const wind_changed = now.tick % wind.wind_ticks == 0;
    var sheds = wind_changed and pool.n < room;
    if (sheds) {
        var leaves: usize = 0;
        for (pool.kind[0..pool.n]) |kind| leaves += @intFromBool(crown_leaf(kind));
        sheds = leaves < max_leaves;
    }
    const walk: Walk = .{
        .now = now,
        .strength = strength,
        .wind_changed = wind_changed,
        .sheds = sheds,
    };
    const middle_y = now.at[1] - crown_middle[1];
    const reach_y = crown_reach[1];
    const near_trees = trees_between(land.trees, middle_y - reach_y, middle_y + reach_y);
    for (near_trees) |top_left| crown(pool, &heard, &walk, top_left, lone);

    const listener = now.at;
    const band: f32 = world_grid.forest_band * layout.tile_px;
    var rim_x = @floor((listener[0] - crown_reach[0]) / rim_step) * rim_step;
    while (rim_x < listener[0] + crown_reach[0]) : (rim_x += rim_step) {
        if (rim_x < band or rim_x + prop_px > map[0] - band) continue;
        crown(pool, &heard, &walk, .{ rim_x, 0 }, north_rim);
    }
    var rim_y = @floor((listener[1] - crown_reach[1]) / rim_step) * rim_step;
    while (rim_y < listener[1] + crown_reach[1]) : (rim_y += rim_step) {
        if (rim_y < 0 or rim_y >= map[1] - band) continue;
        crown(pool, &heard, &walk, .{ band - prop_px, rim_y }, west_rim);
        crown(pool, &heard, &walk, .{ map[0] - band, rim_y }, east_rim);
    }
    if (heard.around > 0) heard.side /= heard.around;
    return heard;
}

// one walk over the crowns: whether the wind just changed and whether leaves may fall
const Walk = struct { now: Now, strength: f32, wind_changed: bool, sheds: bool };

fn crown(
    pool: *game_fx_particle.Pool,
    heard: *Crowns,
    walk: *const Walk,
    top_left: [2]f32,
    shape: Crown,
) void {
    const middle = [2]f32{ top_left[0] + crown_middle[0], top_left[1] + crown_middle[1] };
    if (!close_by(middle, walk.now.at, crown_reach)) return;

    const offset = [2]f32{ middle[0] - walk.now.at[0], middle[1] - walk.now.at[1] };
    const distance = vecmath.len(offset);
    const away = std.math.clamp(1 - distance / heard_px, 0, 1);
    const near = away * away;
    heard.around += near;
    heard.side += near * std.math.clamp(offset[0] / side_px, -1, 1);

    const top = [2]f32{ top_left[0] + crown_middle[0], top_left[1] };
    if (!walk.wind_changed or !leans_further(walk.now.tick, top, walk.strength)) return;
    heard.tipped += near;
    if (walk.sheds) shed(pool, walk.now, walk.strength, top_left, shape);
}

fn shed(
    pool: *game_fx_particle.Pool,
    now: Now,
    strength: f32,
    top_left: [2]f32,
    shape: Crown,
) void {
    const count: u32 = @intFromFloat(pool.range(shed_least, shed_most * strength));
    for (0..count) |_| {
        const dx = pool.range(shape.x[0], shape.x[1]);
        const dy = pool.range(shape.foot[0], shape.foot[1]);
        const at = [2]f32{ top_left[0] + dx, top_left[1] + dy };
        const z = at[1] - top_left[1] - pool.range(start_y[0], start_y[1]);
        const kind = leaf_kinds[pool.rand() % leaf_kinds.len];
        const drift = engine_particle.wind_speed_at(now.tick, at, strength) * leaf_wind_share;
        pool.emit(kind, fixed.from_floats(at), z, .{ drift, pool.range(-leaf_sway, leaf_sway), 0 });
    }
}

fn open(land: Land, at: [2]f32) bool {
    const off_map = at[0] < 0 or at[1] < 0 or at[0] >= map[0] or at[1] >= map[1];
    if (off_map) return false;
    const tile_x: usize = @intFromFloat(at[0] / layout.tile_px);
    const tile_y: usize = @intFromFloat(at[1] / layout.tile_px);
    const index = tile_y * world_grid.w + tile_x;
    return !land.solid.isSet(index) and
        land.near[index][@backingInt(world_ground.Place.forest)] >= open_tiles;
}

fn in_view(pool: *game_fx_particle.Pool, center: [2]f32, half: [2]f32) [2]f32 {
    const dx = pool.range(-half[0], half[0]);
    return .{ center[0] + dx, center[1] + pool.range(-half[1], half[1]) };
}

fn fluff(
    pool: *game_fx_particle.Pool,
    land: Land,
    now: Now,
    strength: f32,
) void {
    const meadow = for (land.meadows) |spot| {
        if (close_by(spot, now.at, meadow_reach)) break true;
    } else false;
    if (!meadow or pool.count(.fluff) >= max_fluff or !pool.chance(fluff_every)) return;
    const at = in_view(pool, now.at, fluff_box);
    const blown = engine_particle.wind_speed_at(now.tick, at, strength);
    const drift = [3]f32{ blown, pool.range(-0.03, 0.03), 0 };
    const spot = fixed.from_floats(at);
    pool.emit(.fluff, spot, pool.range(5, 14), .{ drift[0], drift[1], pool.range(-0.02, 0.02) });
}

fn specks(
    pool: *game_fx_particle.Pool,
    land: Land,
    now: Now,
    strength: f32,
) void {
    const every: u32 = if (now.weather.of(.fog) > fog_dense) 2 * speck_every else speck_every;
    if (!pool.chance(every) or pool.count(.speck) >= max_specks) return;
    const at = in_view(pool, now.at, view_half);
    if (!open(land, at)) return;
    const drift = engine_particle.wind_speed_at(now.tick, at, strength);
    const height = pool.range(4, 16);
    const spot = fixed.from_floats(at);
    pool.emit(.speck, spot, height, .{ drift, pool.range(-0.02, 0.02), pool.range(-0.01, 0.015) });
}

fn streams(
    pool: *game_fx_particle.Pool,
    land: Land,
    now: Now,
    strength: f32,
) void {
    const spots: usize = @intFromFloat(stream_spots + windy_spots * now.weather.of(.windy));
    for (0..spots) |_| {
        const head = in_view(pool, now.at, view_half);
        if (!open(land, head) or !picks_up(now.tick, head, strength)) continue;
        if (pool.count(.speck) >= max_blown) return;
        const drift = engine_particle.wind_speed_at(now.tick, head, strength);
        const back: f32 = if (drift < 0) 1 else -1;
        const length = stream_len[0] + pool.rand() % (stream_len[1] - stream_len[0] + 1);
        const height = pool.range(4, 12);
        var mote_x = head[0];
        for (0..length) |index| {
            const float_index: f32 = @floatFromInt(index);
            const wave = @sin(float_index * stream_wave_rate) * stream_wave_px;
            const at = [2]f32{ mote_x, head[1] + wave + pool.range(-1, 1) };
            const speed = drift * pool.range(0.85, 1.15);
            const z = height + float_index * stream_rise;
            const spot = fixed.from_floats(at);
            const velocity = .{ speed, pool.range(-0.02, 0.02), pool.range(-0.01, 0.01) };
            pool.emit(.speck, spot, z, velocity);
            mote_x += back * pool.range(2, 4);
        }
        if (pool.chance(2) and pool.count(.fluff) < max_fluff) {
            pool.emit(.fluff, fixed.from_floats(head), height + 2, .{ drift, 0, 0 });
        }
    }
}

// burst: the most motes in one tick
const Seen = struct { leaves: usize = 0, specks: usize = 0, fluff: usize = 0, burst: usize = 0 };

fn seen(land: Land, tile: [2]f32, hour: f32, conditions: weather.State, ticks: u32) Seen {
    var pool: game_fx_particle.Pool = .{};
    var out: Seen = .{};
    const at =
        [2]f32{ tile[0] * layout.tile_px, tile[1] * layout.tile_px };
    for (0..ticks) |i| {
        const tick: u32 = @intCast(i);
        pool.seed(tick);
        _ = pool.stepped(conditions.gusts());
        const kept = pool.n;
        const now: Now = .{ .tick = tick, .at = at, .hour = hour, .weather = conditions };
        _ = spawn(&pool, land, now);
        var motes: usize = 0;
        for (pool.kind[kept..pool.n]) |kind| {
            out.leaves += @intFromBool(crown_leaf(kind));
            motes += @intFromBool(kind == .speck);
            out.fluff += @intFromBool(kind == .fluff);
        }
        out.specks += motes;
        out.burst = @max(out.burst, motes);
    }
    return out;
}

test "trees_between keeps every baked tree a full walk keeps (the bake's y order: test_overworld)" {
    const t = std.testing;
    const trees = @import("../overworld.zig").built.trees;
    var top: f32 = -layout.tile_px;
    while (top < map[1]) : (top += 7) {
        const bottom = top + 3 * layout.tile_px;
        const band = trees_between(trees, top, bottom);
        const first = (@intFromPtr(band.ptr) - @intFromPtr(trees.ptr)) / @sizeOf([2]f32);
        for (trees, 0..) |tree, i| {
            const inside = i >= first and i < first + band.len;
            if (tree[1] >= top and tree[1] <= bottom) try t.expect(inside);
            if (inside) try t.expect(tree[1] >= top - 1 and tree[1] <= bottom + 1);
        }
    }
}

test "crowns shed leaves as gusts tip them, more in a windy spell, none far from trees" {
    const land = @import("../overworld.zig").built.air_land();
    const t = std.testing;
    // a minute by the lone tree at tile 44, 22 (south east of its trunk); by the west forest;
    // out in the middle
    const minute = 3600;
    const calm = seen(land, .{ 46, 27 }, 22, .{}, minute);
    const windy = seen(land, .{ 46, 27 }, 22, .{ .kind = .windy, .strength = 1 }, minute);
    try t.expect(calm.leaves >= 3);
    try t.expect(windy.leaves > calm.leaves * 2);
    try t.expect(seen(land, .{ 6, 30 }, 22, .{}, minute).leaves >= 3);
    try t.expectEqual(@as(usize, 0), seen(land, .{ 50, 40 }, 22, .{}, minute).leaves);
}

test "motes hang in the sun by day, the gusts blow streams of them; none at night or in rain" {
    const land = @import("../overworld.zig").built.air_land();
    const t = std.testing;
    const day = seen(land, .{ 46, 30 }, 11, .{}, 1200);
    try t.expect(day.specks >= 20);
    // a stream sets off: several motes in one tick
    const gusty = seen(land, .{ 46, 30 }, 11, .{ .kind = .windy, .strength = 1 }, 1200);
    try t.expect(gusty.burst >= stream_len[0] and gusty.specks > day.specks);
    try t.expectEqual(@as(usize, 0), seen(land, .{ 46, 30 }, 22, .{}, 1200).specks);
    const rain = seen(land, .{ 46, 30 }, 11, .{ .kind = .rain, .strength = 1 }, 1200);
    try t.expectEqual(@as(usize, 0), rain.specks + rain.fluff);
}

//! the black pond's air: an old fish's back and tail, the bulrushes at the bridge

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const game_fx_particle = @import("../../../fx/particle.zig");
const particle_kind = @import("../../../fx/particle/kind.zig");
const place_pond = @import("../../../world/ambience/place/pond.zig");

/// the bulrushes and the drops of a blow on every way
pub const max_sprites = clumps.len + place_pond.tracks.len * drops.len;
/// a way: its mud, two strokes of its wake, its back, its tail with the foam and the sheet
pub const max_ground = place_pond.tracks.len * (place_pond.mud_at.len + 2 + 1 + 3);

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    if (!place_pond.is_near(.{ cam[0] + view[0] / 2, cam[1] + view[1] / 2 })) return;
    for (clumps, 0..) |at, i| if (sees(at, cam, view)) add_clump(sorted, at, i);
    add_old_one(sorted, game.tick, game.hour(), cam, view);
}

fn sees(at: [2]f32, cam: [2]f32, view: [2]f32) bool {
    return cull.near(at[0], at[1], 40, cam, view);
}

// the drawn cells, tiles on the sheet; a wide one is two tiles, its head left
const old_one = struct {
    const under = wide(56);
    /// its roll: the spear alone, up shoulders first, three looks of the whole, down over them
    const back = [12]u32{
        wide(58),       wide(60),       wide(62),       wide(64),
        broken(78, 62), broken(58, 62), broken(60, 62), broken(62, 62),
        broken(64, 62), broken(66, 62), broken(80, 62), broken(82, 62),
    };
    const wake = [2]u32{ wide(66), wide(68) };
    const mud = [3]u32{ broken(72, 59), broken(73, 59), broken(74, 59) };
    /// out of the water, open, high, leaning, two looks of the fall, flat
    const tail = [7]u32{
        broken(61, 61), broken(62, 61), broken(63, 61), broken(64, 61),
        broken(86, 62), broken(87, 62), broken(65, 61),
    };
    const sheet = broken(75, 59);
    const foam = [2]u32{ broken(76, 59), broken(77, 59) };
};
const bulrush = [2]u32{ cell.swaying(cell.at(59, 60)), cell.swaying(cell.at(60, 60)) };
/// the bulrushes' feet in the shallows, px
const clumps = [_][2]f32{
    .{ 2196, 5921 }, .{ 2211, 5917 }, .{ 2276, 6005 }, .{ 2290, 5998 },
    .{ 2304, 5989 }, .{ 2094, 5977 }, .{ 2392, 5941 }, .{ 2408, 5936 },
};
const reed_high = 28;

fn wide(tx: u8) u32 {
    return broken(tx, 59);
}

// broken water shines at night too, as the sparkles on it do
fn broken(tx: u8, ty: u8) u32 {
    return cell.glowing(cell.at(tx, ty));
}

/// a cell lying on the water, its middle at `at`
fn lie(sorted: *Sorted, bits: u32, tiles: u8, at: [2]f32, turned: bool) void {
    var one: layout.Cell = @bitCast(bits);
    one.flip = turned;
    const half: f32 = @floatFromInt(tiles * layout.tile_px / 2);
    const top = @floor(at[1] - layout.tile_px / 2);
    const flat = cell.sprite(@floor(at[0] - half), top, @bitCast(one), tiles, 1);
    sorted.add_ground(cell.flat(flat));
}

// ticks into a roll each look of the back begins at; the whole of it breathes between
const under_at = 52;
const rises_at = [_]u32{ 82, 104, 117, 131, 146 };
const whole_at = 162;
const over_at = [_]u32{ 306, 322, 338, 353 };
const under_again_at = 366;
const gone_at = 392;
const breath_ticks = 23;
const breaths = [_]usize{ 5, 6, 7, 6 };
const bubble_ticks = 27;
const wake_from = 117;
const wake_every = 34;
const wake_ticks = 62;

fn add_old_one(sorted: *Sorted, tick: u32, hour: f32, cam: [2]f32, view: [2]f32) void {
    for (place_pond.tracks, 0..) |track, i| {
        const into = place_pond.roll(i, tick) orelse continue;
        const far_end = [2]f32{ track.at[0] + track.go, track.at[1] };
        if (!sees(track.at, cam, view) and !sees(far_end, cam, view)) continue;
        const turned = track.go > 0;
        const at = [2]f32{ track.at[0] + track.go * place_pond.swum(into), track.at[1] };
        for (place_pond.mud_at, [_][2]f32{ .{ -4, 3 }, .{ 6, -1 }, .{ 0, 5 } }) |when, off| {
            if (into < when or into >= when + bubble_ticks) continue;
            const look: usize = switch (into - when) {
                0...9 => 0,
                10...20 => 1,
                else => 2,
            };
            const up = [2]f32{ track.at[0] + off[0], track.at[1] + off[1] };
            lie(sorted, old_one.mud[look], 1, up, false);
        }
        add_wake(sorted, track, into, turned);
        if (body(into)) |bits| lie(sorted, bits, 2, at, turned);
    }
    for (place_pond.tracks, 0..) |track, i| {
        const into = place_pond.slap(i, tick, hour) orelse continue;
        const at = place_pond.tail_of(track);
        if (sees(at, cam, view)) add_tail(sorted, at, into);
    }
}

fn body(into: u32) ?u32 {
    if (into < under_at or into >= gone_at) return null;
    if (into < rises_at[0] or into >= under_again_at) return old_one.under;
    if (into >= whole_at and into < over_at[0]) {
        return old_one.back[breaths[(into - whole_at) / breath_ticks % breaths.len]];
    }
    var look: usize = 0;
    for (rises_at[1..]) |when| look += @intFromBool(into >= when);
    if (into >= over_at[0]) look = breaths[2];
    for (over_at) |when| look += @intFromBool(into >= when);
    return old_one.back[look];
}

const foam_at = [2]u32{ 54, 84 };
const sheet_ticks = 10;
const drop_falls = 0.085;
/// px a tick a drop leaves the blow with: aside, up
const drops = [_][2]f32{
    .{ -0.62, 1.5 }, .{ -0.38, 1.95 }, .{ -0.2, 1.3 }, .{ 0.1, 2.2 },
    .{ 0.3, 1.6 },   .{ 0.5, 1.85 },   .{ 0.72, 1.2 }, .{ -0.8, 0.95 },
};

// up it comes, it stands, tips over ever faster and lies flat; the water it threw falls back
fn add_tail(sorted: *Sorted, at: [2]f32, into: u32) void {
    const strikes = place_pond.strikes_at;
    const up = [2]f32{ at[0], at[1] - 6 };
    const look: ?usize = switch (into) {
        0...6 => 0,
        7...13 => 1,
        14...27 => 2,
        28...36 => 3,
        37...41 => 4,
        42...strikes - 1 => 5,
        strikes...strikes + 7 => 6,
        else => null,
    };
    if (into >= foam_at[0]) {
        lie(sorted, old_one.foam[@intFromBool(into >= foam_at[1])], 1, up, false);
    }
    if (look) |tail| lie(sorted, old_one.tail[tail], 1, up, false);
    if (into < strikes) return;
    const since_blow = into - strikes;
    if (since_blow < sheet_ticks) lie(sorted, old_one.sheet, 1, .{ up[0], up[1] - 2 }, false);
    const age: f32 = @floatFromInt(since_blow);
    for (drops, 0..) |thrown, i| {
        const high = 4 + age * (thrown[1] - drop_falls * 0.5 * age);
        if (high <= 0) continue;
        const shape: particle_kind.Shape = if (i % 3 == 0) .wide else .dot;
        const bits = game_fx_particle.shape_cell(shape, if (i % 2 == 0) .snow else .sky, true);
        sorted.add_keyed(cell.flat(cell.sprite(
            @floor(at[0] + thrown[0] * age) - game_fx_particle.origin[0],
            @floor(at[1] - high) - game_fx_particle.origin[1],
            bits,
            1,
            1,
        )), at[1]);
    }
}

// the strokes it leaves stay where they were made, open and tear
fn add_wake(sorted: *Sorted, track: place_pond.Track, into: u32, turned: bool) void {
    var made: u32 = wake_from;
    while (made < place_pond.sinks_at + wake_every) : (made += wake_every) {
        if (into < made or into >= made + wake_ticks) continue;
        const tail: f32 = if (turned) -19 else 19;
        const at = [2]f32{ track.at[0] + track.go * place_pond.swum(made) + tail, track.at[1] + 3 };
        const torn = into - made >= wake_ticks / 2;
        lie(sorted, old_one.wake[@intFromBool(torn)], 2, at, turned);
    }
}

fn add_clump(sorted: *Sorted, at: [2]f32, which: usize) void {
    const plant = cell.sprite(at[0] - 8, at[1] - reed_high, bulrush[which % 2], 1, 2);
    sorted.add_keyed(cell.feet_up(plant, 4), at[1]);
}

test "air: the back is up between its hump and its hump, nothing before the mud" {
    const t = std.testing;
    try t.expectEqual(null, body(0));
    try t.expectEqual(old_one.under, body(under_at).?);
    try t.expectEqual(old_one.back[0], body(rises_at[0]).?);
    try t.expectEqual(old_one.back[4], body(whole_at - 1).?);
    try t.expectEqual(old_one.back[8], body(over_at[0]).?);
    try t.expectEqual(old_one.back[11], body(under_again_at - 1).?);
    try t.expectEqual(null, body(place_pond.roll_ticks - 1));
}

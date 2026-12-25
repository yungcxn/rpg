//! the sakura wood: its strands, the petals off them, and those his feet stir and press

const std = @import("std");
const quick = @import("engine:quick.zig");
const layout = @import("engine:shader/layout.zig");
const Rng = @import("engine:Rng.zig");
const cell = @import("engine:sheet/cell.zig");
const ease = @import("engine:ease.zig");
const wind = @import("engine:shader/wind.zig");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const place_sakura = @import("../../../world/ambience/place/sakura.zig");
const game_overworld = @import("../../../overworld.zig");
const world_grid = @import("../../../world/grid.zig");
const base_sheet = @import("../../../art/base/sheet.zig");
const land_pack = @import("../../../art/land/pack.zig");
const Trace = @import("../../../player/Trace.zig");
const particle_kind = @import("../../../fx/particle/kind.zig");
const AirMark = @import("AirMark.zig");
const curtain = @import("sakura/curtain.zig");

/// strands and all
pub const max_sprites = 208;

const petal_colors = [8]palette.Color{
    .pink, .snow, .peach, .pink, .snow, .pink, .peach, .snow,
};

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    const box = place_sakura.box;
    var mark = AirMark.over(sorted, cam, view, box, carried_most, max_sprites) orelse return;
    const strength = game.weather_now().gusts();
    mark.room -= curtain.add(&mark, game.tick, strength);
    stir(&mark, game, strength);
    fall(&mark, game.tick, strength);
}

// one petal at a time comes down on every such field of the ground, px; while a gust blows a few
// more are shaken loose, a chance every `gust_beat` ticks
const usual_field = [2]f32{ 56, 40 };
// px over the ground the strands shed it from, and so many more
const shed_from = 126;
const shed_more = 40;
// px a petal may be carried west on its way down
const carried_most = 120;
const gust_beat = 60;
const gust_beats = 8;
const gust_percent = 90;

fn fall(mark: *AirMark, tick: u32, strength: f32) void {
    const field = field_of(mark);
    const first = [2]i32{
        @intFromFloat(@floor((mark.cam[0] - 16) / field[0])),
        @intFromFloat(@floor((mark.cam[1] - 8) / field[1])),
    };
    const past = [2]i32{
        @intFromFloat(@floor((mark.cam[0] + mark.view[0] + carried_most) / field[0]) + 1),
        @intFromFloat(@floor((mark.cam[1] + mark.view[1] + shed_from + shed_more) / field[1]) + 1),
    };
    var row = first[1];
    while (row < past[1]) : (row += 1) {
        var column = first[0];
        while (column < past[0]) : (column += 1) {
            shed(mark, tick, .{ column, row }, strength);
        }
    }
}

// as many petals in a wide view as in the usual one
fn field_of(mark: *const AirMark) [2]f32 {
    const wide = @max(1, mark.view[0] / curtain.usual_width);
    return .{ @round(usual_field[0] * wide), @round(usual_field[1] * wide) };
}

fn shed(mark: *AirMark, tick: u32, at: [2]i32, strength: f32) void {
    const own = Rng.hash(@as(u32, @bitCast(at[0])) *% 0x10001 +% @as(u32, @bitCast(at[1])), 520);
    const period = 540 + own % 220;
    const local = quick.split(tick +% quick.split(own >> 8, period).rest, period);
    if (Petal.of(mark, at, Rng.hash(local.times, own), local.rest)) |petal| {
        petal.blown(tick, strength).draw(mark);
    }
    const beat = tick +% own % gust_beat;
    for (0..gust_beats) |i| {
        const back: u32 = @intCast(i);
        const age = back * gust_beat + beat % gust_beat;
        const bits = Rng.hash(beat / gust_beat -% back, own ^ 1);
        if (Rng.hash(bits, 521) % 100 >= gust_percent or age > tick) continue;
        const petal = Petal.of(mark, at, bits, age) orelse continue;
        const from = petal.ground;
        const blow = @abs(wind.sheltered_blow(tick - age, from[0], from[1], strength));
        if (blow < place_sakura.gust_from * strength) continue;
        petal.blown(tick, strength).draw(mark);
    }
}

// px a tick a petal sinks once it hangs in the air, and the ticks it takes to get there
const sinks = 0.4;
const loosens = 26.0;
// px a tick it is carried by a wind of 1
const carried = 0.8;
const lies = 120;
const shrinks = 24;
const drift_step = 24;

const Petal = struct {
    // where it lies in the end but for the wind, and how high it started
    ground: [2]f32,
    high: f32,
    age: u32,
    phase: f32,
    color: palette.Color,
    drift: f32 = 0,

    // the one of a field, null: out of the view or no ground to fall on
    fn of(mark: *const AirMark, at: [2]i32, bits: u32, age: u32) ?Petal {
        const field = field_of(mark);
        const petal: Petal = .{
            .ground = .{
                (@as(f32, @floatFromInt(at[0])) + unit(bits)) * field[0],
                (@as(f32, @floatFromInt(at[1])) + unit(bits >> 8)) * field[1],
            },
            .high = @floatFromInt(shed_from + (bits >> 16) % shed_more),
            .age = age,
            .phase = unit(bits >> 24) * std.math.tau,
            .color = petal_colors[bits >> 13 & 7],
        };
        const y = petal.ground[1] - @max(0, petal.up()) - mark.cam[1];
        const is_seen = y > -4 and y < mark.view[1] + 4;
        return if (is_seen and falls_on(petal.ground)) petal else null;
    }

    fn blown(petal: Petal, tick: u32, strength: f32) Petal {
        var out = petal;
        out.drift = drift_of(tick -| petal.age, petal.age, petal.high, petal.ground, strength);
        return out;
    }

    fn up(petal: Petal) f32 {
        const t: f32 = @floatFromInt(petal.age);
        return petal.high - sinks * t * t / (t + loosens);
    }

    fn draw(petal: Petal, mark: *AirMark) void {
        const t: f32 = @floatFromInt(petal.age);
        const lands = lands_at(petal.high);
        const settled = t - lands;
        if (settled > lies) return;
        const turn = petal.phase + @min(t, lands) * 0.055;
        const at = [2]f32{ petal.ground[0] + 5 * quick.sin(turn) + petal.drift, petal.ground[1] };
        const flip = petal.phase > std.math.pi;
        if (settled > 0) return lie(mark, petal.color, flip, at, lies - settled);
        const swing = quick.cos(turn);
        mark.put(.{
            .shape = turned(@abs(swing), 0.5, 0.9),
            .color = petal.color,
            .flip = swing > 0,
        }, at, @max(0, petal.up()));
    }
};

// a petal on its way shows its face, tilts past `tilts` and its edge past `on_edge`
fn turned(turn: f32, tilts: f32, on_edge: f32) particle_kind.Shape {
    if (turn > on_edge) return .edge;
    return if (turn > tilts) .tilt else .leaf;
}

fn less_of_it(is_wide: bool) particle_kind.Shape {
    return if (is_wide) .wide else .dot;
}

// on the ground, for `left` ticks more: whole, then a px of it, then gone among the others
fn lie(mark: *AirMark, color: palette.Color, flip: bool, at: [2]f32, left: f32) void {
    mark.put(.{
        .shape = if (left >= 2 * shrinks) .leaf else less_of_it(left >= shrinks),
        .color = color,
        .flip = flip,
    }, at, 0);
}

fn lands_at(high: f32) f32 {
    // sinks t t / (t + loosens) = high
    const half = high / (2 * sinks);
    return half + @sqrt(half * half + 2 * half * loosens);
}

// the wind's way with it from the strand to the ground, summed in steps
fn drift_of(start: u32, age: u32, high: f32, at: [2]f32, strength: f32) f32 {
    const longest: u32 = @min(age, @as(u32, @intFromFloat(lands_at(high))));
    var way: f32 = 0;
    var t: u32 = 0;
    while (t < longest) : (t += drift_step) {
        const ticks: f32 = @floatFromInt(@min(drift_step, longest - t));
        way += wind.sheltered_blow(start + t, at[0], at[1], strength) * ticks * carried;
    }
    // light as it is, it comes down before a long wind has it out of the wood
    return -carried_most * (1 - quick.exp(way / carried_most));
}

fn unit(bits: u32) f32 {
    return @as(f32, @floatFromInt(bits & 0xff)) / 256;
}

fn falls_on(ground: [2]f32) bool {
    if (!place_sakura.box.holds(ground)) return false;
    const x: i32 = @intFromFloat(ground[0] / layout.tile_px);
    const y: i32 = @intFromFloat(ground[1] / layout.tile_px);
    return !game_overworld.grids.is_solid(x, y);
}

// a foot comes down on a drift, whole
fn on_drift(at: [2]f32) bool {
    const half_sole = 3;
    return pressed(.{ at[0] - half_sole, at[1] }) != null and
        pressed(.{ at[0] + half_sole, at[1] }) != null;
}

// a drift's px one tone darker, null: none lies there
fn pressed(at: [2]f32) ?palette.Color {
    const x: u32 = @intFromFloat(at[0] / layout.tile_px);
    const y: u32 = @intFromFloat(at[1] / layout.tile_px);
    const column: u32 = @intFromFloat(@mod(at[0], layout.tile_px));
    const row: u32 = @intFromFloat(@mod(at[1], layout.tile_px));
    const first = (y * world_grid.w + x) * 2;
    var tone: ?palette.Color = null;
    for (game_overworld.grids.texels()[first..][0..2]) |held| {
        const tile: layout.Cell = @bitCast(held);
        const top = (layout.second_page_row + @as(u32, tile.ty)) * layout.tile_px;
        const left = @as(u32, tile.tx) * layout.tile_px;
        if (held == cell.empty or base_sheet.pixel(left + column, top + row) == 0) continue;
        for (1..16) |i| {
            const corners: u4 = @intCast(i);
            if (held == land_pack.ground(.heaps, x, y, corners)) tone = .purple;
            if (held == land_pack.ground(.heaps_deep, x, y, corners)) tone = .pink;
        }
    }
    return tone;
}

// petals lie on this ground: his foot sends up the ones it comes down on, they stay at its place;
// in a drift it leaves its print too, until the next petals close it
const stirred_in_drift = 6;
const stirred_on_grass = 3;
const settled_for = 40;
const print_closes = 120;

fn stir(mark: *AirMark, game: *const Game, strength: f32) void {
    for (game.trace.print) |print| {
        const age = game.tick -% print.tick;
        if (age > print_closes or !place_sakura.box.holds(print.at)) continue;
        const is_deep = on_drift(print.at);
        if (is_deep) press(mark, print, age);
        const blow = wind.sheltered_blow(print.tick, print.at[0], print.at[1], strength);
        for (0..if (is_deep) stirred_in_drift else stirred_on_grass) |i| {
            stirred(mark, print, @floatFromInt(age), Rng.hash(print.tick, @intCast(560 + i)), blow);
        }
    }
}

// the sole he pressed into the petals: ball and heel, the heel to the side of its foot; the next
// petals close it from the heel on
fn press(mark: *AirMark, print: Trace.Print, age: u32) void {
    const right = @as(f32, @floatFromInt(print.foot));
    const beside = 4 * right - 2;
    const off: [2]f32, const heel: [2]f32 = switch (print.dir) {
        .left => .{ .{ 0, beside }, .{ 4, 1 - right } },
        .right => .{ .{ 0, beside }, .{ -3, 1 - right } },
        .up => .{ .{ beside, 0 }, .{ 1 - right, 4 } },
        .down => .{ .{ beside, 0 }, .{ 1 - right, -3 } },
    };
    const ball = [2]f32{ @round(print.at[0] + off[0]) - 2, @round(print.at[1] + off[1]) - 2 };
    // he and the petals of his step are over it
    const key = print.at[1] - 4;
    if (age >= print_closes - 20) return sink(mark, .wide, .{ ball[0], ball[1] + 1 }, key);
    sink(mark, .blob, .{ ball[0] + 1, ball[1] }, key);
    sink(mark, .wide, .{ ball[0], ball[1] + 1 }, key);
    if (age >= print_closes - 40) return;
    sink(mark, .wide, .{ ball[0] + 1, ball[1] + 2 }, key);
    sink(mark, .blob, .{ ball[0] + heel[0], ball[1] + heel[1] }, key);
}

fn sink(mark: *AirMark, shape: particle_kind.Shape, at: [2]f32, key: f32) void {
    const tone = pressed(at) orelse return;
    mark.put_keyed(.{ .shape = shape, .color = tone }, at, key);
}

// off the foot fast, then it hangs in the air, comes down and lies
fn stirred(mark: *AirMark, print: Trace.Print, age: f32, bits: u32, blow: f32) void {
    const air = 34 + unit(bits) * 34;
    const share = @min(1, age / air);
    const way = unit(bits >> 8) * std.math.tau;
    const out = ease.out(.cubic, share);
    const flown = 3 + (5 + unit(bits >> 16) * 8) * out;
    const swung = 2.5 * quick.sin(age * 0.13 + way) * (1 - share) * out;
    const at = [2]f32{
        print.at[0] + quick.cos(way) * flown + blow * air * 0.16 * share + swung,
        print.at[1] + quick.sin(way) * flown * 0.5,
    };
    // pink and peach are lost over a drift
    const color: palette.Color = if (bits >> 20 & 3 == 0) .peach else .snow;
    const flip = bits >> 28 & 1 == 0;
    if (share == 1) {
        const left = settled_for - (age - air);
        return if (left > 0) lie(mark, color, flip, at, left);
    }
    const rises = 0.3;
    const up = (9 + unit(bits >> 22) * 10) * if (share < rises)
        ease.out(.cubic, share / rises)
    else
        1 - ease.smoothstep((share - rises) / (1 - rises));
    const turn = quick.cos(age * 0.16 + way);
    mark.put(.{
        .shape = turned(-turn, -0.5, 0.5),
        .color = color,
        .flip = flip,
    }, at, up);
}

test "a petal starts at its height, lands, lies a while and is gone" {
    const high = 80;
    const lands = lands_at(high);
    try std.testing.expectApproxEqAbs(high, sinks * lands * lands / (lands + loosens), 0.01);
    var petal: Petal = .{ .ground = .{ 0, 0 }, .high = high, .age = 0, .phase = 0, .color = .snow };
    try std.testing.expectEqual(high, petal.up());
    petal.age = @intFromFloat(lands + 1);
    try std.testing.expect(petal.up() < 0.4);
}

test "a view has room for all strands and petals wherever he walks in the wood" {
    const views = [_][2]f32{ .{ 320, 180 }, .{ 420, 240 } };
    const rows = [_]f32{ 459, 466, 474, 487, 499, 511, 524 };
    var game = Game.init();
    game.weather_forced = .{};
    for (views) |view| for (rows, 0..) |row, i| {
        game.tick = 7000 + @as(u32, @intCast(i)) * 900;
        for (0..60) |k| {
            const step: f32 = @floatFromInt(k);
            const him = [2]f32{ (720 + step * 2.9) * layout.tile_px, row * layout.tile_px };
            game.tick += 8;
            if (k % 2 == 0) game.trace.tread(.{ .tick = game.tick, .at = him });
            var buffers: Sorted.Buffers(max_sprites, 1) = .{};
            var sorted = buffers.sorted();
            const cam = [2]f32{ him[0] - view[0] / 2, him[1] - view[1] / 2 };
            add(&sorted, &game, cam, view);
            try std.testing.expect(sorted.n > 0 and sorted.n < max_sprites);
        }
    };
}

test {
    _ = curtain;
}

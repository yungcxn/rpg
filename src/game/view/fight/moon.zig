//! the Moon Sword's tides as drawn: the smear, streaks over the grass, banks foes stand in

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const base_run = @import("../../art/base/run.zig");
const BladeBeat = @import("../../art/weapon/BladeBeat.zig");
const Cutout = @import("../../art/weapon/Cutout.zig");
const comb = @import("../../art/weapon/moon/comb.zig");
const moon_smear = @import("../../art/weapon/moon/smear.zig");
const surf = @import("../../art/weapon/moon/surf.zig");
const Tide = @import("../../art/weapon/moon/Tide.zig");
const wash = @import("../../art/weapon/moon/wash.zig");
const Water = @import("../../art/weapon/moon/Water.zig");
const Moon = @import("../../system/weapon/Moon.zig");
const FightSeen = @import("Seen.zig");
const GrassPen = @import("GrassPen.zig");
const Layer = @import("Layer.zig");

/// every tide and smear at once, the test below finds the worst
pub const max_sprites = 9000;

const film_ticks = BladeBeat.film_ticks;
const farthest = 190;
// under whoever stands on it
const flat_key = -20;
// px of ground a band of the bank stands on: who wades in it stands between two
const band_px = 4;

pub fn hand(_: *Sorted, _: FightSeen, _: layout.Sprite, _: f32) bool {
    return false;
}

pub fn add(sorted: *Sorted, seen: FightSeen) void {
    const moon = &seen.runs.moon;
    for (&moon.swept.items) |*swept| if (swept.live()) return drawn(sorted, seen);
    for (&moon.flows.items) |*flow| if (flow.live()) return drawn(sorted, seen);
}

// apart: its canvas and layers are on the stack only while there is a tide
noinline fn drawn(sorted: *Sorted, seen: FightSeen) void {
    const moon = &seen.runs.moon;
    var layer: Layer = undefined;
    for (&moon.flows.items) |*flow| {
        if (!flow.live() or !flow.begun() or !near(seen, flow.at)) continue;
        const tide = flow.tide();
        on_ground(sorted, &layer, seen, flow, &tide);
        bank(sorted, &layer, seen, flow, &tide);
    }
    for (&moon.swept.items) |*swept| {
        if (swept.live() and near(seen, swept.at)) smeared(sorted, &layer, seen, swept);
    }
}

fn near(seen: FightSeen, at: [2]f32) bool {
    for (at, seen.cam, seen.view) |place, corner, size| {
        if (place < corner - farthest or place > corner + size + farthest) return false;
    }
    return true;
}

fn middle_of(flow: *const Moon.Flow) [2]f64 {
    // from the side its middle lies a little nearer the eye than his feet
    const nearer: f64 = if (flow.dir == .right or flow.dir == .left) 2 else 0;
    return .{ @round(flow.at[0]), @round(flow.at[1]) + nearer };
}

fn on_ground(
    sorted: *Sorted,
    layer: *Layer,
    seen: FightSeen,
    flow: *const Moon.Flow,
    tide: *const Tide,
) void {
    const at = middle_of(flow);
    const frame: f64 = @floatFromInt(flow.age / film_ticks);
    layer.begin(seen.cam);
    const grass: GrassPen = .{ .pen = layer.lit_pen() };
    if (frame >= tide.frames) comb.strokes(grass, at, tide, frame - tide.frames);
    if (flow.kind == .heavy or flow.kind == .charged) {
        const point: Water.Point = .of(flow.dir, 24, 0, 0);
        const spot = [2]f64{ at[0] + point.x, at[1] + 2 + point.y };
        comb.split(grass, spot, flow.level, frame, @intFromFloat(@abs(at[0])));
    }
    comb.streaks(layer.pen(), at, tide, frame);
    // up the screen it lies behind all that stands before it
    const back = if (flow.dir == .up) @max(tide.from, tide.to) * Water.share_seen else 0;
    layer.put(sorted, @floatCast(at[1] + flat_key - back));
}

fn bank(
    sorted: *Sorted,
    layer: *Layer,
    seen: FightSeen,
    flow: *const Moon.Flow,
    tide: *const Tide,
) void {
    const frame: f64 = @floatFromInt(flow.age / film_ticks + 1);
    const phase = tide.phase(frame);
    if (phase >= 3) return;
    const at = middle_of(flow);
    const head = tide.reaches(frame);
    var water: Water = undefined;
    const point: Water.Point = .of(flow.dir, head, 0, 0);
    const middle = [2]f64{ @round(at[0] + point.x), @round(at[1] + point.y) };
    const low = tide.falls == 0;
    if (low) {
        water.begin();
        wash.draw(&water, sheet_of(tide, phase, frame, tide.half, tide.high, tide.sheet));
        return in_bands(sorted, layer, seen, &water, middle);
    }
    // it drags a sheet behind it, and that is what is left of it: foam that runs on and tears
    const fallen = @max(0, frame - (tide.frames - tide.falls)) / tide.falls;
    const half = tide.half + @round(2 * @min(1, fallen));
    const long = tide.sheet + tide.high * (0.5 + 0.7 * @min(1, fallen));
    const dragged: Water.Point = .of(flow.dir, head - 6 + 12 * @min(1.3, fallen), 0, 0);
    water.begin();
    wash.draw(&water, sheet_of(tide, phase, frame, half, 0, long));
    layer.begin(seen.cam);
    stamp(layer.pen(), &water, .{ @round(at[0] + dragged.x), @round(at[1] + dragged.y) });
    const back = if (flow.dir == .up) @max(tide.from, tide.to) * Water.share_seen else 0;
    layer.put(sorted, @floatCast(at[1] + flat_key + 0.5 - back));
    if (phase >= 2.25) return;
    water.begin();
    surf.draw(&water, .{
        .dir = tide.rolls(),
        .level = tide.level,
        .half = tide.half,
        .high = tide.high,
        .phase = phase,
        .beat = frame,
        .seed = tide.seed,
        .ridden = tide.ridden,
    });
    water.outline();
    in_bands(sorted, layer, seen, &water, middle);
}

fn sheet_of(tide: *const Tide, phase: f64, frame: f64, half: f64, high: f64, long: f64) wash.Seen {
    return .{
        .dir = tide.rolls(),
        .level = tide.level,
        .half = half,
        .high = high,
        .long = long,
        .phase = phase,
        .beat = frame,
        .seed = tide.seed,
    };
}

fn stamp(pen: Layer.Pen, water: *const Water, at: [2]f64) void {
    for (&water.colors, 0..) |*line, row| if (!water.empty(row)) for (line, 0..) |color, column| {
        if (color == 0) continue;
        const x = @as(f64, @floatFromInt(column)) - Water.middle[0];
        const y = @as(f64, @floatFromInt(row)) - Water.middle[1];
        pen.put(at[0] + x, at[1] + y, @fromBackingInt(@intCast(color)));
    };
}

const bands = 64;
const middle_band = bands / 2;
const Run = struct { x: u16, row: u16, len: u8, color: u8, band: u8 };
const runs_most = 6000;

// the canvas as runs of one color on one band of ground, the bands from the back to the front
fn in_bands(
    sorted: *Sorted,
    layer: *Layer,
    seen: FightSeen,
    water: *const Water,
    middle: [2]f64,
) void {
    layer.begin(seen.cam);
    var runs: [runs_most]Run = undefined;
    var n: usize = 0;
    var starts: [bands + 1]u16 = @splat(0);
    const left = @as(i32, @intFromFloat(middle[0])) - layer.corner[0] - Water.middle[0];
    const top = @as(i32, @intFromFloat(middle[1])) - layer.corner[1] - Water.middle[1];
    for (&water.colors, 0..) |*line, row| {
        const y = top + @as(i32, @intCast(row));
        if (y < 0 or y >= layout.max_art[1] or water.empty(row)) continue;
        var column: usize = 0;
        while (column < Water.columns) {
            const color = line[column];
            if (color == 0) {
                column += 1;
                continue;
            }
            const own = band_of(water.grounds[row][column]);
            var end = column + 1;
            const most = @min(Water.columns, column + base_run.lengths);
            while (end < most and line[end] == color and
                band_of(water.grounds[row][end]) == own) end += 1;
            const x = left + @as(i32, @intCast(column));
            const len: i32 = @intCast(end - column);
            column = end;
            if (x < 0 or x + len > layout.max_art[0] or n == runs_most) continue;
            runs[n] = .{
                .x = @intCast(x),
                .row = @intCast(y),
                .len = @intCast(len),
                .color = color,
                .band = own,
            };
            starts[own + 1] += 1;
            n += 1;
        }
    }
    for (1..bands + 1) |band| starts[band] += starts[band - 1];
    var order: [runs_most]u16 = undefined;
    var next = starts;
    for (runs[0..n], 0..) |run, i| {
        order[next[run.band]] = @intCast(i);
        next[run.band] += 1;
    }
    for (order[0..n]) |i| {
        const run = runs[i];
        const ground = (@as(f32, @floatFromInt(run.band)) - middle_band) * band_px;
        const key = @as(f32, @floatCast(middle[1])) + ground + 1;
        sorted.add_keyed(layer.sprite(run.x, run.row, run.len, @intCast(run.color)), key);
    }
}

fn band_of(ground: f32) u8 {
    return @intFromFloat(std.math.clamp(@floor(ground / band_px) + middle_band, 0, bands - 1));
}

fn smeared(sorted: *Sorted, layer: *Layer, seen: FightSeen, swept: *const Moon.Swept) void {
    const stroke = swept.stroke() orelse return;
    const frame: f64 = @floatFromInt(swept.age / film_ticks);
    if (frame >= stroke.lasts()) return;
    var cutout: Cutout = undefined;
    cutout.begin();
    const off = [2]f64{ @floatFromInt(swept.hand[0]), @floatFromInt(swept.hand[1]) };
    moon_smear.draw(&cutout, stroke, swept.level, frame, swept.seed, -off[1]);
    layer.begin(seen.cam);
    var pen = layer.pen();
    const at = [2]f64{ @round(swept.at[0]), @round(swept.at[1]) };
    if (swept.dir == .left) pen.mirror = at[0] - 0.5;
    cutout.stamp(pen, .{ at[0] + off[0], at[1] + off[1] });
    // from the side over the stone behind him and under him, else before him or behind him
    const tall = stroke.narrow < 1;
    const before: f32 = switch (swept.dir) {
        .right, .left => -0.2,
        .down => 6.5,
        .up => if (tall) -3.5 else -7.5,
    };
    layer.put(sorted, @as(f32, @floatCast(at[1])) + before);
}

test "moon: tides without end, every level and facing, within their sprites" {
    const t = std.testing;
    const SheetStrip = @import("engine:sheet/Strip.zig");
    const Game = @import("../../Game.zig");
    const fight = @import("../fight.zig");
    const fixed = @import("engine:fixed.zig");
    const test_util = @import("../../system/test_util.zig");
    const game_overworld = @import("../../overworld.zig");
    const health = @import("../../player/health.zig");
    var buffers: Sorted.Buffers(max_sprites * 3, 0) = .{};
    var most: usize = 0;
    for (std.enums.values(SheetStrip.Dir)) |dir| for (1..4) |blade| {
        var game = Game.init_plain();
        game.mobs.n = 0;
        game.player.weapon = .moon;
        game.skilltree.set_blade_level(.moon, @intCast(blade));
        const dummy = game_overworld.built.dummy;
        game.player.place(fixed.from_floats(.{ dummy[0] - 18, dummy[1] + 30 }));
        const place = game.player.feet_middle();
        var here: usize = 0;
        for (0..260) |k| {
            game.player.dir = dir;
            test_util.feet_at(&game, place);
            game.vitals.stamina = 60 * health.part;
            const key: @TypeOf(test_util.press(.attack)) = test_util.press(if (k < 130)
                .attack
            else
                .heavy);
            game.step(if (k % 2 == 0) key else .empty);
            const feet = fixed.px_float(game.player.feet_middle());
            var sorted = buffers.sorted();
            const view = [2]f32{ 427, 240 };
            add(&sorted, fight.seen(&game, .{ feet[0] - 213, feet[1] - 120 }, view));
            here = @max(here, sorted.n);
        }
        most = @max(most, here);
        errdefer std.debug.print("{t} {d}: {d}\n", .{ dir, blade, here });
        try t.expect(here > 400);
    };
    errdefer std.debug.print("most {d}\n", .{most});
    try t.expect(most > max_sprites / 2 and most < max_sprites);
}

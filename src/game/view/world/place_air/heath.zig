//! the heath's air: a gust in the heather, its dry bells, the hem of his cloak, the broom

const std = @import("std");
const quick = @import("engine:quick.zig");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const ease = @import("engine:ease.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const shader_hash = @import("engine:shader/hash.zig");
const wind = @import("engine:shader/wind.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const land_pack = @import("../../../art/land/pack.zig");
const game_overworld = @import("../../../overworld.zig");
const world_grid = @import("../../../world/grid.zig");
const place_heath = @import("../../../world/ambience/place/heath.zig");

/// the broom bushes of a view, its bells and the hem
pub const max_sprites = most_bushes + most_bells + 1;
/// the strips of a front and the stalks that come back late
pub const max_ground = most_strips + most_late;

/// what the gust is drawn from: the frame's tick, wind and view, his feet
const Now = struct {
    tick: u32,
    gusts: f32,
    him: [2]f32,
    /// he stands in his own shape and does nothing
    rests: bool,
    dir: SheetStrip.Dir,
    cam: [2]f32,
    view: [2]f32,
};

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    if (!place_heath.is_near(.{ cam[0] + view[0] / 2, cam[1] + view[1] / 2 })) return;
    add_broom(sorted, cam, view);
    add_gust(sorted, .{
        .tick = game.tick,
        .gusts = game.weather_now().gusts(),
        .him = fixed.to_float(game.player.feet_middle()),
        .rests = game.player.mode == .idle and game.player.form == .human,
        .dir = game.player.dir,
        .cam = cam,
        .view = view,
    });
}

// a strip of heather the front lifts, one it lays over, and a stalk that comes back late
const lifted = [2]u32{ cell.at(67, 61), cell.at(68, 61) };
const laid = [2]u32{ cell.at(69, 61), cell.at(70, 61) };
const late_sprig = cell.at(63, 60);
/// the hem of his cloak in the gust: it lifts, it streams
const hem = [3]u32{ cell.at(71, 61), cell.at(72, 61), cell.at(73, 61) };
const bell = [3]u32{ cell.at(64, 60), cell.at(65, 60), cell.at(66, 60) };
const broom = cell.swaying(cell.at(79, 60));

/// heather all round the tile under a spot, and nothing stands on it
fn on_heather(at: [2]f32) bool {
    const x: i32 = @intFromFloat(@floor(at[0] / layout.tile_px));
    const y: i32 = @intFromFloat(@floor(at[1] / layout.tile_px));
    if (x < 0 or y < 0 or x >= world_grid.w or y >= world_grid.h) return false;
    const tile: usize = @intCast(y * world_grid.w + x);
    const heather = land_pack.ground(.heather, @intCast(x), @intCast(y), 15);
    return game_overworld.grids.cells[tile][0] == heather and
        !game_overworld.grids.solid.isSet(tile);
}

/// a tile's cell with its middle at `at`
fn placed(bits: u32, at: [2]f32, turned: bool) layout.Sprite {
    var one: layout.Cell = @bitCast(bits);
    one.flip = turned;
    const half = layout.tile_px / 2;
    return cell.sprite(@floor(at[0] - half), @floor(at[1] - half), @bitCast(one), 1, 1);
}

fn seen(cam: [2]f32, view: [2]f32) place_heath.Patches {
    return .over(
        .{ cam[0] - 48, cam[1] - 48 },
        .{ cam[0] + view[0] + 48, cam[1] + view[1] + 48 },
    );
}

// strips of heather, px from one to the next
const strip = [2]i32{ 9, 5 };
const most_strips = 34;
const most_late = 4;
const most_bells = 6;
const most_bushes = 24;
/// the wind a front needs to bend it, one gust in three
const bends = 0.5;
/// ticks after the front: it lifts, it lies, then a few stalks come back late
const lifts_ticks = 4.0;
const lies_ticks = 12.0;
const late_ticks = [2]f32{ 17.0, 28.0 };

// px the front runs ahead of the wind there: fingers down its line, that shift as it runs
fn ahead(y: f32, tick: u32) f32 {
    const now: f32 = @floatFromInt(tick % 65536);
    return 13 * quick.sin(y * 0.043) + 8 * quick.sin(y * 0.117 + 2) +
        6 * quick.sin(now * 0.041 + y * 0.017);
}

// a strip lies up to so many px under its row
const lower = 4;
const most_rows = 64;

fn add_gust(sorted: *Sorted, now: Now) void {
    var memo: wind.Memo = .init(now.tick);
    add_hem(sorted, now, &memo);
    const first = [2]i32{
        @divFloor(@as(i32, @intFromFloat(now.cam[0])), strip[0]),
        @divFloor(@as(i32, @intFromFloat(now.cam[1])), strip[1]),
    };
    const across: usize = @intFromFloat(now.view[0] / @as(f32, strip[0]) + 2);
    const down: usize = @min(most_rows, @as(usize, @intFromFloat(
        now.view[1] / @as(f32, strip[1]) + 2,
    )));
    var fingers: [most_rows][lower]f32 = undefined;
    for (fingers[0..down], 0..) |*row, i| for (row, 0..) |*finger, under| {
        const y = (first[1] + @as(i32, @intCast(i))) * strip[1] + @as(i32, @intCast(under));
        finger.* = ahead(@floatFromInt(y), now.tick);
    };
    var lying: usize = 0;
    var back: usize = 0;
    var strong: wind.Strong = undefined;
    gather_fronts(&strong, &memo, now);
    const all: u32 = @intCast(down * across);
    const stride = quick.split(397, all).rest;
    var step: u32 = 0;
    var k: u32 = 0;
    // over all of the view in an order of its own: the most there may be thins it evenly
    while (k < all) : (k += lanes) {
        var strips: [lanes]Strip = undefined;
        var wind_x: [lanes]f32 = undefined;
        var wind_y: [lanes]f32 = undefined;
        for (&strips, &wind_x, &wind_y) |*one, *x, *y| {
            const cell_at = quick.split(step, @intCast(across));
            step += stride;
            if (step >= all) step -= all;
            one.* = .of(first, cell_at, &fingers, &memo, now.tick);
            x.* = one.passed.wind_x();
            y.* = one.passed.y;
        }
        const may: [lanes]bool = strong.may_blow(wind_x, wind_y);
        for (strips[0..@min(lanes, all - k)], may[0..@min(lanes, all - k)]) |one, may_bend| {
            if (!may_bend) continue;
            const look = bent(one.passed, one.bits >> 10 & 15) orelse continue;
            const count = if (look == .late) &back else &lying;
            const most: usize = if (look == .late) most_late else most_strips;
            if (count.* == most or !on_heather(one.at)) continue;
            const art = switch (look) {
                .lifted => lifted[one.bits >> 14 & 1],
                .laid => laid[one.bits >> 14 & 1],
                .late => late_sprig,
            };
            sorted.add_ground(cell.flat(placed(art, .{ one.at[0], one.at[1] - 4 }, false)));
            count.* += 1;
        }
    }
    const before = sorted.n;
    var near = seen(now.cam, now.view);
    while (near.next()) |patch| {
        if (sorted.n - before < most_bells) add_bell(sorted, now, patch);
    }
}

const lanes = wind.Strong.lanes;

const Strip = struct {
    bits: u32,
    at: [2]f32,
    passed: place_heath.Passed,

    fn of(
        first: [2]i32,
        cell_at: quick.Split,
        fingers: *const [most_rows][lower]f32,
        memo: *wind.Memo,
        tick: u32,
    ) Strip {
        const x = first[0] + @as(i32, @intCast(cell_at.rest));
        const y = first[1] + @as(i32, @intCast(cell_at.times));
        const bits = shader_hash.scramble(@bitCast(x ^ y << 14));
        const under = bits >> 16 & (lower - 1);
        const at = [2]f32{
            @floatFromInt(x * strip[0] + @as(i32, @intCast(bits >> 4 & 7))),
            @floatFromInt(y * strip[1] + @as(i32, @intCast(under))),
        };
        const runs = [2]f32{ at[0] + fingers[cell_at.times][under], at[1] };
        return .{ .bits = bits, .at = at, .passed = .of(memo, tick, runs) };
    }
};

// the most px `ahead` moves a front, and what a strip lies outside the view
const beside = 27 + 2 * 9;

// the gusts that can bend a strip of the view
fn gather_fronts(strong: *wind.Strong, memo: *wind.Memo, now: Now) void {
    const top = now.cam[1] - beside;
    const low = now.cam[1] + now.view[1] + beside;
    const west: place_heath.Passed = .of(memo, now.tick, .{ now.cam[0] - beside, top });
    const east: place_heath.Passed =
        .of(memo, now.tick, .{ now.cam[0] + now.view[0] + beside, low });
    strong.gather(memo, .{ west.wind_x(), top }, .{ east.wind_x(), low }, bends);
}

const Bent = enum { lifted, laid, late };

// where the front came by a moment ago
fn bent(passed: place_heath.Passed, luck: u32) ?Bent {
    if (!passed.blew(0, bends)) return null;
    if (!passed.blew(lifts_ticks, bends)) return .lifted;
    if (!passed.blew(lies_ticks, bends)) return .laid;
    if (luck > 1 or !passed.blew(late_ticks[0], bends)) return null;
    return if (passed.blew(late_ticks[1], bends)) null else .late;
}

const hem_lifts = 0.45;
const hem_streams = 0.6;
const hem_ticks = 9;

// the gust blows west: the cloak streams out on that side of him, behind him
fn add_hem(sorted: *Sorted, now: Now, memo: *wind.Memo) void {
    if (!now.rests) return;
    const blow = place_heath.front(memo, now.tick, now.him, 0);
    if (blow < hem_lifts) return;
    const look: usize = if (blow < hem_streams) 0 else 1 + now.tick / hem_ticks % 2;
    const root: [2]f32 = switch (now.dir) {
        .right => .{ -11, -5 },
        .down, .up => .{ -13, -5 },
        // the wind is in his face: it presses the cloak to him
        .left => return,
    };
    const at = [2]f32{ now.him[0] + root[0], now.him[1] + root[1] };
    sorted.add_keyed(placed(hem[look], at, false), now.him[1] - 2);
}

const bell_every = 70;
const bell_ticks = 130;
const bell_flies = 74;
const tears = 0.55;

fn add_bell(sorted: *Sorted, now: Now, patch: place_heath.Patch) void {
    for (0..2) |back| {
        const slot = now.tick / bell_every -% @as(u32, @intCast(back));
        const bits = shader_hash.scramble(slot ^ patch.seed);
        const born = slot *% bell_every +% bits % bell_every;
        if (born > now.tick or now.tick - born >= bell_ticks) continue;
        const from = [2]f32{
            patch.at[0] + @as(f32, @floatFromInt(bits >> 8 & 31)) - 16,
            patch.at[1] + @as(f32, @floatFromInt(bits >> 13 & 31)) - 16,
        };
        var memo: wind.Memo = .init(born);
        const blow = now.gusts * place_heath.front(&memo, born, from, 0);
        if (blow < tears * now.gusts or !on_heather(from)) continue;
        const age: f32 = @floatFromInt(now.tick - born);
        const share = @min(1, age / bell_flies);
        const way = @min(1.3, blow) * 72 * ease.smoothstep(share);
        const high = 13 * quick.sin(std.math.pi * @sqrt(share)) +
            2 * quick.sin(age * 0.2) * (1 - share);
        const at = [2]f32{ from[0] - way, from[1] + 6 * share };
        const look = if (share < 1) bell[(now.tick / 6 + bits) % 2] else bell[2];
        // in the air over its spot of the ground, sorted by that spot
        const over = [2]f32{ at[0], at[1] - @max(0, high) };
        sorted.add_keyed(cell.flat(placed(look, over, bits >> 20 & 1 == 0)), at[1]);
    }
}

// the broom stands whether a gust runs or not
fn add_broom(sorted: *Sorted, cam: [2]f32, view: [2]f32) void {
    var near = seen(cam, view);
    while (near.next()) |patch| {
        if (!place_heath.has_broom(patch) or !on_heather(patch.at)) continue;
        if (!cull.near(patch.at[0], patch.at[1], 24, cam, view)) continue;
        sorted.add_keyed(placed(broom, patch.at, false), patch.at[1] + 8);
    }
}

test "air: a front lifts the heather, lays it over, then leaves it; most fronts are none" {
    const t = std.testing;
    var last: ?Bent = null;
    var lifts: u32 = 0;
    for (0..60 * 60 * layout.ticks_per_second / 2) |k| {
        const tick: u32 = @intCast(k * 2);
        var memo: wind.Memo = .init(tick);
        const look = bent(.of(&memo, tick, .{ 11200, 11680 }), 9);
        if (look == .laid) try t.expect(last == .lifted or last == .laid);
        lifts += @intFromBool(look == .lifted and last == null);
        last = look;
    }
    // two or three a minute
    try t.expect(lifts > 90 and lifts < 200);
}

test "air: the front surges but never runs back" {
    // px a tick a front runs west
    const runs = 40.0 / place_heath.quickens / @as(f32, layout.ticks_per_second);
    for (0..2000) |tick| {
        const gone = ahead(300, @intCast(tick + 1)) - ahead(300, @intCast(tick));
        try std.testing.expect(@abs(gone) < runs);
    }
}

test "air: no view of the heath holds more broom than there is room for" {
    const view = [2]f32{ 320, 180 };
    var most: u32 = 0;
    var y: f32 = 10700;
    while (y < 12000) : (y += 16) {
        var x: f32 = 9100;
        while (x < 12000) : (x += 16) {
            var near = seen(.{ x, y }, view);
            var held: u32 = 0;
            while (near.next()) |patch| {
                if (!place_heath.has_broom(patch)) continue;
                held += @intFromBool(cull.near(patch.at[0], patch.at[1], 24, .{ x, y }, view));
            }
            most = @max(most, held);
        }
    }
    try std.testing.expect(most > 0 and most <= most_bushes);
}

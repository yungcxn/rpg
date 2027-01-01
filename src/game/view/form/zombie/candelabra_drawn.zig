//! the zombie's candelabra on the view: the stand, its flames, their bands, its loose wheel, wax

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const cull = @import("engine:cull.zig");
const daylight = @import("engine:daylight.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Candelabra = @import("../../../system/weapon/Candelabra.zig");
const number = @import("../../../art/base/number.zig");
const hanged = @import("../../../art/form/zombie/hanged.zig");
const lampstand = @import("../../../art/form/zombie/lampstand.zig");
const lampstand_px = @import("../../../art/form/zombie/lampstand_px.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const bearing = @import("../../../player/form/zombie/bearing.zig");
const Layer = @import("../../fight/Layer.zig");
const view_mob = @import("../../mob.zig");
const candelabra_fires = @import("candelabra_fires.zig");
const laid = @import("laid.zig");
const TellySeen = @import("TellySeen.zig");
const blink = @import("../../blink.zig");

// the rule: Lamp.draw of agent/workfiles/art/zombie/candlelights.py, flames, roll and drawup of
// game/lamp.py
const Hoop = Candelabra.Hoop;

pub const max_sprites = 2400;
/// its shade
pub const max_ground = 70;

/// `feet`: where his picture stands on this frame, `key` its row
pub const Seen = struct {
    game: *const Game,
    run: *const Candelabra,
    /// his feet as the run has them
    stood: [2]f32,
    feet: [2]f32,
    key: f32,
    cam: [2]f32,

    fn frame(self: *const Seen) u32 {
        return @truncate(self.game.tick / 2);
    }

    /// the row on the sorted list of what stands at `y` px of the view
    fn row(self: *const Seen, y: f64) f64 {
        return y + self.key - self.feet[1];
    }

    // it goes with him between two ticks
    fn foot(self: *const Seen) [2]f64 {
        const him = self.stood;
        const at = self.run.stand.foot;
        return .{
            number.half_even(at[0] + self.feet[0] - him[0]),
            number.half_even(at[1] + self.feet[1] - him[1]),
        };
    }
};

pub fn add(sorted: *Sorted, seen: Seen) void {
    const run = seen.run;
    const stands = &run.stand.stands;
    const foot = seen.foot();
    const top = stands.top();
    var layer: Layer = undefined;
    layer.begin(seen.cam);
    draw_shade(layer.pen(), stands, foot);
    if (run.flow) |*flow| draw_flow(layer.lit_pen(), flow, stands.level, foot);
    layer.put(sorted, TellySeen.on_ground);

    const lies = stands.tilt >= 40;
    // toward us its head is what stands furthest down
    const ahead = if (@abs(stands.tilt) > 30) @max(0, top[2] * 0.5) else 0;
    const stood = seen.row(foot[1] + ahead) + @as(f64, if (lies) 0.5 else 0);
    // half way over it is on him already, not behind him till it strikes
    const leans_on = 20;
    const on = if (stands.tilt > leans_on) lies_on(seen) else null;
    const key = if (on) |over| @max(stood, over) else stood;

    add_streak(sorted, &layer, seen, foot);
    var parts: lampstand_px.Parts = undefined;
    lampstand_px.draw(&parts, stands, .{
        .foot = goes_a_frame(run),
        .tips = run.stand.tips,
    }, run.wheel != null);
    laid.put(sorted, &layer, seen.cam, &parts.back, foot, key - 0.1, false);
    laid.put(sorted, &layer, seen.cam, &parts.front, foot, key, false);
    laid.put(sorted, &layer, seen.cam, &parts.top, foot, key + 0.05, false);
    if (run.wheel) |*wheel| add_wheel(sorted, &layer, seen, wheel, foot);
    if (!run.out) add_flames(sorted, &layer, seen, foot, top[2], key);
    if (run.flow) |*flow| add_climbing(sorted, &layer, seen, flow, foot, key + 0.3);
}

// the row over the big one it leans on
fn lies_on(seen: Seen) ?f64 {
    const i = seen.run.under orelse return null;
    if (!seen.game.mobs.alive(i)) return null;
    const over_him = 0.8;
    return cull.feet(view_mob.sprite(seen.game, i)) + over_him;
}

fn goes_a_frame(run: *const Candelabra) f64 {
    const frame_ticks = 2;
    return run.stand.went[0] * frame_ticks;
}

// under its claws, and under all of it as it leans
fn draw_shade(pen: Layer.Pen, stands: *const lampstand.Stands, foot: [2]f64) void {
    const wide = lampstand.claw[stands.level - 1] + 3;
    const high = 3.4;
    var y: f64 = -3;
    while (y <= 4) : (y += 1) {
        const down = (y - 0.5) / high;
        var x = -wide;
        while (x <= wide) : (x += 1) {
            const across = x / wide;
            if (across * across + down * down <= 1) pen.shade(foot[0] + x, foot[1] + y);
        }
    }
    const leans_from = 20;
    if (@abs(stands.tilt) <= leans_from) return;
    const top = stands.top();
    const steps = 40;
    for (0..steps + 1) |nth| {
        const share = @as(f64, @floatFromInt(nth)) / steps;
        const x = number.half_even(top[0] * share);
        const row = number.half_even(top[2] * 0.5 * share);
        for (0..5) |aside| for (0..4) |under| pen.shade(
            foot[0] + x + @as(f64, @floatFromInt(aside)) - 2,
            foot[1] + row + @as(f64, @floatFromInt(under)) - 1,
        );
    }
}

fn add_streak(sorted: *Sorted, layer: *Layer, seen: Seen, foot: [2]f64) void {
    const stand = &seen.run.stand;
    if (stand.traces < 2) return;
    var shape: ZombieShape = undefined;
    shape.clear();
    const middle = if (seen.run.wheel) |*wheel| wheel.at else stand.foot;
    const trail = stand.trail[0..stand.traces];
    lampstand_px.draw_streak(&shape, stand.stands.level, trail, middle);
    const at = if (seen.run.wheel != null) rounded(middle) else foot;
    laid.put(sorted, layer, seen.cam, &shape, at, seen.row(at[1]) + 0.45, true);
}

fn rounded(at: [2]f64) [2]f64 {
    return .{ number.half_even(at[0]), number.half_even(at[1]) };
}

// off its trunk it stands on its rim and rolls, the chain pays out behind it
fn add_wheel(
    sorted: *Sorted,
    layer: *Layer,
    seen: Seen,
    wheel: *const Hoop,
    foot: [2]f64,
) void {
    const pen = hanged.pen;
    const at = rounded(wheel.at);
    const key = seen.row(at[1]) + 0.5;
    var shape: ZombieShape = undefined;
    shape.clear();
    const steps = 24;
    const place = struct {
        fn place(own: *const Hoop, middle: [2]f64, share: f64, out: f64) [2]f64 {
            const px = own.rim(share, out);
            return .{ px[0] - middle[0], px[1] - middle[1] };
        }
    }.place;
    for (0..steps) |nth| {
        const share = @as(f64, @floatFromInt(nth)) / steps;
        const from = place(wheel, at, share, Hoop.radius);
        const to = place(wheel, at, share + 1.0 / @as(f64, steps), Hoop.radius);
        pen.line(&shape, from, to, 2.6, &pen.colors("uwk"));
    }
    for (0..4) |nth| {
        const share = @as(f64, @floatFromInt(nth)) / 4;
        const from = place(wheel, at, share, Hoop.radius);
        pen.line(&shape, from, place(wheel, at, share, 3), 1.4, &pen.colors("wk"));
    }
    shape.outline(.ink);
    laid.put(sorted, layer, seen.cam, &shape, at, key, false);

    // the picture has room for the chain round its own middle
    const head = seen.run.stand.stands.top();
    const tied = [2]f64{ foot[0] + head[0], foot[1] + head[1] };
    const hub = [2]f64{ at[0], at[1] - Hoop.radius - 1 };
    const middle = rounded(pen.mixed(tied, hub, 0.5));
    const count = number.half_even(pen.far_of(tied, hub));
    const links = pen.colors("yn");
    shape.clear();
    lampstand_px.chain(
        &shape,
        .{ tied[0] - middle[0], tied[1] - middle[1] },
        .{ hub[0] - middle[0], hub[1] - middle[1] },
        @max(1, 9 - count * 0.12),
        links[0],
        links[1],
        2,
    );
    shape.outline(.ink);
    laid.put(sorted, layer, seen.cam, &shape, middle, key + 0.05, false);
}

fn add_flames(
    sorted: *Sorted,
    layer: *Layer,
    seen: Seen,
    foot: [2]f64,
    middle: f64,
    key: f64,
) void {
    const run = seen.run;
    const stands = &run.stand.stands;
    const level = stands.level;
    // it lies: they are blown low
    const most: f64 = if (@abs(stands.tilt) < 40) 9 else 0.45;
    const heat = @min(run.stand.hot() + run.stand.flare, most);
    const leans = -goes_a_frame(run) * 0.16 - run.stand.tips * 0.03 * stands.faces;
    const turned = stands.turned();
    const long: f64 = if (level < 3) 7 else 6.5;
    const tones = if (heat > 0.5) &lampstand_px.hot_tones else &lampstand_px.cool_tones;
    for ([_]bool{ true, false }) |behind| {
        if (behind and level < 3) continue;
        layer.begin(seen.cam);
        for (0..lampstand.spots(level).len) |nth| {
            const share = @as(f64, @floatFromInt(nth)) / lampstand.candles_most;
            const at: [3]f64 = if (run.wheel) |*wheel| blk: {
                const px = wheel.rim(share, Hoop.radius);
                break :blk .{ px[0], px[1], middle };
            } else blk: {
                const px = stands.wick(&turned, nth);
                break :blk .{ foot[0] + px[0], foot[1] + px[1], px[2] };
            };
            const is_behind = level == 3 and at[2] < middle;
            if (is_behind != behind) continue;
            var shape: ZombieShape = undefined;
            shape.clear();
            lampstand_px.draw_tongue(&shape, .{
                .high = long * (1 + 1.1 * heat),
                .wide = 1.9 * (1 + 0.55 * heat),
                .leans = std.math.clamp(leans, -0.6, 0.6),
                .frame = seen.frame() + @as(u32, @intCast(nth)) * 4,
                .seed = @intCast(nth),
                .tones = &tones[level - 1],
            }, .{ 0, 0 });
            shape.outline(.ink);
            const px = rounded(.{ at[0], at[1] - 1 });
            laid.lay(&shape, layer.pen(), .{ @floatCast(px[0]), @floatCast(px[1]) }, false);
        }
        const stood = if (run.wheel) |*wheel| seen.row(wheel.at[1]) + 0.5 else key;
        layer.put(sorted, @floatCast(stood + @as(f64, if (behind) -0.15 else 0.1)));
    }
}

const Flow = Candelabra.Flow;

// bands of wax over the grass to its claws, thicker at the end they go to
fn draw_flow(pen: Layer.Pen, flow: *const Flow, level: u2, foot: [2]f64) void {
    const tones = &lampstand_px.lump_tones[level - 1];
    // a dark line under all of them, then they
    for ([_]bool{ true, false }) |line| {
        for (flow.from[0..flow.count], 0..) |from, nth| {
            const ends = flow.share(nth);
            if (ends <= 0 or ends >= 1) continue;
            const starts = @max(0, ends * 1.7 - 0.8);
            const steps = 50;
            for (0..steps) |step| {
                const gone = @as(f64, @floatFromInt(step)) / (steps - 1);
                const share = number.mix(starts, ends, gone);
                const waves = trig.sin(share * 5 + @as(f64, @floatFromInt(nth)) * 2);
                const x = number.half_even(number.mix(from[0], foot[0], share));
                const y = number.mix(from[1], foot[1] + 3, share) + waves * 3 * (1 - share);
                const half = 1.4 + 1.9 * gone;
                var off = -half;
                while (off <= half) : (off += 0.5) {
                    const row = number.half_even(y + off * 0.7);
                    if (line) pen.put(x, row + 1, .ink) else {
                        pen.put(x, row, if (off < 0) tones[0] else tones[1]);
                    }
                }
            }
        }
    }
}

// and up its legs
fn add_climbing(
    sorted: *Sorted,
    layer: *Layer,
    seen: Seen,
    flow: *const Flow,
    foot: [2]f64,
    key: f64,
) void {
    const from = 20;
    const until = 4;
    if (flow.ticks < from or flow.ticks + until > flow.takes) return;
    const stands = &seen.run.stand.stands;
    const turned = stands.turned();
    const now = @as(f64, @floatFromInt(flow.ticks)) / 2;
    var shape: ZombieShape = undefined;
    shape.clear();
    lampstand_px.draw_drop(&shape, stands.level, 2.1, 0.8);
    shape.outline(.ink);
    layer.begin(seen.cam);
    for (0..4) |nth| {
        const i: f64 = @floatFromInt(nth);
        const up = number.past(now * 1.7 + i * 11, lampstand.high[stands.level - 1] - 4);
        const at = turned.at(.{ 3 * trig.sin(up * 0.3 + i), 0, up });
        const px = rounded(.{ foot[0] + at[0], foot[1] + at[1] });
        laid.lay(&shape, layer.lit_pen(), .{ @floatCast(px[0]), @floatCast(px[1]) }, false);
    }
    layer.put(sorted, @floatCast(key));
}

pub const light_color = 0xffa040;

/// its own by night, and of what burns off it
pub fn lights(
    game: *const Game,
    feet: [2]f32,
    sun: [3]f32,
    cam: [2]f32,
    view: [2]f32,
    out: []layout.Light,
) usize {
    const run = &game.runs.candelabra;
    const color = daylight.by_night(light_color, sun);
    if (!run.awake or color == 0 or out.len == 0) return 0;
    var n: usize = 0;
    const his = game.player.drawn_id() == .zombie and !blink.under(game);
    const stood = fixed.to_float(game.player.feet_middle());
    if (run.held and his) if (held_light(game, stood, feet, color)) |light| {
        const comes = &game.bearers.comes;
        out[0] = if (comes.is_up()) bearing.lit(light, comes.off(), comes.left) else light;
        n = 1;
    };
    return n + candelabra_fires.lights(run, color, cam, view, out[n..]);
}

/// of its flames as he who stands at `stood` has it, null: they are out
pub fn held_light(
    game: *const Game,
    stood: [2]f32,
    feet: [2]f32,
    color: u32,
) ?layout.Light {
    const run = &game.runs.candelabra;
    if (run.out) return null;
    const seen: Seen = .{
        .game = game,
        .run = run,
        .stood = stood,
        .feet = feet,
        .key = 0,
        .cam = .{ 0, 0 },
    };
    const top = run.stand.stands.top();
    const foot = seen.foot();
    const at = if (run.wheel) |*wheel| wheel.at else [2]f64{
        foot[0] + top[0],
        foot[1] + top[2] * 0.5,
    };
    const up = if (run.wheel != null) Hoop.radius else top[2] * 0.5 - top[1];
    const now: f64 = @floatFromInt(game.tick % 0x10000);
    const flickers = trig.sin(now * 0.21) * trig.sin(now * 0.57);
    const radius = 32 + 4 * @as(f64, @floatFromInt(run.stand.stands.level)) + 1.5 * flickers +
        10 * @min(1, run.stand.flare);
    return .{
        .x = @floatCast(at[0]),
        .y = @floatCast(at[1]),
        .radius = @floatCast(radius),
        .color = color,
        .height = @floatCast(@max(5, up)),
    };
}

test {
    _ = @import("test_candelabra_drawn.zig");
}

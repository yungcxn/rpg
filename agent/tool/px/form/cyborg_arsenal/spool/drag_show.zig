//! the played out drag drawn: row by row up the field, so who stands lower stands in front

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const wheel_parts = @import("wheel_parts.zig");
const wheel_flecks = @import("wheel_flecks.zig");
const press_bite = @import("press_bite.zig");
const burning_track = @import("burning_track.zig");
const wheel_drag = @import("wheel_drag.zig");

const float = kit.float;
const ground = kit.ground;
const noise = kit.noise;

const Frame = struct {
    c: Canvas,
    layer: Canvas,
    cast: kit.Cast,
    run: *const wheel_drag.Run,
    t: usize,

    fn now(frame: Frame) *const wheel_drag.Moment {
        return &frame.run.moments[frame.t];
    }

    fn level(frame: Frame) usize {
        return frame.run.scene.level;
    }

    /// the wheel's middle in the picture
    fn hub(frame: Frame, t: usize) [2]f64 {
        const wheel = frame.run.moments[t].wheel;
        const teeth: f64 = if (frame.level() == 2) 1 else 0;
        const rolls = wheel_parts.low - teeth + wheel.at[1];
        if (wheel.phase != .held) return .{ wheel.at[0], rolls };
        const hand = frame.fist(t);
        return .{ hand[0] + 6, @min(hand[1] + 2, rolls) };
    }

    fn fist(frame: Frame, t: usize) [2]f64 {
        const him = frame.run.moments[t].him;
        return wheel_parts.hand_of(frame.cast, posed(him), .{ .depth = @round(him.at[1]) });
    }
};

fn posed(him: wheel_drag.Him) kit.Pose {
    return .{ .move = him.move, .frame = him.frame, .x = @round(him.at[0]), .key = 0, .age = 0 };
}

pub fn play(scene: wheel_drag.Scene, cast: kit.Cast, out: []Canvas) !void {
    const run = wheel_drag.play_out(scene);
    if (@import("builtin").mode == .debug) tell(&run);
    const layer = try kit.fresh(cast);
    for (out, 0..) |c, t| {
        try draw(.{ .c = c, .layer = layer, .cast = cast, .run = &run, .t = t });
    }
}

fn tell(run: *const wheel_drag.Run) void {
    for (run.bites[0..run.bitten]) |one| std.debug.print("{d} ", .{one.bite.at});
    for (run.moments[1..], run.moments[0 .. wheel_drag.last - 1], 1..) |now, was, t| {
        if (now.wheel.phase != was.wheel.phase) {
            std.debug.print("{d}:{t} ", .{ t, now.wheel.phase });
        }
        for (now.mobs, was.mobs) |mob, before| {
            if (mob.lift == 0 and before.lift > 1) std.debug.print("{d}:falls ", .{t});
        }
    }
    std.debug.print("\n", .{});
}

fn draw(frame: Frame) !void {
    const c = frame.c;
    const t = frame.t;
    const now = frame.now();
    const level_now = frame.level();
    const wheel = now.wheel;
    const track = burning_track.lay(c, frame.run, t);
    if (wheel.phase != .away and wheel.heat > 1) {
        const floor = ground + 1 + wheel.at[1];
        wheel_parts.glow(c, wheel.at[0], floor, 7 + wheel.heat * 5);
    }
    tail(frame);
    for (frame.run.scene.foes, 0..) |_, k| {
        if (stamped(frame, k)) |one| {
            press_bite.behind(c, .{
                .bite = one.bite,
                .age = t - one.bite.at,
                .level = level_now,
            }, one.met);
        }
    }
    const him_row = @round(now.him.at[1]);
    const wheel_row = @round(wheel.at[1]);
    var row: f64 = -44;
    while (row <= 12) : (row += 1) {
        track.draw(c, row, level_now, t, now.him.at);
        for (frame.run.scene.foes, 0..) |_, k| {
            if (@round(now.mobs[k].at[1]) == row) try foe(frame, k);
        }
        if (row == him_row) {
            wheel_parts.figure(c, frame.cast, posed(now.him), .{ .depth = him_row });
        }
        if (row == wheel_row + 1 and wheel.phase != .away) roll(frame);
    }
    if (wheel.phase != .away) spray(frame);
    for (frame.run.bites[0..frame.run.bitten]) |one| {
        const age = kit.since(t, one.bite.at) orelse continue;
        if (age < 30) press_bite.front(c, one.bite, one.met, age, level_now);
    }
    pants(frame);
}

fn stamped(frame: Frame, k: usize) ?wheel_drag.Bite {
    var found: ?wheel_drag.Bite = null;
    for (frame.run.bites[0..frame.run.bitten]) |one| {
        const age = kit.since(frame.t, one.bite.at) orelse continue;
        if (one.bite.foe == k and age < 7) found = one;
    }
    return found;
}

fn foe(frame: Frame, k: usize) !void {
    const mob = frame.now().mobs[k];
    const cast = frame.cast;
    const x = @round(mob.at[0]);
    const y = @round(mob.at[1]);
    if (mob.look == .dead and mob.age > 34) return;
    form_fx.shade(frame.c, x, ground + 1 + y, @max(3, 7 - mob.lift * 0.12));
    const rig = switch (mob.look) {
        .idle => cast.crab_idle,
        .walk => cast.crab_walk,
        .hurt => cast.crab_hurt,
        .jab => try cast.env.rig("crab_jab", cast.crab_idle.spec),
        .dead => try cast.env.rig("crab_death", cast.crab_idle.spec),
    };
    const drawing = switch (mob.look) {
        .idle => frame.t / 6 % 2,
        .walk => mob.age % rig.frames.len,
        .hurt, .jab => mob.age,
        .dead => mob.age / 4,
    };
    try rig.put(
        cast.env.arena,
        frame.layer,
        @min(drawing, rig.frames.len - 1),
        x,
        ground + y - @round(mob.lift),
        .{ .flip = mob.flip },
    );
    if (stamped(frame, k)) |one| {
        _ = press_bite.print(frame.layer, .{
            .bite = one.bite,
            .age = frame.t - one.bite.at,
            .level = frame.level(),
        });
    }
    if (mob.look == .dead and mob.age > 18) kit.tear(frame.layer, float(mob.age - 18) / 16, 3);
    for (frame.layer.px, frame.c.px) |index, *to| if (index != 0) {
        to.* = index;
    };
    @memset(frame.layer.px, 0);
}

fn roll(frame: Frame) void {
    const t = frame.t;
    const wheel = frame.now().wheel;
    const layer = frame.layer;
    const at = frame.hub(t);
    const hand = frame.fist(t);
    const loose = switch (wheel.phase) {
        .loose, .sawing, .homing => true,
        .away, .held, .ride => false,
    };
    const on_cable = if (frame.run.scene.level == 0) loose else wheel.phase == .homing;
    if (loose) {
        ribbon(frame);
        if (on_cable and !rails(frame)) wheel_parts.cable(frame.c, hand, at, 0, t);
    }
    if (!loose) wheel_parts.fork(layer, hand, at, false);
    kit.lay(frame.c, layer, .ink, 63);
    var look: wheel_parts.Look = .{ .level = frame.level(), .heat = wheel.heat };
    look.fast = wheel.spins;
    look.back = wheel.phase == .homing;
    wheel_parts.wheel(layer, at, t, look);
    if (!loose) wheel_parts.fork(layer, hand, at, true);
    wheel_parts.edge(frame.c, layer);
}

fn rails(frame: Frame) bool {
    for (frame.run.scene.holds) |one| if (one.rail and one.press <= frame.t) return true;
    return false;
}

fn ribbon(frame: Frame) void {
    const t = frame.t;
    var path: [24][2]f64 = undefined;
    var count: usize = 0;
    for (&path, 0..) |*spot, i| {
        const time = float(t) - float(i) * 0.2;
        if (time < 1) break;
        const then: usize = @intFromFloat(@ceil(time));
        const phase = frame.run.moments[then].wheel.phase;
        if (phase != frame.now().wheel.phase) break;
        spot.* = kit.mix(frame.hub(then - 1), frame.hub(then), 1 - (float(then) - time));
        count = i + 1;
    }
    if (count < 3 or std.math.hypot(path[0][0] - path[count - 1][0], 0) < 14) return;
    const heat = frame.now().wheel.heat;
    wheel_parts.ribbon(frame.layer, path[0..count], 7, wheel_parts.ribbon_of(heat, frame.level()));
    kit.lay(frame.c, frame.layer, wheel_parts.accents[frame.level()][3], 63);
}

/// what the teeth throw out behind them, against the way it runs
fn tail(frame: Frame) void {
    const t = frame.t;
    for (1..14) |back| {
        if (back > t) break;
        const born = t - back;
        const wheel = frame.run.moments[born].wheel;
        if (wheel.phase != .ride and wheel.phase != .loose) continue;
        if (born == 0 or !wheel.spins) continue;
        const was = frame.run.moments[born - 1].wheel.at;
        const go = [2]f64{ wheel.at[0] - was[0], wheel.at[1] - was[1] };
        const speed = std.math.hypot(go[0], go[1]);
        if (speed < 0.6) continue;
        const hub = frame.hub(born);
        const foot = [2]f64{ hub[0] - 5 * go[0] / speed, ground + wheel.at[1] };
        const away: f64 = if (go[0] >= 0) -150 else -35;
        if (born % 5 == 0) {
            kit.puff(frame.c, foot[0] - go[0] * 3, foot[1] - 1 - go[1] * 2, 2.2, back, 12, born);
        }
        if (born % 3 == 0) wheel_flecks.throw(frame.c, foot, back, born, .{
            .level = frame.level(),
            .n = 1,
            .aim = away,
            .fan = 18,
            .speed = 2 + wheel.heat * 0.7,
            .floor = foot[1],
        });
    }
}

/// sparks where a foe hangs on the teeth, more as it gets hotter
fn spray(frame: Frame) void {
    const wheel = frame.now().wheel;
    const hub = frame.hub(frame.t);
    for (frame.now().mobs) |mob| {
        if (!mob.hooked) continue;
        const way = [2]f64{ mob.at[0] - hub[0], ground + mob.at[1] - 6 - hub[1] };
        const long = @max(1, std.math.hypot(way[0], way[1]));
        const spot = [2]f64{ hub[0] + 6 * way[0] / long, hub[1] + 6 * way[1] / long };
        const power = 0.4 + wheel.heat * 0.3;
        wheel_parts.grind(frame.c, spot, frame.t, power, -82, frame.level());
    }
    if (wheel.phase == .sawing) {
        wheel_parts.grind(frame.c, .{ hub[0] + 5, hub[1] + 2 }, frame.t, 1.6, -150, frame.level());
    }
}

/// what holding it costs him: sweat off his brow, thicker and faster, then steam from his mouth
fn pants(frame: Frame) void {
    for (0..8) |back| {
        if (back > frame.t) break;
        const born = frame.t - back;
        const him = frame.run.moments[born].him;
        if (him.breath > 0.72) continue;
        const every: usize = if (him.breath > 0.45) 8 else 4;
        if (born % every != 0) continue;
        const wheel = frame.run.moments[born].wheel.phase;
        if (wheel != .ride and him.breath > 0.4) continue;
        const age = float(back);
        const side = 1 + noise(born, 3);
        const brow = [2]f64{ @round(him.at[0]) - 7, ground + him.at[1] - 16 };
        const x = @round(brow[0] - side * age * 0.9);
        const y = @round(brow[1] - 1.5 * age + 0.2 * age * age);
        drop(frame.c, x, y);
    }
}

fn drop(c: Canvas, x: f64, y: f64) void {
    const rim = [_][2]f64{
        .{ 0, -1 }, .{ -1, 0 }, .{ -1, 1 }, .{ 2, 0 }, .{ 2, 1 }, .{ 0, 2 }, .{ 1, 2 },
    };
    for (rim) |p| {
        c.put(x + p[0], y + p[1], .navy);
    }
    c.put(x, y, .snow);
    c.put(x + 1, y, .sky);
    c.put(x, y + 1, .sky);
    c.put(x + 1, y + 1, .sky);
}

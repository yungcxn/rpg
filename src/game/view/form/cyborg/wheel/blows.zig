//! the loose wheel at work: sparks while it bites, a cut a blow of the light, spikes of the heavy

const trig = @import("engine:trig.zig");
const std = @import("std");
const Wheel = @import("../../../../system/weapon/Wheel.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const wheel_rim = @import("../../../../art/form/cyborg/wheel/rim.zig");
const flecks = @import("../../../../art/form/cyborg/wheel/flecks.zig");
const sawn = @import("../../../../art/form/cyborg/wheel/sawn.zig");
const wheel_bite = @import("../../../../art/form/cyborg/wheel/bite.zig");
const Purse = @import("../Purse.zig");
const Pane = @import("Pane.zig");
const float = cyborg_ink.float;

const over = 0.02;
const blow_most = 420;
const spark_most = 160;
/// a blow lies in front of who stands a little below it, the wheel on its cuts, sparks on that
pub const near = 3;

pub fn add(pane: Pane, purse: *Purse) void {
    const wheel = pane.wheel;
    for (0..wheel.marks.len) |back| {
        const index = (wheel.next_mark + wheel.marks.len - 1 - back) % wheel.marks.len;
        const mark = &wheel.marks[index];
        if (Pane.frames_of(mark, pane.tick)) |age| shown(pane, purse, mark, age);
    }
    grinds(pane, purse);
    for (pane.hung) |foot| if (foot) |at| hangs(pane, purse, at);
}

// sparks where one hangs on the teeth, more as it gets hotter
fn hangs(pane: Pane, purse: *Purse, foot: [2]f64) void {
    const hub = pane.hub(pane.wheel.at, 0);
    const way = [2]f64{ foot[0] - hub[0], foot[1] - 6 - hub[1] };
    const long = @max(1, trig.hypot(way[0], way[1]));
    const spot = [2]f64{ hub[0] + 6 * way[0] / long, hub[1] + 6 * way[1] / long };
    sawn.grind(pane.c, spot, pane.t, .{
        .power = 0.4 + 0.3 * pane.wheel.heat,
        .aim = -82,
        .level = pane.level,
        .floor = foot[1],
    });
    purse.pay(@floatCast(@max(foot[1], pane.wheel.at[1]) + near), spark_most, .{});
}

// the way it runs as an angle of the screen, folded to -90 .. 90
fn slope(way: [2]f32) f64 {
    const deg = std.math.radiansToDegrees(trig.atan2(way[1], way[0]));
    if (deg > 90) return deg - 180;
    return if (deg < -90) deg + 180 else deg;
}

// 1 right, -1 left, 0 down or up the screen
fn leans(way: [2]f32) f64 {
    if (@abs(way[0]) < 0.4) return 0;
    return if (way[0] < 0) -1 else 1;
}

fn shown(pane: Pane, purse: *Purse, mark: *const Wheel.Mark, age: usize) void {
    const line = Pane.px64(mark.foot);
    const at = [2]f64{ mark.at[0], mark.at[1] - mark.up };
    const front = mark.foot[1] + near;
    switch (mark.kind) {
        .gnaw => {},
        .bite, .last => {
            if (mark.driven) return stamped(pane, purse, mark, age);
            const lean: f64 = if (mark.way[0] < 0) -1 else 1;
            const last = mark.kind == .last;
            const warm = float(mark.warm);
            const plain = slope(mark.way);
            const size = if (last) 15 + 3 * warm else 9 + @min(3, float(mark.nth % 4));
            const tilt: f64 = if (last) 0 else -20 * lean;
            hits(pane, at, age, .{
                .size = size,
                .deg = (plain + tilt) * lean,
                .level = pane.level,
                .seed = mark.seed,
                .lean = lean,
                .line = line[1],
                .floor = line[1],
            });
            purse.pay(front, blow_most, .{});
        },
        .clap => {
            for ([2]f64{ -1, 1 }) |side| hits(pane, at, age, .{
                .size = 30,
                .deg = -82,
                .level = pane.level,
                .seed = mark.seed + @as(usize, if (side > 0) 5 else 0),
                .lean = side,
                .line = line[1],
                .floor = line[1],
            });
            purse.pay(front, blow_most * 2, .{});
        },
        .caught => {
            const hub = pane.hub(mark.at, 4);
            cyborg_ink.click(pane.c, hub, age, .snow);
            flecks.throw(pane.c, hub, age, mark.seed, .{
                .level = pane.level,
                .n = 3,
                .aim = -90,
                .fan = 60,
                .speed = 3,
                .floor = pane.feet[1],
            });
            purse.pay(front, spark_most, .{});
        },
        .drop, .shove => {
            flecks.dust(pane.c, line, age, mark.seed, .{ .n = 3, .lean = 0, .floor = line[1] });
            purse.pay(front, spark_most, .{});
        },
        .plate => {
            wheel_bite.plate(pane.c, line, age);
            purse.pay(front, spark_most, .{});
        },
        .loose => {
            const go = leans(mark.way);
            flecks.dust(pane.c, line, age, mark.seed, .{ .n = 5, .lean = -go, .floor = line[1] });
            flecks.throw(pane.c, .{ line[0], line[1] - 2 }, age, mark.seed, .{
                .level = pane.level,
                .n = 8,
                .aim = if (go == 0) -90 else sided(go > 0, -155, -25),
                .fan = 22,
                .speed = 5,
                .floor = line[1],
            });
            purse.pay(front, spark_most, .{});
        },
        .fire, .drinks => {
            const size: f64 = if (mark.kind == .fire) 22 else 15;
            cyborg_ink.burst(pane.c, pane.hub(mark.at, 0), age, mark.seed, size, &.{
                .snow,
                wheel_rim.accents[pane.level][1],
                wheel_rim.accents[pane.level][2],
                wheel_rim.accents[pane.level][3],
            });
            purse.pay(mark.foot[1] - over, spark_most, .{});
        },
        // it went cold: it lies there and smokes
        .dies => {
            for (0..3) |k| if (age >= k * 4) {
                const x = line[0] + 4 * float(k) - 4;
                const y = line[1] - 4 - 1.1 * float(age - k * 4);
                cyborg_ink.puff(pane.c, x, y, 2.6, age - k * 4, 16, mark.seed + k, line[1]);
            };
            purse.pay(front, spark_most, .{});
        },
    }
}

// a last cut as wide as the foe would hide him where it runs over his body: it is his own height
fn hits(pane: Pane, at: [2]f64, age: usize, hit: sawn.Hit) void {
    pane.over(at);
    sawn.struck(pane.c, pane.layer, at, age, hit);
}

fn stamped(pane: Pane, purse: *Purse, mark: *const Wheel.Mark, age: usize) void {
    const met = [2]f64{ mark.at[0], mark.at[1] - mark.up - 3 };
    const bite: wheel_bite.Blow = .{
        .age = age,
        .level = pane.level,
        .seed = mark.seed,
        .nth = mark.nth,
        .last = mark.kind == .last,
        .lean = leans(mark.way),
        .heavy = mark.big,
        .floor = mark.foot[1],
    };
    if (age < wheel_bite.lives) {
        wheel_bite.behind(pane.c, met, bite);
        purse.pay(mark.foot[1] - over, blow_most, .{});
    }
    wheel_bite.front(pane.c, met, bite, 3);
    purse.pay(mark.foot[1] + near, spark_most, .{});
}

/// what a blow lights, px round it
pub fn flash(mark: *const Wheel.Mark, age: usize) f32 {
    const size: f32, const long: f32 = switch (mark.kind) {
        .last => .{ 34, 7 },
        .clap => .{ 60, 10 },
        .loose => .{ 40, 6 },
        .bite, .gnaw, .drop, .shove, .caught, .dies, .plate, .fire, .drinks => return 0,
    };
    const u = @as(f32, @floatFromInt(age)) / long;
    return if (u < 1) size * (1 - 0.6 * u * u) else 0;
}

const Rub = struct { spot: [2]f64, power: f64, aim: f64 };

// sparks where the rim rubs now, and what flew off it these last frames
fn grinds(pane: Pane, purse: *Purse) void {
    const wheel = pane.wheel;
    const since = (pane.tick -| wheel.since) / Pane.tick_frames;
    const halves = [2]?[2]f32{ wheel.at, wheel.half };
    for (halves, 0..) |half, k| if (half) |at| {
        const rub = rubs(pane, at) orelse continue;
        const floor: f64 = at[1];
        sawn.grind(pane.c, rub.spot, pane.t + k, .{
            .power = rub.power,
            .aim = rub.aim,
            .level = pane.level,
            .floor = floor,
        });
        for (0..@min(12, since + 1)) |back| {
            const born = pane.t - back;
            if ((born + k) % 2 == 1) continue;
            flecks.throw(pane.c, rub.spot, back, born, .{
                .level = pane.level,
                .n = if (pane.level == 1) 1 else 2,
                .aim = rub.aim,
                .fan = 26,
                .speed = 3.4 + rub.power,
                .floor = floor,
            });
        }
        purse.pay(at[1] + near + 3 * over, blow_most, .{});
    };
}

fn sided(right: bool, on_right: f64, on_left: f64) f64 {
    return if (right) on_right else on_left;
}

fn rubs(pane: Pane, at: [2]f32) ?Rub {
    const wheel = pane.wheel;
    const hub = pane.hub(at, wheel.climbed(pane.tick));
    // away from him
    const side: f64 = if (at[0] < pane.feet[0]) -1 else 1;
    const across = @abs(at[0] - pane.feet[0]) >= @abs(at[1] - pane.feet[1]) * 0.6;
    const right = side > 0;
    return switch (wheel.phase) {
        .sleeps => .{
            .spot = .{ hub[0] + 2 * side, hub[1] + 6 },
            .power = 0.4 + 0.2 * @min(3, wheel.heat),
            .aim = if (across) sided(right, -25, -155) else -70,
        },
        .saws => .{
            .spot = if (across)
                .{ hub[0] - 4 * side, hub[1] + 1 }
            else
                .{ hub[0], hub[1] + @as(f64, if (at[1] < pane.feet[1]) 4 else -4) },
            .power = 1.2 + 0.2 * @min(3, wheel.heat),
            .aim = if (across) sided(right, -45, -135) else -90,
        },
        .grinds => .{
            .spot = .{ hub[0] + 5 * side, hub[1] + 2 },
            .power = 1.6,
            .aim = if (across) sided(right, -150, -30) else -90,
        },
        .climbs => .{
            .spot = .{ hub[0] + 6 * side, hub[1] },
            .power = 1.8,
            .aim = sided(right, -112, -68),
        },
        .home, .rolls, .comes, .claps, .returns, .tows, .drives, .shoved, .winds, .loose => null,
    };
}

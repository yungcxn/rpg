//! the shots the staff's wheel met: on its rim, falling into the grass, thrown back, flung ahead

const SheetStrip = @import("engine:sheet/Strip.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const staff_rim = @import("../../../../art/form/cyborg/staff/rim.zig");
const shaft = @import("../../../../art/form/cyborg/staff/shaft.zig");
const staff_fire = @import("../../../../art/form/cyborg/staff/staff_fire.zig");
const Caught = @import("../../../../system/weapon/Staff/Caught.zig");
const hand_grip = @import("../hand_grip.zig");

const float = cyborg_ink.float;

/// those that turn with the wheel round `hub`, or run from there to the staff's point
pub fn turning(pen: anytype, caught: *const Caught, hub: [2]f64, dir: SheetStrip.Dir) void {
    const sense: f64 = if (dir == .left or dir == .down) -1 else 1;
    for (&caught.shots) |*shot| {
        const deg = hand_grip.turned(dir, 15 * float(shot.rode) - 6);
        if (shot.phase == .rides) staff_rim.carried(pen, hub, deg, sense);
        if (shot.phase != .gathers) continue;
        const u = float(shot.age) / Caught.gather_ticks;
        const on = shaft.tip(hub, deg + sense * 15 * float(shot.age), staff_rim.radius);
        staff_rim.ball(pen, cyborg_ink.mix(on, over(shot), u * u));
    }
}

/// those off the wheel, and the light a leaf throws as it meets one
pub fn loose(pen: anytype, caught: *const Caught, tick: u32) void {
    for (&caught.shots, 0..) |*shot, seed| {
        const at = over(shot);
        const age = shot.age / 2;
        const way = [2]f64{ shot.way[0], shot.way[1] };
        switch (shot.phase) {
            .none, .gathers => {},
            .rides => met(pen, at, shot, seed),
            .lies => {
                if (shot.rode == 0) met(pen, at, shot, seed);
                const ahead: f64 = if (way[0] < 0) -1 else 1;
                staff_rim.knocked(pen, .{ shot.at[0], shot.at[1] }, shot.up, ahead, age, tick / 2);
            },
            .flies => {
                const long: f64 = if (shot.level == 2) 14 else @min(60, 5 * float(shot.age));
                const from = [2]f64{ at[0] - way[0] * long, at[1] - way[1] * long };
                const thick: f64 = if (shot.level == 2) 2 else 1;
                const dies: usize = if (shot.level == 2) 1 else 2 + @min(3, age / 4);
                shaft.lance(pen, from, way, long, dies, thick, shot.level);
                if (shot.level == 2) {
                    staff_rim.ball(pen, at);
                } else staff_rim.spit(pen, at, way, tick / 2, true);
            },
        }
    }
}

fn over(shot: *const Caught.Shot) [2]f64 {
    return .{ shot.at[0], shot.at[1] - shot.up };
}

fn met(pen: anytype, at: [2]f64, shot: *const Caught.Shot, seed: usize) void {
    const age = shot.age / 2;
    const ramp = shaft.accents[shot.level].rays;
    if (age < 5) staff_fire.rays(pen, at, age, .{ .n = 6, .r = 5, .ramp = ramp });
    staff_fire.shed(pen, at, age, .{
        .ground = shot.at[1],
        .n = 3,
        .seed = seed + 20,
        .dir = if (shot.way[0] < 0) -150 else -30,
        .spread = 70,
        .far = 14,
        .level = shot.level,
    });
}

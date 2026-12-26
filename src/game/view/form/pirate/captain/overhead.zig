//! his ship behind all that stands, her guns' fire before her; what flies down over all, him too

const Lookout = @import("Lookout.zig");
const her_room = @import("her_room.zig");
const broadside = @import("../../../../art/form/pirate/captain/broadside.zig");
const sky_ball = @import("../../../../art/form/pirate/captain/sky_ball.zig");

const before_all = 10_000;
const under_all = 9_999;

/// over what lies flat, under all that stands
pub fn behind_all(seen: *const Lookout) void {
    const captain = seen.captain;
    const pen = seen.begin();
    if (captain.ship_there()) |ship| ship.draw(pen, &her_room.sky);
    for (&captain.guns.list) |*shot| {
        const age = shot.age(seen.tick) orelse continue;
        const size = 0.7 + 0.15 * @as(f64, @floatFromInt(shot.ball.level));
        broadside.flame(pen, shot.ball, size, age);
    }
    seen.put_aloft(seen.cam[1] - under_all);
}

pub fn over_all(seen: *const Lookout) void {
    const captain = seen.captain;
    // down in the field each ploughs on at its own line: thrown_up.zig
    const pen = seen.begin();
    for (&captain.guns.list) |*shot| {
        const age = shot.age(seen.tick) orelse continue;
        if (age <= broadside.flies) broadside.draw(pen, shot.ball, age);
    }
    for (&captain.falls.list) |*fall| if (fall.age(seen.tick)) |age|
        sky_ball.draw(pen, fall.shown(Lookout.soles_px), age);
    seen.put_aloft(seen.cam[1] + before_all);
}

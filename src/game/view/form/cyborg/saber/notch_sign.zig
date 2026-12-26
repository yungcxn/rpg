//! a heavy held: light drawn in along the blade, a white knot runs out of the hilt at each notch

const Player = @import("../../../../Player.zig");
const Saber = @import("../../../../system/weapon/Saber.zig");
const bite_ticks = @import("../../../../art/form/cyborg/saber/bite_ticks.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const impact = @import("../../../../art/form/cyborg/saber/impact.zig");
const SaberFist = @import("Fist.zig");

const float = cyborg_ink.float;

const Notch = struct { nth: usize, age: usize };

// the last one reached, frames since
fn last(player: *const Player) ?Notch {
    const held = Saber.held_for(player) orelse return null;
    var found: ?Notch = null;
    for (bite_ticks.notches, 1..) |from, nth| {
        if (held >= from) found = .{ .nth = nth, .age = (held - from) / SaberFist.frame_ticks };
    }
    return found;
}

/// all of the blade is white for a moment, longer the farther he is
pub fn flashes(player: *const Player) bool {
    const notch = last(player) orelse return false;
    return notch.age < notch.nth;
}

/// px the grass is lit as a notch is reached
pub fn light(player: *const Player) ?f32 {
    const notch = last(player) orelse return null;
    const full = notch.nth == bite_ticks.full_notch;
    if (notch.age > 5 and !full) return null;
    const wide: f32 = @floatFromInt(16 + 10 * notch.nth);
    return wide - 3 * @as(f32, @floatFromInt(@min(5, notch.age)));
}

pub fn add(fist: SaberFist, hand: [2]f64, deg: f64, reach: f64) void {
    const player = &fist.game.player;
    const t: usize = (Saber.held_for(player) orelse return) / SaberFist.frame_ticks;
    const ramp = impact.ramps[fist.level];
    const pen = fist.pen();
    // the point, or where the blade goes into the ground
    const whole = cyborg_ink.polar(hand, deg, reach);
    const side = fist.dir == .right or fist.dir == .left;
    const room = fist.feet[1] - 2 - hand[1];
    const down = whole[1] - hand[1];
    const share = if (side and down > @max(1, room)) @max(0, room) / down else 1;
    const tip = cyborg_ink.mix(hand, whole, share);
    const notch = last(player);
    const full = notch != null and notch.?.nth == bite_ticks.full_notch;
    if (!full) for (0..5) |k| {
        const age = (t + k * 5) % 9;
        const far = 17 * (1 - float(age) / 9);
        if (far < 3) continue;
        const way = cyborg_ink.noise(k + t / 9 * 3, 4);
        const goal = cyborg_ink.mix(hand, tip, 0.25 + 0.7 * way);
        const from = -170 + 160 * cyborg_ink.noise(k * 5 + t / 9, 7);
        const near = cyborg_ink.polar(goal, from, far);
        const end = cyborg_ink.polar(goal, from, far + 3 + far * 0.2);
        const tone = ramp[if (age > 4) 0 else 1];
        cyborg_ink.line(pen, near[0], near[1], end[0], end[1], &.{tone});
    };
    const reached = notch orelse return;
    if (reached.age <= 4) {
        const at = cyborg_ink.mix(hand, tip, float(reached.age) / 4);
        const r = 3 + float(reached.nth) - float(reached.age) * 0.5;
        cyborg_ink.star(pen, at[0], at[1], r + 1, r, &.{ .snow, ramp[1] });
    } else if (full) {
        // as long as it gets: the point keeps a star that breathes
        const r: f64 = if ((reached.age / 3) % 2 == 0) 3 else 2;
        cyborg_ink.star(pen, tip[0], tip[1], r + 1, r, &.{ .snow, ramp[1] });
    }
}

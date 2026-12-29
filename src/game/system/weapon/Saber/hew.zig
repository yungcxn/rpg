//! the saber's hew: it sticks, he leans it through and boots them off it; the turn after that

const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fight_form_cyborg_saber = @import("../../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../../art/form/cyborg/saber/bite_ticks.zig");
const Context = @import("../Context.zig");
const Staff = @import("../Staff.zig");
const foe = @import("../foe.zig");
const point = @import("../point.zig");
const biting = @import("biting.zig");
const Saber = @import("../Saber.zig");
const LiveWire = @import("LiveWire.zig");
const fight_hit = @import("../../fight/hit.zig");

const steps_px = 5;
/// px he leans on between two bites, never in one
const leans_px = 1;
/// a big one stands the boot: that throws him back
const pushed_px = 11;
const pushed_ticks = 3;
const behind_px = 34;
/// a boot into nobody: the blade goes round free, no kick
const missed_ticks = 14;

pub fn hews(saber: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    const own = bite_ticks.hew.of(gain, saber.notch);
    const ticks = player.mode_ticks;
    if (ticks + 1 == own[0]) biting.steps_in(scene, steps_px);
    if (saber.nth >= own.len) return after_boot(saber, context);
    const leans = saber.nth > 0 and saber.nth < own.len - 1 and ticks + 1 < own[saber.nth];
    if (leans) biting.steps_in(scene, leans_px);
    const bite = biting.cuts(saber, context, own, bite_ticks.hew.slot, .{
        .tip = biting.reach_of(saber, player),
        .harm = biting.harm_of(saber, &fight_form_cyborg_saber.boot_harm[gain]),
        .weight = .big,
    });
    if (bite != .none and saber.fed > 0) biting.marks_feet(saber, scene, .heels);
    if (bite != .last) return;
    if (saber.fed == 0) {
        player.mode_ticks += missed_ticks;
        return;
    }
    boots(saber, context);
}

fn boots(saber: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const harm = player.spec().damage / 2;
    const feet = fixed.px_float(player.feet_middle());
    const way = player.dir.ahead();
    saber.leave(scene, .{
        .kind = .boot,
        .at = .{ feet[0] + way[0] * 14, feet[1] + way[1] * 14 - 9 },
        .ground = feet[1] + way[1] * 14,
    });
    const wall = walled(saber, context);
    LiveWire.say(scene, "boot", 0);
    // without the turn after it the boot is the last of a held one
    const full = saber.notch == bite_ticks.full_notch;
    if (full and wall == null and player.gain < 2 and saber.struck.count() > 0) {
        saber.wire.ends(true);
    } else LiveWire.say(scene, "tear", 0);
    var each = saber.struck.iterator(.{});
    var kicked = false;
    while (each.next()) |i| {
        if (i >= scene.mobs.n or !foe.light(scene.mobs, i)) continue;
        off_the_boot(saber, context, @intCast(i), harm, &kicked);
    }
    saber.stuck = .empty;
    if (wall == null) return;
    // the boot goes through it into the small one at its back
    const from = biting.distance(scene, wall.?);
    const box = Staff.ahead_of(player, from + 2, from + behind_px, 10);
    fight_hit.hit_objects(scene, box, .light);
    var passed = saber.struck;
    while (biting.in_reach(scene, box, player.dir, passed)) |target| {
        passed.set(point.bit(target));
        if (point.stops(scene, target)) continue;
        biting.strikes(saber, context, target, .{
            .harm = harm,
            .poise = 2,
            .weight = .light,
            .kind = .boot,
            .tip = from + behind_px,
        });
        return off_the_boot(saber, context, @intCast(target.mob), harm, &kicked);
    }
}

// the second level's is a ball, the first one of them; the rest fly
fn off_the_boot(saber: *Saber, context: Context, mob: u8, harm: u16, kicked: *bool) void {
    const player = context.scene.player;
    if (player.gain == 1 and !kicked.*) {
        kicked.* = true;
        return saber.row.kicks(context, mob, player.dir, harm);
    }
    biting.throw(saber, context, mob, .{ .px = 58, .up = 11, .ticks = 32, .harm = harm });
}

// the big one that stood it, the dummy too
fn walled(saber: *const Saber, context: Context) ?point.Target {
    const scene = context.scene;
    for (0..scene.mobs.n) |i| {
        const target: point.Target = .{ .mob = @intCast(i) };
        const stood = saber.struck.isSet(i) and point.stops(scene, target);
        if (stood and point.stands(scene, target)) return target;
    }
    return if (saber.struck.isSet(point.bit(.dummy))) .dummy else null;
}

fn after_boot(saber: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    if (saber.fed == 0) return;
    const wall = walled(saber, context) != null;
    if (!wall and player.gain < 2) return;
    const age = player.mode_ticks - bite_ticks.hew.slot;
    if (wall and age <= pushed_ticks) {
        const now: i32 = @intCast(age);
        biting.goes(scene, @divTrunc(pushed_px * (now - 1), pushed_ticks) -
            @divTrunc(pushed_px * now, pushed_ticks));
    }
    if (age == bite_ticks.turns_after) saber.goes_on(context, fight_form_cyborg_saber.turns);
}

/// ticks he shows each side of himself
const side_ticks = 2;

/// once round with the freed blade: who stands at his back first, then the one before him
pub fn turns(saber: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const ticks = player.mode_ticks;
    if (ticks == 0) LiveWire.say(scene, "turn", 0);
    if (ticks / side_ticks < 3) {
        const order = [4]SheetStrip.Dir{ .up, .left, .down, .right };
        const first = for (order, 0..) |dir, k| {
            if (dir == player.dir) break k + 1;
        } else unreachable;
        player.arms.looks = order[(first + ticks / side_ticks) % order.len];
    }
    const far: i32 = @intFromFloat(bite_ticks.sweep(saber.notch) * bite_ticks.turns_wider);
    const harm = biting.harm_of(saber, &fight_form_cyborg_saber.turn_harm[player.gain]);
    var blow: biting.Blow = .{
        .from = -far,
        .tip = -3,
        .side = far - 4,
        .harm = .{ .small = harm.last, .last = harm.last },
        .poise = biting.breaking,
        .weight = .heavy,
    };
    if (ticks == bite_ticks.turn_back) {
        _ = biting.bites(saber, context, blow, false);
        // away from him, whichever side they stand
        var each = saber.stuck.iterator(.{});
        while (each.next()) |i| biting.throw(saber, context, @intCast(i), .{
            .px = 40,
            .up = 11,
            .ticks = 30,
            .behind = true,
        });
        saber.stuck = .empty;
    }
    if (ticks != bite_ticks.turn_front) return;
    blow.from = -2;
    blow.tip = far;
    blow.weight = .big;
    if (biting.bites(saber, context, blow, true) > 0) {
        saber.wire.ends(saber.notch == bite_ticks.full_notch);
    }
    for (0..scene.mobs.n) |i| {
        if (!saber.struck.isSet(i) or !scene.mobs.alive(i) or foe.light(scene.mobs, i)) continue;
        biting.keeps_down(scene, i, ripped_ticks[player.gain]);
        const feet = fixed.px_float(scene.mobs.feet(i));
        saber.leave(scene, .{ .kind = .rip, .at = .{ feet[0], feet[1] - 24 }, .ground = feet[1] });
        LiveWire.say(scene, "rip", 0);
    }
    biting.throws(saber, context, .{ .px = 40, .up = 11, .ticks = 30 });
}

/// the last level's horn stays up
const ripped_ticks = [bite_ticks.levels]u16{ 24, 24, 48 };

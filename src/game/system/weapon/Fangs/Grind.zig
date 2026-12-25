//! what the spinner's ring does with whom it touches: marks him, or picks him up and round

const Grind = @This();

// level 2: marked, all burst as he stops
scarred: Mobs.Set = .empty,
since: u32 = 0,
// level 3: small ones carried round him
carried: [most]Carried = @splat(.{}),

const std = @import("std");
const trig = @import("engine:trig.zig");
const fixed = @import("engine:fixed.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Scene = @import("../../Scene.zig");
const foe = @import("../foe.zig");

const most = 2;
/// px: the way round him, flat as the ring is
const wide = 36;
const deep = 14;
const round_ticks = 44;
const pull_px = 6;

const Carried = struct { live: bool = false, mob: u8 = 0, turn: f32 = 0, strays: u8 = 0 };

/// whether `touch` will mark or pick up one of these anew
pub fn takes(self: *const Grind, scene: Scene, met: Mobs.Set) bool {
    if (scene.player.gain == 1) return met.differenceWith(self.scarred).count() > 0;
    if (scene.player.gain != 2) return false;
    var left = met;
    var room = false;
    for (self.carried) |one| {
        if (one.live) left.unset(one.mob) else room = true;
    }
    var each = left.iterator(.{});
    return while (each.next()) |i| {
        if (room and hangs(scene.mobs, i)) break true;
    } else false;
}

/// those the ring touched since the last half turn
pub fn touch(self: *Grind, scene: Scene, struck: Mobs.Set) void {
    if (scene.player.gain == 1) {
        if (self.scarred.count() == 0) self.since = scene.tick;
        self.scarred.setUnion(struck);
        return;
    }
    if (scene.player.gain != 2) return;
    var met = struck.iterator(.{});
    while (met.next()) |i| {
        if (scene.mobs.alive(i) and hangs(scene.mobs, i)) self.pick(scene, i);
    }
}

fn hangs(mobs: *const Mobs, i: usize) bool {
    return foe.light(mobs, i) and !foe.slips(mobs, i);
}

fn pick(self: *Grind, scene: Scene, i: usize) void {
    for (self.carried) |one| if (one.live and one.mob == i) return;
    for (&self.carried) |*one| {
        if (one.live) continue;
        const off = fixed.to_float(scene.mobs.middle(i) - scene.player.feet_middle());
        const starts = trig.atan2(off[1] * wide / deep, off[0]);
        one.* = .{ .live = true, .mob = @intCast(i), .turn = @floatCast(starts) };
        return;
    }
}

/// a tick round, the way the ring goes
pub fn turn(self: *Grind, scene: Scene) void {
    for (&self.carried) |*one| {
        if (!one.live) continue;
        one.turn -= std.math.tau / @as(f32, round_ticks);
        const off = fixed.from_floats(.{
            @floatCast(trig.cos(one.turn) * wide),
            @floatCast(trig.sin(one.turn) * deep),
        });
        const to = scene.player.feet_middle() + off;
        const step = pull_px * fixed.one;
        one.live = foe.keeps(scene, one.mob, to, step, &one.strays, foe.strays_most);
    }
}

/// he stopped or was stopped: nothing marked, nobody carried
pub fn clear(self: *Grind) void {
    self.* = .{};
}

//! the skull off the flag: straight ahead, into the first foe that stands there, then ash

phase: Phase = .none,
// ticks into the phase
age: u16 = 0,
// the ground under it, subpixels, and px over it
at: @Vector(2, i32) = .{ 0, 0 },
lift: f32 = 0,
dir: SheetStrip.Dir = .right,
// px from its line to the pole's head it left, gone in its first ticks
off: f32 = 0,
gone_px: f32 = 0,
level: u2 = 0,
// a step of the white went with it; none: small, dark, nobody comes
lit: bool = false,
prey: ?u8 = null,

const Skull = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const world_grid = @import("../../../world/grid.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const fight_hit = @import("../../fight/hit.zig");
const fight_form_pirate_flag = @import("../../../fight/form/pirate/flag.zig");
const foe = @import("../foe.zig");
const Scene = @import("../../Scene.zig");
const FlagDin = @import("Din.zig");

pub const Phase = enum { none, flies, bites, ash };

/// how it starts: before his feet and over the ground
const start_px = 16;
const start_lift = 21.0;
const low_lift = 7.0;
const sinks_ticks = 18;
const slowest = 1.0;
const fastest = 2.7;
const quickens = 1.131;
/// px a tick, by the ticks it has flown; it keeps the last
const paces = paces: {
    var table: [10]f32 = undefined;
    for (&table, 0..) |*pace, tick| {
        pace.* = @min(fastest, slowest * std.math.pow(f32, quickens, tick));
    }
    std.debug.assert(table[table.len - 1] == fastest);
    break :paces table;
};
const bites_from = 10;
const farthest = 104;
const dark_way = 14;
const lane = 12;
const behind = 6;
const ahead = 9;
const bite_ticks = [3]u16{ 26, 34, 38 };
const dark_harm = 6;
const shove_every = 8;
const shove = fixed.sub(0.7);
/// it caves in, then its flakes go home and it is on the cloth again
pub const ash_ticks = 12;
pub const home_ticks = 26;

/// what a tick of it came to, for the crew: it bit its prey or it is over
pub const News = enum { none, bit, over };

/// `off`: px across his line where the pole's head is
pub fn let_go(scene: Scene, off: f32, lit: bool) Skull {
    const player = scene.player;
    return .{
        .phase = .flies,
        .at = player.feet_middle() + along(player.dir, start_px),
        .lift = start_lift,
        .dir = player.dir,
        .off = off,
        .level = if (lit) player.gain else 0,
        .lit = lit,
    };
}

fn along(dir: SheetStrip.Dir, px: i32) @Vector(2, i32) {
    return dir.way() * @as(@Vector(2, i32), @splat(px * fixed.one));
}

pub fn out(self: *const Skull) bool {
    return self.phase != .none;
}

pub fn step(self: *Skull, scene: Scene) News {
    const age = self.age;
    self.age += 1;
    return switch (self.phase) {
        .none => .none,
        .flies => self.flies(scene, age),
        .bites => self.bites(scene, age),
        .ash => {
            if (age >= ash_ticks + home_ticks) self.phase = .none;
            return .none;
        },
    };
}

/// nothing holds it any more: it falls where it is
pub fn crumble(self: *Skull, scene: Scene) void {
    if (self.phase != .flies and self.phase != .bites) return;
    if (self.lit) FlagDin.say_from(scene, "bite_ash", self.level, 0, self.at);
    self.phase = .ash;
    self.age = 0;
}

fn flies(self: *Skull, scene: Scene, age: u16) News {
    const ticks: f32 = @floatFromInt(age);
    const pace = paces[@min(age, paces.len - 1)];
    const sunk = @min(1, ticks / sinks_ticks);
    self.lift = start_lift + (low_lift - start_lift) * sunk;
    self.off *= 0.8;
    fight_hit.hit_objects(scene, fixed.box_about(self.at, .{ 16, 12 }), .flown);
    // a foe right before him waits for its jaw to open: it never passes one
    if (self.met(scene.mobs)) |i| {
        return if (!self.lit or age >= bites_from) self.bite(scene, i) else .none;
    }
    self.at += fixed.from_floats(@as(@Vector(2, f32), @floatFromInt(self.dir.way())) *
        @as(@Vector(2, f32), @splat(pace)));
    self.gone_px += pace;
    const most: f32 = if (self.lit) farthest else dark_way;
    const box = fixed.box_about(self.at, .{ 6, 4 });
    const walled = world_grid.Tiles.first_solid_in(scene.solid, box) != null;
    if (!walled and self.gone_px < most) return .none;
    self.crumble(scene);
    return .over;
}

// the nearest foe before its teeth
fn met(self: *const Skull, mobs: *const Mobs) ?usize {
    var best: ?usize = null;
    var near: i32 = std.math.maxInt(i32);
    const way = self.dir.way();
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const to = fixed.px(mobs.feet(i) - self.at);
        const on = @reduce(.Add, to * way);
        const across = @abs(to[0] * way[1]) + @abs(to[1] * way[0]);
        const half = @divTrunc(mobs.body_of(i)[2], 2);
        if (across > lane or on < -behind or on > ahead + half or on >= near) continue;
        near = on;
        best = i;
    }
    return best;
}

fn bite(self: *Skull, scene: Scene, i: usize) News {
    const harm = if (self.lit) fight_form_pirate_flag.bite_harm[self.level] else dark_harm;
    const from = self.at - along(self.dir, start_px);
    _ = fight_hit.hit_mob(scene, i, .flown, harm, 1, from, null);
    if (!self.lit) {
        self.crumble(scene);
        return .over;
    }
    self.prey = @intCast(i);
    self.phase = .bites;
    self.age = 0;
    return .bit;
}

// it hangs on and grinds: a small foe is held and shoved
fn bites(self: *Skull, scene: Scene, age: u16) News {
    const mobs = scene.mobs;
    const i = self.prey.?;
    if (age >= bite_ticks[self.level] or !mobs.alive(i)) {
        self.crumble(scene);
        return .over;
    }
    FlagDin.chews(scene, self.level, self.at);
    const front = @divTrunc(mobs.body_of(i)[2], 2);
    self.at = mobs.feet(i) - along(self.dir, front);
    if (!foe.light(mobs, i)) return .none;
    const step_px: i32 = if (age % shove_every == 0) shove else 0;
    foe.hold(scene, i, mobs.middle(i) + along(self.dir, 1), step_px);
    return .none;
}

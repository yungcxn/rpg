//! what goes off the umbrella's tip: drops one after another, five melted the umbrella of light

const Flight = @This();

drops: [most]Drop = @splat(.{}),
next: u8 = 0,
great: Great = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Shots = @import("../../../entity/Shots.zig");
const world_grid = @import("../../../world/grid.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Staff = @import("../Staff.zig");
const Umbrella = @import("../Umbrella.zig");
const fight_form_cyborg_umbrella = @import("../../../fight/form/cyborg/umbrella.zig");
const point = @import("../point.zig");

const most = 4;
// px ahead of his feet it is on the ground as it leaves the tip
const tip_px = 22;
/// from its ground to where it is seen: his fist, so the tip, is not over his feet's middle
const lifts: std.EnumArray(SheetStrip.Dir, [2]f32) = .init(.{
    .right = .{ 5, -5 },
    .left = .{ -6, -5 },
    .down = .{ -6, -4 },
    .up = .{ 6, -9 },
});
const drop_speed = 6;
const drop_far = 110;
const great_speed = 6;
const great_far = 100;
// only a cloth of the third level melts
const great_level = 2;
/// the ticks it saws at, open, and what each takes; then it breaks into its spans
const saws = [_]Saw{
    .{ .at = 0, .harm = 10, .poise = 1 },
    .{ .at = 8, .harm = 10, .poise = 1 },
    .{ .at = 16, .harm = 26, .poise = 4 },
};
pub const open_ticks = 24;
const Saw = struct { at: u16, harm: u16, poise: u8 };

/// its ground px, the way it goes, the px left to it; `last` of its volley it hurls
pub const Drop = struct {
    live: bool = false,
    last: bool = false,
    // which of its volley it is, from 0
    nth: u8 = 0,
    level: u2 = 0,
    dir: SheetStrip.Dir = .right,
    age: u16 = 0,
    left: f32 = 0,
    at: [2]f32 = .{ 0, 0 },
};

pub const Great = struct {
    phase: enum { none, flies, saws } = .none,
    dir: SheetStrip.Dir = .right,
    age: u16 = 0,
    left: f32 = 0,
    at: [2]f32 = .{ 0, 0 },
    struck: Shots.Struck = .empty,

    // shut it goes through the small ones, a big one, a wall or its way's end opens it
    fn step(self: *Great, umbrella: *Umbrella, context: Context) void {
        switch (self.phase) {
            .none => return,
            .flies => {
                self.age += 1;
                self.left -= great_speed;
                go(&self.at, self.dir, great_speed);
                self.passes(umbrella, context, around(self.at, 7));
                const ends = self.left <= 0 or walled(context.scene, self.at);
                if (self.phase == .flies and ends) self.opens(umbrella, context);
            },
            .saws => {
                self.age += 1;
                self.saws_at(umbrella, context);
                if (self.age >= open_ticks) self.phase = .none;
            },
        }
    }

    fn passes(self: *Great, umbrella: *Umbrella, context: Context, box: [4]i32) void {
        const scene = context.scene;
        while (point.nearest(scene, box, self.dir, self.struck)) |target| {
            self.struck.set(point.bit(target));
            if (point.stops(scene, target)) return self.opens(umbrella, context);
            point.strike(context, target, .{
                .harm = fight_form_cyborg_umbrella.moves.arm_heavy3.damage,
                .poise = 2,
                .weight = .light,
                .from = fixed.from_floats(back_of(self.at, self.dir)),
                .hurls = self.dir.way(),
            });
            umbrella.leaves_at(scene, .splash, target);
            Umbrella.heard(scene, "hit1", great_level, self.at, self.struck.count());
        }
    }

    fn opens(self: *Great, umbrella: *Umbrella, context: Context) void {
        self.phase = .saws;
        self.age = 0;
        self.saws_at(umbrella, context);
        // on open ground the cloth is heard to snap open
        if (self.struck.count() > 0) return;
        Umbrella.heard(context.scene, "open", great_level, self.at, 0);
    }

    fn saws_at(self: *Great, umbrella: *Umbrella, context: Context) void {
        const saw = for (saws) |one| {
            if (one.at == self.age) break one;
        } else return;
        const last = saw.at == saws[saws.len - 1].at;
        self.struck = .empty;
        const box = around(self.at, 18);
        while (point.nearest(context.scene, box, self.dir, self.struck)) |target| {
            self.struck.set(point.bit(target));
            point.strike(context, target, .{
                .harm = saw.harm,
                .poise = saw.poise,
                .weight = if (last) .heavy else .light,
                .from = fixed.from_floats(back_of(self.at, self.dir)),
                .hurls = if (last) self.dir.way() else null,
            });
            umbrella.leaves_at(context.scene, if (last) .burst else .saw, target);
        }
        if (self.struck.count() == 0) return;
        const scene = context.scene;
        if (last) {
            Umbrella.heard(scene, "last", great_level, self.at, 0);
        } else if (saw.at == 0) {
            Umbrella.heard(scene, "hit2", great_level, self.at, 0);
        } else Umbrella.heard(scene, "hit3", great_level, self.at, 0);
    }
};

pub fn sends(self: *Flight, umbrella: *Umbrella, context: Context, last: bool) void {
    const player = context.scene.player;
    const drop = &self.drops[self.next];
    self.next = (self.next + 1) % most;
    drop.* = .{
        .live = true,
        .last = last,
        .nth = umbrella.sent,
        .level = player.gain,
        .dir = player.dir,
        .left = drop_far,
        .at = before(context.scene, tip_px),
    };
    // who stands closer than the tip
    const box = Staff.ahead_of(player, 0, tip_px + 4, 6);
    if (point.nearest(context.scene, box, drop.dir, .empty)) |target| {
        bursts(drop, umbrella, context, target);
    }
}

pub fn sends_great(self: *Flight, umbrella: *Umbrella, context: Context) void {
    const player = context.scene.player;
    self.great = .{
        .phase = .flies,
        .dir = player.dir,
        .left = great_far,
        .at = before(context.scene, tip_px),
    };
    self.great.passes(umbrella, context, Staff.ahead_of(player, 0, tip_px + 6, 8));
}

pub fn stops(self: *Flight) void {
    for (&self.drops) |*drop| drop.live = false;
    self.great.phase = .none;
}

pub fn step(self: *Flight, umbrella: *Umbrella, context: Context) void {
    const scene = context.scene;
    for (&self.drops) |*drop| {
        if (!drop.live) continue;
        drop.age += 1;
        drop.left -= drop_speed;
        go(&drop.at, drop.dir, drop_speed);
        const box = around(drop.at, 4);
        if (point.nearest(scene, box, drop.dir, .empty)) |target| {
            bursts(drop, umbrella, context, target);
        } else if (drop.left <= 0 or walled(scene, drop.at)) {
            drop.live = false;
            const at = seen(drop.at, drop.dir);
            umbrella.leave(scene, .{ .kind = .spent, .at = at, .ground = drop.at[1] });
        }
    }
    self.great.step(umbrella, context);
}

fn bursts(drop: *Drop, umbrella: *Umbrella, context: Context, target: point.Target) void {
    drop.live = false;
    const harm = fight_form_cyborg_umbrella.moves.arm_heavy2.damage + drop.level;
    point.strike(context, target, .{
        .harm = harm,
        .poise = 2,
        .weight = if (drop.last) .heavy else .light,
        .from = fixed.from_floats(back_of(drop.at, drop.dir)),
        .hurls = if (drop.last) drop.dir.way() else null,
    });
    umbrella.leaves_at(context.scene, .splash, target);
    const scene = context.scene;
    if (drop.last and drop.nth == 0) {
        Umbrella.heard(scene, "hit_great", drop.level, drop.at, 0);
    } else if (drop.last) {
        Umbrella.heard(scene, "last", drop.level, drop.at, 0);
    } else if (drop.nth == 0) {
        Umbrella.heard(scene, "hit1", drop.level, drop.at, 0);
    } else Umbrella.heard(scene, "hit2", drop.level, drop.at, drop.nth);
}

/// where what goes off his tip is seen, `ground` its ground px
pub fn seen(ground: [2]f32, dir: SheetStrip.Dir) [2]f32 {
    const lift = lifts.get(dir);
    return .{ ground[0] + lift[0], ground[1] + lift[1] };
}

fn before(scene: Scene, far: f32) [2]f32 {
    var at: [2]f32 = fixed.px_float(scene.player.feet_middle());
    go(&at, scene.player.dir, far);
    return at;
}

fn go(at: *[2]f32, dir: SheetStrip.Dir, far: f32) void {
    const ahead = dir.ahead();
    at.* = .{ at[0] + ahead[0] * far, at[1] + ahead[1] * far };
}

fn back_of(at: [2]f32, dir: SheetStrip.Dir) [2]f32 {
    var out = at;
    go(&out, dir, -24);
    return out;
}

fn around(at: [2]f32, wide: i32) [4]i32 {
    const x: i32 = @intFromFloat(@round(at[0]));
    const y: i32 = @intFromFloat(@round(at[1]));
    return .{ x - wide, y - wide - 4, 2 * wide, 2 * wide + 4 };
}

fn walled(scene: Scene, at: [2]f32) bool {
    const x: i32 = @intFromFloat(@round(at[0]));
    const y: i32 = @intFromFloat(@round(at[1]));
    return world_grid.Tiles.first_solid_in(scene.solid, .{ x - 2, y - 2, 4, 3 }) != null;
}

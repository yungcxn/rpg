//! the splinters the cleave drives out of a foe: spears into those behind it, crowns that burst

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Shots = @import("../../../entity/Shots.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fight_form_cyborg_saber = @import("../../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../../art/form/cyborg/saber/bite_ticks.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Staff = @import("../Staff.zig");
const point = @import("../point.zig");
const biting = @import("biting.zig");
const Saber = @import("../Saber.zig");
const LiveWire = @import("LiveWire.zig");

const Splinters = @This();

/// a spear on its way from one foe to the next, then the crown it grows into there
const Spear = struct {
    live: bool = false,
    // ticks until it is there, or bursts; what it is meant for
    left: u16 = 0,
    mob: u8 = 0,
    crown: bool = false,
    // how many more foes it is handed on to
    hands: u8 = 0,
    great: bool = false,
    // px, the ground it left
    from: [2]f32 = .{ 0, 0 },
};

pub const most = 3;
const far_px = 120;
const side_px = 12;
const pushed: biting.Throw = .{ .px = 30, .up = 9, .ticks = 24 };
const burst_px = [2]i32{ 20, 28 };

spears: [most]Spear = @splat(.{}),
// whom they have been through since they left the blade
been: Shots.Struck = .empty,
dir: SheetStrip.Dir = .right,
level: u2 = 0,

/// the last bite sends them off: level 1 none, 2 one each into the next in line, 3 one that is
/// handed on; more of them the longer it was held
pub fn leaves(self: *Splinters, saber: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    self.* = .{ .been = saber.struck, .dir = player.dir, .level = player.gain };
    if (player.gain == 0) return;
    const full = saber.notch == bite_ticks.full_notch;
    const root = cloven(saber, scene);
    const spears: usize = if (full and player.gain == 1) most else 1;
    for (self.spears[0..spears], 1..) |*spear, k| {
        const mob = self.next(context) orelse return;
        spear.* = .{
            .live = true,
            .left = bite_ticks.spear * @as(u16, @intCast(k)),
            .mob = mob,
            .hands = @intFromBool(full and player.gain == 2),
            .from = root,
        };
    }
}

// where they come out: the nearest one the blade is in, never his own middle
fn cloven(saber: *const Saber, scene: Scene) [2]f32 {
    var near: i32 = std.math.maxInt(i32);
    var out = fixed.px_float(scene.player.feet_middle());
    for (0..scene.mobs.n) |i| {
        if (!saber.struck.isSet(i)) continue;
        const far = biting.distance(scene, .{ .mob = @intCast(i) });
        if (far >= near) continue;
        near = far;
        out = fixed.px_float(scene.mobs.feet(i));
    }
    return out;
}

// the next one in line, small or big, that none of them was in
fn next(self: *Splinters, context: Context) ?u8 {
    const scene = context.scene;
    const box = Staff.ahead_at(scene.player.feet_middle(), self.dir, 0, far_px, side_px);
    while (biting.in_reach(scene, box, self.dir, self.been)) |target| {
        self.been.set(point.bit(target));
        switch (target) {
            .mob => |i| return @intCast(i),
            .dummy, .object => {},
        }
    }
    return null;
}

pub fn step(self: *Splinters, saber: *Saber, context: Context) void {
    const scene = context.scene;
    for (&self.spears) |*spear| {
        if (!spear.live) continue;
        spear.left -= 1;
        // a crown holds on to one that died under it, a spear on its way finds nobody
        if (spear.mob >= scene.mobs.n or (!spear.crown and !scene.mobs.alive(spear.mob))) {
            spear.live = false;
            continue;
        }
        if (spear.left > 0) continue;
        if (spear.crown) {
            self.bursts(saber, context, spear);
        } else self.arrives(saber, context, spear);
    }
}

fn arrives(self: *Splinters, saber: *Saber, context: Context, spear: *Spear) void {
    const grows = self.level == 2;
    LiveWire.heard(context.scene, "spear", fixed.px_float(context.scene.mobs.feet(spear.mob)), 0);
    biting.strikes(saber, context, .{ .mob = spear.mob }, .{
        .harm = fight_form_cyborg_saber.spear_harm[self.level],
        .poise = 2,
        .weight = .light,
        .kind = .spear,
        .tip = far_px,
    });
    if (!grows) {
        spear.live = false;
        return biting.throw(saber, context, spear.mob, pushed);
    }
    const ticks = bite_ticks.crowns[@intFromBool(spear.great)];
    biting.keeps_down(context.scene, spear.mob, ticks);
    const feet = fixed.px_float(context.scene.mobs.feet(spear.mob));
    saber.leave(context.scene, .{
        .kind = .crown,
        .at = .{ feet[0], feet[1] - 8 },
        .ground = feet[1],
        .nth = @intFromBool(spear.great),
        .size = @floatFromInt(ticks),
    });
    spear.crown = true;
    spear.left = ticks;
}

fn bursts(self: *Splinters, saber: *Saber, context: Context, spear: *Spear) void {
    const scene = context.scene;
    const great = @intFromBool(spear.great);
    const at = scene.mobs.feet(spear.mob);
    const feet = fixed.px_float(at);
    saber.leave(scene, .{ .kind = .burst, .at = .{ feet[0], feet[1] - 8 }, .ground = feet[1] });
    saber.wire.adds(.{ .blow = if (spear.great) .crown_great else .crown, .at = feet });
    saber.wire.soon(scene, .breaks, feet);
    const px = burst_px[great];
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        if (i != spear.mob and !fixed.within(scene.mobs.feet(i), at, px * fixed.one)) continue;
        biting.hits(saber, context, .{ .mob = @intCast(i) }, .{
            .harm = fight_form_cyborg_saber.crown_harm[great],
            .poise = 3,
            .weight = .heavy,
            .from = at,
        });
    }
    biting.throw(saber, context, spear.mob, pushed);
    spear.live = false;
    if (spear.hands == 0) return;
    self.been.set(spear.mob);
    const mob = self.next(context) orelse return;
    spear.* = .{ .live = true, .left = bite_ticks.spear, .mob = mob, .great = true, .from = feet };
}

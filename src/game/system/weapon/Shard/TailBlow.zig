//! the third level's own: as a light goes ahead the oldest shape he holds strikes who is behind him

const TailBlow = @This();

live: bool = false,
ticks: u16 = 0,
shape: fight_form_alien_shard.Shape = .crab,
mob: u8 = 0,
/// the way he looked as it left the others
dir: SheetStrip.Dir = .right,
/// the near side of whom it strikes, px from his feet as he looks right
to: [2]f32 = .{ 0, 0 },
/// where that one stands on the ground, px down from his feet
foot: f32 = 0,

const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Plumb = @import("../Plumb.zig");
const Scene = @import("../../Scene.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const fight_form_alien_shard = @import("../../../fight/form/alien/shard.zig");
const fight_hit = @import("../../fight/hit.zig");
const tail_blow = @import("../../../art/form/alien/tail_blow.zig");

/// ticks into a light it leaves
pub const leaves_at = 4;
const harm = 10;
/// px behind his feet, px to each side
const near = 2;
const far = 72;
const lane = 16;
/// px of its way it strikes, round whom it is for
const strikes_before = 12;
const strikes_past = 14;

pub fn frame(self: *const TailBlow) usize {
    return self.ticks / 2;
}

/// it is at whom it strikes: its metal lights the ground there
pub fn is_there(self: *const TailBlow) bool {
    const now = self.frame();
    return self.live and now >= tail_blow.strikes_at and now < tail_blow.home_from;
}

/// nobody there: it stays with the others
pub fn leaves(self: *TailBlow, scene: Scene, shape: fight_form_alien_shard.Shape) void {
    if (self.live) return;
    const mob = nearest(scene) orelse return;
    self.* = .{ .live = true, .shape = shape, .mob = mob, .dir = scene.player.dir };
    self.aims(scene);
}

fn nearest(scene: Scene) ?u8 {
    const back = -scene.player.dir.way();
    var best: i32 = far * fixed.one;
    var found: ?u8 = null;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        const off = scene.mobs.feet(i) - scene.player.feet_middle();
        const along = off[0] * back[0] + off[1] * back[1];
        const across = @abs(off[0] * back[1] + off[1] * back[0]);
        if (along < near * fixed.one or along > best or across > lane * fixed.one) continue;
        best = along;
        found = @intCast(i);
    }
    return found;
}

pub fn step(self: *TailBlow, scene: Scene) void {
    if (!self.live) return;
    if (self.ticks == 2 * tail_blow.strikes_at) self.strikes(scene);
    if (self.ticks < 2 * tail_blow.strikes_at) self.aims(scene);
    self.ticks += 1;
    self.live = self.ticks < 2 * tail_blow.frames;
}

fn aims(self: *TailBlow, scene: Scene) void {
    const i = self.mob;
    if (i >= scene.mobs.n or !scene.mobs.alive(i)) return;
    const off = fixed.to_float(scene.mobs.feet(i) - scene.player.feet_middle());
    const half: f32 = @floatFromInt(@divTrunc(scene.mobs.row(i).body[2], 3));
    self.foot = off[1];
    self.to = switch (self.dir) {
        .right => .{ off[0] + half, off[1] - 14 },
        .left => .{ half - off[0], off[1] - 14 },
        .down => .{ off[0], off[1] - 6 },
        .up => .{ off[0], off[1] - 16 },
    };
}

fn strikes(self: *TailBlow, scene: Scene) void {
    const player = scene.player;
    const out = if (self.dir == .left or self.dir == .right) @abs(self.to[0]) else @abs(self.foot);
    const along: i32 = @intFromFloat(out);
    const box = Plumb.box_to(.{
        .ahead = along + strikes_past,
        .back = strikes_before - along,
        .side = lane,
    }, player, self.dir.opposite());
    scene.sounds.insert(.swing);
    // a wall stands between
    if (box[2] <= 1 or box[3] <= 1) return;
    const from = player.feet_middle();
    var met: Mobs.Set = .empty;
    var each = scene.mobs.meet(box, .body, &met);
    while (each.next()) |i| {
        met.set(i);
        // the world holds for the blow before him alone
        _ = fight_hit.hit_mob(scene, i, .flown, harm, 1, from, .thud);
    }
    fight_hit.hit_objects(scene, box, .light);
}

//! a booted shell as a ball: it stops dead in the next small foe, that one flies on, down the row

const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Context = @import("../Context.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Shots = @import("../../../entity/Shots.zig");
const Staff = @import("../Staff.zig");
const foe = @import("../foe.zig");
const point = @import("../point.zig");
const biting = @import("biting.zig");
const Saber = @import("../Saber.zig");
const fight_hit = @import("../../fight/hit.zig");

const Row = @This();

ball: ?u8 = null,
left: u16 = 0,
harm: u16 = 0,
dir: SheetStrip.Dir = .right,
// those that have flown
been: Shots.Struck = .empty,

const flight_ticks = 22;
const flight_px = 78;
const touch_px = 16;
const side_px = 10;

pub fn kicks(self: *Row, context: Context, mob: u8, dir: SheetStrip.Dir, harm: u16) void {
    self.* = .{ .harm = harm, .dir = dir };
    self.sends(context, mob);
}

fn sends(self: *Row, context: Context, mob: u8) void {
    const scene = context.scene;
    self.ball = null;
    self.been.set(mob);
    if (!scene.mobs.alive(mob)) return;
    scene.mobs.grab(mob, scene.player.feet_middle(), flight_ticks);
    foe.wind(scene, mob, flight_ticks * 2);
    const push = Mobs.push_for(flight_px * fixed.one);
    const way = self.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
    if (!scene.mobs.hurl(mob, fixed.scale(way, push))) return;
    self.ball = mob;
    self.left = flight_ticks;
}

pub fn step(self: *Row, saber: *Saber, context: Context) void {
    const scene = context.scene;
    const mob = self.ball orelse return;
    self.left -= 1;
    if (self.left == 0 or !scene.mobs.reeling(mob)) {
        self.ball = null;
        return;
    }
    const box = Staff.ahead_at(scene.mobs.feet(mob), self.dir, 1, touch_px, side_px);
    fight_hit.hit_objects(scene, box, .flown);
    const target = point.nearest(scene, box, self.dir, self.been) orelse return;
    const at = fixed.px_float(scene.mobs.feet(mob));
    saber.leave(scene, .{
        .kind = .ball,
        .at = .{ at[0], at[1] - 7 },
        .ground = at[1],
        .mob = if (target == .mob) @intCast(target.mob) else null,
    });
    saber.wire.adds(.{ .blow = .ball, .nth = self.been.count(), .at = at });
    // it lies where it met the next one
    scene.mobs.aim[mob] = .{ 0, 0 };
    self.ball = null;
    self.been.set(point.bit(target));
    for ([_]point.Target{ .{ .mob = mob }, target }) |struck| biting.hits(saber, context, struck, .{
        .harm = self.harm,
        .poise = 2,
        .weight = .light,
        .from = scene.player.feet_middle(),
    });
    switch (target) {
        .mob => |i| if (foe.light(scene.mobs, i)) self.sends(context, @intCast(i)),
        .dummy, .object => {},
    }
}

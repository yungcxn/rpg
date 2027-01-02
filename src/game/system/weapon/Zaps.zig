//! the thunder scroll's charge at work: a charged mob zaps the nearest other mob in its reach

// kb/design/combat.txt magic: the stacks set how often and how far, only the zapped mob is hurt;
// each zap leaves a lightning arc the view draws for a few ticks, re-forked as it flickers;
// who hangs on the alien's nerve is wired: its charge runs along it toward him, the first one's out
// of it to a free one, so the nearest to him stays the most shocked
const Scene = @import("../Scene.zig");
const fixed = @import("engine:fixed.zig");
const fight_hit = @import("../fight/hit.zig");
const Status = @import("../../entity/Status.zig");
const Sewn = @import("Nerve/Sewn.zig");
const Rng = @import("engine:Rng.zig");

const arc_salt = 0x300;

const Zaps = @This();

pub const max = 8;
pub const ticks = 8;
pub const charge_hp = 10;
const sparks = 6;

pub const Arc = struct {
    // its ends in subpixels
    from: @Vector(2, i32) = .{ 0, 0 },
    to: @Vector(2, i32) = .{ 0, 0 },
    age: u8 = ticks,
    seed: u16 = 0,
    // a strike's column: drawn two px wide
    bold: bool = false,

    pub fn live(self: Arc) bool {
        return self.age < ticks;
    }
};

arcs: @import("engine:data/pool.zig").Of(Arc, max) = .{},

/// every charged mob whose zap comes due strikes the nearest other living mob in its reach, one on
/// the `wire` the one before it
pub fn step(self: *Zaps, scene: Scene, wire: *const Sewn) void {
    for (&self.arcs.items) |*zap_arc| zap_arc.age +|= 1;
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const reach = scene.statuses.zap(Status.Carrier.mob(i)) orelse continue;
        const from = mobs.middle(i);
        const j = target(scene, i, wire, from, reach) orelse continue;
        self.strike(scene, from, j);
    }
}

fn target(scene: Scene, i: usize, wire: *const Sewn, from: @Vector(2, i32), reach: i32) ?usize {
    const wired = wire.has(i);
    if (wired orelse 0 > 0) {
        const before = wire.links[wired.? - 1].mob;
        return if (scene.mobs.alive(before)) before else null;
    }
    const Zapper = struct { i: usize, wire: ?*const Sewn };
    const zapper: Zapper = .{ .i = i, .wire = if (wired != null) wire else null };
    return scene.mobs.nearest(from, reach, zapper, struct {
        fn is_spared(own: Zapper, j: usize) bool {
            return j == own.i or (own.wire != null and own.wire.?.has(j) != null);
        }
    }.is_spared);
}

/// a lightning arc drawn from `from` to `to` for a few ticks (the oldest makes room); bold for a
/// strike's column
pub fn arc(
    self: *Zaps,
    scene: Scene,
    from: @Vector(2, i32),
    to: @Vector(2, i32),
    bold: bool,
) void {
    const seed: u16 = @truncate(Rng.hash(scene.tick, arc_salt +% @as(u32, self.arcs.next)));
    self.arcs.take().* = .{ .from = from, .to = to, .age = 0, .seed = seed, .bold = bold };
}

fn strike(self: *Zaps, scene: Scene, from: @Vector(2, i32), j: usize) void {
    const to_at = scene.mobs.middle(j);
    self.arc(scene, from, to_at, false);
    const foot = scene.mobs.foot_y(j);
    const ground = @Vector(2, i32){ to_at[0], foot };
    const height = fixed.float_of(foot - to_at[1]);
    scene.parts.burst(.zap, ground, height, sparks, 1.2, 1.8);
    scene.parts.emit(.arc, ground, height, .{ 0, 0, 0 });
    scene.play_at(.charge_zap, to_at[0]);
    _ = fight_hit.drain(scene, j, charge_hp, .zap);
}

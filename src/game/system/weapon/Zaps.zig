//! the thunder scroll's charge at work: a charged mob zaps the nearest other mob in its reach

// kb/design/combat.txt magic: the stacks set how often and how far, only the zapped mob is hurt;
// each zap leaves a lightning arc the view draws for a few ticks, re-forked as it flickers
const Scene = @import("../Scene.zig");
const engine_fixed = @import("engine:fixed.zig");
const fight_hit = @import("../fight/hit.zig");
const EntityStatus = @import("../../entity/Status.zig");
const EngineRng = @import("engine:Rng.zig");

const arc_salt = 0x300;

const Zaps = @This();

pub const max = 8;
pub const ticks = 8;
pub const charge_hp = 10;
const sparks = 6;

pub const Arc = struct {
    // its ends in subpixels
    from: engine_fixed.Vec = .{ 0, 0 },
    to: engine_fixed.Vec = .{ 0, 0 },
    age: u8 = ticks,
    seed: u16 = 0,
    // a strike's column: drawn two px wide
    bold: bool = false,

    pub fn live(self: Arc) bool {
        return self.age < ticks;
    }
};

arcs: @import("engine:data/Pool.zig").Pool(Arc, max) = .{},

/// every charged mob whose zap comes due strikes the nearest other living mob in its reach
pub fn step(self: *Zaps, scene: Scene) void {
    for (&self.arcs.items) |*zap_arc| zap_arc.age +|= 1;
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const reach = scene.statuses.zap(EntityStatus.Carrier.mob(i)) orelse continue;
        const from = mobs.middle(i);
        const j = nearest(scene, i, from, reach) orelse continue;
        self.strike(scene, from, j);
    }
}

fn nearest(scene: Scene, i: usize, from: engine_fixed.Vec, reach: f32) ?usize {
    return scene.mobs.nearest(from, engine_fixed.from_float(reach), i, struct {
        fn is_zapper(zapper: usize, j: usize) bool {
            return j == zapper;
        }
    }.is_zapper);
}

/// a lightning arc drawn from `from` to `to` for a few ticks (the oldest makes room); bold for a
/// strike's column
pub fn arc(
    self: *Zaps,
    scene: Scene,
    from: engine_fixed.Vec,
    to: engine_fixed.Vec,
    bold: bool,
) void {
    const seed: u16 = @truncate(EngineRng.hash(scene.tick, arc_salt +% @as(u32, self.arcs.next)));
    self.arcs.take().* = .{ .from = from, .to = to, .age = 0, .seed = seed, .bold = bold };
}

fn strike(self: *Zaps, scene: Scene, from: engine_fixed.Vec, j: usize) void {
    const to_at = scene.mobs.middle(j);
    const to = engine_fixed.to_float(to_at);
    self.arc(scene, from, to_at, false);
    const foot = engine_fixed.float_of(scene.mobs.foot_y(j));
    scene.parts.burst(.zap, .{ to[0], foot }, foot - to[1], sparks, 1.2, 1.8);
    scene.parts.emit(.arc, .{ to[0], foot }, foot - to[1], .{ 0, 0, 0 });
    scene.play_at(.charge_zap, to_at[0]);
    _ = fight_hit.drain(scene, j, charge_hp, .zap);
}

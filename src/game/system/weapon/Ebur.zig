//! Ebur in play: the arrows, their aim and levels, the back step, the perfect release
const engine_fixed = @import("engine:fixed.zig");
const std = @import("std");
const fight_shot = @import("../fight/shot.zig");
const fight_hit = @import("../fight/hit.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const fight_weapon_ebur = @import("../../fight/weapon/ebur.zig");
const Scene = @import("../Scene.zig");
const EntityShots = @import("../../entity/Shots.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const Context = @import("Context.zig");
const aim = @import("aim.zig");

const Ebur = @This();

// kb/design/weapons.txt Ebur: a single arrow bends onto prey this near the facing; a level adds a
// tile of flight to every arrow
const pull_degrees = 20;
const tile = engine_shader_layout.tile_px;
// px ahead of the feet and over them the arrow leaves the bow
const bow_ahead = 6;

// the perfect release: let go within this many ticks of the full draw, the piercing shot strikes
// double and the world holds a heavy blow's stop
pub const perfect_ticks = 8;
pub const perfect_damage = 2;

// ticks the heavy key has drawn the charge so far (0: not drawing); the piercing shot reads it
// as it goes off
drawn: u32 = 0,
// the mob the riposte's arrow went at: it stays down past the riposte's end, as a blade's does
riposted: ?u8 = null,

/// the arrows leave on the move's first active tick; no move strikes a blade
pub fn blade(self: *Ebur, context: Context, box: ?[4]f32) ?[4]f32 {
    const scene = context.scene;
    const player = scene.player;
    const shooting = context.held == .ebur and player.mode == .attack;
    if (!shooting) return box;

    const spec = player.spec();
    if (!spec.out(player.mode_ticks)) return null;
    if (player.mode_ticks == spec.windup and spec.damage > 0) self.loose(scene, spec);
    return null;
}

fn loose(self: *Ebur, scene: Scene, spec: fight_combat.Spec) void {
    const player = scene.player;
    const move = player.move;
    const gain = scene.skilltree.blade_gain(.ebur);
    const kind = arrow_of(move, gain);
    const reach = engine_fixed.from_float(spec.reach + tile * @as(f32, @floatFromInt(gain)));

    var damage = fight_combat.leveled(spec.damage, gain);
    if (move == .charged and self.released_perfect()) {
        damage *= perfect_damage;
        fight_hit.deepen(scene, .big, 0);
    }

    const ahead = player.dir.way() * @as(engine_fixed.Vec, @splat(bow_ahead));
    const ground = player.feet_middle() + engine_fixed.from_px(ahead);
    const up = EntityShots.specs.getPtrConst(kind).up;
    const from = ground - engine_fixed.from_px(.{ 0, up });
    const least = @cos(std.math.degreesToRadians(@as(f32, pull_degrees)));
    const prey = aim.nearest_ahead(scene, least, reach);
    if (move == .riposte) self.riposted = aim.mob(prey);
    const way = aim.toward(scene, prey, ground);

    // a volley's arrows aim evenly across the sweep at the move's reach: the shares and the reach
    // all times `last`, so no divide
    const count: i32 = fight_weapon_ebur.arrows(move, gain);
    const last = @max(1, count - 1);
    const far = engine_fixed.scale(way, engine_fixed.from_float(spec.reach) * last);
    const across = engine_fixed.Vec{ -way[1], way[0] };
    const half_sweep = engine_fixed.from_float(spec.sweep / 2);
    for (0..@intCast(count)) |k| {
        const share = if (count == 1) 0 else 2 * @as(i32, @intCast(k)) - last;
        const turned = engine_fixed.unit(far + engine_fixed.scale(across, half_sweep * share));
        fight_shot.shoot(scene, kind, .player, from, turned, damage);
        scene.shots.skip(scene.shots.n - 1, skipped(kind, reach));
    }
}

fn released_perfect(self: *const Ebur) bool {
    const full = fight_class.by_weapon.getPtrConst(.ebur).charge.full;
    return self.drawn >= full and self.drawn < full + perfect_ticks;
}

/// what a move looses at a level: level 3 light arrows, level 2's volley and piercing shot slow,
/// the piercing shot its long arrow
pub fn arrow_of(move: fight_combat.Move, gain: u2) EntityShots.Kind {
    if (move == .charged) return switch (gain) {
        0 => .piercing,
        1 => .piercing_slow,
        2, 3 => .light_piercing,
    };
    return switch (gain) {
        0 => .arrow,
        1 => if (move == .heavy) .arrow_slow else .arrow,
        2, 3 => .light_arrow,
    };
}

// the ticks of flight an arrow skips so it reaches `reach` px: its kind flies its farthest at the
// top level
fn skipped(kind: EntityShots.Kind, reach: i32) u16 {
    const speed = EntityShots.specs.getPtrConst(kind).speeds[0];
    // a float temporary: a divide by the kind's speed
    const left: f32 = @floatFromInt(@max(0, EntityShots.flight(kind) - reach));
    return @intFromFloat(left / @as(f32, @floatFromInt(speed)));
}

/// the draw counted while the charge holds; the second heavy steps back a tile as it looses; the
/// riposted mob stays down past the riposte's end
pub fn step(self: *Ebur, context: Context, _: ?[4]f32) void {
    const scene = context.scene;
    const player = scene.player;
    const attacking = context.held == .ebur and player.mode == .attack;
    const move = if (attacking) player.move else null;

    if (move == .charge) self.drawn = player.mode_ticks else if (move != .charged) self.drawn = 0;
    if (move == .heavy2) {
        player.niche.hops_back = true;
        _ = player.hop_back(player.spec(), scene.solid);
    }
    if (move != .riposte) self.riposted = null;
    if (move == .riposte) if (self.riposted) |i| {
        const left: u16 = @intCast(player.spec().total() - player.mode_ticks);
        scene.mobs.keep_down(i, left + fight_combat.riposte_lead);
    };
}

pub fn reset(self: *Ebur, _: Context) void {
    self.* = .{};
}

// the arrows reach their top level's flight
comptime {
    const top = 2 * tile;
    if (EntityShots.flight(.arrow) < engine_fixed.sub(fight_weapon_ebur.range + top))
        @compileError("arrows fall short");
    if (EntityShots.flight(.piercing) < engine_fixed.sub(fight_weapon_ebur.pierce_range + top))
        @compileError("the piercing shot falls short");
}

//! Ebur in play: the arrows, their aim and levels, the back step, the perfect release
const fixed = @import("engine:fixed.zig");
const std = @import("std");
const fight_shot = @import("../fight/shot.zig");
const fight_hit = @import("../fight/hit.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const fight_weapon_ebur = @import("../../fight/weapon/ebur.zig");
const Scene = @import("../Scene.zig");
const Shots = @import("../../entity/Shots.zig");
const layout = @import("engine:shader/layout.zig");
const Context = @import("Context.zig");
const aim = @import("aim.zig");
const recipe = @import("recipe");

const Lofted = @import("Ebur/Lofted.zig");

const Ebur = @This();

// kb/design/weapons.txt Ebur: a single arrow bends onto prey this near the facing; a level adds a
// tile of flight to every arrow
pub const pull_degrees = 20;
const tile = layout.tile_px;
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
// what the second light shot into the sky and what it left in the ground
lofted: Lofted = .{},

/// the arrows leave on the move's first active tick; no move strikes a blade
pub fn blade(self: *Ebur, context: Context, box: ?[4]i32) ?[4]i32 {
    const scene = context.scene;
    const player = scene.player;
    const shooting = context.held == .ebur and player.mode == .attack;
    if (!shooting) return box;

    const spec = player.spec();
    if (!spec.out(player.mode_ticks)) return null;
    if (player.mode_ticks == spec.windup and spec.damage > 0) self.loose(scene, spec);
    return null;
}

fn loose(self: *Ebur, scene: Scene, spec: combat.Spec) void {
    const player = scene.player;
    const move = player.move;
    const gain = scene.skilltree.blade_gain(.ebur);
    const kind = arrow_of(move, gain);
    const reach = (spec.reach + tile * @as(i32, gain)) * fixed.one;

    const strings = fight_weapon_ebur.bows[gain];
    scene.sounds.insert(if (move == .charged) strings.loose_heavy else strings.loose);
    var damage = combat.leveled(spec.damage, gain);
    if (move == .charged and self.released_perfect()) {
        damage *= perfect_damage;
        fight_hit.deepen(scene, .big, 0);
        scene.sounds.insert(strings.perfect);
    }
    if (fight_weapon_ebur.lofts(move)) {
        self.lofted.loose(scene, gain, damage, move == .arm_light1);
        scene.play_at(Shots.specs.getPtrConst(kind).launch.?, player.feet_middle()[0]);
    }
    if (move == .light2) return;

    const ahead = player.dir.way() * @as(@Vector(2, i32), @splat(bow_ahead));
    const ground = player.feet_middle() + fixed.from_px(ahead);
    const arrow = Shots.specs.getPtrConst(kind);
    const bow = ground - fixed.from_px(.{ 0, arrow.up });
    const least = @cos(std.math.degreesToRadians(@as(f32, pull_degrees)));
    const prey = aim.nearest_ahead(player, scene.mobs, least, reach);
    if (move == .riposte) self.riposted = aim.mob(prey);
    const way = aim.toward(scene, prey, ground);

    // the arrows leave evenly over the move's arc, the middle one on `way`, each a tick's flight
    // short of the bow: they fly before they are first drawn, so they are first seen on the bow
    const spread = fight_weapon_ebur.spread(move, gain);
    const skip = skipped(kind, reach);
    const first = Shots.speed_at(arrow, skip + 1);
    const last: f32 = @floatFromInt(spread.arrows - 1);
    const apart = if (spread.arrows == 1) 0 else std.math.degreesToRadians(spread.degrees) / last;
    for (0..spread.arrows) |k| {
        const turn = (@as(f32, @floatFromInt(k)) - last / 2) * apart;
        const turned = fixed.rotate(way, fixed.turn_of(turn));
        fight_shot.shoot(scene, kind, .player, bow - fixed.scale(turned, first), turned, damage);
        scene.shots.skip(scene.shots.n - 1, skip);
    }
}

fn released_perfect(self: *const Ebur) bool {
    const full = class.by_weapon.getPtrConst(.ebur).charge.full;
    return self.drawn >= full and self.drawn < full + perfect_ticks;
}

fn bow_of(scene: Scene) ?fight_weapon_ebur.Bow {
    if (scene.player.fighter() != .ebur) return null;
    return fight_weapon_ebur.bows[scene.skilltree.blade_gain(.ebur)];
}

/// the air drawn in while the draw is held (system/player/sound.zig charge_growl)
pub fn breath(scene: Scene) ?recipe.Id {
    return if (bow_of(scene)) |bow| bow.breath else null;
}

/// the ring as the draw comes full, the star's (system/player/sound.zig charge_ready)
pub fn ready(scene: Scene) ?recipe.Id {
    return if (bow_of(scene)) |bow| bow.ready else null;
}

/// what a move looses at a level: level 3 light arrows, level 2's volley and piercing shot slow,
/// the fan and the volley their slower arrows, the piercing shot its long arrow
pub fn arrow_of(move: combat.Move, gain: u2) Shots.Kind {
    if (move == .charged) return switch (gain) {
        0 => .piercing,
        1 => .piercing_slow,
        2, 3 => .light_piercing,
    };
    if (gain == 1 and move == .heavy) return .fan_ember_arrow;
    const fanned = fight_weapon_ebur.spread(move, gain).arrows > 1;
    return switch (gain) {
        0, 1 => if (fanned) .fan_arrow else .arrow,
        2, 3 => if (fanned) .fan_light_arrow else .light_arrow,
    };
}

// the ticks of flight an arrow skips so it reaches `reach` subpixels: its kind flies its
// farthest at the top level
fn skipped(kind: Shots.Kind, reach: i32) u16 {
    const speed = Shots.specs.getPtrConst(kind).speeds[0];
    // a float temporary: a divide by the kind's speed
    const left: f32 = @floatFromInt(@max(0, Shots.flight(kind) - reach));
    return @intFromFloat(left / @as(f32, @floatFromInt(speed)));
}

/// after the mobs moved: what comes down strikes them where they stand
pub fn after_mobs(self: *Ebur, context: Context) void {
    self.lofted.step(context.scene);
}

/// the draw counted while the charge holds; the second heavy steps back a tile as it looses; the
/// riposted mob stays down past the riposte's end
pub fn step(self: *Ebur, context: Context, _: ?[4]i32) void {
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
        scene.mobs.keep_down(i, left + combat.riposte_lead);
    };
}

pub fn reset(self: *Ebur, _: Context) void {
    self.* = .{};
}

// the arrows reach their top level's flight
comptime {
    const top = 2 * tile;
    const arrows = [_]Shots.Kind{
        .arrow, .light_arrow, .fan_arrow, .fan_ember_arrow, .fan_light_arrow,
    };
    for (arrows) |kind|
        if (Shots.flight(kind) < fixed.sub(fight_weapon_ebur.range + top))
            @compileError("arrows fall short");
    if (Shots.flight(.piercing) < fixed.sub(fight_weapon_ebur.pierce_range + top))
        @compileError("the piercing shot falls short");
}

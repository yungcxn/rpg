//! Back To Ashes, the fire scroll: twin fireballs, the held bomb, the fire circle

// kb/design/combat.txt magic round 2: the attack key throws two small fireballs in a narrow V, held
// it lets go the inferno bomb (lobbed, burning as it flies, bursting where it comes down); the
// heavy lights or puts out a circle of flames turning round the player, drawing mana while it burns
const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const fight_shot = @import("../fight/shot.zig");
const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const fight_hit = @import("../fight/hit.zig");
const fight_burn = @import("../fight/burn.zig");
const EntityShots = @import("../../entity/Shots.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const EntityDummy = @import("../../entity/Dummy.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const overworld = @import("../../overworld.zig");
const entity_mob = @import("../../entity/mob.zig");
const Context = @import("Context.zig");

const Fire = @This();

const bomb_out = 8;
const gather_every = 4;
// the twin balls leave this far apart in angle and px across, from the hands
const twin_spread = 0.12;
const twin_apart = 2;
// the fire circle: a ring of flames on the ground round the feet (its reach across and down,
// the band a body burns in), a slow turn's ticks, the mana a second it draws, ticks before the
// ring catches the same mob again
const circle_flames = 12;
pub const circle_px = 24;
const circle_px_y = 14;
const circle_band = 0.35;
const circle_turn = 240;
const circle_mana_s = 3;
const circle_again = 40;

on: bool = false,
turn: u16 = 0,
next_catch: [entity_mob.max]u32 = @splat(0),
dummy_next_catch: u32 = 0,

/// the attack key
pub fn twin(scene: Scene) void {
    const way = scene.player.dir.way();
    const at = thrown_from(scene, .fire_ball);
    for ([_]i32{ -1, 1 }) |side| {
        const turn = twin_turn * engine_fixed.Vec{ 1, side };
        const dir = engine_fixed.rotate(engine_fixed.from_px(way), turn);
        const apart = side * engine_fixed.sub(twin_apart);
        const from = at + engine_fixed.Vec{ -way[1] * apart, way[0] * apart };
        fight_shot.shoot(scene, .fire_ball, .player, from, dir, scene.player.spec().damage);
    }
}

const twin_turn = engine_fixed.turn_of(twin_spread);

// its middle in the air `bomb_out` px ahead of the feet
fn thrown_from(scene: Scene, kind: EntityShots.Kind) engine_fixed.Vec {
    const way = scene.player.dir.way();
    const up = EntityShots.specs.getPtrConst(kind).up;
    const ahead = engine_fixed.scale(engine_fixed.from_px(way), engine_fixed.sub(bomb_out));
    return scene.player.feet_middle() + ahead - engine_fixed.from_px(.{ 0, up });
}

/// held past a full charge and let go
pub fn throw(scene: Scene) void {
    const way = engine_fixed.from_px(scene.player.dir.way());
    const at = thrown_from(scene, .inferno);
    fight_shot.shoot(scene, .inferno, .player, at, way, scene.player.spec().damage);
}

/// the heavy: the fire circle lit, or put out
pub fn toggle(circle: *Fire, scene: Scene) void {
    circle.on = !circle.on;
    const mid = scene.player.feet_middle();
    scene.play_at(if (circle.on) .circle_on else .circle_off, mid[0]);
    scene.parts.burst(.flame, engine_fixed.to_float(mid), 2, if (circle.on) 10 else 5, 1.4, 0.8);
}

pub fn flames(circle: *const Fire, mid: @Vector(2, f32)) [circle_flames]@Vector(2, f32) {
    const turn: f32 = @floatFromInt(circle.turn);
    var out: [circle_flames]@Vector(2, f32) = undefined;
    for (&out, 0..) |*flame, k| {
        const share = @as(f32, @floatFromInt(k)) / circle_flames;
        const angle = std.math.tau * (turn / circle_turn + share);
        flame.* = .{ mid[0] + @cos(angle) * circle_px, mid[1] + @sin(angle) * circle_px_y };
    }
    return out;
}

// the ring's band about `mid`, in subpixels squared and scaled by both radii squared
const ring_wide: i64 = circle_px * engine_fixed.one;
const ring_high: i64 = circle_px_y * engine_fixed.one;
const ring_both: f64 = @floatFromInt(ring_wide * ring_wide * ring_high * ring_high);
const ring_inner: i64 = @intFromFloat((1 - circle_band) * (1 - circle_band) * ring_both);
const ring_outer: i64 = @intFromFloat((1 + circle_band) * (1 + circle_band) * ring_both);

fn in_ring(mid: engine_fixed.Vec, feet: engine_fixed.Vec) bool {
    const off: @Vector(2, i64) = feet - mid;
    // outside the ring's box: far off the squares below would overflow
    if (@abs(off[0]) > 2 * ring_wide or @abs(off[1]) > 2 * ring_high) return false;
    const out = off[0] * off[0] * ring_high * ring_high + off[1] * off[1] * ring_wide * ring_wide;
    return out > ring_inner and out < ring_outer;
}

/// the lit circle goes out when the scroll leaves the hand or the mana runs dry
pub fn step(circle: *Fire, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    charging(scene);
    trail(scene);
    bounces(scene);
    if (!circle.on) return;
    const draw: f32 = @as(f32, circle_mana_s) / engine_shader_layout.ticks_per_second;
    if (context.held != .fire or scene.vitals.mana < draw) {
        toggle(circle, scene);
        return;
    }
    scene.vitals.mana -= draw;
    circle.turn = (circle.turn + 1) % circle_turn;
    const mid_at = scene.player.feet_middle();
    if (scene.tick % 20 == 0) scene.play_at(.circle_burn, mid_at[0]);
    const mid = engine_fixed.to_float(mid_at);
    if (scene.tick % 4 == 0) {
        const flame = flames(circle, mid)[scene.tick / 4 % circle_flames];
        scene.parts.emit(.flame, flame, 6, .{ 0, 0, 0.3 });
    }
    const spec = fight_class.spec(.fire, .heavy);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.tick < circle.next_catch[i]) continue;
        if (!in_ring(mid_at, scene.mobs.feet(i))) continue;
        circle.next_catch[i] = scene.tick + circle_again;
        _ = fight_hit.hit_mob(scene, i, .graze, spec.damage, spec.poise, mid_at, .clank);
        fight_burn.ignite(scene, i, 1);
    }
    const dummy = EntityDummy.feet(overworld.baked.dummy);
    if (scene.tick < circle.dummy_next_catch or !in_ring(mid_at, dummy)) return;
    circle.dummy_next_catch = scene.tick + circle_again;
    fight_hit.hit_dummy(scene, if (dummy[0] < mid_at[0]) -1 else 1, spec.damage, .graze);
    scene.parts.burst(.flame, engine_fixed.to_float(dummy), 3, 5, 0.8, 1.0);
}

fn bounces(scene: Scene) void {
    const shots = scene.shots;
    for (0..shots.n) |i| {
        if (shots.kind[i] != .fire_ball or shots.age[i] % EntityShots.hop_ticks != 0) continue;
        scene.parts.burst(.flame, engine_fixed.to_float(shots.ground(i)), 1, 2, 0.5, 0.6);
    }
}

fn charging(scene: Scene) void {
    const player = scene.player;
    const gathering = player.fighter() == .fire and player.mode == .attack and
        player.move == .charge;
    if (!gathering) return;
    const hands_at = player.hands_ground();
    const hands = engine_fixed.to_float(hands_at);
    if (player.mode_ticks == fight_combat.charge_full) {
        scene.parts.burst(.flame, hands, Player.hands_up, 12, 1.4, 1.8);
        scene.play_at(.inferno_ready, hands_at[0]);
    } else if (player.mode_ticks % gather_every == 0) {
        const embers: usize = if (player.mode_ticks > fight_combat.charge_full) 3 else 1;
        scene.parts.burst(.ember, hands, Player.hands_up, embers, 0.5, 0.6);
    }
}

// every other tick
fn trail(scene: Scene) void {
    const shots = scene.shots;
    if (scene.tick % 2 == 1) return;
    for (0..shots.n) |i| {
        if (shots.kind[i] != .inferno) continue;
        const spec = EntityShots.specs.getPtrConst(.inferno);
        const up: f32 = @floatFromInt(spec.up);
        const height = up + EntityShots.lob(shots.age[i], spec.speeds.len);
        const velocity = [3]f32{ scene.parts.range(-0.1, 0.1), 0, scene.parts.range(0.2, 0.5) };
        scene.parts.emit(.flame, engine_fixed.to_float(shots.ground(i)), height, velocity);
    }
}

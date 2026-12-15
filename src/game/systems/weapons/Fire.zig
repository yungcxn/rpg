//! Back To Ashes, the fire scroll: twin fireballs, the held bomb, the fire circle

// kb/design/combat.txt magic round 2: the attack key throws two small fireballs in a narrow V, held
// it lets go the inferno bomb (lobbed, burning as it flies, bursting where it comes down); the
// heavy lights or puts out a circle of flames turning round the player, drawing mana while it burns
const std = @import("std");
const fight_shots = @import("../fight/shots.zig");
const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const fight_hits = @import("../fight/hits.zig");
const fight_burn = @import("../fight/burn.zig");
const EntitiesShots = @import("../../entities/Shots.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_classes = @import("../../fight/classes.zig");
const EntitiesDummy = @import("../../entities/Dummy.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const overworld = @import("../../overworld.zig");
const entities_mobs_types = @import("../../entities/mobs/types.zig");
const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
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

// the fire circle: lit or not, how far it has turned, the tick each mob and the dummy may next
// be caught
on: bool = false,
turn: u16 = 0,
caught: [entities_mobs_types.max]u32 = @splat(0),
dummy_caught: u32 = 0,

pub fn blade(_: *Fire, _: Context, box: ?[4]f32) ?[4]f32 {
    return box;
}
pub fn bite(_: *Fire, _: Context, base: u16, _: ?usize, _: @Vector(2, f32)) Bite {
    return .{ .damage = base };
}
pub fn cut(_: *Fire, _: Context, _: Blow) void {}
pub fn landed(_: *Fire, _: Context, _: [4]f32) void {}
pub fn after_mobs(_: *Fire, _: Context) void {}
pub fn reset(_: *Fire, _: Context) void {}

/// the attack key: two small fireballs out of the hands in a narrow V the way the player faces
pub fn twin(scene: Scene) void {
    const way = scene.player.dir.ahead();
    const mid = scene.player.feet_middle();
    const up = EntitiesShots.specs.get(.fire_ball).up;
    const at = @Vector(2, f32){ mid[0] + way[0] * bomb_out, mid[1] - up + way[1] * bomb_out };
    const angle = std.math.atan2(way[1], way[0]);
    for ([_]f32{ -1, 1 }) |side| {
        const off = side * twin_spread;
        const dir = @Vector(2, f32){ @cos(angle + off), @sin(angle + off) };
        const from: @Vector(2, f32) = .{
            at[0] - way[1] * side * twin_apart,
            at[1] + way[0] * side * twin_apart,
        };
        fight_shots.shoot(scene, .fire_ball, .player, from, dir, scene.player.spec().damage);
    }
}

/// held past a full charge and let go: the inferno bomb leaves the hands the way they face
pub fn throw(scene: Scene) void {
    const way = scene.player.dir.ahead();
    const mid = scene.player.feet_middle();
    const up = EntitiesShots.specs.get(.inferno).up;
    const at = @Vector(2, f32){ mid[0] + way[0] * bomb_out, mid[1] - up + way[1] * bomb_out };
    fight_shots.shoot(scene, .inferno, .player, at, way, scene.player.spec().damage);
}

/// the heavy: the fire circle lit, or put out
pub fn toggle(circle: *Fire, scene: Scene) void {
    circle.on = !circle.on;
    const mid = scene.player.feet_middle();
    scene.play_at(if (circle.on) .circle_on else .circle_off, mid[0]);
    scene.parts.burst(.flame, mid, 2, if (circle.on) 10 else 5, 1.4, 0.8);
}

/// the ring's flames on the ground round the feet this tick, turning slowly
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

// whether a body standing at `feet` is in the ring's burning band round `mid`
fn in_ring(mid: @Vector(2, f32), feet: @Vector(2, f32)) bool {
    const x = (feet[0] - mid[0]) / circle_px;
    const y = (feet[1] - mid[1]) / circle_px_y;
    const distance = @sqrt(x * x + y * y);
    return distance > 1 - circle_band and distance < 1 + circle_band;
}

/// each tick: the held charge draws embers into the hands and snaps ready when full; the lit
/// circle turns, draws its mana (out when the scroll leaves the hand or the mana runs dry),
/// sheds flames and catches what it passes; the bomb in flight burns
pub fn step(circle: *Fire, context: Context, _: ?[4]f32) void {
    const scene = context.scene;
    charging(scene);
    trail(scene);
    bounces(scene);
    if (!circle.on) return;
    const draw: f32 = @as(f32, circle_mana_s) / engine_shaders_layout.ticks_per_second;
    if (scene.player.fighter() != .fire or scene.vitals.mana < draw) {
        toggle(circle, scene);
        return;
    }
    scene.vitals.mana -= draw;
    circle.turn = (circle.turn + 1) % circle_turn;
    if (scene.tick % 20 == 0) scene.play_at(.circle_burn, scene.player.feet_middle()[0]);
    const mid = scene.player.feet_middle();
    if (scene.tick % 4 == 0) {
        const flame = flames(circle, scene.player.feet_middle())[scene.tick / 4 % circle_flames];
        scene.parts.emit(.flame, flame, 6, .{ 0, 0, 0.3 });
    }
    const spec = fight_classes.spec(.fire, .heavy);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.tick < circle.caught[i]) continue;
        if (!in_ring(mid, scene.mobs.feet(i))) continue;
        circle.caught[i] = scene.tick + circle_again;
        _ = fight_hits.hit_mob(scene, i, .graze, spec.damage, spec.poise, mid, .clank);
        fight_burn.ignite(scene, i, 1);
    }
    const dummy = EntitiesDummy.feet(overworld.baked.dummy);
    if (scene.tick < circle.dummy_caught or !in_ring(mid, dummy)) return;
    circle.dummy_caught = scene.tick + circle_again;
    fight_hits.hit_dummy(scene, if (dummy[0] < mid[0]) -1 else 1, spec.damage, .graze);
    scene.parts.burst(.flame, dummy, 3, 5, 0.8, 1.0);
}

// the fireballs hop along the ground, a puff of embers where they land
fn bounces(scene: Scene) void {
    const shots = scene.shots;
    for (0..shots.n) |i| {
        if (shots.kind[i] != .fire_ball or shots.age[i] % EntitiesShots.hop_ticks != 0) continue;
        const ground: @Vector(2, f32) = .{
            shots.pos[i][0],
            shots.pos[i][1] + EntitiesShots.specs.get(.fire_ball).up,
        };
        scene.parts.burst(.flame, ground, 1, 2, 0.5, 0.6);
    }
}

fn charging(scene: Scene) void {
    const player = scene.player;
    const gathering = player.fighter() == .fire and player.mode == .attack and
        player.move == .charge;
    if (!gathering) return;
    const hands = player.hands_ground();
    if (player.mode_ticks == fight_combat.charge_full) {
        scene.parts.burst(.flame, hands, Player.hands_up, 12, 1.4, 1.8);
        scene.play_at(.inferno_ready, hands[0]);
    } else if (player.mode_ticks % gather_every == 0) {
        const embers: usize = if (player.mode_ticks > fight_combat.charge_full) 3 else 1;
        scene.parts.burst(.ember, hands, Player.hands_up, embers, 0.5, 0.6);
    }
}

// the bomb burns as it flies: flames licking up off it every tick
fn trail(scene: Scene) void {
    const shots = scene.shots;
    if (scene.tick % 2 == 1) return;
    for (0..shots.n) |i| {
        if (shots.kind[i] != .inferno) continue;
        const spec = EntitiesShots.specs.get(.inferno);
        const height = spec.up + EntitiesShots.lob(shots.age[i], spec.speeds.len);
        const velocity = [3]f32{ scene.parts.range(-0.1, 0.1), 0, scene.parts.range(0.2, 0.5) };
        scene.parts.emit(.flame, .{ shots.pos[i][0], shots.pos[i][1] + spec.up }, height, velocity);
    }
}

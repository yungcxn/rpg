//! Back To Ashes, the fire scroll: twin fireballs, the held bomb, the fire circle

// kb/design/combat.txt magic round 2: the attack key throws two small fireballs in a narrow V, held
// it lets go the inferno bomb (lobbed, burning as it flies, bursting where it comes down); the
// heavy lights or puts out a circle of flames turning round the player, drawing mana while it burns
const std = @import("std");
const fight_shots = @import("../fight/shots.zig");
const FxJuice = @import("../../fx/Juice.zig");
const Game = @import("../../Game.zig");
const FightScene = @import("../fight/Scene.zig");
const Player = @import("../../Player.zig");
const hits = @import("../fight/hits.zig");
const Shots = @import("../../entities/Shots.zig");
const Status = @import("../../entities/Status.zig");
const combat = @import("../../fight/combat.zig");
const Mobs = @import("../../entities/Mobs.zig");
const Dummy = @import("../../entities/Dummy.zig");
const engine = @import("engine");

const bomb_radius = 40;
const bomb_stacks = 2;
const bomb_embers = 8;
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

/// the fire circle's state: lit or not, how far it has turned, the tick each mob and the dummy
/// may next be caught
pub const Circle = struct {
    on: bool = false,
    turn: u16 = 0,
    caught: [mob_types.max]u32 = @splat(0),
    dummy_caught: u32 = 0,
};

/// the attack key: two small fireballs out of the hands in a narrow V the way the player faces
pub fn twin(scene: FightScene) void {
    const way = scene.player.dir.ahead();
    const mid = scene.player.feet_middle();
    const up = Shots.specs.get(.fire_ball).up;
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
pub fn throw(scene: FightScene) void {
    const way = scene.player.dir.ahead();
    const mid = scene.player.feet_middle();
    const up = Shots.specs.get(.inferno).up;
    const at = @Vector(2, f32){ mid[0] + way[0] * bomb_out, mid[1] - up + way[1] * bomb_out };
    fight_shots.shoot(scene, .inferno, .player, at, way, scene.player.spec().damage);
}

/// the bomb comes down at `ground`: a wide blast, every mob left standing in it burning two
/// stacks, a burning ring, smoke, embers and a heavy jolt
pub fn blast(scene: FightScene, ground: @Vector(2, f32), damage: u16) void {
    const poise = combat.spec(.fire, .charged).poise;
    scene.ring.start(ground, .fire);
    scene.parts.burst(.flame, ground, 2, 24, 2.0, 2.4);
    scene.parts.burst(.ember, ground, 2, bomb_embers, 1.2, 1.2);
    scene.parts.burst(.spark, ground, 2, 12, 2.0, 1.6);
    scene.parts.burst(.clod, ground, 1, 8, 1.6, 1.4);
    clouds.puff(scene.clouds, .smoke, ground, clouds.arc_smoke * 3);
    scene.play_at(.inferno_blast, ground[0]);
    scene.juice.shake = @max(scene.juice.shake, FxJuice.leap_shake_charged + 3);
    scene.juice.impact = hits.impact_ticks;
    ignite_all(scene, hits.burst_at(scene, ground, bomb_radius, damage, poise), bomb_stacks);
}

fn ignite_all(scene: FightScene, standing: Mobs.Set, stacks: u3) void {
    for (0..scene.mobs.n) |i| {
        if (standing.isSet(i)) ignite(scene, i, stacks);
    }
}

/// `stacks` burn stacks on mob i (none on an immune one), with the catch of the flames
pub fn ignite(scene: FightScene, i: usize, stacks: u3) void {
    if (!scene.mobs.alive(i)) return;
    const most = Status.max_for(scene.mobs.kind[i], .burn);
    if (!scene.statuses.inflict(i, .burn, most, stacks)) return;
    const middle = scene.mobs.middle(i);
    scene.parts.burst(.flame, middle, 4, 6, 0.8, 1.2);
    scene.play_at(.ignite, middle[0]);
}

/// the heavy: the fire circle lit, or put out
pub fn toggle(circle: *Circle, scene: FightScene) void {
    circle.on = !circle.on;
    const mid = scene.player.feet_middle();
    scene.play_at(if (circle.on) .circle_on else .circle_off, mid[0]);
    scene.parts.burst(.flame, mid, 2, if (circle.on) 10 else 5, 1.4, 0.8);
}

/// the ring's flames on the ground round the feet this tick, turning slowly
pub fn flames(circle: *const Circle, mid: @Vector(2, f32)) [circle_flames]@Vector(2, f32) {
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
pub fn step(circle: *Circle, scene: FightScene) void {
    charging(scene);
    trail(scene);
    bounces(scene);
    if (!circle.on) return;
    const draw: f32 = @as(f32, circle_mana_s) / engine.layout.ticks_per_second;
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
    const spec = combat.spec(.fire, .heavy);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.tick < circle.caught[i]) continue;
        if (!in_ring(mid, scene.mobs.feet(i))) continue;
        circle.caught[i] = scene.tick + circle_again;
        _ = hits.hit_mob(scene, i, .graze, spec.damage, spec.poise, mid, .clank);
        ignite(scene, i, 1);
    }
    const dummy = Dummy.feet(overworld.baked.dummy);
    if (scene.tick < circle.dummy_caught or !in_ring(mid, dummy)) return;
    circle.dummy_caught = scene.tick + circle_again;
    hits.hit_dummy(scene, if (dummy[0] < mid[0]) -1 else 1, spec.damage, .graze);
    scene.parts.burst(.flame, dummy, 3, 5, 0.8, 1.0);
}

// the fireballs hop along the ground, a puff of embers where they land
fn bounces(scene: FightScene) void {
    const shots = scene.shots;
    for (0..shots.n) |i| {
        if (shots.kind[i] != .fire_ball or shots.age[i] % Shots.hop_ticks != 0) continue;
        const ground: @Vector(2, f32) = .{
            shots.pos[i][0],
            shots.pos[i][1] + Shots.specs.get(.fire_ball).up,
        };
        scene.parts.burst(.flame, ground, 1, 2, 0.5, 0.6);
    }
}

fn charging(scene: FightScene) void {
    const player = scene.player;
    const gathering = player.fighter() == .fire and player.mode == .attack and
        player.move == .charge;
    if (!gathering) return;
    const hands = player.hands_ground();
    if (player.mode_ticks == combat.charge_full) {
        scene.parts.burst(.flame, hands, Player.hands_up, 12, 1.4, 1.8);
        scene.play_at(.inferno_ready, hands[0]);
    } else if (player.mode_ticks % gather_every == 0) {
        const embers: usize = if (player.mode_ticks > combat.charge_full) 3 else 1;
        scene.parts.burst(.ember, hands, Player.hands_up, embers, 0.5, 0.6);
    }
}

// the bomb burns as it flies: flames licking up off it every tick
fn trail(scene: FightScene) void {
    const shots = scene.shots;
    if (scene.tick % 2 == 1) return;
    for (0..shots.n) |i| {
        if (shots.kind[i] != .inferno) continue;
        const spec = Shots.specs.get(.inferno);
        const height = spec.up + Shots.lob(shots.age[i], spec.speeds.len);
        const velocity = [3]f32{ scene.parts.range(-0.1, 0.1), 0, scene.parts.range(0.2, 0.5) };
        scene.parts.emit(.flame, .{ shots.pos[i][0], shots.pos[i][1] + spec.up }, height, velocity);
    }
}

const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const test_util = @import("../test_util.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const clouds = @import("../world/clouds.zig");

// the fire scroll in hand, a mob `dx` px to the right, mana full
fn scroll_at(dx: f32, kind: mob_types.Kind) Game {
    var game = Game.init_plain();
    test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{kind});
    _ = test_util.mob_target(&game, dx);
    game.mobs.hp[0] = 1000;
    game.player.weapon = .fire;
    game.vitals.mana = @floatFromInt(game.skilltree.vessel);
    return game;
}

fn burn_of(game: *const Game) u3 {
    return game.statuses.stacks(Status.Carrier.mob(0), .burn);
}

fn count(scene: FightScene, kind: Shots.Kind) usize {
    var total: usize = 0;
    for (scene.shots.kind[0..scene.shots.n]) |shot_kind| total += @intFromBool(shot_kind == kind);
    return total;
}

test "fire: a tap throws two small fireballs at once; they set what they hit burning" {
    var game = scroll_at(30, .grazer);
    game.step(test_util.press(.attack));
    var most: usize = 0;
    for (0..60) |_| {
        game.step(.empty);
        most = @max(most, count(game.make_scene(), .fire_ball));
    }
    try t.expectEqual(2, most);
    try t.expect(burn_of(&game) >= 1);
    try t.expect(game.mobs.hp[0] < 1000);
}

// the attack key held `held` ticks from its press, then let go, then 120 ticks: what came out
fn attack_held(game: *Game, held: usize) struct { bomb: bool, balls: bool } {
    const hold = test_util.press(.attack);
    var bomb = false;
    var balls = false;
    game.step(hold);
    for (0..held) |_| {
        game.step(hold);
        balls = balls or count(game.make_scene(), .fire_ball) > 0;
    }
    for (0..120) |_| {
        game.step(.empty);
        bomb = bomb or game.sounds.contains(.inferno_throw);
        balls = balls or count(game.make_scene(), .fire_ball) > 0;
    }
    return .{ .bomb = bomb, .balls = balls };
}

test "fire: the bomb pays its own price as it goes; under it the charge never starts" {
    const price = combat.spec(.fire, .charged).mana;
    var game = scroll_at(30, .grazer);
    game.vitals.mana = price + 5;
    const full = attack_held(&game, combat.charge_full + 4);
    try t.expect(full.bomb);
    try t.expect(!full.balls);
    try t.expect(game.vitals.mana < price);
    var poor = scroll_at(30, .grazer);
    poor.vitals.mana = price - 5;
    const short = attack_held(&poor, combat.charge_full + 4);
    try t.expect(short.balls and !short.bomb);
}

test "fire: held past a full charge the attack throws the bomb; it bursts, two burn stacks" {
    var game = scroll_at(30, .grazer);
    const out = attack_held(&game, combat.charge_full + 4);
    try t.expect(out.bomb and !out.balls);
    try t.expectEqual(bomb_stacks, burn_of(&game));
    var early = scroll_at(30, .grazer);
    const short = attack_held(&early, 4);
    try t.expect(short.balls and !short.bomb);
    var half = scroll_at(30, .grazer);
    const mid = attack_held(&half, (combat.charge_min + combat.charge_full) / 2);
    try t.expect(mid.balls);
    try t.expect(!mid.bomb);
    try t.expect(!half.runs.fire_circle.on);
}

test "fire: the heavy lights the ring; it draws mana, catches a mob in it, goes out" {
    var game = scroll_at(24, .grazer);
    game.step(test_util.press(.heavy));
    for (0..30) |_| game.step(.empty);
    try t.expect(game.runs.fire_circle.on);
    const before = game.vitals.mana;
    for (0..60) |_| game.step(.empty);
    try t.expect(game.vitals.mana < before);
    try t.expect(burn_of(&game) >= 1 and game.mobs.hp[0] < 1000);
    game.step(test_util.press(.heavy));
    for (0..30) |_| game.step(.empty);
    try t.expect(!game.runs.fire_circle.on);
    game.step(test_util.press(.heavy));
    for (0..30) |_| game.step(.empty);
    game.vitals.mana = 0.01;
    game.step(.empty);
    try t.expect(!game.runs.fire_circle.on);
}

test "fire: the ring catches the dummy standing in it, then not again for a while" {
    var game = Game.init_plain();
    game.mobs.n = 0;
    game.player.weapon = .fire;
    game.vitals.mana = @floatFromInt(game.skilltree.vessel);
    test_util.feet_at(&game, Dummy.feet(overworld.baked.dummy) - @Vector(2, f32){ circle_px, 0 });
    game.runs.fire_circle.on = true;
    step(&game.runs.fire_circle, game.make_scene());
    try t.expectEqual(@as(u32, 1), game.dummy.hits);
    step(&game.runs.fire_circle, game.make_scene());
    try t.expectEqual(@as(u32, 1), game.dummy.hits);
}

test "fire: the bomb's blast spares what stands outside it; a banger never burns" {
    var far = scroll_at(30, .grazer);
    blast(far.make_scene(), .{ far.mobs.middle(0)[0] + bomb_radius + 4, far.mobs.middle(0)[1] }, 4);
    try t.expectEqual(0, burn_of(&far));
    try t.expectEqual(@as(u16, 1000), far.mobs.hp[0]);
    var boiler = scroll_at(30, .banger);
    blast(boiler.make_scene(), boiler.mobs.middle(0), 4);
    try t.expectEqual(0, burn_of(&boiler));
}

test "fire: the bomb flies slow, fast, slow, on a low arc; the balls hop along the ground" {
    const speeds = Shots.specs.get(.inferno).speeds;
    try t.expect(speeds[0] < speeds[speeds.len / 2]);
    try t.expect(speeds[speeds.len - 1] < speeds[speeds.len / 2]);
    const top = Shots.lob(@intCast(speeds.len / 2), speeds.len);
    try t.expect(top > 8 and top < 14);
    const life = Shots.specs.get(.fire_ball).speeds.len;
    try t.expectEqual(@as(f32, 0), Shots.hop(Shots.hop_ticks, life));
    try t.expect(Shots.hop(Shots.hop_ticks / 2, life) > 4);
}

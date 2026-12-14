//! Back To Ashes, the fire scroll: twin fireballs, the held bomb, the fire circle

// kb/design/combat.txt magic round 2: the attack key throws two small fireballs in a narrow V, held
// it lets go the inferno bomb (lobbed, burning as it flies, bursting where it comes down); the
// heavy lights or puts out a circle of flames turning round the player, drawing mana while it burns
const std = @import("std");
const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const hits = @import("../fight/hits.zig");
const Shots = @import("../fight/Shots.zig");
const Status = @import("../fight/Status.zig");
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
pub fn twin(game: *Game) void {
    const d = game.player.dir.ahead();
    const mid = game.player.feet_middle();
    const up = Shots.specs.get(.fire_ball).up;
    const at = @Vector(2, f32){ mid[0] + d[0] * bomb_out, mid[1] - up + d[1] * bomb_out };
    const angle = std.math.atan2(d[1], d[0]);
    for ([_]f32{ -1, 1 }) |side| {
        const off = side * twin_spread;
        const dir = @Vector(2, f32){ @cos(angle + off), @sin(angle + off) };
        const from: @Vector(2, f32) = .{
            at[0] - d[1] * side * twin_apart,
            at[1] + d[0] * side * twin_apart,
        };
        Shots.shoot(game, .fire_ball, .player, from, dir, game.player.spec().damage);
    }
}

/// held past a full charge and let go: the inferno bomb leaves the hands the way they face
pub fn throw(game: *Game) void {
    const d = game.player.dir.ahead();
    const mid = game.player.feet_middle();
    const up = Shots.specs.get(.inferno).up;
    const at = @Vector(2, f32){ mid[0] + d[0] * bomb_out, mid[1] - up + d[1] * bomb_out };
    Shots.shoot(game, .inferno, .player, at, d, game.player.spec().damage);
}

/// the bomb comes down at `ground`: a wide blast, every mob left standing in it burning two
/// stacks, a burning ring, smoke, embers and a heavy jolt
pub fn blast(game: *Game, ground: @Vector(2, f32), damage: u16) void {
    const poise = combat.spec(.fire, .charged).poise;
    game.ring.start(ground, .fire);
    game.parts.burst(.flame, ground, 2, 24, 2.0, 2.4);
    game.parts.burst(.ember, ground, 2, bomb_embers, 1.2, 1.2);
    game.parts.burst(.spark, ground, 2, 12, 2.0, 1.6);
    game.parts.burst(.clod, ground, 1, 8, 1.6, 1.4);
    clouds.puff(game, .smoke, ground, clouds.arc_smoke * 3);
    game_sound.play_at(game, .inferno_blast, ground[0]);
    game.shake = @max(game.shake, Game.leap_shake_charged + 3);
    game.impact = hits.impact_ticks;
    ignite_all(game, hits.burst_at(game, ground, bomb_radius, damage, poise), bomb_stacks);
}

fn ignite_all(game: *Game, standing: Mobs.Set, stacks: u3) void {
    for (0..game.mobs.n) |i| {
        if (standing.isSet(i)) ignite(game, i, stacks);
    }
}

/// `stacks` burn stacks on mob i (none on an immune one), with the catch of the flames
pub fn ignite(game: *Game, i: usize, stacks: u3) void {
    if (!game.mobs.alive(i)) return;
    const most = Status.max_for(game.mobs.kind[i], .burn);
    if (!game.statuses.inflict(i, .burn, most, stacks)) return;
    const m = game.mobs.middle(i);
    game.parts.burst(.flame, m, 4, 6, 0.8, 1.2);
    game_sound.play_at(game, .ignite, m[0]);
}

/// the heavy: the fire circle lit, or put out
pub fn toggle(game: *Game) void {
    const c = &game.fire_circle;
    c.on = !c.on;
    const mid = game.player.feet_middle();
    game_sound.play_at(game, if (c.on) .circle_on else .circle_off, mid[0]);
    game.parts.burst(.flame, mid, 2, if (c.on) 10 else 5, 1.4, 0.8);
}

/// the ring's flames on the ground round the feet this tick, turning slowly
pub fn flames(game: *const Game) [circle_flames]@Vector(2, f32) {
    const mid = game.player.feet_middle();
    const turn: f32 = @floatFromInt(game.fire_circle.turn);
    var out: [circle_flames]@Vector(2, f32) = undefined;
    for (&out, 0..) |*f, k| {
        const a = std.math.tau * (turn / circle_turn + @as(f32, @floatFromInt(k)) / circle_flames);
        f.* = .{ mid[0] + @cos(a) * circle_px, mid[1] + @sin(a) * circle_px_y };
    }
    return out;
}

// whether a body standing at `feet` is in the ring's burning band round `mid`
fn in_ring(mid: @Vector(2, f32), feet: @Vector(2, f32)) bool {
    const x = (feet[0] - mid[0]) / circle_px;
    const y = (feet[1] - mid[1]) / circle_px_y;
    const r = @sqrt(x * x + y * y);
    return r > 1 - circle_band and r < 1 + circle_band;
}

/// each tick: the held charge draws embers into the hands and snaps ready when full; the lit
/// circle turns, draws its mana (out when the scroll leaves the hand or the mana runs dry),
/// sheds flames and catches what it passes; the bomb in flight burns
pub fn step(game: *Game, _: ?[4]f32) void {
    charging(game);
    trail(game);
    bounces(game);
    const c = &game.fire_circle;
    if (!c.on) return;
    const draw: f32 = @as(f32, circle_mana_s) / engine.layout.ticks_per_second;
    if (game.player.fighter() != .fire or game.vitals.mana < draw) {
        toggle(game);
        return;
    }
    game.vitals.mana -= draw;
    c.turn = (c.turn + 1) % circle_turn;
    if (game.tick % 20 == 0) game_sound.play_at(game, .circle_burn, game.player.feet_middle()[0]);
    const mid = game.player.feet_middle();
    if (game.tick % 4 == 0) {
        const f = flames(game)[game.tick / 4 % circle_flames];
        game.parts.emit(.flame, f, 6, .{ 0, 0, 0.3 });
    }
    const s = combat.spec(.fire, .heavy);
    for (0..game.mobs.n) |i| {
        if (!game.mobs.alive(i) or game.tick < c.caught[i]) continue;
        if (!in_ring(mid, game.mobs.feet(i))) continue;
        c.caught[i] = game.tick + circle_again;
        _ = hits.hit_mob(game, i, .graze, s.damage, s.poise, mid, .clank);
        ignite(game, i, 1);
    }
    const dummy = Dummy.feet(overworld.baked.dummy);
    if (game.tick < c.dummy_caught or !in_ring(mid, dummy)) return;
    c.dummy_caught = game.tick + circle_again;
    hits.hit_dummy(game, if (dummy[0] < mid[0]) -1 else 1, s.damage, .graze);
    game.parts.burst(.flame, dummy, 3, 5, 0.8, 1.0);
}

// the fireballs hop along the ground, a puff of embers where they land
fn bounces(game: *Game) void {
    const sh = &game.shots;
    for (0..sh.n) |i| {
        if (sh.kind[i] != .fire_ball or sh.age[i] % Shots.hop_ticks != 0) continue;
        const ground: @Vector(2, f32) = .{
            sh.pos[i][0],
            sh.pos[i][1] + Shots.specs.get(.fire_ball).up,
        };
        game.parts.burst(.flame, ground, 1, 2, 0.5, 0.6);
    }
}

fn charging(game: *Game) void {
    const p = &game.player;
    if (p.fighter() != .fire or p.mode != .attack or p.move != .charge) return;
    const hands = p.hands_ground();
    if (p.mode_ticks == combat.charge_full) {
        game.parts.burst(.flame, hands, Player.hands_up, 12, 1.4, 1.8);
        game_sound.play_at(game, .inferno_ready, hands[0]);
    } else if (p.mode_ticks % gather_every == 0) {
        const n: usize = if (p.mode_ticks > combat.charge_full) 3 else 1;
        game.parts.burst(.ember, hands, Player.hands_up, n, 0.5, 0.6);
    }
}

// the bomb burns as it flies: flames licking up off it every tick
fn trail(game: *Game) void {
    const s = &game.shots;
    if (game.tick % 2 == 1) return;
    for (0..s.n) |i| {
        if (s.kind[i] != .inferno) continue;
        const spec = Shots.specs.get(.inferno);
        const z = spec.up + Shots.lob(s.age[i], spec.speeds.len);
        const v = [3]f32{ game.parts.range(-0.1, 0.1), 0, game.parts.range(0.2, 0.5) };
        game.parts.emit(.flame, .{ s.pos[i][0], s.pos[i][1] + spec.up }, z, v);
    }
}

const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const test_util = @import("../test_util.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const clouds = @import("../world/clouds.zig");
const game_sound = @import("../audio/sound.zig");

// the fire scroll in hand, a mob `dx` px to the right, mana full
fn scroll_at(dx: f32, kind: mob_types.Kind) Game {
    var g = Game.init_plain();
    test_util.arena(&g, overworld.baked.mob_homes[0..1], &.{kind});
    _ = test_util.mob_target(&g, dx);
    g.mobs.hp[0] = 1000;
    g.player.weapon = .fire;
    g.vitals.mana = @floatFromInt(g.skilltree.vessel);
    return g;
}

fn burn_of(g: *const Game) u3 {
    return g.statuses.stacks(Status.Carrier.mob(0), .burn);
}

fn count(g: *const Game, kind: Shots.Kind) usize {
    var n: usize = 0;
    for (g.shots.kind[0..g.shots.n]) |k| n += @intFromBool(k == kind);
    return n;
}

test "fire: a tap throws two small fireballs at once; they set what they hit burning" {
    var g = scroll_at(30, .grazer);
    g.step(test_util.press(.attack));
    var most: usize = 0;
    for (0..60) |_| {
        g.step(.empty);
        most = @max(most, count(&g, .fire_ball));
    }
    try t.expectEqual(2, most);
    try t.expect(burn_of(&g) >= 1);
    try t.expect(g.mobs.hp[0] < 1000);
}

// the attack key held `held` ticks from its press, then let go, then 120 ticks: what came out
fn attack_held(g: *Game, held: usize) struct { bomb: bool, balls: bool } {
    const hold = test_util.press(.attack);
    var bomb = false;
    var balls = false;
    g.step(hold);
    for (0..held) |_| {
        g.step(hold);
        balls = balls or count(g, .fire_ball) > 0;
    }
    for (0..120) |_| {
        g.step(.empty);
        bomb = bomb or g.sounds.contains(.inferno_throw);
        balls = balls or count(g, .fire_ball) > 0;
    }
    return .{ .bomb = bomb, .balls = balls };
}

test "fire: the bomb pays its own price as it goes; under it the charge never starts" {
    const price = combat.spec(.fire, .charged).mana;
    var g = scroll_at(30, .grazer);
    g.vitals.mana = price + 5;
    const full = attack_held(&g, combat.charge_full + 4);
    try t.expect(full.bomb and !full.balls and g.vitals.mana < price);
    var poor = scroll_at(30, .grazer);
    poor.vitals.mana = price - 5;
    const short = attack_held(&poor, combat.charge_full + 4);
    try t.expect(short.balls and !short.bomb);
}

test "fire: held past a full charge the attack throws the bomb; it bursts, two burn stacks" {
    var g = scroll_at(30, .grazer);
    const out = attack_held(&g, combat.charge_full + 4);
    try t.expect(out.bomb and !out.balls);
    try t.expectEqual(bomb_stacks, burn_of(&g));
    var early = scroll_at(30, .grazer);
    const short = attack_held(&early, 4);
    try t.expect(short.balls and !short.bomb);
    var half = scroll_at(30, .grazer);
    const mid = attack_held(&half, (combat.charge_min + combat.charge_full) / 2);
    try t.expect(mid.balls and !mid.bomb and !half.fire_circle.on);
}

test "fire: the heavy lights the ring; it draws mana, catches a mob in it, goes out" {
    var g = scroll_at(24, .grazer);
    g.step(test_util.press(.heavy));
    for (0..30) |_| g.step(.empty);
    try t.expect(g.fire_circle.on);
    const before = g.vitals.mana;
    for (0..60) |_| g.step(.empty);
    try t.expect(g.vitals.mana < before);
    try t.expect(burn_of(&g) >= 1 and g.mobs.hp[0] < 1000);
    g.step(test_util.press(.heavy));
    for (0..30) |_| g.step(.empty);
    try t.expect(!g.fire_circle.on);
    g.step(test_util.press(.heavy));
    for (0..30) |_| g.step(.empty);
    g.vitals.mana = 0.01;
    g.step(.empty);
    try t.expect(!g.fire_circle.on);
}

test "fire: the ring catches the dummy standing in it, then not again for a while" {
    var g = Game.init_plain();
    g.mobs.n = 0;
    g.player.weapon = .fire;
    g.vitals.mana = @floatFromInt(g.skilltree.vessel);
    test_util.feet_at(&g, Dummy.feet(overworld.baked.dummy) - @Vector(2, f32){ circle_px, 0 });
    g.fire_circle.on = true;
    step(&g, null);
    try t.expectEqual(@as(u32, 1), g.dummy.hits);
    step(&g, null);
    try t.expectEqual(@as(u32, 1), g.dummy.hits);
}

test "fire: the bomb's blast spares what stands outside it; a banger never burns" {
    var far = scroll_at(30, .grazer);
    blast(&far, .{ far.mobs.middle(0)[0] + bomb_radius + 4, far.mobs.middle(0)[1] }, 4);
    try t.expectEqual(0, burn_of(&far));
    try t.expectEqual(@as(u16, 1000), far.mobs.hp[0]);
    var boiler = scroll_at(30, .banger);
    blast(&boiler, boiler.mobs.middle(0), 4);
    try t.expectEqual(0, burn_of(&boiler));
}

test "fire: the bomb flies slow, fast, slow, on a low arc; the balls hop along the ground" {
    const v = Shots.specs.get(.inferno).speeds;
    try t.expect(v[0] < v[v.len / 2] and v[v.len - 1] < v[v.len / 2]);
    const top = Shots.lob(@intCast(v.len / 2), v.len);
    try t.expect(top > 8 and top < 14);
    const life = Shots.specs.get(.fire_ball).speeds.len;
    try t.expectEqual(@as(f32, 0), Shots.hop(Shots.hop_ticks, life));
    try t.expect(Shots.hop(Shots.hop_ticks / 2, life) > 4);
}

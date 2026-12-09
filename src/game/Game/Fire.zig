//! Back To Ashes, the fire scroll: burning novas, the held heavy's inferno bomb

// its novas set what they catch burning, its held heavy throws the bomb that bursts into a wide
// fire (kb/design.txt magic)

const std = @import("std");
const Game = @import("../Game.zig");
const Hits = @import("Hits.zig");
const Shots = @import("Shots.zig");
const Status = @import("Status.zig");
const combat = @import("../fight/combat.zig");

pub const bomb_radius = 40;
pub const bomb_stacks = 2;
const nova_embers = 14;
const bomb_embers = 26;
const bomb_out = 8;
const gather_every = 4;
const hands_up = 10;
const hands_out = 6;

/// the heavy held on the fire scroll: embers drawn into the hands; the charge full, a flare and
/// a ready crackle so the player knows to let go
pub fn charging(game: *Game) void {
    const p = &game.player;
    if (p.fighter() != .fire or p.mode != .attack or p.move != .charge) return;
    const d = Game.facing_vec(p.dir);
    const feet = p.feet_middle();
    const hands = [2]f32{ feet[0] + d[0] * hands_out, feet[1] + d[1] * hands_out };
    const full = p.mode_ticks == combat.charge_full;
    if (full) {
        game.parts.burst(.ember, hands, hands_up, 10, 1.4, 1.6);
        game.play_at(.inferno_ready, hands[0]);
    } else if (p.mode_ticks % gather_every == 0) {
        const n: usize = if (p.mode_ticks > combat.charge_full) 3 else 1;
        game.parts.burst(.ember, hands, hands_up, n, 0.5, 0.6);
    }
}

/// a fire nova around the player: the burning ring, a roar, embers; every machine it catches and
/// leaves standing takes a burn stack
pub fn nova(game: *Game, mid: [2]f32) void {
    const s = game.player.spec();
    game.ring.start_fire(mid);
    game.parts.burst(.ember, mid, 4, nova_embers, 1.6, 1.4);
    game.sounds.insert(.fire_nova);
    game.shake = Game.shake_ticks;
    ignite_all(game, Hits.burst_at(game, mid, Hits.nova_radius, s.damage, s.poise), 1);
}

/// the held heavy let go: the inferno bomb leaves the player's hands the way it faces
pub fn throw(game: *Game) void {
    const d = Game.facing_vec(game.player.dir);
    const mid = game.player.feet_middle();
    const up = Shots.specs.get(.inferno).up;
    const at = [2]f32{ mid[0] + d[0] * bomb_out, mid[1] - up + d[1] * bomb_out };
    Shots.shoot(game, .inferno, .player, at, d, game.player.spec().damage);
}

/// the bomb comes down at `ground`: a wide blast, every machine left standing in it burning two
/// stacks, a burning ring, smoke, embers and a heavy jolt
pub fn blast(game: *Game, ground: [2]f32, damage: u8) void {
    const poise = combat.spec(.fire, .charged).poise;
    game.ring.start_fire(ground);
    game.parts.burst(.ember, ground, 2, bomb_embers, 2.2, 1.8);
    game.parts.burst(.spark, ground, 2, 10, 1.8, 1.4);
    game.parts.burst(.clod, ground, 1, 6, 1.4, 1.2);
    Game.Clouds.puff(game, .smoke, ground, Game.Clouds.arc_smoke * 3);
    game.play_at(.inferno_blast, ground[0]);
    game.shake = @max(game.shake, Game.leap_shake_charged);
    game.impact = Game.impact_ticks;
    ignite_all(game, Hits.burst_at(game, ground, bomb_radius, damage, poise), bomb_stacks);
}

fn ignite_all(game: *Game, standing: u16, stacks: u3) void {
    for (0..game.robots.n) |i| {
        if (standing & (@as(u16, 1) << @intCast(i)) != 0) ignite(game, i, stacks);
    }
}

/// `stacks` burn stacks on machine i (none on an immune one), with the catch of the flames
pub fn ignite(game: *Game, i: usize, stacks: u3) void {
    const most = Status.max_for(game.robots.kind[i], .burn);
    if (most == 0) return;
    const c = Status.Carrier.robot(i);
    for (0..stacks) |_| game.statuses.add(c, .burn, Status.rules.get(.burn).ticks, most);
    const m = game.robots.middle(i);
    game.parts.burst(.ember, m, 4, 4, 0.8, 1.2);
    game.play_at(.ignite, m[0]);
}

const t = std.testing;
const world_mod = @import("../land/world.zig");
const util = @import("test_util.zig");

// the fire scroll in hand, a grazer `dx` px to the right, mana full
fn scroll_at(dx: f32, kind: @import("../machines/robots.zig").Kind) Game {
    var g = Game.init_plain(&world_mod.overworld);
    g.robots = .init(g.world.robot_homes[0..1], &.{kind});
    _ = util.robot_target(&g, dx);
    g.robots.hp[0] = 100;
    g.player.weapon = .fire;
    g.mana = combat.max_mana;
    return g;
}

fn burn_of(g: *const Game) u3 {
    return g.statuses.stacks(Status.Carrier.robot(0), .burn);
}

test "fire: a burning nova sets the machine it catches on fire, a stack" {
    var g = scroll_at(10, .grazer);
    g.step(util.press(.attack));
    var heard = false;
    for (0..40) |_| {
        g.step(.empty);
        heard = heard or g.sounds.contains(.fire_nova);
    }
    try t.expect(heard and g.ring.fire);
    try t.expectEqual(1, burn_of(&g));
}

// the heavy pressed and held `held` ticks, then let go; up to 120 ticks after for the bomb
fn heavy_held(g: *Game, held: usize) void {
    var hold = util.press(.heavy);
    g.step(hold);
    for (0..held) |_| g.step(hold);
    hold = .empty;
    for (0..120) |_| g.step(hold);
}

test "fire: the heavy held past a full charge throws the bomb; it bursts, two burn stacks" {
    var g = scroll_at(30, .grazer);
    var thrown = false;
    var blasted = false;
    const hold = util.press(.heavy);
    g.step(hold);
    for (0..combat.charge_full + 4) |_| g.step(hold);
    for (0..120) |_| {
        g.step(.empty);
        thrown = thrown or g.sounds.contains(.inferno_throw);
        blasted = blasted or g.sounds.contains(.inferno_blast);
    }
    try t.expect(thrown and blasted);
    try t.expectEqual(bomb_stacks, burn_of(&g));
    try t.expect(!g.sounds.contains(.fire_nova));
    try t.expect(g.robots.hp[0] < 100);
}

test "fire: let go early it is the bigger nova; short of mana the full charge stays it too" {
    var g = scroll_at(10, .grazer);
    heavy_held(&g, combat.charge_min + 2);
    try t.expectEqual(1, burn_of(&g));
    var poor = scroll_at(30, .grazer);
    poor.mana = combat.spec(.fire, .heavy).mana + 1;
    var thrown = false;
    const hold = util.press(.heavy);
    poor.step(hold);
    for (0..combat.charge_full + 4) |_| poor.step(hold);
    for (0..120) |_| {
        poor.step(.empty);
        thrown = thrown or poor.sounds.contains(.inferno_throw);
    }
    try t.expect(!thrown);
}

test "fire: the bomb's blast spares what stands outside it; a banger never burns" {
    var far = scroll_at(30, .grazer);
    blast(&far, .{ far.robots.middle(0)[0] + bomb_radius + 4, far.robots.middle(0)[1] }, 4);
    try t.expectEqual(0, burn_of(&far));
    try t.expectEqual(@as(u8, 100), far.robots.hp[0]);
    var boiler = scroll_at(30, .banger);
    blast(&boiler, boiler.robots.middle(0), 4);
    try t.expectEqual(0, burn_of(&boiler));
}

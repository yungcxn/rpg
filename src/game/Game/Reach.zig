//! Shepherd's Reach in play (kb/design.txt): the point's hold off, the run, the bell, the rake

const std = @import("std");
const combat = @import("../fight/combat.zig");
const reach = combat.reach;
const Dir = @import("../art/strip.zig").Dir;
const robots_mod = @import("../machines/robots.zig");
const Game = @import("../Game.zig");
const Effects = @import("Effects.zig");
const Knocks = @import("Knocks.zig");
const Status = @import("Status.zig");
const Steps = @import("Steps.zig");
const sfx = @import("../audio/sfx.zig");
const Wellchain = @import("Wellchain.zig");

const Reach = @This();

// FIXME: the header says "the machines Reach's rake has caught" twice (here and on Game's
// field); the rake's drag loop computes a distance by hand (machines/robots/vec.zig distance)
// the light machines the rake has caught this round
caught: u16 = 0,

/// the rake strikes by the slice it passes this tick, as wide as the blade level's ring; every
/// other blow keeps its box
pub fn blade(game: *Game, box: ?[4]f32) ?[4]f32 {
    const p = &game.player;
    if (box == null or p.fighter() != .reach or p.move != .charged) return box;
    const passed = p.mode_ticks - p.spec().windup;
    if (passed == 0) game.reach.caught = 0;
    const r = reach.rake_reach[game.blade_gain(.reach)];
    const mid = p.feet_middle();
    var lo = mid;
    var hi = mid;
    for ([_]f32{ rake_angle(game, passed), rake_angle(game, passed + 1) }) |a| {
        const tip = [2]f32{ mid[0] + @cos(a) * r, mid[1] + @sin(a) * r };
        for (0..2) |k| {
            lo[k] = @min(lo[k], tip[k]);
            hi[k] = @max(hi[k], tip[k]);
        }
    }
    return .{ lo[0], lo[1], hi[0] - lo[0], hi[1] - lo[1] };
}

// the rake's angle `n` ticks into its round: once about the feet, from the facing back to it
fn rake_angle(game: *const Game, n: u32) f32 {
    const share = @as(f32, @floatFromInt(n)) / @as(f32, @floatFromInt(game.player.spec().active));
    return Game.facing_angle(game.player.dir) + std.math.tau * share;
}

/// a Reach blow landed on machine i: a thrust holds a light one off at the point, the run throws
/// it aside, the bell makes it annoying, the rake catches it; a heavy one is only struck
pub fn cut(game: *Game, i: usize) void {
    const light = Wellchain.sizes.get(game.robots.kind[i]) == .small;
    switch (game.player.move) {
        .light1, .light2, .light3, .roll_attack, .sprint_attack => if (light) hold_off(game, i),
        .ram => if (light) aside(game, i),
        .heavy, .heavy2 => draw_onto(game, i, stacks(game)),
        .charged => {
            // one full stop and flash a round, not one a machine
            if (game.reach.caught != 0) {
                game.hit_stop = @min(game.hit_stop, later_stop);
                game.impact = @min(game.impact, later_stop);
            }
            if (light) game.reach.caught |= bit_of(i);
        },
        else => {},
    }
}

const later_stop = 1;

/// what a Reach blow sounds on a machine: the thrust drives the point in, the run shoulders with
/// the haft, the heavies ring the crook's bell by blade level, the rake's crook catches; null
/// for the jabs (the class's own hit) and every other class
pub fn hit_sound(game: *const Game) ?sfx.Sfx {
    if (game.player.fighter() != .reach) return null;
    return switch (game.player.move) {
        .light3, .sprint_attack, .riposte => .reach_pierce,
        .ram => .reach_shove,
        .heavy, .heavy2 => bells[game.blade_gain(.reach)],
        .charged => .reach_catch,
        else => null,
    };
}

const bells = [3]sfx.Sfx{ .reach_bell_1, .reach_bell_2, .reach_bell_3 };

fn stacks(game: *const Game) u3 {
    return @as(u3, game.blade_gain(.reach)) + 1;
}

/// machine i draws the others onto it: `n` stacks, dropping one every stack's time
fn draw_onto(game: *Game, i: usize, n: u3) void {
    if (!game.robots.alive(i)) return;
    const each = Status.rules.get(.annoying).ticks;
    for (1..@as(usize, n) + 1) |k| {
        game.statuses.add(.robot(i), .annoying, each * @as(u16, @intCast(k)), n);
    }
}

// thrown straight back until its near side stands at the point's end
fn hold_off(game: *Game, i: usize) void {
    const way = Game.facing_vec(game.player.dir);
    const want = game.player.spec().reach - reach.bay_short;
    const px = want - Wellchain.out_to(game, game.robots.body_of(i));
    if (px <= 0) return;
    Knocks.hurl(game, i, way, robots_mod.push_for(px), harm_of(game));
}

// out of the run's way to the side it stands on, leaning ahead; with Black sheep (the level 3
// node) the herd turns on it behind the player
fn aside(game: *Game, i: usize) void {
    const ahead = Game.facing_vec(game.player.dir);
    const feet = game.player.feet_middle();
    const m = game.robots.middle(i);
    const across = ahead[0] * (m[1] - feet[1]) - ahead[1] * (m[0] - feet[0]);
    const side: f32 = if (across >= 0) 1 else -1;
    const k = reach.aside_ahead;
    const way = [2]f32{ -ahead[1] * side + ahead[0] * k, ahead[0] * side + ahead[1] * k };
    const len = @sqrt(1 + k * k);
    const unit = [2]f32{ way[0] / len, way[1] / len };
    Knocks.hurl(game, i, unit, reach.aside_knock, harm_of(game));
    if (game.tree.has_class_art(.reach)) draw_onto(game, i, 1);
}

fn harm_of(game: *const Game) u8 {
    return Knocks.slam_harm(game.player.spec().damage);
}

/// after the blade's hits: the rake carries its catch round into one heap ahead and makes all it
/// struck annoying, then every heavy hops back out of reach
pub fn step(game: *Game) void {
    const p = &game.player;
    if (p.fighter() != .reach or p.mode != .attack) return;
    const s = p.spec();
    if (p.move == .charged and s.out(p.mode_ticks)) rake(game, p.mode_ticks - s.windup + 1);
    const hop = s.hopped(p.mode_ticks) orelse return;
    if (hop == 0) game.sounds.insert(.reach_hop);
    if (hop + 1 == combat.hop_ticks) land(game);
    // a leap's even pace through the air under the lift's arc (Player.hop_lift)
    const px = s.hop / combat.hop_ticks;
    const ahead = Game.facing_vec(p.dir);
    p.move_by(.{ -ahead[0] * px, -ahead[1] * px }, &game.solid);
}

// both feet come down together out of the hop, a puff of dust round them
fn land(game: *Game) void {
    Steps.step_sound(game, 0, sfx.full);
    game.sounds.insert(.reach_land);
    Effects.kick_up_ground(game, game.player.feet_middle(), 0, std.math.pi, landing_dust);
}

const landing_dust = 3;

// px a step a caught machine is dragged at most (under half a tile: never past a wall), and the
// steps a tick
const drag_step = 7;
const drag_steps = 4;
// ticks the heap stays off balance once the rake lets go
const heap_stagger = 30;

fn rake(game: *Game, passed: u32) void {
    const a = rake_angle(game, passed);
    const out = [2]f32{ @cos(a), @sin(a) };
    const feet = game.player.feet_middle();
    const r = &game.robots;
    // the ground torn up where the point passes, the ring as wide as the blade level strikes
    const wide = reach.rake_reach[game.blade_gain(.reach)];
    const tip = [2]f32{ feet[0] + out[0] * wide, feet[1] + out[1] * wide };
    Effects.kick_up_ground(game, tip, a - std.math.pi / 2.0, 0.6, 2);
    var left = game.reach.caught;
    var place: u8 = 0;
    while (left != 0) : (left &= left - 1) {
        const i: usize = @ctz(left);
        if (!r.alive(i)) continue;
        const across = (@as(f32, @floatFromInt(place % 3)) - 1) * reach.heap_across;
        const deep = reach.heap_px + @as(f32, @floatFromInt(place / 3)) * reach.heap_behind;
        place += 1;
        const to = [2]f32{
            feet[0] + out[0] * deep - out[1] * across,
            feet[1] + out[1] * deep + out[0] * across,
        };
        for (0..drag_steps) |_| {
            const m = r.middle(i);
            const far = @sqrt((to[0] - m[0]) * (to[0] - m[0]) + (to[1] - m[1]) * (to[1] - m[1]));
            if (far < 0.5) break;
            r.reel(i, to, @min(far, drag_step), heap_stagger, &game.solid);
        }
    }
    if (passed < game.player.spec().active) return;
    for (0..r.n) |i| if (game.swing.robots & bit_of(i) != 0) draw_onto(game, i, stacks(game));
}

fn bit_of(i: usize) u16 {
    return @as(u16, 1) << @intCast(i);
}

const t = std.testing;
const world_mod = @import("../land/world.zig");
const util = @import("test_util.zig");

fn reach_at(kind: robots_mod.Kind, dx: f32, level: u2) Game {
    var g = Game.init_plain(&world_mod.overworld);
    g.robots.kind[0] = kind;
    _ = util.robot_target(&g, dx);
    g.robots.hp[0] = 200;
    g.robots.poise[0] = 200;
    g.player.weapon = .reach;
    g.tree.set_blade_level(.reach, level);
    return g;
}

fn annoying(g: *const Game, i: usize) u3 {
    return g.statuses.stacks(.robot(i), .annoying);
}

// the key held `held` ticks, then let go for `after`
fn hold(g: *Game, key: @import("../player/input.zig").Action, held: usize, after: usize) void {
    for (0..held) |_| g.step(util.press(key));
    for (0..after) |_| g.step(.empty);
}

test "reach: a jab holds a light machine off at the point, a heavy one stays" {
    var g = reach_at(.grazer, 22, 1);
    hold(&g, .attack, 1, 30);
    const jab_reach = combat.spec(.reach, .light1).reach;
    try t.expect(g.robots.hp[0] < 200);
    const gap = Wellchain.out_to(&g, g.robots.body_of(0));
    try t.expectApproxEqAbs(jab_reach - reach.bay_short, gap, 3);
    var big = reach_at(.banger, 22, 1);
    const home = big.robots.middle(0);
    hold(&big, .attack, 1, 30);
    try t.expect(big.robots.hp[0] < 200);
    try t.expectApproxEqAbs(home[0], big.robots.middle(0)[0], 3);
}

test "reach: a tap jabs, light held levels and runs while stamina lasts, let go it thrusts" {
    var tap = reach_at(.grazer, 200, 1);
    hold(&tap, .attack, 4, 1);
    for (0..20) |_| {
        try t.expect(tap.player.move == .light1);
        tap.step(.empty);
    }
    var g = reach_at(.grazer, 200, 1);
    hold(&g, .attack, combat.charge_min + 2, 0);
    try t.expectEqual(.ram, g.player.move);
    var run = g;
    run.step(.empty);
    run.step(.empty);
    try t.expectEqual(.sprint_attack, run.player.move);
    var ticks: usize = 0;
    while (g.player.move == .ram and g.player.mode == .attack) : (ticks += 1) {
        g.step(util.press(.attack));
        try t.expect(ticks < 2000);
    }
    try t.expect(ticks > 120 and g.stamina <= 0);
}

test "reach: the run throws a light machine aside and passes, a heavy one is only struck" {
    for ([_]robots_mod.Kind{ .grazer, .banger }, [_]bool{ true, false }) |kind, thrown| {
        for ([_]u2{ 1, 3 }) |level| {
            var g = reach_at(kind, 40, level);
            const home = g.robots.middle(0);
            var keys = util.press(.attack);
            keys.insert(.right);
            for (0..50) |_| g.step(keys);
            try t.expect(g.robots.hp[0] < 200);
            const off = @abs(g.robots.middle(0)[1] - home[1]);
            try t.expectEqual(thrown, off > 8);
            try t.expectEqual(thrown and level == 3, annoying(&g, 0) > 0);
        }
    }
}

test "reach: the heavy makes its target annoying by blade level and hops back out" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var g = reach_at(.banger, 30, level);
        const from = g.player.feet_middle()[0];
        hold(&g, .heavy, 1, 45);
        try t.expectEqual(@as(u3, level), annoying(&g, 0));
        try t.expect(g.player.feet_middle()[0] < from - 18);
    }
}

// three light machines round the player and one heavy, all awake and standing
fn ring(level: u2) Game {
    var g = reach_at(.grazer, 0, level);
    const at = g.robots.middle(0);
    const places = [_][2]f32{ .{ -28, 0 }, .{ 0, -26 }, .{ 4, 28 }, .{ -20, -20 } };
    const kinds = [_]robots_mod.Kind{ .grazer, .collie, .grazer, .banger };
    var homes: [places.len][2]f32 = undefined;
    for (places, &homes) |p, *h| h.* = .{ at[0] + p[0], at[1] + p[1] };
    g.robots = .init(&homes, &kinds);
    for (0..places.len) |i| {
        const m = g.robots.middle(i);
        g.robots.pos[i][0] += homes[i][0] - m[0];
        g.robots.pos[i][1] += homes[i][1] - m[1];
        g.robots.state[i] = .recover;
        g.robots.timer[i] = 60_000;
        g.robots.hp[i] = 200;
    }
    g.player.place(.{ at[0] - 8, at[1] - 28 });
    g.player.dir = .right;
    return g;
}

test "reach: the held heavy rakes the light ones round into one annoying heap ahead" {
    var g = ring(2);
    hold(&g, .heavy, combat.charge_full + 4, 0);
    const feet = g.player.feet_middle();
    const s = combat.spec(.reach, .charged);
    g.step(.empty);
    var ticks: usize = 0;
    while (g.player.mode_ticks < s.windup + s.active) : (ticks += 1) {
        g.step(.empty);
        try t.expect(g.player.move == .charged and ticks < 200);
    }
    for (0..3) |i| {
        const m = g.robots.middle(i);
        try t.expect(m[0] > feet[0] + 12 and @abs(m[1] - feet[1]) < 22);
        try t.expectEqual(@as(u3, 2), annoying(&g, i));
    }
    try t.expect(g.robots.middle(3)[0] < feet[0] and annoying(&g, 3) == 2);
    for (0..combat.hop_wait + combat.hop_ticks + 2) |_| g.step(.empty);
    try t.expect(g.player.feet_middle()[0] < feet[0] - 18);
}

test "reach: the raking body turns through every facing once, then hops up and lands" {
    var g = ring(1);
    hold(&g, .heavy, combat.charge_full + 4, 1);
    const s = combat.spec(.reach, .charged);
    while (g.player.mode_ticks < s.windup) g.step(.empty);
    var seen: [5]Dir = undefined;
    var turns: usize = 0;
    var highest: f32 = 0;
    while (g.player.mode == .attack) : (g.step(.empty)) {
        const shown = g.player.shown_dir();
        if (turns == 0 or seen[turns - 1] != shown) {
            try t.expect(turns < seen.len);
            seen[turns] = shown;
            turns += 1;
        }
        const lift = g.player.hop_lift();
        try t.expectEqual(s.hopped(g.player.mode_ticks) != null, g.player.frame() == 2);
        highest = @max(highest, lift);
    }
    try t.expectEqualSlices(Dir, &.{ .right, .down, .left, .up, .right }, seen[0..turns]);
    try t.expect(highest > 5 and g.player.hop_lift() == 0);
}

test "reach: the levelled run strides through its six frames and stands on the first" {
    var g = reach_at(.grazer, 200, 1);
    var keys = util.press(.attack);
    hold(&g, .attack, combat.charge_min + 4, 0);
    try t.expectEqual(0, g.player.frame());
    keys.insert(.right);
    var seen: u8 = 0;
    for (0..40) |_| {
        g.step(keys);
        seen |= @as(u8, 1) << @intCast(g.player.frame());
    }
    try t.expectEqual(0b111_1110, seen);
    g.step(util.press(.attack));
    try t.expectEqual(0, g.player.frame());
}

test "reach: the rake leaves a fresh light herd alive at every level" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var g = ring(level);
        for (0..3) |i| g.robots.hp[i] = g.robots.row(i).hp;
        hold(&g, .heavy, combat.charge_full + 4, 30);
        for (0..3) |i| try t.expect(g.robots.alive(i) and annoying(&g, i) > 0);
    }
}

test "reach: annoying machines heaped together go for each other, a lone one for the player" {
    var g = ring(1);
    g.statuses.add(.robot(0), .annoying, 600, 1);
    const me = g.player.feet_middle();
    try t.expectEqual(Game.Annoy.Aim.player, Game.Annoy.gather(&g).aim(&g, 0, me));
    g.statuses.add(.robot(3), .annoying, 600, 1);
    const got = Game.Annoy.gather(&g).aim(&g, 0, me);
    try t.expectEqual(Game.Annoy.Aim{ .machine = 3 }, got);
}

// the ticks out of the next `ticks` that play `sound`
fn heard(g: *Game, keys: @import("../player/input.zig").Actions, ticks: usize, sound: sfx.Sfx) u32 {
    var n: u32 = 0;
    for (0..ticks) |_| {
        g.step(keys);
        n += @intFromBool(g.sounds.contains(sound));
    }
    return n;
}

test "reach: a jab stabs, the thrust pierces, the heavy rings the bell of its blade level" {
    var jab = reach_at(.grazer, 22, 1);
    jab.step(util.press(.attack));
    try t.expect(heard(&jab, .empty, 30, .reach_stab) == 1);
    const bells_of = [_]sfx.Sfx{ .reach_bell_1, .reach_bell_2, .reach_bell_3 };
    for ([_]u2{ 1, 2, 3 }) |level| {
        var g = reach_at(.banger, 30, level);
        g.step(util.press(.heavy));
        for (0..45) |_| {
            g.step(.empty);
            for (bells_of, 1..) |b, l| if (g.sounds.contains(b)) try t.expectEqual(level, l);
        }
        try t.expect(annoying(&g, 0) == level);
    }
}

test "reach: the run is heard once as it levels, then only its strides' footfalls" {
    var g = reach_at(.grazer, 200, 1);
    var keys = util.press(.attack);
    keys.insert(.right);
    const levelled = heard(&g, keys, combat.charge_min + 2, .reach_level);
    try t.expectEqual(@as(u32, 1), levelled);
    try t.expectEqual(.ram, g.player.move);
    var steps: u32 = 0;
    for (0..60) |_| {
        const last = g.stepped_at;
        g.step(keys);
        try t.expect(!g.sounds.contains(.reach_level) and !g.sounds.contains(.reach_jab));
        steps += @intFromBool(g.stepped_at != last);
    }
    // two footfalls a six frame cycle of five ticks each
    try t.expectEqual(@as(u32, 4), steps);
}

test "reach: the heavy hops back with a scuff and lands on both feet" {
    var g = reach_at(.banger, 200, 1);
    g.step(util.press(.heavy));
    const s = combat.spec(.reach, .heavy);
    while (g.player.mode_ticks + 1 < s.windup + s.active + combat.hop_wait) g.step(.empty);
    try t.expectEqual(@as(u32, 1), heard(&g, .empty, 1, .reach_hop));
    try t.expectEqual(@as(u32, 0), heard(&g, .empty, combat.hop_ticks - 2, .reach_land));
    const last = g.stepped_at;
    try t.expectEqual(@as(u32, 1), heard(&g, .empty, 1, .reach_land));
    try t.expect(g.stepped_at != last);
}

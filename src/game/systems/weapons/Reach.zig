//! Shepherd's Reach in play: the point's hold off, the run, the bell, the rake
// kb/design/weapons.txt

const std = @import("std");
const combat = @import("../../fight/combat.zig");
const Mobs = @import("../../entities/Mobs.zig");
const Game = @import("../../Game.zig");
const particles = @import("../fx/particles.zig");
const Knocks = @import("Knocks.zig");
const Status = @import("../fight/Status.zig");
const player_sounds = @import("../audio/player_sounds.zig");
const Wellchain = @import("Wellchain.zig");
const reach = @import("../../fight/weapons/reach.zig");
const engine = @import("engine");

const Reach = @This();

// the light mobs the rake has caught this round
caught: Mobs.Set = .empty,

/// the rake strikes by the slice it passes this tick, as wide as the blade level's ring; every
/// other blow keeps its box
pub fn blade(game: *Game, box: ?[4]f32) ?[4]f32 {
    const p = &game.player;
    if (box == null or p.fighter() != .reach or p.move != .charged) return box;
    const passed = p.mode_ticks - p.spec().windup;
    if (passed == 0) game.reach.caught = .empty;
    const r = reach.rake_reach[game.blade_gain(.reach)];
    const mid = p.feet_middle();
    var lo = mid;
    var hi = mid;
    for ([_]f32{ rake_angle(game, passed), rake_angle(game, passed + 1) }) |a| {
        const tip = @Vector(2, f32){ mid[0] + @cos(a) * r, mid[1] + @sin(a) * r };
        lo = @min(lo, tip);
        hi = @max(hi, tip);
    }
    return .{ lo[0], lo[1], hi[0] - lo[0], hi[1] - lo[1] };
}

// the rake's angle `n` ticks into its rounds about the feet, from the facing back to it each
fn rake_angle(game: *const Game, n: u32) f32 {
    const share = @as(f32, @floatFromInt(n)) / @as(f32, @floatFromInt(game.player.spec().active));
    return game.player.dir.angle() + std.math.tau * reach.rake_rounds * share;
}

/// a Reach blow landed on mob i: a thrust holds a light one off at the point, the run throws
/// it aside, the bell makes it annoying, the rake catches it; a heavy one is only struck, and
/// a heavy or the rake landed on it hops back out after
pub const weapon: combat.Weapon = .reach;

pub fn cut(game: *Game, i: usize, _: @Vector(2, f32), _: bool) void {
    const light = game.mobs.row(i).heft == .small;
    const hopping = game.player.move == .heavy or game.player.move == .heavy2 or
        game.player.move == .charged;
    if (hopping and !light) game.player.niche.hops = true;
    switch (game.player.move) {
        .light1, .light2, .light3, .roll_attack, .sprint_attack => if (light) hold_off(game, i),
        .ram => if (light) aside(game, i),
        .heavy, .heavy2 => draw_onto(game, i, stacks(game)),
        .charged => {
            // one full stop and flash a round, not one a mob
            if (game.reach.caught.count() != 0) {
                game.hit_stop = @min(game.hit_stop, later_stop);
                game.impact = @min(game.impact, later_stop);
            }
            if (light) game.reach.caught.set(i);
        },
        else => {},
    }
}

const later_stop = 1;

/// what a Reach blow sounds on a mob: the thrust drives the point in, the run shoulders with
/// the haft, the heavies ring the crook's bell by blade level, the rake's crook catches; null
/// for the jabs (the class's own hit) and every other class
pub fn hit_sound(game: *const Game) ?recipes.Id {
    if (game.player.fighter() != .reach) return null;
    return switch (game.player.move) {
        .light3, .sprint_attack, .riposte => .reach_pierce,
        .ram => .reach_shove,
        .heavy, .heavy2 => bells[game.blade_gain(.reach)],
        .charged => .reach_catch,
        else => null,
    };
}

const bells = [3]recipes.Id{ .reach_bell_1, .reach_bell_2, .reach_bell_3 };

/// the bell struck smaller under every other Reach blow on a mob, by blade level: a tap under
/// the jabs, the run and the rake's catch, a ring under the thrusts; null under the heavies
/// (their own bell) and for every other class
pub fn bell_under(game: *const Game) ?recipes.Id {
    if (game.player.fighter() != .reach) return null;
    const level = game.blade_gain(.reach);
    return switch (game.player.move) {
        .light1, .light2, .roll_attack, .ram, .charged => taps[level],
        .light3, .sprint_attack, .riposte => rings[level],
        else => null,
    };
}

const taps = [3]recipes.Id{ .reach_tap_1, .reach_tap_2, .reach_tap_3 };
const rings = [3]recipes.Id{ .reach_ring_1, .reach_ring_2, .reach_ring_3 };

fn stacks(game: *const Game) u3 {
    return @as(u3, game.blade_gain(.reach)) + 1;
}

/// mob i draws the others onto it: `n` stacks, dropping one every stack's time
fn draw_onto(game: *Game, i: usize, n: u3) void {
    if (!game.mobs.alive(i)) return;
    const each = Status.rules.get(.annoying).ticks;
    for (1..@as(usize, n) + 1) |k| {
        game.statuses.add(.mob(i), .annoying, each * @as(u16, @intCast(k)), n);
    }
}

// thrown straight back until its near side stands at the point's end
fn hold_off(game: *Game, i: usize) void {
    const way = game.player.dir.ahead();
    const want = game.player.spec().reach - reach.bay_short;
    const px = want - Wellchain.out_to(game, game.mobs.body_of(i));
    if (px <= 0) return;
    Knocks.hurl(game, i, way, Mobs.push_for(px), harm_of(game));
}

// out of the run's way to the side it stands on, leaning ahead; with Black sheep (the level 3
// node) the herd turns on it behind the player
fn aside(game: *Game, i: usize) void {
    const ahead = game.player.dir.ahead();
    const feet = game.player.feet_middle();
    const m = game.mobs.middle(i);
    const across = ahead[0] * (m[1] - feet[1]) - ahead[1] * (m[0] - feet[0]);
    const side: f32 = if (across >= 0) 1 else -1;
    const k = reach.aside_ahead;
    const way = @Vector(2, f32){ -ahead[1] * side + ahead[0] * k, ahead[0] * side + ahead[1] * k };
    const len = @sqrt(1 + k * k);
    const unit = @Vector(2, f32){ way[0] / len, way[1] / len };
    Knocks.hurl(game, i, unit, reach.aside_knock, harm_of(game));
    if (game.skilltree.has_class_art(.reach)) draw_onto(game, i, 1);
}

fn harm_of(game: *const Game) u16 {
    return Knocks.slam_harm(game.player.spec().damage);
}

/// after the blade's hits: the run stops short of a heavy body, the rake carries its catch round
/// into one heap ahead and makes all it struck annoying, then a heavy that met a heavy body
/// hops back out of reach
pub fn step(game: *Game, _: ?[4]f32) void {
    const p = &game.player;
    if (p.fighter() != .reach or p.mode != .attack) return;
    if (p.move == .ram and heavy_ahead(game)) {
        p.move = .ram_hop;
        p.mode_ticks = 0;
        p.hold = false;
        p.niche.running = 0;
        p.niche.hops = true;
    }
    const s = p.spec();
    if (p.move == .charged and s.out(p.mode_ticks)) rake(game, p.mode_ticks - s.windup + 1);
    const hop = s.hopped(p.mode_ticks) orelse return;
    if (hop == 0) game.sounds.insert(.reach_hop);
    if (hop + 1 == combat.back_hop_ticks) land(game);
    // a leap's even pace through the air under the lift's arc (Player.hop_lift)
    const px = s.niche.back_hop / combat.back_hop_ticks;
    const ahead = p.dir.ahead();
    p.move_by(.{ -ahead[0] * px, -ahead[1] * px }, &game.solid);
}

// a body the run cannot throw aside within `bump_px` ahead of the feet, before it touches
fn heavy_ahead(game: *const Game) bool {
    const f = game.player.feet();
    const ahead = game.player.dir.ahead();
    const gap = reach.bump_px;
    const box = [4]f32{
        f[0] + @min(0, ahead[0] * gap),
        f[1] + @min(0, ahead[1] * gap),
        f[2] + @abs(ahead[0]) * gap,
        f[3] + @abs(ahead[1]) * gap,
    };
    const r = &game.mobs;
    for (0..r.n) |i| {
        if (!r.alive(i) or r.row(i).heft == .small) continue;
        if (engine.vecmath.overlaps(box, r.body_of(i))) return true;
    }
    return false;
}

// both feet come down together out of the hop, a puff of dust round them
fn land(game: *Game) void {
    player_sounds.step_sound(game, 0, engine.Mixer.full);
    game.sounds.insert(.reach_land);
    particles.kick_up_ground(game, game.player.feet_middle(), 0, std.math.pi, landing_dust);
}

const landing_dust = 3;

// px a step a caught mob is dragged at most (under half a tile: never past a wall), and the
// steps a tick
const drag_step = 7;
const drag_steps = 4;
// ticks the heap stays off balance once the rake lets go
const heap_stagger = 30;

// pitch each round of the rake whooshes higher than the one before
const round_pitch = 6;

fn rake(game: *Game, passed: u32) void {
    const into = passed - 1;
    if (into > 0 and into % reach.rake_round == 0) {
        const round: i8 = @intCast(into / reach.rake_round);
        game.sounds.put(.reach_rake, engine.Mixer.full, 0, round * round_pitch);
    }
    const a = rake_angle(game, passed);
    const out = @Vector(2, f32){ @cos(a), @sin(a) };
    const feet = game.player.feet_middle();
    const r = &game.mobs;
    // the ground torn up where the point passes, the ring as wide as the blade level strikes
    const wide = reach.rake_reach[game.blade_gain(.reach)];
    const tip = @Vector(2, f32){ feet[0] + out[0] * wide, feet[1] + out[1] * wide };
    particles.kick_up_ground(game, tip, a - std.math.pi / 2.0, 0.6, 2);
    var left = game.reach.caught.iterator(.{});
    var place: u8 = 0;
    while (left.next()) |i| {
        if (!r.alive(i)) continue;
        const across = (@as(f32, @floatFromInt(place % 3)) - 1) * reach.heap_across;
        const deep = reach.heap_px + @as(
            f32,
            @floatFromInt(place / 3),
        ) * reach.heap_behind;
        place += 1;
        const to = @Vector(2, f32){
            feet[0] + out[0] * deep - out[1] * across,
            feet[1] + out[1] * deep + out[0] * across,
        };
        r.reel_to(i, to, drag_step, drag_steps, heap_stagger, &game.solid);
    }
    if (passed < game.player.spec().active) return;
    for (0..r.n) |i| if (game.swing.mobs.isSet(i)) draw_onto(game, i, stacks(game));
}

const t = std.testing;
const test_util = @import("../test_util.zig");
const recipes = @import("recipes");
const mob_types = @import("../../entities/mobs/types.zig");
const Annoy = @import("../fight/Annoy.zig");
const player_look = @import("../../player/look.zig");

fn reach_at(kind: mob_types.Kind, dx: f32, level: u2) Game {
    var g = Game.init_plain();
    g.mobs.kind[0] = kind;
    _ = test_util.mob_target(&g, dx);
    g.mobs.hp[0] = 2000;
    g.mobs.poise[0] = 200;
    g.player.weapon = .reach;
    g.skilltree.set_blade_level(.reach, level);
    return g;
}

fn annoying(g: *const Game, i: usize) u3 {
    return g.statuses.stacks(.mob(i), .annoying);
}

// the key held `held` ticks, then let go for `after`
fn hold(g: *Game, key: @import("../../input/controls.zig").Action, held: usize, after: usize) void {
    for (0..held) |_| g.step(test_util.press(key));
    for (0..after) |_| g.step(.empty);
}

test "reach: a jab holds a light mob off at the point, a heavy one stays" {
    var g = reach_at(.grazer, 22, 1);
    hold(&g, .attack, 1, 30);
    const jab_reach = combat.spec(.reach, .light1).reach;
    try t.expect(g.mobs.hp[0] < 2000);
    const gap = Wellchain.out_to(&g, g.mobs.body_of(0));
    try t.expectApproxEqAbs(jab_reach - reach.bay_short, gap, 3);
    var big = reach_at(.banger, 22, 1);
    const home = big.mobs.middle(0);
    hold(&big, .attack, 1, 30);
    try t.expect(big.mobs.hp[0] < 2000);
    try t.expectApproxEqAbs(home[0], big.mobs.middle(0)[0], 3);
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
        g.step(test_util.press(.attack));
        try t.expect(ticks < 2000);
    }
    try t.expect(ticks > 120 and g.vitals.stamina <= 0);
}

test "reach: the run throws a light mob aside and passes, a heavy one is only struck" {
    for ([_]mob_types.Kind{ .grazer, .banger }, [_]bool{ true, false }) |kind, thrown| {
        for ([_]u2{ 1, 3 }) |level| {
            var g = reach_at(kind, 40, level);
            const home = g.mobs.middle(0);
            var keys = test_util.press(.attack);
            keys.insert(.right);
            for (0..50) |_| g.step(keys);
            try t.expect(g.mobs.hp[0] < 2000);
            const off = @abs(g.mobs.middle(0)[1] - home[1]);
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

test "reach: the second heavy springs in only over the ground a hop back gave" {
    for ([_]mob_types.Kind{ .banger, .grazer }) |kind| {
        var g = reach_at(kind, 30, 1);
        g.step(test_util.press(.heavy));
        while (g.player.mode_ticks < combat.spec(.reach, .heavy).chain_from) g.step(.empty);
        g.step(test_util.press(.heavy));
        try t.expectEqual(combat.Move.heavy2, g.player.move);
        const from = g.player.feet_middle()[0];
        const s = combat.spec(.reach, .heavy2);
        while (g.player.mode_ticks < s.windup + s.active) g.step(.empty);
        const went = g.player.feet_middle()[0] - from;
        try t.expect(if (kind == .banger) went > 15 else went < 6);
    }
}

// three light mobs round the player and one heavy, all awake and standing
fn ring(level: u2) Game {
    var g = reach_at(.grazer, 0, level);
    const at = g.mobs.middle(0);
    const places = [_]@Vector(2, f32){ .{ -28, 0 }, .{ 0, -26 }, .{ 4, 28 }, .{ -20, -20 } };
    const kinds = [_]mob_types.Kind{ .grazer, .collie, .grazer, .banger };
    var homes: [places.len][2]f32 = undefined;
    for (places, &homes) |p, *h| h.* = at + p;
    test_util.arena(&g, &homes, &kinds);
    for (0..places.len) |i| {
        const m = g.mobs.middle(i);
        g.mobs.pos[i][0] += homes[i][0] - m[0];
        g.mobs.pos[i][1] += homes[i][1] - m[1];
        test_util.still(&g, i);
        g.mobs.hp[i] = 2000;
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
        const m = g.mobs.middle(i);
        try t.expect(m[0] > feet[0] + 12 and @abs(m[1] - feet[1]) < 22);
        try t.expectEqual(@as(u3, 2), annoying(&g, i));
    }
    try t.expect(g.mobs.middle(3)[0] < feet[0] and annoying(&g, 3) == 2);
    for (0..combat.hop_wait + combat.back_hop_ticks + 2) |_| g.step(.empty);
    try t.expect(g.player.feet_middle()[0] < feet[0] - 18);
}

test "reach: the raking body turns through every facing each round, then hops up and lands" {
    var g = ring(1);
    hold(&g, .heavy, combat.charge_full + 4, 1);
    const s = combat.spec(.reach, .charged);
    while (g.player.mode_ticks < s.windup) g.step(.empty);
    const Dir = @import("engine").Strip.Dir;
    const quarters = 4 * reach.rake_rounds + 1;
    var seen: [quarters]Dir = undefined;
    var turns: usize = 0;
    var highest: f32 = 0;
    while (g.player.mode == .attack) : (g.step(.empty)) {
        const shown = player_look.shown_dir(&g.player);
        if (turns == 0 or seen[turns - 1] != shown) {
            try t.expect(turns < seen.len);
            seen[turns] = shown;
            turns += 1;
        }
        const lift = g.player.hop_lift();
        try t.expectEqual(s.hopped(g.player.mode_ticks) != null, player_look.frame(&g.player) == 2);
        highest = @max(highest, lift);
    }
    try t.expectEqual(quarters, turns);
    const clockwise = [_]Dir{ .right, .down, .left, .up };
    for (seen, 0..) |dir, k| try t.expectEqual(clockwise[k % 4], dir);
    try t.expect(highest > 5 and g.player.hop_lift() == 0);
}

test "reach: the rake whooshes once a round, each round higher" {
    var g = ring(1);
    hold(&g, .heavy, combat.charge_full + 4, 1);
    var whooshes: usize = 0;
    var last_pitch: i8 = std.math.minInt(i8);
    while (g.player.mode == .attack) : (g.step(.empty)) {
        const whoosh = g.sounds.of(.reach_rake) orelse continue;
        try t.expect(whoosh.pitch > last_pitch);
        last_pitch = whoosh.pitch;
        whooshes += 1;
    }
    try t.expectEqual(reach.rake_rounds, whooshes);
}

test "reach: the levelled run strides through its six frames, on along the facing unsteered" {
    var g = reach_at(.grazer, 200, 1);
    var keys = test_util.press(.attack);
    hold(&g, .attack, combat.charge_min + 4, 0);
    keys.insert(.right);
    var seen: u8 = 0;
    for (0..40) |_| {
        g.step(keys);
        seen |= @as(u8, 1) << @intCast(player_look.frame(&g.player));
    }
    try t.expectEqual(0b111_1110, seen);
    g.player.dir = .down;
    const at = g.player.pos;
    var strode: u8 = 0;
    for (0..20) |_| {
        g.step(test_util.press(.attack));
        strode |= @as(u8, 1) << @intCast(player_look.frame(&g.player));
    }
    try t.expect(g.player.move == .ram and g.player.pos[1] > at[1] + 20);
    try t.expectEqual(at[0], g.player.pos[0]);
    try t.expect(strode & ~@as(u8, 1) != 0);
}

test "reach: the rake leaves a fresh light herd alive at every level" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var g = ring(level);
        for (0..3) |i| g.mobs.hp[i] = g.mobs.row(i).hp;
        const round = combat.spec(.reach, .charged);
        hold(&g, .heavy, combat.charge_full + 4, round.windup + round.active + 10);
        for (0..3) |i| try t.expect(g.mobs.alive(i) and annoying(&g, i) > 0);
    }
}

test "reach: annoying mobs heaped together go for each other, a lone one for the player" {
    var g = ring(1);
    g.statuses.add(.mob(0), .annoying, 600, 1);
    const me = g.player.feet_middle();
    try t.expectEqual(Annoy.Aim.player, Annoy.gather(&g).aim(&g, 0, me));
    g.statuses.add(.mob(3), .annoying, 600, 1);
    const got = Annoy.gather(&g).aim(&g, 0, me);
    try t.expectEqual(Annoy.Aim{ .mob = 3 }, got);
}

// the ticks out of the next `ticks` that play `sound`
fn heard(
    g: *Game,
    keys: @import("../../input/controls.zig").Actions,
    ticks: usize,
    sound: recipes.Id,
) u32 {
    var n: u32 = 0;
    for (0..ticks) |_| {
        g.step(keys);
        n += @intFromBool(g.sounds.contains(sound));
    }
    return n;
}

test "reach: a jab stabs, the thrust pierces, the heavy rings the bell of its blade level" {
    var jab = reach_at(.grazer, 22, 1);
    jab.step(test_util.press(.attack));
    try t.expect(heard(&jab, .empty, 30, .reach_stab) == 1);
    const bells_of = [_]recipes.Id{ .reach_bell_1, .reach_bell_2, .reach_bell_3 };
    for ([_]u2{ 1, 2, 3 }) |level| {
        var g = reach_at(.banger, 30, level);
        g.step(test_util.press(.heavy));
        for (0..45) |_| {
            g.step(.empty);
            for (bells_of, 1..) |b, l| if (g.sounds.contains(b)) try t.expectEqual(level, l);
        }
        try t.expect(annoying(&g, 0) == level);
    }
}

test "reach: under a jab the level's bell taps, under the heavy only its own bell rings" {
    for ([_]u2{ 1, 2, 3 }, taps) |level, tap| {
        var jab = reach_at(.grazer, 22, level);
        jab.step(test_util.press(.attack));
        try t.expectEqual(@as(u32, 1), heard(&jab, .empty, 30, tap));

        var heavy = reach_at(.banger, 30, level);
        heavy.step(test_util.press(.heavy));
        for (0..45) |_| {
            heavy.step(.empty);
            for (taps ++ rings) |small| try t.expect(!heavy.sounds.contains(small));
        }
    }
}

test "reach: the run is heard once as it levels, then only its strides' footfalls" {
    var g = reach_at(.grazer, 200, 1);
    var keys = test_util.press(.attack);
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

test "reach: the heavy hops back off a heavy body with a scuff and lands on both feet" {
    var g = reach_at(.banger, 22, 1);
    g.step(test_util.press(.heavy));
    const s = combat.spec(.reach, .heavy);
    while (g.player.mode_ticks + 1 < s.windup + s.active + combat.hop_wait) g.step(.empty);
    try t.expectEqual(@as(u32, 1), heard(&g, .empty, 1, .reach_hop));
    try t.expectEqual(@as(u32, 0), heard(&g, .empty, combat.back_hop_ticks - 2, .reach_land));
    const last = g.stepped_at;
    try t.expectEqual(@as(u32, 1), heard(&g, .empty, 1, .reach_land));
    try t.expect(g.stepped_at != last);
}

test "reach: the heavy stands its ground on a miss and off a light body: no hop" {
    for ([_]struct { mob_types.Kind, f32 }{ .{ .banger, 200 }, .{ .grazer, 22 } }) |c| {
        var g = reach_at(c[0], c[1], 1);
        const at = g.player.pos;
        g.step(test_util.press(.heavy));
        const s = combat.spec(.reach, .heavy);
        const end = s.windup + s.active + combat.hop_wait + combat.back_hop_ticks;
        try t.expectEqual(@as(u32, 0), heard(&g, .empty, end, .reach_hop));
        try t.expect(g.player.pos[0] >= at[0]);
    }
}

test "reach: the run stops short of a heavy body and hops back, unhurt" {
    var g = reach_at(.banger, 70, 1);
    const hp = g.vitals.health;
    var hopped = false;
    for (0..120) |_| {
        g.step(test_util.press(.attack));
        try t.expect(!engine.vecmath.overlaps(g.player.feet(), g.mobs.body_of(0)));
        if (g.player.move == .ram_hop) hopped = true;
        if (hopped) break;
    }
    try t.expect(hopped);
    for (0..40) |_| g.step(.empty);
    try t.expectEqual(hp, g.vitals.health);
    try t.expect(g.mobs.body_of(0)[0] - (g.player.feet()[0] + g.player.feet()[2]) > reach.bump_px);
}

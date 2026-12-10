//! Shears in play (kb/design.txt Shears moves): the second snip, back hits, grip, the run's turn

const std = @import("std");
const Game = @import("../Game.zig");
const Fatigue = @import("../fight/Fatigue.zig");
const combat = @import("../fight/combat.zig");
const daggers = combat.daggers;
const Dir = @import("../art/art.zig").Dir;

/// the off hand's blade on a snip and the turn at the run's end: a snip's second blade cuts
/// again what the first one cut; the run through turns round behind the machine it passed
pub fn step(game: *Game) void {
    const p = &game.player;
    if (p.fighter() != .daggers or p.mode != .attack) return;
    const s = p.spec();
    if (daggers.snips(p.move) and p.mode_ticks == s.windup + daggers.second_cut) {
        game.swing = .{};
        game.cue(.shears_snip_off, game.kit().strike.get(p.move), 0);
    }
    if (p.move == .charged and p.mode_ticks == s.windup + s.active) p.dir = turned(p.dir);
}

/// a Shears blow from `from` lands in machine i's back (before the blow turns it round)
pub fn behind(game: *const Game, i: usize, from: [2]f32) bool {
    if (game.player.fighter() != .daggers) return false;
    const m = game.robots.middle(i);
    const away = unit(.{ m[0] - from[0], m[1] - from[1] });
    return Fatigue.face_of(away, game.robots.face[i]) == .back;
}

/// the damage of a blow, twice as deep into the back
pub fn damage(base: u8, back: bool) u8 {
    return if (back) base *| 2 else base;
}

/// a cut landed on machine i: a back cut bites with its own sound; the scissor snap grips what
/// it caught, it stands where it is
pub fn cut(game: *Game, i: usize, from: [2]f32, back: bool) void {
    const at = game.robots.middle(i)[0];
    if (back) game.play_at(.shears_back, at);
    const m = game.player.move;
    if (m != .heavy and m != .heavy2) return;
    _ = game.robots.stagger(i, from);
    game.robots.pin(i, daggers.grip_ticks);
    game.play_at(.shears_grip, at);
}

fn turned(d: Dir) Dir {
    return switch (d) {
        .down => .up,
        .up => .down,
        .right => .left,
        .left => .right,
    };
}

fn unit(v: [2]f32) [2]f32 {
    const l = @sqrt(v[0] * v[0] + v[1] * v[1]);
    return if (l == 0) .{ 0, 0 } else .{ v[0] / l, v[1] / l };
}

const t = std.testing;
const world_mod = @import("../land/world.zig");
const util = @import("test_util.zig");

fn shears_at(g: *Game, dx: f32, robot_faces: [2]f32) void {
    _ = util.robot_target(g, dx);
    g.player.weapon = .daggers;
    g.robots.hp[0] = 200;
    g.robots.face[0] = robot_faces;
}

fn swing(g: *Game, key: @import("../player/input.zig").Action, ticks: usize) void {
    g.step(util.press(key));
    for (0..ticks) |_| g.step(.empty);
}

test "shears: a snip cuts twice, one blade then the other" {
    var g = Game.init_plain(&world_mod.overworld);
    shears_at(&g, 18, .{ -1, 0 });
    swing(&g, .attack, 40);
    try t.expectEqual(200 - 2 * combat.spec(.daggers, .light1).damage, g.robots.hp[0]);
}

test "shears: a blow into a machine's back cuts twice as deep, its front as plain" {
    var front = Game.init_plain(&world_mod.overworld);
    shears_at(&front, 18, .{ -1, 0 });
    var back = Game.init_plain(&world_mod.overworld);
    shears_at(&back, 18, .{ 1, 0 });
    swing(&front, .attack, 40);
    swing(&back, .attack, 40);
    try t.expectEqual(2 * (200 - front.robots.hp[0]), 200 - back.robots.hp[0]);
}

test "shears: the scissor snap grips a machine: it stands still for the grip" {
    var g = Game.init_plain(&world_mod.overworld);
    shears_at(&g, 18, .{ -1, 0 });
    g.robots.state[0] = .chase;
    const s = combat.spec(.daggers, .heavy);
    g.step(util.press(.heavy));
    var caught: usize = 0;
    for (0..s.total()) |k| {
        g.step(.empty);
        if (g.robots.hp[0] < 200) {
            caught = k;
            break;
        }
    }
    try t.expect(caught > 0);
    const at = g.robots.middle(0);
    for (0..daggers.grip_ticks - 1) |_| g.step(.empty);
    try t.expect(g.robots.state[0] == .stagger or g.robots.state[0] == .open);
    try t.expectEqual(at, g.robots.middle(0));
}

test "shears: the run through carries the player past the machine and turns round" {
    var g = Game.init_plain(&world_mod.overworld);
    shears_at(&g, 18, .{ -1, 0 });
    const x = g.player.pos[0];
    for (0..combat.charge_full + 4) |_| g.step(util.press(.attack));
    for (0..80) |_| g.step(.empty);
    try t.expectApproxEqAbs(x + daggers.run_px, g.player.pos[0], 1);
    try t.expectEqual(.left, g.player.dir);
    try t.expect(g.robots.hp[0] < 200);
    try t.expect(g.player.feet_middle()[0] > g.robots.middle(0)[0]);
}

// steps `ticks` with no input, true when `s` sounded on any of them
fn hears(g: *Game, s: @import("../audio/sfx.zig").Sfx, ticks: usize) bool {
    var heard = false;
    for (0..ticks) |_| {
        g.step(.empty);
        heard = heard or g.sounds.contains(s);
    }
    return heard;
}

test "shears: the off hand's snip, a back cut's bite and the snap's grip each sound" {
    var front = Game.init_plain(&world_mod.overworld);
    shears_at(&front, 18, .{ -1, 0 });
    front.step(util.press(.attack));
    try t.expect(hears(&front, .shears_snip_off, 20));
    var back = Game.init_plain(&world_mod.overworld);
    shears_at(&back, 18, .{ 1, 0 });
    back.step(util.press(.attack));
    try t.expect(hears(&back, .shears_back, 30));
    front.step(.empty);
    try t.expect(!hears(&front, .shears_back, 30));
    var g = Game.init_plain(&world_mod.overworld);
    shears_at(&g, 18, .{ -1, 0 });
    g.step(util.press(.heavy));
    try t.expect(hears(&g, .shears_grip, 40));
}

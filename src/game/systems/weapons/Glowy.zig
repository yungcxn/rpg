//! Glowy in play: the boomerang throw, the recall, the way home, the catch and its cut
// kb/design/weapons.txt Glowy; the flight is Shots' glowy kind

const std = @import("std");
const combat = @import("../../fight/combat.zig");
const Game = @import("../../Game.zig");
const Shots = @import("../fight/Shots.zig");
const game_sound = @import("../audio/sound.zig");
const particles = @import("../fx/particles.zig");
const particle_kinds = @import("../../fx/particles/kinds.zig");
const recipes = @import("recipes");

const Glowy = @This();

// a light pressed at most this many ticks before the blade reaches the hand arms the catch's
// cut; one pressed earlier on its way home misses the cut this time (the skill, the user
// 2026-12-13)
pub const cut_window = 8;
// px ahead of the hand the blade leaves it
const throw_lead = 8;
// level 2: radians a tick the stick turns it going out, and how far it bows the way home
const steer_turn = 0.12;
const home_bow = 0.6;
// px the thrown blade flies for one whole turn (the view draws the turns between); each half
// turn at speed, an edge whooshes past
pub const turn_px = 42;
const whoosh_px = turn_px / 2;
// px a tick it seems to fly at rest, so it still turns slowly
const idle_px = 0.6;
// px a tick below which a turn makes no whoosh, and at which its pitch and gain are highest
const whoosh_from = 2;
const whoosh_top = 10;
// glints the hand throws off as it catches the blade
const catch_glints = 5;

pub const Cut = enum { open, armed, missed };

/// the fire burning under Glowy's swing or spin sound `swing` at its blade level
/// (kb/design/weapons.txt weapon sounds), null at level 1 and for every other sound
pub fn fire(game: *const Game, swing: recipes.Id) ?recipes.Id {
    const gain = game.blade_gain(.glowy);
    if (gain == 0) return null;
    const row: [2]recipes.Id = switch (swing) {
        .swing_glowy => .{ .glowy_fire_swing_2, .glowy_fire_swing_3 },
        .glowy_flick => .{ .glowy_fire_flick_2, .glowy_fire_flick_3 },
        .glowy_whirl => .{ .glowy_fire_whirl_2, .glowy_fire_whirl_3 },
        .glowy_late => .{ .glowy_fire_late_2, .glowy_fire_late_3 },
        .glowy_throw => .{ .glowy_fire_throw_2, .glowy_fire_throw_3 },
        .glowy_spin => .{ .glowy_fire_spin_2, .glowy_fire_spin_3 },
        else => return null,
    };
    return row[gain - 1];
}

cut: Cut = .open,
// px flown so far plus the slow turn at rest; it stands while the blade is stuck in a body
flown: f32 = 0,

/// the blade in flight, null while it is in the hand
pub fn thrown(game: *const Game) ?usize {
    const s = &game.shots;
    return for (s.kind[0..s.n], 0..) |kind, i| {
        if (kind == .glowy) break i;
    } else null;
}

/// the hand the blade flies home to, in the air as the shot's middle
pub fn hand(game: *const Game) @Vector(2, f32) {
    const feet = game.player.feet_middle();
    return .{ feet[0], feet[1] - Shots.specs.get(.glowy).up };
}

/// the charged heavy throws the blade as its blade would come out; it strikes nothing itself
pub fn blade(game: *Game, box: ?[4]f32) ?[4]f32 {
    const p = &game.player;
    if (p.fighter() != .glowy or p.mode != .attack or p.move != .charged) return box;
    if (box != null and p.mode_ticks == p.spec().windup and thrown(game) == null) {
        const ahead = p.dir.ahead();
        const lead: @Vector(2, f32) = @splat(throw_lead);
        const damage = combat.leveled(p.spec().damage, game.blade_gain(.glowy));
        Shots.shoot(game, .glowy, .player, hand(game) + ahead * lead, ahead, damage);
        game.glowy = .{};
    }
    return null;
}

/// while the blade flies the hands are bare: a light calls it home, or close to the hand arms
/// the catch's cut; the heavy, the parry and the spell do nothing, the roll goes on
pub fn bare(game: *Game, press: combat.Press) combat.Press {
    const i = thrown(game) orelse return press;
    switch (press) {
        .none, .roll => return press,
        .light => {},
        .heavy, .parry, .spell => return .none,
    }
    const s = &game.shots;
    if (!s.homing(i)) {
        s.recall(i);
        game_sound.play_at(game, .glowy_recall, s.pos[i][0]);
        return .none;
    }
    if (game.glowy.cut == .open) game.glowy.cut = if (near_hand(game, i)) .armed else .missed;
    return .none;
}

/// the homing blade turns to the hand, caught once it would reach it this tick; from level 2
/// the stick steers it: going out it turns toward the stick, homing it bows that way
pub fn step(game: *Game, blade_box: ?[4]f32) void {
    if (blade_box) |box| shed(game, box);
    const i = thrown(game) orelse return;
    spin(game, i);
    const s = &game.shots;
    const steer = if (game.skilltree.has_class_rule(.glowy)) stick(game) else null;
    if (!s.homing(i)) {
        if (steer) |way| s.dir[i] = turned(s.dir[i], way, steer_turn);
        return;
    }
    const to = hand(game) - s.pos[i];
    const left = std.math.hypot(to[0], to[1]);
    if (left <= Shots.speed_at(Shots.specs.get(.glowy), s.age[i] +| 1)) return catch_it(game, i);
    const home = to / @as(@Vector(2, f32), @splat(left));
    const bend: f32 = if (steer != null) home_bow else 0;
    const bow = (steer orelse home) * @as(@Vector(2, f32), @splat(bend));
    s.dir[i] = engine.vecmath.unit_or(home + bow, home);
}

// what the swinging blade sheds each tick it is out, by blade level (the user 2026-12-14: "the
// sword seems boring without such", "especially when leveled"): the lamp's light glints, the
// drawn lamp licks of flame and an ember now and then, the fire swift far more of both; fire
// rises up the screen; embers live long in a small pool: one every `ember_every` ticks
const Shed = struct { glints: u8 = 0, flames: u8 = 0, ember_every: u8 = 0 };
const sheds = [3]Shed{
    .{ .glints = 2 },
    .{ .glints = 1, .flames = 4, .ember_every = 2 },
    .{ .glints = 1, .flames = 8, .ember_every = 1 },
};
// px above the ground the blade passes, the share of the box's far reach the edge sweeps
// (the fire rides the edge, not the haft), px a tick fire rises and drifts with the swing
const blade_z = [2]f32{ 6, 16 };
const edge_share = [2]f32{ 0.65, 1 };
const flame_rise = [2]f32{ 0.3, 0.8 };
const flame_drift = 0.35;
// the thrown blade trails a lick of flame every this many ticks from level 2
const trail_every = 2;

fn shed(game: *Game, box: [4]f32) void {
    if (game.player.fighter() != .glowy) return;
    const p = &game.parts;
    const each = sheds[game.blade_gain(.glowy)];
    const facing = game.player.dir.ahead();
    const drift = facing * @as(@Vector(2, f32), @splat(flame_drift));
    const ember = each.ember_every > 0 and game.player.mode_ticks % each.ember_every == 0;
    const total = each.glints + each.flames + @intFromBool(ember);
    const feet = game.player.feet_middle();
    const reach_x = @max(@abs(box[0] - feet[0]), @abs(box[0] + box[2] - feet[0]));
    const reach_y = @max(@abs(box[1] - feet[1]), @abs(box[1] + box[3] - feet[1]));
    const far = std.math.hypot(reach_x, reach_y);
    for (0..total) |k| {
        const in_box = @Vector(2, f32){ box[0] + p.range(0, box[2]), box[1] + p.range(0, box[3]) };
        // a point behind the body is mirrored in front of it: the blade sweeps the facing's side
        const any = engine.vecmath.unit_or(in_box - feet, facing);
        const behind = @min(any[0] * facing[0] + any[1] * facing[1], 0);
        const out = any - facing * @as(@Vector(2, f32), @splat(2 * behind));
        const along = far * p.range(edge_share[0], edge_share[1]);
        const edge = out * @as(@Vector(2, f32), @splat(along));
        const at = [2]f32{ feet[0] + edge[0], feet[1] + edge[1] };
        const z = p.range(blade_z[0], blade_z[1]);
        const kind: particle_kinds.Id = kind: {
            if (k < each.glints) break :kind .glint;
            if (k < each.glints + each.flames) break :kind .flame;
            break :kind .ember;
        };
        const rise = if (kind == .glint) 0 else p.range(flame_rise[0], flame_rise[1]);
        p.emit(kind, at, z, .{ drift[0], drift[1], rise });
    }
}

// the blade turns as it flies; each half turn at speed whooshes past, higher and louder the faster
fn spin(game: *Game, i: usize) void {
    const s = &game.shots;
    const spec = Shots.specs.get(.glowy);
    const resting = s.age[i] >= spec.speeds.len and !s.homing(i);
    if (resting and s.struck[i].count() > 0) return;
    if (game.blade_gain(.glowy) > 0 and s.age[i] % trail_every == 0) {
        const ground = [2]f32{ s.pos[i][0], s.pos[i][1] + spec.up };
        const rise = game.parts.range(flame_rise[0], flame_rise[1]);
        game.parts.emit(.flame, ground, spec.up, .{ 0, 0, rise });
    }

    const speed = Shots.speed_at(spec, s.age[i]);
    const before = @floor(game.glowy.flown / whoosh_px);
    game.glowy.flown += speed + idle_px;
    if (speed < whoosh_from or @floor(game.glowy.flown / whoosh_px) == before) return;

    const share = std.math.clamp((speed - whoosh_from) / (whoosh_top - whoosh_from), 0, 1);
    const gain: u8 = @intFromFloat(@round(engine.Mixer.full * (0.45 + 0.55 * share)));
    const pitch: i8 = @intFromFloat(@round(-40 + 90 * share));
    game_sound.play_pitched(game, .glowy_spin, s.pos[i][0], gain, pitch);
    if (fire(game, .glowy_spin)) |f| game_sound.play_pitched(game, f, s.pos[i][0], gain, pitch);
}

// the stick held this tick as a unit vector, null when let go
fn stick(game: *const Game) ?@Vector(2, f32) {
    const x: f32 = @floatFromInt(Game.axis(game.prev, .empty, .left, .right));
    const y: f32 = @floatFromInt(Game.axis(game.prev, .empty, .up, .down));
    if (x == 0 and y == 0) return null;
    return engine.vecmath.unit_or(.{ x, y }, .{ x, y });
}

// `dir` turned toward `way` by at most `most` radians
fn turned(dir: @Vector(2, f32), way: @Vector(2, f32), most: f32) @Vector(2, f32) {
    const cross = dir[0] * way[1] - dir[1] * way[0];
    const dot = dir[0] * way[0] + dir[1] * way[1];
    const by = std.math.clamp(std.math.atan2(cross, dot), -most, most);
    const c = @cos(by);
    const s = @sin(by);
    return .{ dir[0] * c - dir[1] * s, dir[0] * s + dir[1] * c };
}

/// a respawn puts the blade back in the hand
pub fn reset(game: *Game) void {
    if (thrown(game)) |i| game.shots.kill(i);
    game.glowy = .{};
}

// whether it reaches the hand within the cut window, flying on at its speeds
fn near_hand(game: *const Game, i: usize) bool {
    const s = &game.shots;
    const to = hand(game) - s.pos[i];
    var left = std.math.hypot(to[0], to[1]);
    var age = s.age[i];
    for (0..cut_window) |_| {
        age +|= 1;
        left -= Shots.speed_at(Shots.specs.get(.glowy), age);
        if (left <= 0) return true;
    }
    return false;
}

// caught armed it goes straight into the cut and the throw's stamina comes back; caught plain
// it costs a short recovery (a roll runs on); in another class, a morph or a hop it only lands
fn catch_it(game: *Game, i: usize) void {
    const at = game.shots.pos[i][0];
    game.shots.kill(i);
    const cut = game.glowy.cut == .armed;
    game.glowy.cut = .open;
    const p = &game.player;
    const busy = p.mode == .morph or p.ledge_hop != null or game.grip != null;
    const cuts = cut and p.fighter() == .glowy and !busy;
    game_sound.play_at(game, if (cuts) .glowy_catch_cut else .glowy_catch, at);
    particles.burst_off(game, .glint, hand(game), p.feet_middle()[1], catch_glints, 0.7);
    if (p.fighter() != .glowy or busy) return;
    if (cuts) {
        start(game, .catch_cut);
        const full: f32 = @floatFromInt(game.skilltree.vessel);
        const back = combat.spec(.glowy, .charged).stamina;
        game.vitals.stamina = @min(full, game.vitals.stamina + back);
    } else if (p.mode != .roll) start(game, .caught);
}

// the player's move begins here, out of the hand's catch: the cut's blade comes out at once
fn start(game: *Game, move: combat.Move) void {
    const p = &game.player;
    p.set_mode(.attack);
    p.move = move;
    p.mode_ticks = p.spec().windup;
    p.hold = false;
    p.landed = false;
    p.buffered = .none;
    game.swing = .{};
    game.edge.started(.glowy, move);
}

const t = std.testing;
const test_util = @import("../test_util.zig");

// an open field, the player holding Glowy facing right four tiles under the dummy, no mobs
fn field() Game {
    var g = Game.init_plain();
    g.solid = @splat(false);
    g.progress.gone = .full;
    g.mobs.n = 0;
    test_util.feet_at(&g, overworld.baked.dummy + @Vector(2, f32){ 0, 4 * engine.layout.tile_px });
    g.player.weapon = .glowy;
    g.player.dir = .right;
    return g;
}

// the full charge let go: the blade leaves the hand
fn throw(g: *Game) !void {
    for (0..combat.charge_full + 2) |_| g.step(test_util.press(.heavy));
    g.step(.empty);
    try t.expect(thrown(g) != null);
}

fn out_px(g: *const Game) f32 {
    return g.shots.pos[thrown(g).?][0] - hand(g)[0];
}

test "glowy: the full charge throws it 3.5 tiles, fast then slowing, it rests and comes home" {
    var g = field();
    try throw(&g);
    const first = out_px(&g);
    var far: f32 = first;
    var ticks: usize = 0;
    while (!g.shots.homing(thrown(&g).?)) : (ticks += 1) {
        g.step(.empty);
        far = @max(far, out_px(&g));
    }
    try t.expect(far > 56 and far < 56 + throw_lead + 4);
    const spec = Shots.specs.get(.glowy);
    try t.expect(spec.speeds[1] > 4 * spec.speeds[spec.speeds.len - 1]);
    try t.expectEqual(spec.speeds.len - 1 + spec.hang, ticks);

    var home: usize = 0;
    while (thrown(&g) != null and home < 60) : (home += 1) g.step(.empty);
    try t.expect(thrown(&g) == null and home < 20);
    try t.expectEqual(combat.Move.caught, g.player.move);
}

// the tick's sounds into `heard`
fn listen(g: *const Game, heard: *std.EnumSet(recipes.Id)) void {
    for (std.enums.values(recipes.Id)) |s| if (g.sounds.contains(s)) heard.insert(s);
}

test "glowy: from level 2 fire burns under its swing and its spinning blade, none at level 1" {
    const swing_fires = [_]recipes.Id{ .glowy_fire_swing_2, .glowy_fire_swing_3 };
    const spin_fires = [_]recipes.Id{ .glowy_fire_spin_2, .glowy_fire_spin_3 };
    for (1..4) |level| {
        var g = field();
        g.skilltree.set_blade_level(.glowy, @intCast(level));
        var heard: std.EnumSet(recipes.Id) = .empty;
        g.step(test_util.press(.attack));
        for (0..3) |_| {
            listen(&g, &heard);
            g.step(.empty);
        }
        try t.expect(heard.contains(.swing_glowy));
        for (swing_fires, 2..) |f, at| try t.expectEqual(level == at, heard.contains(f));

        var h = field();
        h.skilltree.set_blade_level(.glowy, @intCast(level));
        try throw(&h);
        heard = .empty;
        for (0..20) |_| {
            listen(&h, &heard);
            h.step(.empty);
        }
        try t.expect(heard.contains(.glowy_spin));
        for (spin_fires, 2..) |f, at| try t.expectEqual(level == at, heard.contains(f));
    }
}

test "glowy: the swing sheds light glints at level 1, fire from 2, more fire at 3, all ahead" {
    var flames: [3]usize = undefined;
    for (1..4) |level| {
        var g = field();
        g.skilltree.set_blade_level(.glowy, @intCast(level));
        g.step(test_util.press(.attack));
        const s = g.player.spec();
        while (g.player.mode_ticks < s.windup + s.active) g.step(.empty);
        const p = &g.parts;
        flames[level - 1] = p.count(.flame);
        try t.expectEqual(level == 1, p.count(.glint) > p.count(.flame));
        for (p.kind[0..p.n], 0..) |kind, i| {
            if (kind == .flame) try t.expect(p.ground(i)[0] > g.player.feet_middle()[0]);
        }
    }
    try t.expect(flames[0] == 0 and flames[1] > 0 and flames[2] > flames[1] * 3 / 2);

    var other = field();
    other.player.weapon = .hedgecutter;
    other.step(test_util.press(.attack));
    for (0..20) |_| other.step(.empty);
    try t.expectEqual(@as(usize, 0), other.parts.count(.glint) + other.parts.count(.flame));
}

test "glowy: while it flies the hands are bare, a light calls it home at once" {
    var g = field();
    try throw(&g);
    const throw_spec = combat.spec(.glowy, .charged);
    const throw_ticks = throw_spec.total() - throw_spec.windup;
    for (0..throw_ticks) |_| g.step(.empty);
    try t.expect(g.player.mode != .attack);
    g.step(test_util.press(.heavy));
    g.step(.empty);
    try t.expect(g.player.mode != .attack and !g.shots.homing(thrown(&g).?));
    g.step(test_util.press(.attack));
    try t.expect(g.shots.homing(thrown(&g).?) and g.player.mode != .attack);
}

// caught after a light `before` ticks ahead of the catch (null: none): the move it lands in, the
// stamina it gains on the catch and whether the catch rang the cut's chime
fn caught_after(before: ?usize) !struct { combat.Move, f32, bool } {
    var g = field();
    try throw(&g);
    var probe = g;
    var ticks: usize = 0;
    while (thrown(&probe) != null) : (ticks += 1) probe.step(.empty);
    const press_at = if (before) |b| ticks - b else ticks + 1;
    var stamina: f32 = 0;
    for (0..ticks) |k| {
        stamina = g.vitals.stamina;
        g.step(if (k == press_at) test_util.press(.attack) else .empty);
    }
    try t.expect(thrown(&g) == null and g.sounds.contains(.glowy_catch_cut) !=
        g.sounds.contains(.glowy_catch));
    return .{ g.player.move, g.vitals.stamina - stamina, g.sounds.contains(.glowy_catch_cut) };
}

test "glowy: a light just before the catch cuts at once and gives the stamina back, early misses" {
    const cut, const gained, const chimed = try caught_after(cut_window / 2);
    try t.expectEqual(combat.Move.catch_cut, cut);
    try t.expect(gained >= combat.spec(.glowy, .charged).stamina - 1 and chimed);
    const early, _, const early_chimed = try caught_after(cut_window + 6);
    try t.expectEqual(combat.Move.caught, early);
    const plain, _, const plain_chimed = try caught_after(null);
    try t.expectEqual(combat.Move.caught, plain);
    try t.expect(!early_chimed and !plain_chimed);
}

test "glowy: each half turn at speed whooshes past, often while fast, never at rest" {
    var g = field();
    try throw(&g);
    const spec = Shots.specs.get(.glowy);
    var early: usize = 0;
    var at_rest: usize = 0;
    var ticks: usize = 0;
    while (thrown(&g)) |i| : (ticks += 1) {
        const before = Shots.speed_at(spec, g.shots.age[i]);
        g.step(.empty);
        const heard = @intFromBool(g.sounds.contains(.glowy_spin));
        if (ticks < 8) early += heard;
        const after = if (thrown(&g)) |j| Shots.speed_at(spec, g.shots.age[j]) else before;
        if (before == 0 and after == 0) at_rest += heard;
    }
    try t.expect(early >= 2 and at_rest == 0);
}

test "glowy: it stops at the first mob, a heavy blow, and home strikes each it passes once" {
    var g = field();
    const m = test_util.mob_target(&g, 30);
    g.player.weapon = .glowy;
    g.mobs.n = 2;
    g.mobs.kind[1] = g.mobs.kind[0];
    g.mobs.hp[1] = g.mobs.hp[0];
    test_util.still(&g, 1);
    g.mobs.pos[1] = .{ g.mobs.pos[0][0] + 20, g.mobs.pos[0][1] };
    const hp = g.mobs.hp[0];
    try throw(&g);
    for (0..10) |_| g.step(.empty);
    const blow = g.shots.damage[thrown(&g).?];
    try t.expectEqual(hp - blow, g.mobs.hp[0]);
    try t.expectEqual(hp, g.mobs.hp[1]);
    try t.expect(g.shots.pos[thrown(&g).?][0] < m[0] + 8);

    g.mobs.pos[1] = .{ g.mobs.pos[0][0] - 16, g.mobs.pos[0][1] };
    for (0..40) |_| g.step(.empty);
    try t.expect(thrown(&g) == null);
    try t.expectEqual(hp - blow, g.mobs.hp[0]);
    try t.expectEqual(hp - blow / Shots.home_share, g.mobs.hp[1]);
}

test "glowy: a wall stops it going out, home it passes walls" {
    var g = field();
    const tile = engine.layout.tile_px;
    try throw(&g);
    const at = g.shots.pos[thrown(&g).?];
    const ground_y = at[1] + Shots.specs.get(.glowy).up;
    g.solid[overworld.tile_index(.{ at[0] + 2 * tile, ground_y })] = true;
    const spec = Shots.specs.get(.glowy);
    var clang = false;
    while (g.shots.age[thrown(&g).?] < spec.speeds.len) {
        g.step(.empty);
        clang = clang or g.sounds.contains(.glowy_wall);
    }
    try t.expect(g.shots.pos[thrown(&g).?][0] < at[0] + 2 * tile and clang);
    g.solid[overworld.tile_index(hand(&g) + @Vector(2, f32){ tile, 0 })] = true;
    for (0..60) |_| g.step(.empty);
    try t.expect(thrown(&g) == null);
}

const engine = @import("engine");
const overworld = @import("../../world/overworld.zig");

// the blade's height after a throw to the right with down held while it flies out
fn steered_y(level: u2) !f32 {
    var g = field();
    g.skilltree.set_blade_level(.glowy, level);
    try throw(&g);
    const from_y = g.shots.pos[thrown(&g).?][1];
    for (0..10) |_| g.step(test_util.press(.down));
    return g.shots.pos[thrown(&g).?][1] - from_y;
}

test "glowy: from level 2 the stick steers the thrown blade, below it flies straight" {
    try t.expectEqual(@as(f32, 0), try steered_y(1));
    try t.expect(try steered_y(2) > 8);
}

fn burn_after_throw(level: u2) !u3 {
    var g = field();
    _ = test_util.mob_target(&g, 30);
    g.player.weapon = .glowy;
    g.mobs.hp[0] = 1000;
    g.skilltree.set_blade_level(.glowy, level);
    try throw(&g);
    for (0..10) |_| g.step(.empty);
    return g.statuses.stacks(Status.Carrier.mob(0), .burn);
}

test "glowy: at level 3 what the thrown blade strikes burns" {
    try t.expectEqual(@as(u3, 0), try burn_after_throw(2));
    try t.expect(try burn_after_throw(3) > 0);
}

const Status = @import("../fight/Status.zig");

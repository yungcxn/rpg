//! Glowy in play: the boomerang throw, the recall, the way home, the catch and its cut
// kb/design/weapons.txt Glowy; the flight is Shots' glowy kind

const std = @import("std");
const fight_shots = @import("../fight/shots.zig");
const input_controls = @import("../../input/controls.zig");
const combat = @import("../../fight/combat.zig");
const Game = @import("../../Game.zig");
const FightScene = @import("../fight/Scene.zig");
const Shots = @import("../../entities/Shots.zig");
const Player = @import("../../Player.zig");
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
pub fn fire(scene: FightScene, swing: recipes.Id) ?recipes.Id {
    const gain = scene.skilltree.blade_gain(.glowy);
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
pub fn thrown(shots: *const Shots) ?usize {
    return for (shots.kind[0..shots.n], 0..) |kind, i| {
        if (kind == .glowy) break i;
    } else null;
}

/// the hand the blade flies home to, in the air as the shot's middle
pub fn hand(player: *const Player) @Vector(2, f32) {
    const feet = player.feet_middle();
    return .{ feet[0], feet[1] - Shots.specs.get(.glowy).up };
}

/// the charged heavy throws the blade as its blade would come out; it strikes nothing itself
pub fn blade(self: *Glowy, scene: FightScene, box: ?[4]f32) ?[4]f32 {
    const player = scene.player;
    const throwing = player.fighter() == .glowy and player.mode == .attack and
        player.move == .charged;
    if (!throwing) return box;

    const lets_go = box != null and player.mode_ticks == player.spec().windup and
        thrown(scene.shots) == null;
    if (lets_go) {
        const ahead = player.dir.ahead();
        const lead: @Vector(2, f32) = @splat(throw_lead);
        const damage = combat.leveled(player.spec().damage, scene.skilltree.blade_gain(.glowy));
        fight_shots.shoot(scene, .glowy, .player, hand(scene.player) + ahead * lead, ahead, damage);
        self.* = .{};
    }
    return null;
}

/// while the blade flies the hands are bare: a light calls it home, or close to the hand arms
/// the catch's cut; the heavy, the parry and the spell do nothing, the roll goes on
pub fn bare(self: *Glowy, scene: FightScene, press: combat.Press) combat.Press {
    const i = thrown(scene.shots) orelse return press;
    switch (press) {
        .none, .roll => return press,
        .light => {},
        .heavy, .parry, .spell => return .none,
    }
    const shots = scene.shots;
    if (!shots.homing(i)) {
        shots.recall(i);
        scene.play_at(.glowy_recall, shots.pos[i][0]);
        return .none;
    }
    if (self.cut == .open) self.cut = if (near_hand(scene, i)) .armed else .missed;
    return .none;
}

/// the homing blade turns to the hand, caught once it would reach it this tick; from level 2
/// the stick steers it: going out it turns toward the stick, homing it bows that way
pub fn step(self: *Glowy, scene: FightScene, blade_box: ?[4]f32) void {
    if (blade_box) |box| shed(scene, box);
    const i = thrown(scene.shots) orelse return;
    self.spin(scene, i);
    const shots = scene.shots;
    const steer = if (scene.skilltree.has_class_rule(.glowy)) stick(scene) else null;
    if (!shots.homing(i)) {
        if (steer) |way| shots.dir[i] = turned(shots.dir[i], way, steer_turn);
        return;
    }
    const to = hand(scene.player) - shots.pos[i];
    const left = std.math.hypot(to[0], to[1]);
    const next_speed = Shots.speed_at(Shots.specs.get(.glowy), shots.age[i] +| 1);
    if (left <= next_speed) return self.catch_it(scene, i);

    const home = to / @as(@Vector(2, f32), @splat(left));
    const bend: f32 = if (steer != null) home_bow else 0;
    const bow = (steer orelse home) * @as(@Vector(2, f32), @splat(bend));
    shots.dir[i] = engine.vecmath.unit_or(home + bow, home);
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

fn shed(scene: FightScene, box: [4]f32) void {
    if (scene.player.fighter() != .glowy) return;
    const parts = scene.parts;
    const each = sheds[scene.skilltree.blade_gain(.glowy)];
    const facing = scene.player.dir.ahead();
    const drift = facing * @as(@Vector(2, f32), @splat(flame_drift));
    const ember = each.ember_every > 0 and scene.player.mode_ticks % each.ember_every == 0;
    const total = each.glints + each.flames + @intFromBool(ember);
    const feet = scene.player.feet_middle();
    const reach_x = @max(@abs(box[0] - feet[0]), @abs(box[0] + box[2] - feet[0]));
    const reach_y = @max(@abs(box[1] - feet[1]), @abs(box[1] + box[3] - feet[1]));
    const far = std.math.hypot(reach_x, reach_y);
    for (0..total) |k| {
        const in_box = @Vector(2, f32){
            box[0] + parts.range(0, box[2]),
            box[1] + parts.range(0, box[3]),
        };
        // a point behind the body is mirrored in front of it: the blade sweeps the facing's side
        const any = engine.vecmath.unit_or(in_box - feet, facing);
        const behind = @min(any[0] * facing[0] + any[1] * facing[1], 0);
        const out = any - facing * @as(@Vector(2, f32), @splat(2 * behind));
        const along = far * parts.range(edge_share[0], edge_share[1]);
        const edge = out * @as(@Vector(2, f32), @splat(along));
        const at = [2]f32{ feet[0] + edge[0], feet[1] + edge[1] };
        const height = parts.range(blade_z[0], blade_z[1]);
        const kind: particle_kinds.Id = kind: {
            if (k < each.glints) break :kind .glint;
            if (k < each.glints + each.flames) break :kind .flame;
            break :kind .ember;
        };
        const rise = if (kind == .glint) 0 else parts.range(flame_rise[0], flame_rise[1]);
        parts.emit(kind, at, height, .{ drift[0], drift[1], rise });
    }
}

// the blade turns as it flies; each half turn at speed whooshes past, higher and louder the faster
fn spin(self: *Glowy, scene: FightScene, i: usize) void {
    const shots = scene.shots;
    const spec = Shots.specs.get(.glowy);
    const resting = shots.age[i] >= spec.speeds.len and !shots.homing(i);
    if (resting and shots.struck[i].count() > 0) return;
    if (scene.skilltree.blade_gain(.glowy) > 0 and shots.age[i] % trail_every == 0) {
        const ground = [2]f32{ shots.pos[i][0], shots.pos[i][1] + spec.up };
        const rise = scene.parts.range(flame_rise[0], flame_rise[1]);
        scene.parts.emit(.flame, ground, spec.up, .{ 0, 0, rise });
    }

    const speed = Shots.speed_at(spec, shots.age[i]);
    const before = @floor(self.flown / whoosh_px);
    self.flown += speed + idle_px;
    if (speed < whoosh_from or @floor(self.flown / whoosh_px) == before) return;

    const share = std.math.clamp((speed - whoosh_from) / (whoosh_top - whoosh_from), 0, 1);
    const gain: u8 = @intFromFloat(@round(engine.Mixer.full * (0.45 + 0.55 * share)));
    const pitch: i8 = @intFromFloat(@round(-40 + 90 * share));
    scene.play_pitched(.glowy_spin, shots.pos[i][0], gain, pitch);
    if (fire(scene, .glowy_spin)) |burning| {
        scene.play_pitched(burning, shots.pos[i][0], gain, pitch);
    }
}

// the stick held this tick as a unit vector, null when let go
fn stick(scene: FightScene) ?@Vector(2, f32) {
    const x: f32 = @floatFromInt(input_controls.axis(scene.held, .empty, .left, .right));
    const y: f32 = @floatFromInt(input_controls.axis(scene.held, .empty, .up, .down));
    if (x == 0 and y == 0) return null;
    return engine.vecmath.unit_or(.{ x, y }, .{ x, y });
}

// `dir` turned toward `way` by at most `most` radians
fn turned(dir: @Vector(2, f32), way: @Vector(2, f32), most: f32) @Vector(2, f32) {
    const cross = dir[0] * way[1] - dir[1] * way[0];
    const dot = dir[0] * way[0] + dir[1] * way[1];
    const angle = std.math.clamp(std.math.atan2(cross, dot), -most, most);
    const c = @cos(angle);
    const s = @sin(angle);
    return .{ dir[0] * c - dir[1] * s, dir[0] * s + dir[1] * c };
}

/// a respawn puts the blade back in the hand
pub fn reset(self: *Glowy, scene: FightScene) void {
    if (thrown(scene.shots)) |i| scene.shots.kill(i);
    self.* = .{};
}

// whether it reaches the hand within the cut window, flying on at its speeds
fn near_hand(scene: FightScene, i: usize) bool {
    const shots = scene.shots;
    const to = hand(scene.player) - shots.pos[i];
    var left = std.math.hypot(to[0], to[1]);
    var age = shots.age[i];
    for (0..cut_window) |_| {
        age +|= 1;
        left -= Shots.speed_at(Shots.specs.get(.glowy), age);
        if (left <= 0) return true;
    }
    return false;
}

// caught armed it goes straight into the cut and the throw's stamina comes back; caught plain
// it costs a short recovery (a roll runs on); in another class, a morph or a hop it only lands
fn catch_it(self: *Glowy, scene: FightScene, i: usize) void {
    const at = scene.shots.pos[i][0];
    scene.shots.kill(i);
    const cut = self.cut == .armed;
    self.cut = .open;
    const player = scene.player;
    const busy = player.mode == .morph or player.ledge_hop != null or scene.grip.* != null;
    const cuts = cut and player.fighter() == .glowy and !busy;
    scene.play_at(if (cuts) .glowy_catch_cut else .glowy_catch, at);
    particles.burst_off(
        scene.parts,
        .glint,
        hand(scene.player),
        player.feet_middle()[1],
        catch_glints,
        0.7,
    );
    if (player.fighter() != .glowy or busy) return;
    if (cuts) {
        start(scene, .catch_cut);
        const full: f32 = @floatFromInt(scene.skilltree.vessel);
        const back = combat.spec(.glowy, .charged).stamina;
        scene.vitals.stamina = @min(full, scene.vitals.stamina + back);
    } else if (player.mode != .roll) start(scene, .caught);
}

// the player's move begins here, out of the hand's catch: the cut's blade comes out at once
fn start(scene: FightScene, move: combat.Move) void {
    const player = scene.player;
    player.set_mode(.attack);
    player.move = move;
    player.mode_ticks = player.spec().windup;
    player.hold = false;
    player.landed = false;
    player.buffered = .none;
    scene.swing.* = .{};
    scene.edge.started(.glowy, move);
}

const t = std.testing;
const test_util = @import("../test_util.zig");

// an open field, the player holding Glowy facing right four tiles under the dummy, no mobs
fn field() Game {
    var game = Game.init_plain();
    game.solid = @splat(false);
    game.progress.gone = .full;
    game.mobs.n = 0;
    const below_dummy = @Vector(2, f32){ 0, 4 * engine.layout.tile_px };
    test_util.feet_at(&game, overworld.baked.dummy + below_dummy);
    game.player.weapon = .glowy;
    game.player.dir = .right;
    return game;
}

// the full charge let go: the blade leaves the hand
fn throw(game: *Game) !void {
    for (0..combat.charge_full + 2) |_| game.step(test_util.press(.heavy));
    game.step(.empty);
    try t.expect(thrown(&game.shots) != null);
}

fn out_px(game: *const Game) f32 {
    return game.shots.pos[thrown(&game.shots).?][0] - hand(&game.player)[0];
}

test "glowy: the full charge throws it 3.5 tiles, fast then slowing, it rests and comes home" {
    var game = field();
    try throw(&game);
    const first = out_px(&game);
    var far: f32 = first;
    var ticks: usize = 0;
    while (!game.shots.homing(thrown(&game.shots).?)) : (ticks += 1) {
        game.step(.empty);
        far = @max(far, out_px(&game));
    }
    try t.expect(far > 56 and far < 56 + throw_lead + 4);
    const spec = Shots.specs.get(.glowy);
    try t.expect(spec.speeds[1] > 4 * spec.speeds[spec.speeds.len - 1]);
    try t.expectEqual(spec.speeds.len - 1 + spec.hang, ticks);

    var home: usize = 0;
    while (thrown(&game.shots) != null and home < 60) : (home += 1) game.step(.empty);
    try t.expect(thrown(&game.shots) == null and home < 20);
    try t.expectEqual(combat.Move.caught, game.player.move);
}

// the tick's sounds into `heard`
fn listen(game: *const Game, heard: *std.EnumSet(recipes.Id)) void {
    for (std.enums.values(recipes.Id)) |sound| if (game.sounds.contains(sound)) heard.insert(sound);
}

test "glowy: from level 2 fire burns under its swing and its spinning blade, none at level 1" {
    const swing_fires = [_]recipes.Id{ .glowy_fire_swing_2, .glowy_fire_swing_3 };
    const spin_fires = [_]recipes.Id{ .glowy_fire_spin_2, .glowy_fire_spin_3 };
    for (1..4) |level| {
        var game = field();
        game.skilltree.set_blade_level(.glowy, @intCast(level));
        var heard: std.EnumSet(recipes.Id) = .empty;
        game.step(test_util.press(.attack));
        for (0..3) |_| {
            listen(&game, &heard);
            game.step(.empty);
        }
        try t.expect(heard.contains(.swing_glowy));
        for (swing_fires, 2..) |burning, at| {
            try t.expectEqual(level == at, heard.contains(burning));
        }

        var throw_game = field();
        throw_game.skilltree.set_blade_level(.glowy, @intCast(level));
        try throw(&throw_game);
        heard = .empty;
        for (0..20) |_| {
            listen(&throw_game, &heard);
            throw_game.step(.empty);
        }
        try t.expect(heard.contains(.glowy_spin));
        for (spin_fires, 2..) |burning, at| {
            try t.expectEqual(level == at, heard.contains(burning));
        }
    }
}

test "glowy: the swing sheds light glints at level 1, fire from 2, more fire at 3, all ahead" {
    var flames: [3]usize = undefined;
    for (1..4) |level| {
        var game = field();
        game.skilltree.set_blade_level(.glowy, @intCast(level));
        game.step(test_util.press(.attack));
        const spec = game.player.spec();
        while (game.player.mode_ticks < spec.windup + spec.active) game.step(.empty);
        const parts = &game.parts;
        flames[level - 1] = parts.count(.flame);
        try t.expectEqual(level == 1, parts.count(.glint) > parts.count(.flame));
        for (parts.kind[0..parts.n], 0..) |kind, i| {
            if (kind == .flame) try t.expect(parts.ground(i)[0] > game.player.feet_middle()[0]);
        }
    }
    try t.expect(flames[0] == 0);
    try t.expect(flames[1] > 0);
    try t.expect(flames[2] > flames[1] * 3 / 2);

    var other = field();
    other.player.weapon = .hedgecutter;
    other.step(test_util.press(.attack));
    for (0..20) |_| other.step(.empty);
    try t.expectEqual(@as(usize, 0), other.parts.count(.glint) + other.parts.count(.flame));
}

test "glowy: while it flies the hands are bare, a light calls it home at once" {
    var game = field();
    try throw(&game);
    const throw_spec = combat.spec(.glowy, .charged);
    const throw_ticks = throw_spec.total() - throw_spec.windup;
    for (0..throw_ticks) |_| game.step(.empty);
    try t.expect(game.player.mode != .attack);
    game.step(test_util.press(.heavy));
    game.step(.empty);
    try t.expect(game.player.mode != .attack and !game.shots.homing(thrown(&game.shots).?));
    game.step(test_util.press(.attack));
    try t.expect(game.shots.homing(thrown(&game.shots).?) and game.player.mode != .attack);
}

// caught after a light `before` ticks ahead of the catch (null: none): the move it lands in, the
// stamina it gains on the catch and whether the catch rang the cut's chime
fn caught_after(before: ?usize) !struct { combat.Move, f32, bool } {
    var game = field();
    try throw(&game);
    var probe = game;
    var ticks: usize = 0;
    while (thrown(&probe.shots) != null) : (ticks += 1) probe.step(.empty);
    const press_at = if (before) |early| ticks - early else ticks + 1;
    var stamina: f32 = 0;
    for (0..ticks) |k| {
        stamina = game.vitals.stamina;
        game.step(if (k == press_at) test_util.press(.attack) else .empty);
    }
    try t.expect(thrown(&game.shots) == null);
    try t.expect(game.sounds.contains(.glowy_catch_cut) != game.sounds.contains(.glowy_catch));
    const chimed = game.sounds.contains(.glowy_catch_cut);
    return .{ game.player.move, game.vitals.stamina - stamina, chimed };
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
    var game = field();
    try throw(&game);
    const spec = Shots.specs.get(.glowy);
    var early: usize = 0;
    var at_rest: usize = 0;
    var ticks: usize = 0;
    while (thrown(&game.shots)) |i| : (ticks += 1) {
        const before = Shots.speed_at(spec, game.shots.age[i]);
        game.step(.empty);
        const heard = @intFromBool(game.sounds.contains(.glowy_spin));
        if (ticks < 8) early += heard;
        const after = if (thrown(&game.shots)) |j| Shots.speed_at(
            spec,
            game.shots.age[j],
        ) else before;
        if (before == 0 and after == 0) at_rest += heard;
    }
    try t.expect(early >= 2 and at_rest == 0);
}

test "glowy: it stops at the first mob, a heavy blow, and home strikes each it passes once" {
    var game = field();
    const mob_at = test_util.mob_target(&game, 30);
    game.player.weapon = .glowy;
    game.mobs.n = 2;
    game.mobs.kind[1] = game.mobs.kind[0];
    game.mobs.hp[1] = game.mobs.hp[0];
    test_util.still(&game, 1);
    game.mobs.pos[1] = .{ game.mobs.pos[0][0] + 20, game.mobs.pos[0][1] };
    const hp = game.mobs.hp[0];
    try throw(&game);
    for (0..10) |_| game.step(.empty);
    const blow = game.shots.damage[thrown(&game.shots).?];
    try t.expectEqual(hp - blow, game.mobs.hp[0]);
    try t.expectEqual(hp, game.mobs.hp[1]);
    try t.expect(game.shots.pos[thrown(&game.shots).?][0] < mob_at[0] + 8);

    game.mobs.pos[1] = .{ game.mobs.pos[0][0] - 16, game.mobs.pos[0][1] };
    for (0..40) |_| game.step(.empty);
    try t.expect(thrown(&game.shots) == null);
    try t.expectEqual(hp - blow, game.mobs.hp[0]);
    try t.expectEqual(hp - blow / Shots.home_share, game.mobs.hp[1]);
}

test "glowy: a wall stops it going out, home it passes walls" {
    var game = field();
    const tile = engine.layout.tile_px;
    try throw(&game);
    const at = game.shots.pos[thrown(&game.shots).?];
    const ground_y = at[1] + Shots.specs.get(.glowy).up;
    game.solid[overworld.tile_index(.{ at[0] + 2 * tile, ground_y })] = true;
    const spec = Shots.specs.get(.glowy);
    var clang = false;
    while (game.shots.age[thrown(&game.shots).?] < spec.speeds.len) {
        game.step(.empty);
        clang = clang or game.sounds.contains(.glowy_wall);
    }
    try t.expect(game.shots.pos[thrown(&game.shots).?][0] < at[0] + 2 * tile and clang);
    game.solid[overworld.tile_index(hand(&game.player) + @Vector(2, f32){ tile, 0 })] = true;
    for (0..60) |_| game.step(.empty);
    try t.expect(thrown(&game.shots) == null);
}

const engine = @import("engine");
const overworld = @import("../../world/overworld.zig");

// the blade's height after a throw to the right with down held while it flies out
fn steered_y(level: u2) !f32 {
    var game = field();
    game.skilltree.set_blade_level(.glowy, level);
    try throw(&game);
    const from_y = game.shots.pos[thrown(&game.shots).?][1];
    for (0..10) |_| game.step(test_util.press(.down));
    return game.shots.pos[thrown(&game.shots).?][1] - from_y;
}

test "glowy: from level 2 the stick steers the thrown blade, below it flies straight" {
    try t.expectEqual(@as(f32, 0), try steered_y(1));
    try t.expect(try steered_y(2) > 8);
}

fn burn_after_throw(level: u2) !u3 {
    var game = field();
    _ = test_util.mob_target(&game, 30);
    game.player.weapon = .glowy;
    game.mobs.hp[0] = 1000;
    game.skilltree.set_blade_level(.glowy, level);
    try throw(&game);
    for (0..10) |_| game.step(.empty);
    return game.statuses.stacks(Status.Carrier.mob(0), .burn);
}

test "glowy: at level 3 what the thrown blade strikes burns" {
    try t.expectEqual(@as(u3, 0), try burn_after_throw(2));
    try t.expect(try burn_after_throw(3) > 0);
}

const Status = @import("../../entities/Status.zig");

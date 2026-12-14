//! Shepherd's Reach in play: the point's hold off, the run, the bell, the rake
// kb/design/weapons.txt

const std = @import("std");
const combat = @import("../../fight/combat.zig");
const Mobs = @import("../../entities/Mobs.zig");
const Game = @import("../../Game.zig");
const FightScene = @import("../fight/Scene.zig");
const particles = @import("../fx/particles.zig");
const Knocks = @import("Knocks.zig");
const Status = @import("../../entities/Status.zig");
const player_sounds = @import("../audio/player_sounds.zig");
const Wellchain = @import("Wellchain.zig");
const reach = @import("../../fight/weapons/reach.zig");
const engine = @import("engine");

const Reach = @This();

// the light mobs the rake has caught this round
caught: Mobs.Set = .empty,

/// the rake strikes by the slice it passes this tick, as wide as the blade level's ring; every
/// other blow keeps its box
pub fn blade(self: *Reach, scene: FightScene, box: ?[4]f32) ?[4]f32 {
    const player = scene.player;
    const no_rake = box == null or player.fighter() != .reach or player.move != .charged;
    if (no_rake) return box;
    const passed = player.mode_ticks - player.spec().windup;
    if (passed == 0) self.caught = .empty;
    const radius = reach.rake_reach[scene.skilltree.blade_gain(.reach)];
    const mid = player.feet_middle();
    var low = mid;
    var high = mid;
    for ([_]f32{ rake_angle(scene, passed), rake_angle(scene, passed + 1) }) |angle| {
        const tip = @Vector(2, f32){ mid[0] + @cos(angle) * radius, mid[1] + @sin(angle) * radius };
        low = @min(low, tip);
        high = @max(high, tip);
    }
    return .{ low[0], low[1], high[0] - low[0], high[1] - low[1] };
}

// the rake's angle `n` ticks into its rounds about the feet, from the facing back to it each
fn rake_angle(scene: FightScene, passed: u32) f32 {
    const active: f32 = @floatFromInt(scene.player.spec().active);
    const share = @as(f32, @floatFromInt(passed)) / active;
    return scene.player.dir.angle() + std.math.tau * reach.rake_rounds * share;
}

/// a Reach blow landed on mob i: a thrust holds a light one off at the point, the run throws
/// it aside, the bell makes it annoying, the rake catches it; a heavy one is only struck, and
/// a heavy or the rake landed on it hops back out after
pub fn cut(self: *Reach, scene: FightScene, knocks: *Knocks, i: usize) void {
    const light = scene.mobs.row(i).heft == .small;
    const hopping = scene.player.move == .heavy or scene.player.move == .heavy2 or
        scene.player.move == .charged;
    if (hopping and !light) scene.player.niche.hops = true;
    switch (scene.player.move) {
        .light1, .light2, .light3, .roll_attack, .sprint_attack => if (light) hold_off(
            scene,
            knocks,
            i,
        ),
        .ram => if (light) aside(scene, knocks, i),
        .heavy, .heavy2 => draw_onto(scene, i, stacks(scene)),
        .charged => {
            // one full stop and flash a round, not one a mob
            if (self.caught.count() != 0) {
                scene.juice.hit_stop = @min(scene.juice.hit_stop, later_stop);
                scene.juice.impact = @min(scene.juice.impact, later_stop);
            }
            if (light) self.caught.set(i);
        },
        else => {},
    }
}

const later_stop = 1;

/// what a Reach blow sounds on a mob: the thrust drives the point in, the run shoulders with
/// the haft, the heavies ring the crook's bell by blade level, the rake's crook catches; null
/// for the jabs (the class's own hit) and every other class
pub fn hit_sound(scene: FightScene) ?recipes.Id {
    if (scene.player.fighter() != .reach) return null;
    return switch (scene.player.move) {
        .light3, .sprint_attack, .riposte => .reach_pierce,
        .ram => .reach_shove,
        .heavy, .heavy2 => bells[scene.skilltree.blade_gain(.reach)],
        .charged => .reach_catch,
        else => null,
    };
}

const bells = [3]recipes.Id{ .reach_bell_1, .reach_bell_2, .reach_bell_3 };

/// the bell struck smaller under every other Reach blow on a mob, by blade level: a tap under
/// the jabs, the run and the rake's catch, a ring under the thrusts; null under the heavies
/// (their own bell) and for every other class
pub fn bell_under(scene: FightScene) ?recipes.Id {
    if (scene.player.fighter() != .reach) return null;
    const level = scene.skilltree.blade_gain(.reach);
    return switch (scene.player.move) {
        .light1, .light2, .roll_attack, .ram, .charged => taps[level],
        .light3, .sprint_attack, .riposte => rings[level],
        else => null,
    };
}

const taps = [3]recipes.Id{ .reach_tap_1, .reach_tap_2, .reach_tap_3 };
const rings = [3]recipes.Id{ .reach_ring_1, .reach_ring_2, .reach_ring_3 };

fn stacks(scene: FightScene) u3 {
    return @as(u3, scene.skilltree.blade_gain(.reach)) + 1;
}

/// mob i draws the others onto it: `n` stacks, dropping one every stack's time
fn draw_onto(scene: FightScene, i: usize, count: u3) void {
    if (!scene.mobs.alive(i)) return;
    const each = Status.rules.get(.annoying).ticks;
    for (1..@as(usize, count) + 1) |k| {
        scene.statuses.add(.mob(i), .annoying, each * @as(u16, @intCast(k)), count);
    }
}

// thrown straight back until its near side stands at the point's end
fn hold_off(scene: FightScene, knocks: *Knocks, i: usize) void {
    const way = scene.player.dir.ahead();
    const want = scene.player.spec().reach - reach.bay_short;
    const gap = want - Wellchain.out_to(scene, scene.mobs.body_of(i));
    if (gap <= 0) return;
    knocks.hurl(scene, i, way, Mobs.push_for(gap), harm_of(scene));
}

// out of the run's way to the side it stands on, leaning ahead; with Black sheep (the level 3
// node) the herd turns on it behind the player
fn aside(scene: FightScene, knocks: *Knocks, i: usize) void {
    const ahead = scene.player.dir.ahead();
    const feet = scene.player.feet_middle();
    const middle = scene.mobs.middle(i);
    const across = ahead[0] * (middle[1] - feet[1]) - ahead[1] * (middle[0] - feet[0]);
    const side: f32 = if (across >= 0) 1 else -1;
    const lean = reach.aside_ahead;
    const way = @Vector(2, f32){
        -ahead[1] * side + ahead[0] * lean,
        ahead[0] * side + ahead[1] * lean,
    };
    const len = @sqrt(1 + lean * lean);
    const unit = @Vector(2, f32){ way[0] / len, way[1] / len };
    knocks.hurl(scene, i, unit, reach.aside_knock, harm_of(scene));
    if (scene.skilltree.has_class_art(.reach)) draw_onto(scene, i, 1);
}

fn harm_of(scene: FightScene) u16 {
    return Knocks.slam_harm(scene.player.spec().damage);
}

/// after the blade's hits: the run stops short of a heavy body, the rake carries its catch round
/// into one heap ahead and makes all it struck annoying, then a heavy that met a heavy body
/// hops back out of reach
pub fn step(self: *Reach, scene: FightScene) void {
    const player = scene.player;
    if (player.fighter() != .reach or player.mode != .attack) return;
    if (player.move == .ram and heavy_ahead(scene)) {
        player.move = .ram_hop;
        player.mode_ticks = 0;
        player.hold = false;
        player.niche.running = 0;
        player.niche.hops = true;
    }

    const spec = player.spec();
    if (player.move == .charged and spec.out(player.mode_ticks)) {
        self.rake(scene, player.mode_ticks - spec.windup + 1);
    }

    const hop = spec.hopped(player.mode_ticks) orelse return;
    if (hop == 0) scene.sounds.insert(.reach_hop);
    if (hop + 1 == combat.back_hop_ticks) land(scene);
    // a leap's even pace through the air under the lift's arc (Player.hop_lift)
    const stride = spec.niche.back_hop / combat.back_hop_ticks;
    const ahead = player.dir.ahead();
    player.move_by(.{ -ahead[0] * stride, -ahead[1] * stride }, scene.solid);
}

// a body the run cannot throw aside within `bump_px` ahead of the feet, before it touches
fn heavy_ahead(scene: FightScene) bool {
    const feet = scene.player.feet();
    const ahead = scene.player.dir.ahead();
    const gap = reach.bump_px;
    const box = [4]f32{
        feet[0] + @min(0, ahead[0] * gap),
        feet[1] + @min(0, ahead[1] * gap),
        feet[2] + @abs(ahead[0]) * gap,
        feet[3] + @abs(ahead[1]) * gap,
    };
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.row(i).heft == .small) continue;
        if (engine.vecmath.overlaps(box, mobs.body_of(i))) return true;
    }
    return false;
}

// both feet come down together out of the hop, a puff of dust round them
fn land(scene: FightScene) void {
    player_sounds.step_sound(scene, 0, engine.Mixer.full);
    scene.sounds.insert(.reach_land);
    particles.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        scene.player.feet_middle(),
        0,
        std.math.pi,
        landing_dust,
    );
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

fn rake(self: *Reach, scene: FightScene, passed: u32) void {
    const into = passed - 1;
    if (into > 0 and into % reach.rake_round == 0) {
        const round: i8 = @intCast(into / reach.rake_round);
        scene.sounds.put(.reach_rake, engine.Mixer.full, 0, round * round_pitch);
    }
    const angle = rake_angle(scene, passed);
    const out = @Vector(2, f32){ @cos(angle), @sin(angle) };
    const feet = scene.player.feet_middle();
    const mobs = scene.mobs;
    // the ground torn up where the point passes, the ring as wide as the blade level strikes
    const wide = reach.rake_reach[scene.skilltree.blade_gain(.reach)];
    const tip = @Vector(2, f32){ feet[0] + out[0] * wide, feet[1] + out[1] * wide };
    particles.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        tip,
        angle - std.math.pi / 2.0,
        0.6,
        2,
    );
    var left = self.caught.iterator(.{});
    var place: u8 = 0;
    while (left.next()) |i| {
        if (!mobs.alive(i)) continue;
        const across = (@as(f32, @floatFromInt(place % 3)) - 1) * reach.heap_across;
        const row: f32 = @floatFromInt(place / 3);
        const deep = reach.heap_px + row * reach.heap_behind;
        place += 1;
        const to = @Vector(2, f32){
            feet[0] + out[0] * deep - out[1] * across,
            feet[1] + out[1] * deep + out[0] * across,
        };
        mobs.reel_to(i, to, drag_step, drag_steps, heap_stagger, scene.solid);
    }
    if (passed < scene.player.spec().active) return;
    for (0..mobs.n) |i| if (scene.swing.mobs.isSet(i)) draw_onto(scene, i, stacks(scene));
}

const t = std.testing;
const test_util = @import("../test_util.zig");
const recipes = @import("recipes");
const mob_types = @import("../../entities/mobs/types.zig");
const Annoy = @import("../fight/Annoy.zig");
const player_look = @import("../../player/look.zig");

fn reach_at(kind: mob_types.Kind, dx: f32, level: u2) Game {
    var game = Game.init_plain();
    game.mobs.kind[0] = kind;
    _ = test_util.mob_target(&game, dx);
    game.mobs.hp[0] = 2000;
    game.mobs.poise[0] = 200;
    game.player.weapon = .reach;
    game.skilltree.set_blade_level(.reach, level);
    return game;
}

fn annoying(game: *const Game, i: usize) u3 {
    return game.statuses.stacks(.mob(i), .annoying);
}

// the key held `held` ticks, then let go for `after`
fn hold(
    game: *Game,
    key: @import("../../input/controls.zig").Action,
    held: usize,
    after: usize,
) void {
    for (0..held) |_| game.step(test_util.press(key));
    for (0..after) |_| game.step(.empty);
}

test "reach: a jab holds a light mob off at the point, a heavy one stays" {
    var game = reach_at(.grazer, 22, 1);
    hold(&game, .attack, 1, 30);
    const jab_reach = combat.spec(.reach, .light1).reach;
    try t.expect(game.mobs.hp[0] < 2000);
    const gap = Wellchain.out_to(game.make_scene(), game.mobs.body_of(0));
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
    var game = reach_at(.grazer, 200, 1);
    hold(&game, .attack, combat.charge_min + 2, 0);
    try t.expectEqual(.ram, game.player.move);
    var run = game;
    run.step(.empty);
    run.step(.empty);
    try t.expectEqual(.sprint_attack, run.player.move);
    var ticks: usize = 0;
    while (game.player.move == .ram and game.player.mode == .attack) : (ticks += 1) {
        game.step(test_util.press(.attack));
        try t.expect(ticks < 2000);
    }
    try t.expect(ticks > 120 and game.vitals.stamina <= 0);
}

test "reach: the run throws a light mob aside and passes, a heavy one is only struck" {
    for ([_]mob_types.Kind{ .grazer, .banger }, [_]bool{ true, false }) |kind, thrown| {
        for ([_]u2{ 1, 3 }) |level| {
            var game = reach_at(kind, 40, level);
            const home = game.mobs.middle(0);
            var keys = test_util.press(.attack);
            keys.insert(.right);
            for (0..50) |_| game.step(keys);
            try t.expect(game.mobs.hp[0] < 2000);
            const off = @abs(game.mobs.middle(0)[1] - home[1]);
            try t.expectEqual(thrown, off > 8);
            try t.expectEqual(thrown and level == 3, annoying(&game, 0) > 0);
        }
    }
}

test "reach: the heavy makes its target annoying by blade level and hops back out" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = reach_at(.banger, 30, level);
        const from = game.player.feet_middle()[0];
        hold(&game, .heavy, 1, 45);
        try t.expectEqual(@as(u3, level), annoying(&game, 0));
        try t.expect(game.player.feet_middle()[0] < from - 18);
    }
}

test "reach: the second heavy springs in only over the ground a hop back gave" {
    for ([_]mob_types.Kind{ .banger, .grazer }) |kind| {
        var game = reach_at(kind, 30, 1);
        game.step(test_util.press(.heavy));
        while (game.player.mode_ticks < combat.spec(.reach, .heavy).chain_from) game.step(.empty);
        game.step(test_util.press(.heavy));
        try t.expectEqual(combat.Move.heavy2, game.player.move);
        const from = game.player.feet_middle()[0];
        const spec = combat.spec(.reach, .heavy2);
        while (game.player.mode_ticks < spec.windup + spec.active) game.step(.empty);
        const went = game.player.feet_middle()[0] - from;
        try t.expect(if (kind == .banger) went > 15 else went < 6);
    }
}

// three light mobs round the player and one heavy, all awake and standing
fn ring(level: u2) Game {
    var game = reach_at(.grazer, 0, level);
    const at = game.mobs.middle(0);
    const places = [_]@Vector(2, f32){ .{ -28, 0 }, .{ 0, -26 }, .{ 4, 28 }, .{ -20, -20 } };
    const kinds = [_]mob_types.Kind{ .grazer, .collie, .grazer, .banger };
    var homes: [places.len][2]f32 = undefined;
    for (places, &homes) |offset, *home| home.* = at + offset;
    test_util.arena(&game, &homes, &kinds);
    for (0..places.len) |i| {
        const middle = game.mobs.middle(i);
        game.mobs.pos[i][0] += homes[i][0] - middle[0];
        game.mobs.pos[i][1] += homes[i][1] - middle[1];
        test_util.still(&game, i);
        game.mobs.hp[i] = 2000;
    }
    game.player.place(.{ at[0] - 8, at[1] - 28 });
    game.player.dir = .right;
    return game;
}

test "reach: the held heavy rakes the light ones round into one annoying heap ahead" {
    var game = ring(2);
    hold(&game, .heavy, combat.charge_full + 4, 0);
    const feet = game.player.feet_middle();
    const spec = combat.spec(.reach, .charged);
    game.step(.empty);
    var ticks: usize = 0;
    while (game.player.mode_ticks < spec.windup + spec.active) : (ticks += 1) {
        game.step(.empty);
        try t.expect(game.player.move == .charged and ticks < 200);
    }
    for (0..3) |i| {
        const middle = game.mobs.middle(i);
        try t.expect(middle[0] > feet[0] + 12 and @abs(middle[1] - feet[1]) < 22);
        try t.expectEqual(@as(u3, 2), annoying(&game, i));
    }
    try t.expect(game.mobs.middle(3)[0] < feet[0] and annoying(&game, 3) == 2);
    for (0..combat.hop_wait + combat.back_hop_ticks + 2) |_| game.step(.empty);
    try t.expect(game.player.feet_middle()[0] < feet[0] - 18);
}

test "reach: the raking body turns through every facing each round, then hops up and lands" {
    var game = ring(1);
    hold(&game, .heavy, combat.charge_full + 4, 1);
    const spec = combat.spec(.reach, .charged);
    while (game.player.mode_ticks < spec.windup) game.step(.empty);
    const Dir = @import("engine").Strip.Dir;
    const quarters = 4 * reach.rake_rounds + 1;
    var seen: [quarters]Dir = undefined;
    var turns: usize = 0;
    var highest: f32 = 0;
    while (game.player.mode == .attack) : (game.step(.empty)) {
        const shown = player_look.shown_dir(&game.player);
        if (turns == 0 or seen[turns - 1] != shown) {
            try t.expect(turns < seen.len);
            seen[turns] = shown;
            turns += 1;
        }
        const lift = game.player.hop_lift();
        const hopping = spec.hopped(game.player.mode_ticks) != null;
        try t.expectEqual(hopping, player_look.frame(&game.player) == 2);
        highest = @max(highest, lift);
    }
    try t.expectEqual(quarters, turns);
    const clockwise = [_]Dir{ .right, .down, .left, .up };
    for (seen, 0..) |dir, k| try t.expectEqual(clockwise[k % 4], dir);
    try t.expect(highest > 5 and game.player.hop_lift() == 0);
}

test "reach: the rake whooshes once a round, each round higher" {
    var game = ring(1);
    hold(&game, .heavy, combat.charge_full + 4, 1);
    var whooshes: usize = 0;
    var last_pitch: i8 = std.math.minInt(i8);
    while (game.player.mode == .attack) : (game.step(.empty)) {
        const whoosh = game.sounds.of(.reach_rake) orelse continue;
        try t.expect(whoosh.pitch > last_pitch);
        last_pitch = whoosh.pitch;
        whooshes += 1;
    }
    try t.expectEqual(reach.rake_rounds, whooshes);
}

test "reach: the levelled run strides through its six frames, on along the facing unsteered" {
    var game = reach_at(.grazer, 200, 1);
    var keys = test_util.press(.attack);
    hold(&game, .attack, combat.charge_min + 4, 0);
    keys.insert(.right);
    var seen: u8 = 0;
    for (0..40) |_| {
        game.step(keys);
        seen |= @as(u8, 1) << @intCast(player_look.frame(&game.player));
    }
    try t.expectEqual(0b111_1110, seen);
    game.player.dir = .down;
    const at = game.player.pos;
    var strode: u8 = 0;
    for (0..20) |_| {
        game.step(test_util.press(.attack));
        strode |= @as(u8, 1) << @intCast(player_look.frame(&game.player));
    }
    try t.expect(game.player.move == .ram and game.player.pos[1] > at[1] + 20);
    try t.expectEqual(at[0], game.player.pos[0]);
    try t.expect(strode & ~@as(u8, 1) != 0);
}

test "reach: the rake leaves a fresh light herd alive at every level" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = ring(level);
        for (0..3) |i| game.mobs.hp[i] = game.mobs.row(i).hp;
        const round = combat.spec(.reach, .charged);
        hold(&game, .heavy, combat.charge_full + 4, round.windup + round.active + 10);
        for (0..3) |i| try t.expect(game.mobs.alive(i) and annoying(&game, i) > 0);
    }
}

test "reach: annoying mobs heaped together go for each other, a lone one for the player" {
    var game = ring(1);
    game.statuses.add(.mob(0), .annoying, 600, 1);
    const feet = game.player.feet_middle();
    try t.expectEqual(
        Annoy.Aim.player,
        Annoy.gather(game.make_scene()).aim(game.make_scene(), 0, feet),
    );
    game.statuses.add(.mob(3), .annoying, 600, 1);
    const got = Annoy.gather(game.make_scene()).aim(game.make_scene(), 0, feet);
    try t.expectEqual(Annoy.Aim{ .mob = 3 }, got);
}

// the ticks out of the next `ticks` that play `sound`
fn heard(
    game: *Game,
    keys: @import("../../input/controls.zig").Actions,
    ticks: usize,
    sound: recipes.Id,
) u32 {
    var count: u32 = 0;
    for (0..ticks) |_| {
        game.step(keys);
        count += @intFromBool(game.sounds.contains(sound));
    }
    return count;
}

test "reach: a jab stabs, the thrust pierces, the heavy rings the bell of its blade level" {
    var jab = reach_at(.grazer, 22, 1);
    jab.step(test_util.press(.attack));
    try t.expect(heard(&jab, .empty, 30, .reach_stab) == 1);
    const bells_of = [_]recipes.Id{ .reach_bell_1, .reach_bell_2, .reach_bell_3 };
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = reach_at(.banger, 30, level);
        game.step(test_util.press(.heavy));
        for (0..45) |_| {
            game.step(.empty);
            for (bells_of, 1..) |bell, bell_level| {
                if (game.sounds.contains(bell)) try t.expectEqual(level, bell_level);
            }
        }
        try t.expect(annoying(&game, 0) == level);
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
    var game = reach_at(.grazer, 200, 1);
    var keys = test_util.press(.attack);
    keys.insert(.right);
    const levelled = heard(&game, keys, combat.charge_min + 2, .reach_level);
    try t.expectEqual(@as(u32, 1), levelled);
    try t.expectEqual(.ram, game.player.move);
    var steps: u32 = 0;
    for (0..60) |_| {
        const last = game.steps.at;
        game.step(keys);
        try t.expect(!game.sounds.contains(.reach_level) and !game.sounds.contains(.reach_jab));
        steps += @intFromBool(game.steps.at != last);
    }
    // two footfalls a six frame cycle of five ticks each
    try t.expectEqual(@as(u32, 4), steps);
}

test "reach: the heavy hops back off a heavy body with a scuff and lands on both feet" {
    var game = reach_at(.banger, 22, 1);
    game.step(test_util.press(.heavy));
    const spec = combat.spec(.reach, .heavy);
    const hop_at = spec.windup + spec.active + combat.hop_wait;
    while (game.player.mode_ticks + 1 < hop_at) game.step(.empty);
    try t.expectEqual(@as(u32, 1), heard(&game, .empty, 1, .reach_hop));
    try t.expectEqual(@as(u32, 0), heard(&game, .empty, combat.back_hop_ticks - 2, .reach_land));
    const last = game.steps.at;
    try t.expectEqual(@as(u32, 1), heard(&game, .empty, 1, .reach_land));
    try t.expect(game.steps.at != last);
}

test "reach: the heavy stands its ground on a miss and off a light body: no hop" {
    for ([_]struct { mob_types.Kind, f32 }{ .{ .banger, 200 }, .{ .grazer, 22 } }) |case| {
        var game = reach_at(case[0], case[1], 1);
        const at = game.player.pos;
        game.step(test_util.press(.heavy));
        const spec = combat.spec(.reach, .heavy);
        const end = spec.windup + spec.active + combat.hop_wait + combat.back_hop_ticks;
        try t.expectEqual(@as(u32, 0), heard(&game, .empty, end, .reach_hop));
        try t.expect(game.player.pos[0] >= at[0]);
    }
}

test "reach: the run stops short of a heavy body and hops back, unhurt" {
    var game = reach_at(.banger, 70, 1);
    const hp = game.vitals.health;
    var hopped = false;
    for (0..120) |_| {
        game.step(test_util.press(.attack));
        try t.expect(!engine.vecmath.overlaps(game.player.feet(), game.mobs.body_of(0)));
        if (game.player.move == .ram_hop) hopped = true;
        if (hopped) break;
    }
    try t.expect(hopped);
    for (0..40) |_| game.step(.empty);
    try t.expectEqual(hp, game.vitals.health);
    const feet = game.player.feet();
    try t.expect(game.mobs.body_of(0)[0] - (feet[0] + feet[2]) > reach.bump_px);
}

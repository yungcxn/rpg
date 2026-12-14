//! Boulderhead in play (kb/design/weapons.txt): the pendulum's drag and knock, the crush, the crack

const std = @import("std");
const FxJuice = @import("../../fx/Juice.zig");
const Mobs = @import("../../entities/Mobs.zig");
const combat = @import("../../fight/combat.zig");
const Fatigue = @import("../../entities/mobs/Fatigue.zig");
const grid = @import("../../world/overworld/grid.zig");
const Game = @import("../../Game.zig");
const FightScene = @import("../fight/Scene.zig");
const hits = @import("../fight/hits.zig");
const Knocks = @import("Knocks.zig");
const Player = @import("../../Player.zig");
const Dummy = @import("../../entities/Dummy.zig");
const particles = @import("../fx/particles.zig");

const Boulderhead = @This();

/// the earthquake drop's crack running ahead from just short of the stone along `way`: px its
/// front has run, the blow its spikes topple with, what they have struck already, the level's
/// look and the ticks the last spikes still rise after the run ends
pub const Crack = struct {
    at: @Vector(2, f32),
    way: @Vector(2, f32),
    run: f32 = 0,
    damage: u16,
    gain: u16,
    poise: u8,
    struck: Mobs.Set,
    dummy: bool = false,
    level: u2,
    tail: u8 = spike_hits,
};

/// a rock spike the crack raises: its foot on the ground, its size and look, its age in ticks
pub const Spike = struct {
    at: @Vector(2, f32) = .{ 0, 0 },
    size: u2 = 0,
    level: u2 = 0,
    flip: bool = false,
    age: u8 = spike_life,

    pub fn up(self: Spike) bool {
        return self.age < spike_life;
    }

    pub const live = up;

    /// its rise frame (art_props.things.spike), and px it stands lifted (the overshoot as it
    /// bursts)
    pub fn frame(self: Spike) struct { u2, f32 } {
        if (self.age < spike_full) return .{ @intCast(self.age), 0 };
        if (self.age < spike_full + 2) return .{ 2, 1 };
        if (self.age < sink_from) return .{ 2, 0 };
        return .{ if (self.age < sink_from + 2) 1 else 0, 0 };
    }

    /// the ground its foot breaks: what stands there is struck as it rises
    pub fn foot(self: Spike) [4]f32 {
        const width = boulderhead.spike_widths[self.size];
        return .{ self.at[0] - width / 2, self.at[1] - 3, width, 6 };
    }
};

// a spike's life: it bursts up over `spike_full` ticks (striking what stands on it while it
// rises), holds, sinks from `sink_from` in two frames and crumbles
const spike_full = 2;
const spike_hits = 3;
const sink_from = 30;
const spike_life = sink_from + 4;
const max_spikes = 24;

/// Millstone roll (the class's level 3 perk, kb/design/weapons.txt class perks): the drop lets the
/// stone off the mast on its rope; it rolls the crack's run like a wheel, throwing aside what
/// it meets, then is reeled back to the hands
pub const Roll = struct {
    from: @Vector(2, f32),
    way: @Vector(2, f32),
    out: f32 = 0,
    back: bool = false,
    struck: Mobs.Set = .empty,
    harm: u16,

    pub fn at(self: Roll) @Vector(2, f32) {
        return .{ self.from[0] + self.way[0] * self.out, self.from[1] + self.way[1] * self.out };
    }

    /// the ground it rolls over
    pub fn box(self: Roll) [4]f32 {
        const middle = self.at();
        const reach: f32 = boulderhead.roll_reach;
        return .{ middle[0] - reach, middle[1] - reach / 2, 2 * reach, reach };
    }
};

crack: ?Crack = null,
roll: ?Roll = null,
spikes: engine.Pool(Spike, max_spikes) = .{},

/// the stone's weight carries the player along a pendulum swing; the crush's first tick shoves
/// all around its impact outward, the drop's lets the crack run; the crack runs on after the
/// move
/// a respawn stops a rolling boulder
pub fn reset(self: *Boulderhead) void {
    self.roll = null;
}

pub fn step(self: *Boulderhead, scene: FightScene, knocks: *Knocks, box: ?[4]f32) void {
    self.age_spikes(scene);
    self.run_crack(scene);
    self.roll_on(scene, knocks);

    const player = scene.player;
    if (player.fighter() != .boulderhead or player.mode != .attack) return;
    const spec = player.spec();
    if (boulderhead.pendulum(player.move) and spec.out(player.mode_ticks)) {
        const side = swing_side(player.dir, spec.motion);
        const drag = boulderhead.drag_px / @as(f32, @floatFromInt(spec.active));
        player.move_by(.{ side[0] * drag, side[1] * drag }, scene.solid);
    }

    const blow_box = box orelse return;
    if (scene.blade_was_out) return;
    const impact = engine.vecmath.middle(blow_box);
    if (spec.motion == .boulderhead_slam) {
        crush(scene, knocks, impact, spec);
        ground_blow(scene, impact, crush_clods, FxJuice.leap_shake);
        scene.play_at(.boulderhead_crush_land, impact[0]);
    }
    if (player.move == .charged) {
        ground_blow(scene, impact, drop_clods, FxJuice.leap_shake_charged);
        scene.play_at(.boulderhead_quake, impact[0]);
    }
    const way = player.dir.ahead();
    if (player.move == .charged and scene.skilltree.has_class_art(.boulderhead)) {
        self.roll = .{ .from = impact, .way = way, .harm = Knocks.slam_harm(spec.damage) };
        scene.play_at(.boulderhead_grind, impact[0]);
    }
    if (player.move == .charged) self.crack = .{
        .at = .{
            impact[0] - way[0] * boulderhead.crack_back,
            impact[1] - way[1] * boulderhead.crack_back,
        },
        .way = way,
        .level = scene.skilltree.blade_gain(.boulderhead),
        .damage = combat.leveled(spec.damage, scene.skilltree.blade_gain(.boulderhead)),
        .gain = scene.edge.bonus(.boulderhead),
        .poise = spec.poise,
        .struck = scene.swing.mobs,
        .dummy = scene.swing.landed,
    };
}

/// the way a Boulderhead blow throws mob i: a pendulum swing sideways along its arc,
/// leaning ahead; any other blow straight away from `from`
pub fn knock_way(scene: FightScene, i: usize, from: @Vector(2, f32)) @Vector(2, f32) {
    const player = scene.player;
    if (player.fighter() == .boulderhead and boulderhead.pendulum(player.move)) {
        const side = swing_side(player.dir, player.spec().motion);
        const ahead = player.dir.ahead();
        const k = boulderhead.knock_ahead;
        return engine.vecmath.unit_or(.{ side[0] + ahead[0] * k, side[1] + ahead[1] * k }, ahead);
    }
    const middle = scene.mobs.middle(i);
    return engine.vecmath.unit_or(middle - from, player.dir.ahead());
}

// the way a pendulum swing runs: the forehand toward the player's left, the back swing right
fn swing_side(dir: engine.Strip.Dir, motion: combat.Motion) @Vector(2, f32) {
    const ahead = dir.ahead();
    const sign: f32 = if (motion == .boulderhead_back) -1 else 1;
    return .{ ahead[1] * sign, -ahead[0] * sign };
}

// every mob within the crush's radius of its impact thrown outward from it
fn crush(scene: FightScene, knocks: *Knocks, at: @Vector(2, f32), spec: combat.Spec) void {
    const mobs = scene.mobs;
    const ahead = scene.player.dir.ahead();
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const middle = mobs.middle(i);
        const off = middle - at;
        const radius = boulderhead.crush_radius;
        if (@reduce(.Add, off * off) > radius * radius) continue;
        const away = engine.vecmath.unit_or(off, ahead);
        knocks.hurl(scene, i, away, boulderhead.crush_knock, Knocks.slam_harm(spec.damage));
    }
}

const toppling: Fatigue.Blow = .{ .way = .in, .heavy = true };

// the crack's front runs on until its length or a wall, raising spikes as it passes their
// spots (up to the wall's foot, where the ground heaves); the rising spikes strike, the crack
// ends once its last ones are up
fn run_crack(self: *Boulderhead, scene: FightScene) void {
    const crack = &(self.crack orelse return);
    defer {
        const spent = crack.run >= boulderhead.crack_px and crack.tail == 0;
        self.crack = if (spent) null else crack.*;
    }
    if (crack.run >= boulderhead.crack_px) {
        crack.tail -|= 1;
    } else {
        const next = @min(crack.run + boulderhead.crack_speed, boulderhead.crack_px);
        const open = open_to(scene, crack.*, next);
        if (open > crack.run) {
            lay_crack(scene, crack.*, open);
            self.raise_spikes(scene, crack.*, open);
        }
        if (open < next) meets_wall(scene, crack.*, open);
        crack.run = if (open < next) boulderhead.crack_px else next;
    }
    for (self.spikes.items) |spike| {
        if (spike.up() and spike.age < spike_hits) spike_strike(scene, crack, spike);
    }
}

// the crack's front `px` along its run
fn front_of(crack: Crack, along: f32) @Vector(2, f32) {
    return .{ crack.at[0] + crack.way[0] * along, crack.at[1] + crack.way[1] * along };
}

// px the front can run on toward `to`, a px at a time, before a wall stops it (`to`: none)
fn open_to(scene: FightScene, crack: Crack, to: f32) f32 {
    var along = crack.run;
    while (along < to) {
        const next = @min(along + 1, to);
        const front = front_of(crack, next);
        const box = [4]f32{ front[0] - 1, front[1] - 1, 2, 2 };
        if (grid.Tiles.first_solid_in(scene.solid, box) != null) return along;
        along = next;
    }
    return to;
}

// the front meets a wall: the ground at its foot heaves, clods and dust thrown back off it
fn meets_wall(scene: FightScene, crack: Crack, along: f32) void {
    const at = front_of(crack, along);
    const back = std.math.atan2(-crack.way[1], -crack.way[0]);
    particles.kick_up_ground(scene.parts, scene.vitals.wetness, at, back, 1.2, 4);
    scene.parts.spray(.clod, at, 1, wall_clods, back, 1.0, 1.2, 1.4);
    scene.parts.burst(.dust, at, 1, wall_clods, 0.8, 0.3);
    scene.play_at(.boulderhead_crack_wall, at[0]);
}

// a rising spike strikes what stands on its foot: the drop's blow with the whole bar, past any
// guard, each thing once a drop
fn spike_strike(scene: FightScene, crack: *Crack, spike: Spike) void {
    const box = spike.foot();
    const mobs = scene.mobs;
    const sound = hits.sounds_of(.boulderhead).hit;
    const honed = crack.damage + crack.gain;
    var met = mobs.meet(box, .base, &crack.struck);
    while (met.next()) |i| {
        const holds = if (mobs.row(i).guard) |guard| guard.holds else 0;
        const topple = @max(crack.poise, mobs.poise[i], holds);
        _ = hits.hit_mob_plain(scene, i, toppling, .heavy, honed, topple, spike.at, sound);
    }
    if (!crack.dummy and engine.vecmath.overlaps(box, Dummy.body(overworld.baked.dummy))) {
        crack.dummy = true;
        hits.hit_dummy(scene, if (crack.way[0] < 0) -1 else 1, honed, .heavy);
    }
    for (overworld.baked.obj_pos, 0..) |spot, i| {
        const missed = scene.progress.gone.isSet(i) or
            !engine.vecmath.overlaps(box, hits.object_box(spot));
        if (missed) continue;
        _ = hits.hit_object(scene, i);
    }
}

// the spikes whose spots the front passes from the run's px to `to`: one on the line (a px to
// either side by turns), a smaller pair either side of it every third spot; mid sized past a
// third of the run, tall past two thirds
fn raise_spikes(self: *Boulderhead, scene: FightScene, crack: Crack, to: f32) void {
    const across = @Vector(2, f32){ -crack.way[1], crack.way[0] };
    var k: u32 = 0;
    while (true) : (k += 1) {
        const index: f32 = @floatFromInt(k);
        const along = boulderhead.spike_first + index * boulderhead.spike_every;
        if (along > to) break;
        if (along <= crack.run) continue;
        scene.play_at(.boulderhead_spike, crack.at[0] + crack.way[0] * along);
        const third = boulderhead.crack_px / 3;
        const size: u2 = size: {
            if (along < third) break :size 0;
            if (along < boulderhead.crack_px * 2 / 3) break :size 1;
            break :size 2;
        };
        const on_line = front_of(crack, along);
        if (k % 3 == 2) {
            for ([_]f32{ -1, 1 }) |side| {
                const off = side * boulderhead.spike_side;
                const at = @Vector(2, f32){
                    on_line[0] + across[0] * off,
                    on_line[1] + across[1] * off,
                };
                self.raise(scene, at, size -| 1, crack.level, side > 0);
            }
            continue;
        }
        const jog: f32 = if (k % 2 == 0) -1 else 1;
        const at = @Vector(2, f32){ on_line[0] + across[0] * jog, on_line[1] + across[1] * jog };
        self.raise(scene, at, size, crack.level, k % 2 == 1);
    }
}

// a spike bursts up out of the ground: its slot is the oldest one, rubble thrown off its foot
// in its level's stuff
fn raise(
    self: *Boulderhead,
    scene: FightScene,
    at: @Vector(2, f32),
    size: u2,
    level: u2,
    flip: bool,
) void {
    self.spikes.take().* = .{ .at = at, .size = size, .level = level, .flip = flip, .age = 0 };
    const parts = scene.parts;
    switch (level) {
        0 => parts.burst(.clod, at, 1, 3, 1.0, 1.6),
        1 => {
            parts.burst(.shard, at, 1, 2, 1.0, 1.6);
            parts.burst(.spark, at, 2, 2, 1.2, 1.4);
        },
        else => parts.burst(.tuft, at, 2, 3, 0.8, 0.8),
    }
    parts.burst(.dust, at, 1, 2, 0.6, 0.3);
}

// the spikes grow old a tick: a glint at the tip as one stands full, grit as it starts to sink,
// chips as it crumbles away
fn age_spikes(self: *Boulderhead, scene: FightScene) void {
    for (&self.spikes.items) |*spike| {
        if (!spike.up()) continue;
        spike.age += 1;
        const tip = boulderhead.spike_heights[spike.size];
        if (spike.age == spike_full) scene.parts.emit(.glint, spike.at, tip, .{ 0, 0, 0 });
        if (spike.age == sink_from) scene.parts.burst(.dust, spike.at, 1, 2, 0.5, 0.2);
        if (spike.age == spike_life) {
            scene.parts.burst(rubble(spike.level), spike.at, tip / 2, 4, 0.9, 0.8);
        }
    }
}

fn rubble(level: u2) particle_kinds.Id {
    return switch (level) {
        0 => .clod,
        1 => .shard,
        else => .tuft,
    };
}

/// Boulderhead in hand is bare: its millstone is off the mast, rolling or being reeled in
pub fn rolling(self: *const Boulderhead, player: *const Player) bool {
    return self.roll != null and player.fighter() == .boulderhead;
}

// the millstone rolls out a tick, to the crack's length or a wall, throwing aside each mob
// it meets once (a blow of its own, then a knock away from its line); then it is reeled back and
// caught
fn roll_on(self: *Boulderhead, scene: FightScene, knocks: *Knocks) void {
    const roll = &(self.roll orelse return);
    defer self.roll = if (roll.back and roll.out <= 0) null else roll.*;
    if (roll.back) {
        roll.out = @max(0, roll.out - boulderhead.reel_speed);
        if (roll.out == 0) scene.play_at(.boulderhead_clink, roll.from[0]);
        return;
    }
    const next = roll.out + boulderhead.roll_speed;
    const ahead = @Vector(2, f32){
        roll.from[0] + roll.way[0] * (next + boulderhead.roll_reach),
        roll.from[1] + roll.way[1] * (next + boulderhead.roll_reach),
    };
    const walled = grid.Tiles.first_solid_in(
        scene.solid,
        .{ ahead[0] - 1, ahead[1] - 1, 2, 2 },
    ) != null;
    if (walled or next > boulderhead.crack_px) {
        roll.back = true;
        scene.play_at(.boulderhead_reel, roll.at()[0]);
        return;
    }
    roll.out = next;
    const at = roll.at();
    if (@as(u32, @intFromFloat(roll.out)) % 8 == 0) scene.parts.burst(.tuft, at, 1, 2, 0.6, 0.6);
    const box = roll.box();
    const across = @Vector(2, f32){ -roll.way[1], roll.way[0] };
    const mobs = scene.mobs;
    var met = mobs.meet(box, .base, &roll.struck);
    while (met.next()) |i| {
        const middle = mobs.middle(i);
        const off = (middle[0] - at[0]) * across[0] + (middle[1] - at[1]) * across[1];
        const side: f32 = if (off < 0) -1 else 1;
        const poise = mobs.row(i).poise;
        _ = hits.hit_mob_plain(scene, i, .push, .heavy, roll.harm, poise, at, .boulderhead_hit);
        const lean = boulderhead.roll_lean;
        const aside = @Vector(2, f32){
            across[0] * side + roll.way[0] * lean,
            across[1] * side + roll.way[1] * lean,
        };
        knocks.hurl(
            scene,
            i,
            engine.vecmath.unit_or(aside, across),
            boulderhead.roll_knock,
            roll.harm,
        );
    }
}

// clods the crush and the drop throw up around the impact
const crush_clods = 6;
const drop_clods = 10;
// clods the crack's front throws back off a wall it meets
const wall_clods = 4;
// px apart the crack's pieces lie, each a 2 px diagonal, `\` and `/` in turn, a second row
// beside it the other way round: a zig-zag two px wide
const crack_step = 2;

// the stone lands: the ground kicks up all round, clods and dust thrown out, a jolt
fn ground_blow(scene: FightScene, at: @Vector(2, f32), clods: usize, jolt: u8) void {
    particles.kick_up_ground(scene.parts, scene.vitals.wetness, at, 0, std.math.pi * 2, clods);
    scene.parts.burst(.clod, at, 1, clods, 1.4, 1.4);
    scene.parts.burst(.dust, at, 1, clods, 1.0, 0.3);
    scene.juice.shake = @max(scene.juice.shake, jolt);
}

// the crack's pieces from px `from` to `to` along its run, and the ground its front breaks
// kicking up ahead of it
fn lay_crack(scene: FightScene, crack: Crack, to: f32) void {
    var k: u32 = @intFromFloat(@ceil(crack.run / crack_step));
    while (@as(f32, @floatFromInt(k * crack_step)) < to) : (k += 1) {
        const along: f32 = @floatFromInt(k * crack_step);
        const at: @Vector(2, f32) = .{
            @round(crack.at[0] + crack.way[0] * along),
            @round(crack.at[1] + crack.way[1] * along),
        };
        const side = @Vector(2, f32){ at[0] + @abs(crack.way[1]), at[1] + @abs(crack.way[0]) };
        scene.parts.emit(if (k % 2 == 0) .crack else .crack_up, at, 0, .{ 0, 0, 0 });
        scene.parts.emit(if (k % 2 == 0) .crack_up else .crack, side, 0, .{ 0, 0, 0 });
    }
    const front = front_of(crack, to);
    particles.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        front,
        std.math.atan2(crack.way[1], crack.way[0]),
        0.9,
        2,
    );
    if (k % 2 == 0) scene.parts.burst(.clod, front, 1, 1, 0.8, 1.0);
}

const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const test_util = @import("../test_util.zig");
const engine = @import("engine");
const recipes = @import("recipes");
const boulderhead = @import("../../fight/weapons/boulderhead.zig");
const particle_kinds = @import("../../fx/particles/kinds.zig");

// Boulderhead in hand on open ground, mob 0 `dx` px right of the player, facing left at it
fn boulderhead_at(game: *Game, dx: f32) void {
    game.solid = @splat(false);
    _ = test_util.mob_target(game, dx);
    game.player.weapon = .boulderhead;
    game.mobs.hp[0] = 2000;
    game.mobs.face[0] = .{ -1, 0 };
}

fn run(game: *Game, ticks: usize) void {
    for (0..ticks) |_| game.step(.empty);
}

// a row of wall tiles just above mob 0's base, the gap under a tile
fn wall_above(game: *Game) void {
    const base = game.mobs.base_of(0);
    const row = @floor(base[1] / engine.layout.tile_px) - 1;
    for ([_]f32{ -1, 0, 1, 2 }) |k| {
        const x = base[0] + k * engine.layout.tile_px;
        game.solid[overworld.tile_index(.{ x, row * engine.layout.tile_px })] = true;
    }
}

// steps until the swing is over; true when mob 0 stood open on some tick
fn swing_opens(game: *Game) bool {
    game.step(test_util.press(.attack));
    var opened = false;
    for (0..40) |_| {
        game.step(.empty);
        opened = opened or game.mobs.open(0);
    }
    return opened;
}

// steps `ticks` empty ticks; true when `sound` played on one of them
fn heard(game: *Game, ticks: usize, sound: recipes.Id) bool {
    var played = false;
    for (0..ticks) |_| {
        game.step(.empty);
        played = played or game.sounds.contains(sound);
    }
    return played;
}

test "boulderhead: the forehand swing throws a mob sideways and drags the player with it" {
    var game = Game.init_plain();
    boulderhead_at(&game, 30);
    const at = game.mobs.middle(0);
    const feet = game.player.feet_middle();
    game.step(test_util.press(.attack));
    run(&game, 40);
    try t.expect(game.mobs.hp[0] < 2000);
    const moved = game.mobs.middle(0) - at;
    try t.expect(moved[1] < -10 and @abs(moved[1]) > @abs(moved[0]));
    try t.expect(game.player.feet_middle()[1] < feet[1] - boulderhead.drag_px / 2);
}

test "boulderhead: a mob thrown into a wall takes the slam and stands open" {
    var hit_only = Game.init_plain();
    boulderhead_at(&hit_only, 30);
    var walled = Game.init_plain();
    boulderhead_at(&walled, 30);
    wall_above(&walled);
    _ = swing_opens(&hit_only);
    walled.step(test_util.press(.attack));
    var opened = false;
    var crunched = false;
    for (0..40) |_| {
        walled.step(.empty);
        opened = opened or walled.mobs.open(0);
        crunched = crunched or walled.sounds.contains(.wall_slam);
    }
    try t.expect(opened and crunched);
    const slam = Knocks.slam_harm(combat.spec(.boulderhead, .light1).damage);
    try t.expectEqual(hit_only.mobs.hp[0] - slam, walled.mobs.hp[0]);
}

test "boulderhead: the crush shoves a mob near its impact outward, unhurt outside the blow" {
    var game = Game.init_plain();
    boulderhead_at(&game, 60);
    const spec = combat.spec(.boulderhead, .heavy);
    const impact_x = game.player.feet_middle()[0] + spec.reach;
    game.mobs.pos[0][0] += impact_x + boulderhead.crush_radius - 4 - game.mobs.middle(0)[0];
    const at = game.mobs.middle(0);
    game.step(test_util.press(.heavy));
    try t.expect(heard(&game, spec.total() + 10, .boulderhead_crush_land));
    try t.expectEqual(@as(u16, 2000), game.mobs.hp[0]);
    try t.expect(game.mobs.middle(0)[0] > at[0] + 8);
}

test "boulderhead: the drop's crack topples what stands on its line ahead, not beside it" {
    var game = Game.init_plain();
    boulderhead_at(&game, 56);
    game.mobs.n = 2;
    game.mobs.pos[1] = .{ game.mobs.pos[0][0], game.mobs.pos[0][1] + 40 };
    test_util.still(&game, 1);
    game.mobs.hp[1] = 2000;
    for (0..combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    try t.expect(heard(&game, 61, .boulderhead_quake));
    try t.expect(game.mobs.hp[0] < 2000);
    try t.expect(game.mobs.state[0] == .open or game.mobs.state[0] == .flipped);
    try t.expectEqual(@as(u16, 2000), game.mobs.hp[1]);
    try t.expect(game.runs.boulder.crack == null);
    try t.expect(game.parts.count(.crack) > 0 and game.parts.count(.crack_up) > 0);
}

test "boulderhead: the crack stops at a wall: a mob past it stands" {
    var game = Game.init_plain();
    boulderhead_at(&game, 56);
    test_util.wall_by(&game, .{ -1, 0 }, 1);
    for (0..combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    game.step(.empty);
    run(&game, 60);
    try t.expectEqual(@as(u16, 2000), game.mobs.hp[0]);
}

test "boulderhead: the crack runs up to a wall's foot a step short of it, heaves, is heard" {
    var game = Game.init_plain();
    game.solid = @splat(false);
    game.mobs.n = 0;
    const tile = engine.layout.tile_px;
    const at = @Vector(2, f32){ 21 * tile - 3, 20 * tile + 8 };
    game.solid[overworld.tile_index(.{ 21 * tile, at[1] })] = true;
    game.runs.boulder.crack = .{
        .at = at,
        .way = .{ 1, 0 },
        .damage = 10,
        .gain = 0,
        .poise = 0,
        .struck = .empty,
        .level = 0,
    };
    game.runs.boulder.run_crack(game.make_scene());
    try t.expect(game.parts.count(.crack) > 0 and game.parts.count(.clod) > 0);
    try t.expect(game.sounds.contains(.boulderhead_crack_wall));
    try t.expectEqual(boulderhead.crack_px, game.runs.boulder.crack.?.run);
}

test "boulderhead: the drop raises spikes along the crack from short of the stone, gone after" {
    var game = Game.init_plain();
    boulderhead_at(&game, 90);
    game.mobs.n = 0;
    for (0..combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    run(&game, 20);
    var up: usize = 0;
    var nearest = std.math.floatMax(f32);
    const feet = game.player.feet_middle();
    for (game.runs.boulder.spikes.items) |spike| if (spike.up()) {
        up += 1;
        nearest = @min(nearest, spike.at[0] - feet[0]);
        try t.expect(@abs(spike.at[1] - feet[1]) <= boulderhead.spike_side + 1);
    };
    try t.expect(up >= 9);
    const spec = combat.spec(.boulderhead, .charged);
    try t.expect(
        nearest < spec.reach - boulderhead.crack_back + boulderhead.spike_first + 1,
    );
    run(&game, spike_life + 1);
    for (game.runs.boulder.spikes.items) |sunk| try t.expect(!sunk.up());
}

test "boulderhead: Millstone roll throws a mob on the line aside, then is reeled back" {
    for ([_]u2{ 3, 1 }) |level| {
        var game = Game.init_plain();
        boulderhead_at(&game, 70);
        game.skilltree.set_blade_level(.boulderhead, level);
        const at = game.mobs.middle(0);
        for (0..combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
        game.step(.empty);
        const rolled = game.runs.boulder.roll != null;
        try t.expectEqual(level == 3, rolled);
        var moved: f32 = 0;
        for (0..40) |_| {
            game.step(.empty);
            moved = @max(moved, @abs(game.mobs.middle(0)[1] - at[1]));
        }
        try t.expect(game.runs.boulder.roll == null);
        if (rolled) try t.expect(moved > 8);
        try t.expect(!game.runs.boulder.rolling(&game.player));
    }
}

test "boulderhead: dying while the millstone rolls leaves no stone or rope behind" {
    var game = Game.init_plain();
    boulderhead_at(&game, 90);
    game.mobs.n = 0;
    game.skilltree.set_blade_level(.boulderhead, 3);
    for (0..combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    var ticks: usize = 0;
    while (!game.runs.boulder.rolling(
        &game.player,
    ) and ticks < 40) : (ticks += 1) game.step(.empty);
    try t.expect(game.runs.boulder.rolling(&game.player));
    game.player.weapon = .hedgecutter;
    try t.expect(!game.runs.boulder.rolling(&game.player));
    game.hurt(game.vitals.health, game.player.feet_middle());
    try t.expect(game.runs.boulder.roll == null);
}

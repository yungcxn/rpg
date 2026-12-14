//! Boulderhead in play (kb/design/weapons.txt): the pendulum's drag and knock, the crush, the crack

const std = @import("std");
const Mobs = @import("../../entities/Mobs.zig");
const combat = @import("../../fight/combat.zig");
const Fatigue = @import("../../entities/mobs/Fatigue.zig");
const grid = @import("../../world/overworld/grid.zig");
const Game = @import("../../Game.zig");
const hits = @import("../fight/hits.zig");
const Knocks = @import("Knocks.zig");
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

    pub fn up(s: Spike) bool {
        return s.age < spike_life;
    }

    pub const live = up;

    /// its rise frame (art_props.things.spike), and px it stands lifted (the overshoot as it
    /// bursts)
    pub fn frame(s: Spike) struct { u2, f32 } {
        if (s.age < spike_full) return .{ @intCast(s.age), 0 };
        if (s.age < spike_full + 2) return .{ 2, 1 };
        if (s.age < sink_from) return .{ 2, 0 };
        return .{ if (s.age < sink_from + 2) 1 else 0, 0 };
    }

    /// the ground its foot breaks: what stands there is struck as it rises
    pub fn foot(s: Spike) [4]f32 {
        const w = boulderhead.spike_widths[s.size];
        return .{ s.at[0] - w / 2, s.at[1] - 3, w, 6 };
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

    pub fn at(r: Roll) @Vector(2, f32) {
        return .{ r.from[0] + r.way[0] * r.out, r.from[1] + r.way[1] * r.out };
    }

    /// the ground it rolls over
    pub fn box(r: Roll) [4]f32 {
        const m = r.at();
        const k: f32 = boulderhead.roll_reach;
        return .{ m[0] - k, m[1] - k / 2, 2 * k, k };
    }
};

crack: ?Crack = null,
roll: ?Roll = null,
spikes: engine.Pool(Spike, max_spikes) = .{},

/// the stone's weight carries the player along a pendulum swing; the crush's first tick shoves
/// all around its impact outward, the drop's lets the crack run; the crack runs on after the
/// move
/// a respawn stops a rolling boulder
pub fn reset(game: *Game) void {
    game.boulder.roll = null;
}

pub fn step(game: *Game, box: ?[4]f32) void {
    age_spikes(game);
    run_crack(game);
    roll_on(game);
    const p = &game.player;
    if (p.fighter() != .boulderhead or p.mode != .attack) return;
    const s = p.spec();
    if (boulderhead.pendulum(p.move) and s.out(p.mode_ticks)) {
        const side = swing_side(p.dir, s.motion);
        const px = boulderhead.drag_px / @as(f32, @floatFromInt(s.active));
        p.move_by(.{ side[0] * px, side[1] * px }, &game.solid);
    }
    const b = box orelse return;
    if (game.blade_was_out) return;
    const impact = engine.vecmath.middle(b);
    if (s.motion == .boulderhead_slam) {
        crush(game, impact, s);
        ground_blow(game, impact, crush_clods, Game.leap_shake);
        game_sound.play_at(game, .boulderhead_crush_land, impact[0]);
    }
    if (p.move == .charged) {
        ground_blow(game, impact, drop_clods, Game.leap_shake_charged);
        game_sound.play_at(game, .boulderhead_quake, impact[0]);
    }
    const way = p.dir.ahead();
    if (p.move == .charged and game.skilltree.has_class_art(.boulderhead)) {
        game.boulder.roll = .{ .from = impact, .way = way, .harm = Knocks.slam_harm(s.damage) };
        game_sound.play_at(game, .boulderhead_grind, impact[0]);
    }
    if (p.move == .charged) game.boulder.crack = .{
        .at = .{
            impact[0] - way[0] * boulderhead.crack_back,
            impact[1] - way[1] * boulderhead.crack_back,
        },
        .way = way,
        .level = game.blade_gain(.boulderhead),
        .damage = combat.leveled(s.damage, game.blade_gain(.boulderhead)),
        .gain = game.edge.bonus(.boulderhead),
        .poise = s.poise,
        .struck = game.swing.mobs,
        .dummy = game.swing.landed,
    };
}

/// the way a Boulderhead blow throws mob i: a pendulum swing sideways along its arc,
/// leaning ahead; any other blow straight away from `from`
pub fn knock_way(game: *const Game, i: usize, from: @Vector(2, f32)) @Vector(2, f32) {
    const p = &game.player;
    if (p.fighter() == .boulderhead and boulderhead.pendulum(p.move)) {
        const side = swing_side(p.dir, p.spec().motion);
        const ahead = p.dir.ahead();
        const k = boulderhead.knock_ahead;
        return engine.vecmath.unit_or(.{ side[0] + ahead[0] * k, side[1] + ahead[1] * k }, ahead);
    }
    const m = game.mobs.middle(i);
    return engine.vecmath.unit_or(m - from, p.dir.ahead());
}

// the way a pendulum swing runs: the forehand toward the player's left, the back swing right
fn swing_side(d: engine.Strip.Dir, motion: combat.Motion) @Vector(2, f32) {
    const f = d.ahead();
    const sign: f32 = if (motion == .boulderhead_back) -1 else 1;
    return .{ f[1] * sign, -f[0] * sign };
}

// every mob within the crush's radius of its impact thrown outward from it
fn crush(game: *Game, at: @Vector(2, f32), s: combat.Spec) void {
    const r = &game.mobs;
    const ahead = game.player.dir.ahead();
    for (0..r.n) |i| {
        if (!r.alive(i)) continue;
        const m = r.middle(i);
        const off = m - at;
        const radius = boulderhead.crush_radius;
        if (@reduce(.Add, off * off) > radius * radius) continue;
        const away = engine.vecmath.unit_or(off, ahead);
        Knocks.hurl(game, i, away, boulderhead.crush_knock, Knocks.slam_harm(s.damage));
    }
}

const toppling: Fatigue.Blow = .{ .way = .in, .heavy = true };

// the crack's front runs on until its length or a wall, raising spikes as it passes their
// spots (up to the wall's foot, where the ground heaves); the rising spikes strike, the crack
// ends once its last ones are up
fn run_crack(game: *Game) void {
    const c = &(game.boulder.crack orelse return);
    defer game.boulder.crack = if (c.run >= boulderhead.crack_px and c.tail ==
        0) null else c.*;
    if (c.run >= boulderhead.crack_px) {
        c.tail -|= 1;
    } else {
        const next = @min(c.run + boulderhead.crack_speed, boulderhead.crack_px);
        const open = open_to(game, c.*, next);
        if (open > c.run) {
            lay_crack(game, c.*, open);
            raise_spikes(game, c.*, open);
        }
        if (open < next) meets_wall(game, c.*, open);
        c.run = if (open < next) boulderhead.crack_px else next;
    }
    for (game.boulder.spikes.items) |s| if (s.up() and s.age < spike_hits) spike_strike(game, c, s);
}

// the crack's front `px` along its run
fn front_of(c: Crack, px: f32) @Vector(2, f32) {
    return .{ c.at[0] + c.way[0] * px, c.at[1] + c.way[1] * px };
}

// px the front can run on toward `to`, a px at a time, before a wall stops it (`to`: none)
fn open_to(game: *const Game, c: Crack, to: f32) f32 {
    var px = c.run;
    while (px < to) {
        const next = @min(px + 1, to);
        const f = front_of(c, next);
        const box = [4]f32{ f[0] - 1, f[1] - 1, 2, 2 };
        if (grid.Tiles.first_solid_in(&game.solid, box) != null) return px;
        px = next;
    }
    return to;
}

// the front meets a wall: the ground at its foot heaves, clods and dust thrown back off it
fn meets_wall(game: *Game, c: Crack, px: f32) void {
    const at = front_of(c, px);
    const back = std.math.atan2(-c.way[1], -c.way[0]);
    particles.kick_up_ground(game, at, back, 1.2, 4);
    game.parts.spray(.clod, at, 1, wall_clods, back, 1.0, 1.2, 1.4);
    game.parts.burst(.dust, at, 1, wall_clods, 0.8, 0.3);
    game_sound.play_at(game, .boulderhead_crack_wall, at[0]);
}

// a rising spike strikes what stands on its foot: the drop's blow with the whole bar, past any
// guard, each thing once a drop
fn spike_strike(game: *Game, c: *Crack, s: Spike) void {
    const box = s.foot();
    const r = &game.mobs;
    const sound = hits.sounds_of(.boulderhead).hit;
    const honed = c.damage + c.gain;
    var met = r.meet(box, .base, &c.struck);
    while (met.next()) |i| {
        const holds = if (r.row(i).guard) |g| g.holds else 0;
        const topple = @max(c.poise, r.poise[i], holds);
        _ = hits.hit_mob_plain(game, i, toppling, .heavy, honed, topple, s.at, sound);
    }
    if (!c.dummy and engine.vecmath.overlaps(box, Dummy.body(overworld.baked.dummy))) {
        c.dummy = true;
        hits.hit_dummy(game, if (c.way[0] < 0) -1 else 1, honed, .heavy);
    }
    for (overworld.baked.obj_pos, 0..) |o, i| {
        if (game.progress.gone.isSet(i) or !engine.vecmath.overlaps(
            box,
            hits.object_box(o),
        )) continue;
        _ = hits.hit_object(game, i);
    }
}

// the spikes whose spots the front passes from the run's px to `to`: one on the line (a px to
// either side by turns), a smaller pair either side of it every third spot; mid sized past a
// third of the run, tall past two thirds
fn raise_spikes(game: *Game, c: Crack, to: f32) void {
    const across = @Vector(2, f32){ -c.way[1], c.way[0] };
    var k: u32 = 0;
    while (true) : (k += 1) {
        const d = boulderhead.spike_first + @as(
            f32,
            @floatFromInt(k),
        ) * boulderhead.spike_every;
        if (d > to) break;
        if (d <= c.run) continue;
        game_sound.play_at(game, .boulderhead_spike, c.at[0] + c.way[0] * d);
        const third = boulderhead.crack_px / 3;
        const size: u2 = size: {
            if (d < third) break :size 0;
            if (d < boulderhead.crack_px * 2 / 3) break :size 1;
            break :size 2;
        };
        const on = @Vector(2, f32){ c.at[0] + c.way[0] * d, c.at[1] + c.way[1] * d };
        if (k % 3 == 2) {
            for ([_]f32{ -1, 1 }) |side| {
                const off = side * boulderhead.spike_side;
                const at = @Vector(2, f32){ on[0] + across[0] * off, on[1] + across[1] * off };
                raise(game, at, size -| 1, c.level, side > 0);
            }
            continue;
        }
        const jog: f32 = if (k % 2 == 0) -1 else 1;
        const at = @Vector(2, f32){ on[0] + across[0] * jog, on[1] + across[1] * jog };
        raise(game, at, size, c.level, k % 2 == 1);
    }
}

// a spike bursts up out of the ground: its slot is the oldest one, rubble thrown off its foot
// in its level's stuff
fn raise(game: *Game, at: @Vector(2, f32), size: u2, level: u2, flip: bool) void {
    const b = &game.boulder;
    b.spikes.take().* = .{ .at = at, .size = size, .level = level, .flip = flip, .age = 0 };
    const p = &game.parts;
    switch (level) {
        0 => p.burst(.clod, at, 1, 3, 1.0, 1.6),
        1 => {
            p.burst(.shard, at, 1, 2, 1.0, 1.6);
            p.burst(.spark, at, 2, 2, 1.2, 1.4);
        },
        else => p.burst(.tuft, at, 2, 3, 0.8, 0.8),
    }
    p.burst(.dust, at, 1, 2, 0.6, 0.3);
}

// the spikes grow old a tick: a glint at the tip as one stands full, grit as it starts to sink,
// chips as it crumbles away
fn age_spikes(game: *Game) void {
    for (&game.boulder.spikes.items) |*s| {
        if (!s.up()) continue;
        s.age += 1;
        const tip = boulderhead.spike_heights[s.size];
        if (s.age == spike_full) game.parts.emit(.glint, s.at, tip, .{ 0, 0, 0 });
        if (s.age == sink_from) game.parts.burst(.dust, s.at, 1, 2, 0.5, 0.2);
        if (s.age == spike_life) game.parts.burst(rubble(s.level), s.at, tip / 2, 4, 0.9, 0.8);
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
pub fn rolling(game: *const Game) bool {
    return game.boulder.roll != null and game.player.fighter() == .boulderhead;
}

// the millstone rolls out a tick, to the crack's length or a wall, throwing aside each mob
// it meets once (a blow of its own, then a knock away from its line); then it is reeled back and
// caught
fn roll_on(game: *Game) void {
    const r = &(game.boulder.roll orelse return);
    defer game.boulder.roll = if (r.back and r.out <= 0) null else r.*;
    if (r.back) {
        r.out = @max(0, r.out - boulderhead.reel_speed);
        if (r.out == 0) game_sound.play_at(game, .boulderhead_clink, r.from[0]);
        return;
    }
    const next = r.out + boulderhead.roll_speed;
    const ahead = @Vector(2, f32){
        r.from[0] + r.way[0] * (next + boulderhead.roll_reach),
        r.from[1] + r.way[1] * (next + boulderhead.roll_reach),
    };
    const walled = grid.Tiles.first_solid_in(
        &game.solid,
        .{ ahead[0] - 1, ahead[1] - 1, 2, 2 },
    ) != null;
    if (walled or next > boulderhead.crack_px) {
        r.back = true;
        game_sound.play_at(game, .boulderhead_reel, r.at()[0]);
        return;
    }
    r.out = next;
    const at = r.at();
    if (@as(u32, @intFromFloat(r.out)) % 8 == 0) game.parts.burst(.tuft, at, 1, 2, 0.6, 0.6);
    const box = r.box();
    const across = @Vector(2, f32){ -r.way[1], r.way[0] };
    const rb = &game.mobs;
    var met = rb.meet(box, .base, &r.struck);
    while (met.next()) |i| {
        const m = rb.middle(i);
        const off = (m[0] - at[0]) * across[0] + (m[1] - at[1]) * across[1];
        const side: f32 = if (off < 0) -1 else 1;
        const poise = rb.row(i).poise;
        _ = hits.hit_mob_plain(game, i, .push, .heavy, r.harm, poise, at, .boulderhead_hit);
        const lean = boulderhead.roll_lean;
        const aside = @Vector(2, f32){
            across[0] * side + r.way[0] * lean,
            across[1] * side + r.way[1] * lean,
        };
        Knocks.hurl(
            game,
            i,
            engine.vecmath.unit_or(aside, across),
            boulderhead.roll_knock,
            r.harm,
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
fn ground_blow(game: *Game, at: @Vector(2, f32), clods: usize, jolt: u8) void {
    particles.kick_up_ground(game, at, 0, std.math.pi * 2, clods);
    game.parts.burst(.clod, at, 1, clods, 1.4, 1.4);
    game.parts.burst(.dust, at, 1, clods, 1.0, 0.3);
    game.shake = @max(game.shake, jolt);
}

// the crack's pieces from px `from` to `to` along its run, and the ground its front breaks
// kicking up ahead of it
fn lay_crack(game: *Game, c: Crack, to: f32) void {
    var k: u32 = @intFromFloat(@ceil(c.run / crack_step));
    while (@as(f32, @floatFromInt(k * crack_step)) < to) : (k += 1) {
        const d: f32 = @floatFromInt(k * crack_step);
        const at: @Vector(2, f32) = .{
            @round(c.at[0] + c.way[0] * d),
            @round(c.at[1] + c.way[1] * d),
        };
        const side = @Vector(2, f32){ at[0] + @abs(c.way[1]), at[1] + @abs(c.way[0]) };
        game.parts.emit(if (k % 2 == 0) .crack else .crack_up, at, 0, .{ 0, 0, 0 });
        game.parts.emit(if (k % 2 == 0) .crack_up else .crack, side, 0, .{ 0, 0, 0 });
    }
    const front = front_of(c, to);
    particles.kick_up_ground(game, front, std.math.atan2(c.way[1], c.way[0]), 0.9, 2);
    if (k % 2 == 0) game.parts.burst(.clod, front, 1, 1, 0.8, 1.0);
}

const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const test_util = @import("../test_util.zig");
const engine = @import("engine");
const recipes = @import("recipes");
const boulderhead = @import("../../fight/weapons/boulderhead.zig");
const game_sound = @import("../audio/sound.zig");
const particle_kinds = @import("../../fx/particles/kinds.zig");

// Boulderhead in hand on open ground, mob 0 `dx` px right of the player, facing left at it
fn boulderhead_at(g: *Game, dx: f32) void {
    g.solid = @splat(false);
    _ = test_util.mob_target(g, dx);
    g.player.weapon = .boulderhead;
    g.mobs.hp[0] = 2000;
    g.mobs.face[0] = .{ -1, 0 };
}

fn run(g: *Game, ticks: usize) void {
    for (0..ticks) |_| g.step(.empty);
}

// a row of wall tiles just above mob 0's base, the gap under a tile
fn wall_above(g: *Game) void {
    const b = g.mobs.base_of(0);
    const row = @floor(b[1] / engine.layout.tile_px) - 1;
    for ([_]f32{ -1, 0, 1, 2 }) |k| {
        const x = b[0] + k * engine.layout.tile_px;
        g.solid[overworld.tile_index(.{ x, row * engine.layout.tile_px })] = true;
    }
}

// steps until the swing is over; true when mob 0 stood open on some tick
fn swing_opens(g: *Game) bool {
    g.step(test_util.press(.attack));
    var opened = false;
    for (0..40) |_| {
        g.step(.empty);
        opened = opened or g.mobs.open(0);
    }
    return opened;
}

// steps `ticks` empty ticks; true when `sound` played on one of them
fn heard(g: *Game, ticks: usize, sound: recipes.Id) bool {
    var played = false;
    for (0..ticks) |_| {
        g.step(.empty);
        played = played or g.sounds.contains(sound);
    }
    return played;
}

test "boulderhead: the forehand swing throws a mob sideways and drags the player with it" {
    var g = Game.init_plain();
    boulderhead_at(&g, 30);
    const at = g.mobs.middle(0);
    const feet = g.player.feet_middle();
    g.step(test_util.press(.attack));
    run(&g, 40);
    try t.expect(g.mobs.hp[0] < 2000);
    const moved = g.mobs.middle(0) - at;
    try t.expect(moved[1] < -10 and @abs(moved[1]) > @abs(moved[0]));
    try t.expect(g.player.feet_middle()[1] < feet[1] - boulderhead.drag_px / 2);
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
    var g = Game.init_plain();
    boulderhead_at(&g, 60);
    const s = combat.spec(.boulderhead, .heavy);
    const impact_x = g.player.feet_middle()[0] + s.reach;
    g.mobs.pos[0][0] += impact_x + boulderhead.crush_radius - 4 - g.mobs.middle(0)[0];
    const at = g.mobs.middle(0);
    g.step(test_util.press(.heavy));
    try t.expect(heard(&g, s.total() + 10, .boulderhead_crush_land));
    try t.expectEqual(@as(u16, 2000), g.mobs.hp[0]);
    try t.expect(g.mobs.middle(0)[0] > at[0] + 8);
}

test "boulderhead: the drop's crack topples what stands on its line ahead, not beside it" {
    var g = Game.init_plain();
    boulderhead_at(&g, 56);
    g.mobs.n = 2;
    g.mobs.pos[1] = .{ g.mobs.pos[0][0], g.mobs.pos[0][1] + 40 };
    test_util.still(&g, 1);
    g.mobs.hp[1] = 2000;
    for (0..combat.charge_full + 4) |_| g.step(test_util.press(.heavy));
    try t.expect(heard(&g, 61, .boulderhead_quake));
    try t.expect(g.mobs.hp[0] < 2000);
    try t.expect(g.mobs.state[0] == .open or g.mobs.state[0] == .flipped);
    try t.expectEqual(@as(u16, 2000), g.mobs.hp[1]);
    try t.expect(g.boulder.crack == null);
    try t.expect(g.parts.count(.crack) > 0 and g.parts.count(.crack_up) > 0);
}

test "boulderhead: the crack stops at a wall: a mob past it stands" {
    var g = Game.init_plain();
    boulderhead_at(&g, 56);
    test_util.wall_by(&g, .{ -1, 0 }, 1);
    for (0..combat.charge_full + 4) |_| g.step(test_util.press(.heavy));
    g.step(.empty);
    run(&g, 60);
    try t.expectEqual(@as(u16, 2000), g.mobs.hp[0]);
}

test "boulderhead: the crack runs up to a wall's foot a step short of it, heaves, is heard" {
    var g = Game.init_plain();
    g.solid = @splat(false);
    g.mobs.n = 0;
    const tile = engine.layout.tile_px;
    const at = @Vector(2, f32){ 21 * tile - 3, 20 * tile + 8 };
    g.solid[overworld.tile_index(.{ 21 * tile, at[1] })] = true;
    g.boulder.crack = .{
        .at = at,
        .way = .{ 1, 0 },
        .damage = 10,
        .gain = 0,
        .poise = 0,
        .struck = .empty,
        .level = 0,
    };
    run_crack(&g);
    try t.expect(g.parts.count(.crack) > 0 and g.parts.count(.clod) > 0);
    try t.expect(g.sounds.contains(.boulderhead_crack_wall));
    try t.expectEqual(boulderhead.crack_px, g.boulder.crack.?.run);
}

test "boulderhead: the drop raises spikes along the crack from short of the stone, gone after" {
    var g = Game.init_plain();
    boulderhead_at(&g, 90);
    g.mobs.n = 0;
    for (0..combat.charge_full + 4) |_| g.step(test_util.press(.heavy));
    run(&g, 20);
    var up: usize = 0;
    var nearest = std.math.floatMax(f32);
    const feet = g.player.feet_middle();
    for (g.boulder.spikes.items) |s| if (s.up()) {
        up += 1;
        nearest = @min(nearest, s.at[0] - feet[0]);
        try t.expect(@abs(s.at[1] - feet[1]) <= boulderhead.spike_side + 1);
    };
    try t.expect(up >= 9);
    const s = combat.spec(.boulderhead, .charged);
    try t.expect(
        nearest < s.reach - boulderhead.crack_back + boulderhead.spike_first + 1,
    );
    run(&g, spike_life + 1);
    for (g.boulder.spikes.items) |sp| try t.expect(!sp.up());
}

test "boulderhead: Millstone roll throws a mob on the line aside, then is reeled back" {
    for ([_]u2{ 3, 1 }) |level| {
        var g = Game.init_plain();
        boulderhead_at(&g, 70);
        g.skilltree.set_blade_level(.boulderhead, level);
        const at = g.mobs.middle(0);
        for (0..combat.charge_full + 4) |_| g.step(test_util.press(.heavy));
        g.step(.empty);
        const rolled = g.boulder.roll != null;
        try t.expectEqual(level == 3, rolled);
        var moved: f32 = 0;
        for (0..40) |_| {
            g.step(.empty);
            moved = @max(moved, @abs(g.mobs.middle(0)[1] - at[1]));
        }
        try t.expect(g.boulder.roll == null);
        if (rolled) try t.expect(moved > 8);
        try t.expect(!rolling(&g));
    }
}

test "boulderhead: dying while the millstone rolls leaves no stone or rope behind" {
    var g = Game.init_plain();
    boulderhead_at(&g, 90);
    g.mobs.n = 0;
    g.skilltree.set_blade_level(.boulderhead, 3);
    for (0..combat.charge_full + 4) |_| g.step(test_util.press(.heavy));
    var ticks: usize = 0;
    while (!rolling(&g) and ticks < 40) : (ticks += 1) g.step(.empty);
    try t.expect(rolling(&g));
    g.player.weapon = .hedgecutter;
    try t.expect(!rolling(&g));
    g.hurt(g.vitals.health, g.player.feet_middle());
    try t.expect(g.boulder.roll == null);
}

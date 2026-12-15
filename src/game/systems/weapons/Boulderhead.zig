//! Boulderhead in play (kb/design/weapons.txt): the pendulum's drag and knock, the crush, the crack

const std = @import("std");
const FxJuice = @import("../../fx/Juice.zig");
const EntitiesMobs = @import("../../entities/Mobs.zig");
const fight_combat = @import("../../fight/combat.zig");
const EntitiesMobsFatigue = @import("../../entities/mobs/Fatigue.zig");
const world_grid = @import("../../world/grid.zig");
const Scene = @import("../Scene.zig");
const fight_hits = @import("../fight/hits.zig");
const Knocks = @import("Knocks.zig");
const Player = @import("../../Player.zig");
const EntitiesDummy = @import("../../entities/Dummy.zig");
const fx_particles = @import("../fx/particles.zig");
const overworld = @import("../../overworld.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const fight_weapons_boulderhead = @import("../../fight/weapons/boulderhead.zig");
const fx_particles_kinds = @import("../../fx/particles/kinds.zig");

const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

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
    struck: EntitiesMobs.Set,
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
        const width = fight_weapons_boulderhead.spike_widths[self.size];
        return .{ self.at[0] - width / 2, self.at[1] - 3, width, 6 };
    }
};

// a spike's life: it bursts up over `spike_full` ticks (striking what stands on it while it
// rises), holds, sinks from `sink_from` in two frames and crumbles
const spike_full = 2;
const spike_hits = 3;
const sink_from = 30;
pub const spike_life = sink_from + 4;
const max_spikes = 24;

/// Millstone roll (the class's level 3 perk, kb/design/weapons.txt class perks): the drop lets the
/// stone off the mast on its rope; it rolls the crack's run like a wheel, throwing aside what
/// it meets, then is reeled back to the hands
pub const Roll = struct {
    from: @Vector(2, f32),
    way: @Vector(2, f32),
    out: f32 = 0,
    back: bool = false,
    struck: EntitiesMobs.Set = .empty,
    harm: u16,

    pub fn at(self: Roll) @Vector(2, f32) {
        return .{ self.from[0] + self.way[0] * self.out, self.from[1] + self.way[1] * self.out };
    }

    /// the ground it rolls over
    pub fn box(self: Roll) [4]f32 {
        const middle = self.at();
        const reach: f32 = fight_weapons_boulderhead.roll_reach;
        return .{ middle[0] - reach, middle[1] - reach / 2, 2 * reach, reach };
    }
};

crack: ?Crack = null,
roll: ?Roll = null,
spikes: @import("engine:data/Pool.zig").Pool(Spike, max_spikes) = .{},

pub fn blade(_: *Boulderhead, _: Context, box: ?[4]f32) ?[4]f32 {
    return box;
}
pub fn bite(_: *Boulderhead, _: Context, base: u16, _: ?usize, _: @Vector(2, f32)) Bite {
    return .{ .damage = base };
}
pub fn cut(_: *Boulderhead, _: Context, _: Blow) void {}
pub fn landed(_: *Boulderhead, _: Context, _: [4]f32) void {}
pub fn after_mobs(_: *Boulderhead, _: Context) void {}

/// the stone's weight carries the player along a pendulum swing; the crush's first tick shoves
/// all around its impact outward, the drop's lets the crack run; the crack runs on after the
/// move
/// a respawn stops a rolling boulder
pub fn reset(self: *Boulderhead, _: Context) void {
    self.roll = null;
}

pub fn step(self: *Boulderhead, context: Context, box: ?[4]f32) void {
    const scene = context.scene;
    const knocks = context.knocks;
    self.age_spikes(scene);
    self.run_crack(scene);
    self.roll_on(scene, knocks);

    const player = scene.player;
    if (player.fighter() != .boulderhead or player.mode != .attack) return;
    const spec = player.spec();
    if (fight_weapons_boulderhead.pendulum(player.move) and spec.out(player.mode_ticks)) {
        const side = swing_side(player.dir, spec.motion);
        const drag = fight_weapons_boulderhead.drag_px / @as(f32, @floatFromInt(spec.active));
        player.move_by(.{ side[0] * drag, side[1] * drag }, scene.solid);
    }

    const blow_box = box orelse return;
    if (scene.blade_was_out) return;
    const impact = engine_vecmath.middle(blow_box);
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
            impact[0] - way[0] * fight_weapons_boulderhead.crack_back,
            impact[1] - way[1] * fight_weapons_boulderhead.crack_back,
        },
        .way = way,
        .level = scene.skilltree.blade_gain(.boulderhead),
        .damage = fight_combat.leveled(spec.damage, scene.skilltree.blade_gain(.boulderhead)),
        .gain = scene.edge.bonus(.boulderhead),
        .poise = spec.poise,
        .struck = scene.swing.mobs,
        .dummy = scene.swing.landed,
    };
}

/// the way a Boulderhead blow throws mob i: a pendulum swing sideways along its arc,
/// leaning ahead; any other blow straight away from `from`
pub fn knock_way(scene: Scene, i: usize, from: @Vector(2, f32)) @Vector(2, f32) {
    const player = scene.player;
    if (player.fighter() == .boulderhead and fight_weapons_boulderhead.pendulum(player.move)) {
        const side = swing_side(player.dir, player.spec().motion);
        const ahead = player.dir.ahead();
        const k = fight_weapons_boulderhead.knock_ahead;
        return engine_vecmath.unit_or(.{ side[0] + ahead[0] * k, side[1] + ahead[1] * k }, ahead);
    }
    const middle = scene.mobs.middle(i);
    return engine_vecmath.unit_or(middle - from, player.dir.ahead());
}

// the way a pendulum swing runs: the forehand toward the player's left, the back swing right
fn swing_side(dir: EngineSheetStrip.Dir, motion: fight_combat.Motion) @Vector(2, f32) {
    const ahead = dir.ahead();
    const sign: f32 = if (motion == .boulderhead_back) -1 else 1;
    return .{ ahead[1] * sign, -ahead[0] * sign };
}

// every mob within the crush's radius of its impact thrown outward from it
fn crush(scene: Scene, knocks: *Knocks, at: @Vector(2, f32), spec: fight_combat.Spec) void {
    const mobs = scene.mobs;
    const ahead = scene.player.dir.ahead();
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const middle = mobs.middle(i);
        const off = middle - at;
        const radius = fight_weapons_boulderhead.crush_radius;
        if (@reduce(.Add, off * off) > radius * radius) continue;
        const away = engine_vecmath.unit_or(off, ahead);
        knocks.hurl(
            scene,
            i,
            away,
            fight_weapons_boulderhead.crush_knock,
            Knocks.slam_harm(spec.damage),
        );
    }
}

const toppling: EntitiesMobsFatigue.Blow = .{ .way = .in, .heavy = true };

// the crack's front runs on until its length or a wall, raising spikes as it passes their
// spots (up to the wall's foot, where the ground heaves); the rising spikes strike, the crack
// ends once its last ones are up
pub fn run_crack(self: *Boulderhead, scene: Scene) void {
    const crack = &(self.crack orelse return);
    defer {
        const spent = crack.run >= fight_weapons_boulderhead.crack_px and crack.tail == 0;
        self.crack = if (spent) null else crack.*;
    }
    if (crack.run >= fight_weapons_boulderhead.crack_px) {
        crack.tail -|= 1;
    } else {
        const next = @min(
            crack.run + fight_weapons_boulderhead.crack_speed,
            fight_weapons_boulderhead.crack_px,
        );
        const open = open_to(scene, crack.*, next);
        if (open > crack.run) {
            lay_crack(scene, crack.*, open);
            self.raise_spikes(scene, crack.*, open);
        }
        if (open < next) meets_wall(scene, crack.*, open);
        crack.run = if (open < next) fight_weapons_boulderhead.crack_px else next;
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
fn open_to(scene: Scene, crack: Crack, to: f32) f32 {
    var along = crack.run;
    while (along < to) {
        const next = @min(along + 1, to);
        const front = front_of(crack, next);
        const box = [4]f32{ front[0] - 1, front[1] - 1, 2, 2 };
        if (world_grid.Tiles.first_solid_in(scene.solid, box) != null) return along;
        along = next;
    }
    return to;
}

// the front meets a wall: the ground at its foot heaves, clods and dust thrown back off it
fn meets_wall(scene: Scene, crack: Crack, along: f32) void {
    const at = front_of(crack, along);
    const back = std.math.atan2(-crack.way[1], -crack.way[0]);
    fx_particles.kick_up_ground(scene.parts, scene.vitals.wetness, at, back, 1.2, 4);
    scene.parts.spray(.clod, at, 1, wall_clods, back, 1.0, 1.2, 1.4);
    scene.parts.burst(.dust, at, 1, wall_clods, 0.8, 0.3);
    scene.play_at(.boulderhead_crack_wall, at[0]);
}

// a rising spike strikes what stands on its foot: the drop's blow with the whole bar, past any
// guard, each thing once a drop
fn spike_strike(scene: Scene, crack: *Crack, spike: Spike) void {
    const box = spike.foot();
    const mobs = scene.mobs;
    const sound = fight_hits.sounds_of(.boulderhead).hit;
    const honed = crack.damage + crack.gain;
    var met = mobs.meet(box, .base, &crack.struck);
    while (met.next()) |i| {
        const holds = if (mobs.row(i).guard) |guard| guard.holds else 0;
        const topple = @max(crack.poise, mobs.poise[i], holds);
        _ = fight_hits.hit_mob_plain(scene, i, toppling, .heavy, honed, topple, spike.at, sound);
    }
    if (!crack.dummy and engine_vecmath.overlaps(box, EntitiesDummy.body(overworld.baked.dummy))) {
        crack.dummy = true;
        fight_hits.hit_dummy(scene, if (crack.way[0] < 0) -1 else 1, honed, .heavy);
    }
    for (overworld.baked.obj_pos, 0..) |spot, i| {
        const missed = scene.progress.gone.isSet(i) or
            !engine_vecmath.overlaps(box, fight_hits.object_box(spot));
        if (missed) continue;
        _ = fight_hits.hit_object(scene, i);
    }
}

// the spikes whose spots the front passes from the run's px to `to`: one on the line (a px to
// either side by turns), a smaller pair either side of it every third spot; mid sized past a
// third of the run, tall past two thirds
fn raise_spikes(self: *Boulderhead, scene: Scene, crack: Crack, to: f32) void {
    const across = @Vector(2, f32){ -crack.way[1], crack.way[0] };
    var k: u32 = 0;
    while (true) : (k += 1) {
        const index: f32 = @floatFromInt(k);
        const along =
            fight_weapons_boulderhead.spike_first + index * fight_weapons_boulderhead.spike_every;
        if (along > to) break;
        if (along <= crack.run) continue;
        scene.play_at(.boulderhead_spike, crack.at[0] + crack.way[0] * along);
        const third = fight_weapons_boulderhead.crack_px / 3;
        const size: u2 = size: {
            if (along < third) break :size 0;
            if (along < fight_weapons_boulderhead.crack_px * 2 / 3) break :size 1;
            break :size 2;
        };
        const on_line = front_of(crack, along);
        if (k % 3 == 2) {
            for ([_]f32{ -1, 1 }) |side| {
                const off = side * fight_weapons_boulderhead.spike_side;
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
    scene: Scene,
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
fn age_spikes(self: *Boulderhead, scene: Scene) void {
    for (&self.spikes.items) |*spike| {
        if (!spike.up()) continue;
        spike.age += 1;
        const tip = fight_weapons_boulderhead.spike_heights[spike.size];
        if (spike.age == spike_full) scene.parts.emit(.glint, spike.at, tip, .{ 0, 0, 0 });
        if (spike.age == sink_from) scene.parts.burst(.dust, spike.at, 1, 2, 0.5, 0.2);
        if (spike.age == spike_life) {
            scene.parts.burst(rubble(spike.level), spike.at, tip / 2, 4, 0.9, 0.8);
        }
    }
}

fn rubble(level: u2) fx_particles_kinds.Id {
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
fn roll_on(self: *Boulderhead, scene: Scene, knocks: *Knocks) void {
    const roll = &(self.roll orelse return);
    defer self.roll = if (roll.back and roll.out <= 0) null else roll.*;
    if (roll.back) {
        roll.out = @max(0, roll.out - fight_weapons_boulderhead.reel_speed);
        if (roll.out == 0) scene.play_at(.boulderhead_clink, roll.from[0]);
        return;
    }
    const next = roll.out + fight_weapons_boulderhead.roll_speed;
    const ahead = @Vector(2, f32){
        roll.from[0] + roll.way[0] * (next + fight_weapons_boulderhead.roll_reach),
        roll.from[1] + roll.way[1] * (next + fight_weapons_boulderhead.roll_reach),
    };
    const walled = world_grid.Tiles.first_solid_in(
        scene.solid,
        .{ ahead[0] - 1, ahead[1] - 1, 2, 2 },
    ) != null;
    if (walled or next > fight_weapons_boulderhead.crack_px) {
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
        _ = fight_hits.hit_mob_plain(
            scene,
            i,
            .push,
            .heavy,
            roll.harm,
            poise,
            at,
            .boulderhead_hit,
        );
        const lean = fight_weapons_boulderhead.roll_lean;
        const aside = @Vector(2, f32){
            across[0] * side + roll.way[0] * lean,
            across[1] * side + roll.way[1] * lean,
        };
        knocks.hurl(
            scene,
            i,
            engine_vecmath.unit_or(aside, across),
            fight_weapons_boulderhead.roll_knock,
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
fn ground_blow(scene: Scene, at: @Vector(2, f32), clods: usize, jolt: u8) void {
    fx_particles.kick_up_ground(scene.parts, scene.vitals.wetness, at, 0, std.math.pi * 2, clods);
    scene.parts.burst(.clod, at, 1, clods, 1.4, 1.4);
    scene.parts.burst(.dust, at, 1, clods, 1.0, 0.3);
    scene.juice.shake = @max(scene.juice.shake, jolt);
}

// the crack's pieces from px `from` to `to` along its run, and the ground its front breaks
// kicking up ahead of it
fn lay_crack(scene: Scene, crack: Crack, to: f32) void {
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
    fx_particles.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        front,
        std.math.atan2(crack.way[1], crack.way[0]),
        0.9,
        2,
    );
    if (k % 2 == 0) scene.parts.burst(.clod, front, 1, 1, 0.8, 1.0);
}

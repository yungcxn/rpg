//! Boulderhead in play (kb/design/weapons.txt): the pendulum's drag and knock, the crush, the crack

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const engine_particle = @import("engine:particle.zig");
const Juice = @import("../../fx/Juice.zig");
const Mobs = @import("../../entity/Mobs.zig");
const combat = @import("../../fight/combat.zig");
const Fatigue = @import("../../entity/mob/Fatigue.zig");
const world_grid = @import("../../world/grid.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const Knocks = @import("Knocks.zig");
const Player = @import("../../Player.zig");
const Dummy = @import("../../entity/Dummy.zig");
const system_fx_particle = @import("../fx/particle.zig");
const game_overworld = @import("../../overworld.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fight_weapon_boulderhead = @import("../../fight/weapon/boulderhead.zig");
const particle_kind = @import("../../fx/particle/kind.zig");

const Context = @import("Context.zig");

const Boulderhead = @This();

/// the earthquake drop's crack, from just short of the stone along `way` (`one` long); `run`:
/// subpixels its front has run, `rise_ticks`: the last spikes still rise after the run ends
const Crack = struct {
    at: @Vector(2, i32),
    way: @Vector(2, i32),
    run: i32 = 0,
    damage: u16,
    gain: u16,
    poise: u8,
    struck: Mobs.Set,
    dummy: bool = false,
    level: u2,
    rise_ticks: u8 = spike_hits,
};

/// `age` in ticks
pub const Spike = struct {
    at: @Vector(2, i32) = .{ 0, 0 },
    size: u2 = 0,
    level: u2 = 0,
    flip: bool = false,
    age: u8 = spike_life,

    pub fn up(self: Spike) bool {
        return self.age < spike_life;
    }

    pub const live = up;

    /// its rise frame (art_props.things.spike) and px lifted (the overshoot as it bursts)
    pub fn frame(self: Spike) struct { u2, f32 } {
        if (self.age < spike_full) return .{ @intCast(self.age), 0 };
        if (self.age < spike_full + 2) return .{ 2, 1 };
        if (self.age < sink_from) return .{ 2, 0 };
        return .{ if (self.age < sink_from + 2) 1 else 0, 0 };
    }

    /// what stands there is struck as it rises
    pub fn foot(self: Spike) [4]i32 {
        const width = fight_weapon_boulderhead.spike_widths[self.size];
        return fixed.box_about(self.at, .{ width, 6 });
    }
};

// a spike's life: it bursts up over `spike_full` ticks (striking what stands on it while it
// rises), holds, sinks from `sink_from` in two frames and crumbles
const spike_full = 2;
const spike_hits = 3;
const sink_from = 30;
pub const spike_life = sink_from + 4;
const max_spikes = 24;

/// Millstone roll (class level 3 perk, kb/design/weapons.txt class perks): the drop lets the
/// stone off the mast on its rope, it rolls the crack's run and is reeled back
pub const Roll = struct {
    from: @Vector(2, i32),
    way: @Vector(2, i32),
    out: i32 = 0,
    back: bool = false,
    struck: Mobs.Set = .empty,
    harm: u16,

    pub fn at(self: Roll) @Vector(2, i32) {
        return self.from + fixed.scale(self.way, self.out);
    }

    pub fn box(self: Roll) [4]i32 {
        // FIXME wpx: roll_reach is a box size declared in subpixels; fix: whole px 7, times one
        //   for the tip
        const reach = comptime @divExact(fight_weapon_boulderhead.roll_reach, fixed.one);
        return fixed.box_about(self.at(), .{ 2 * reach, reach });
    }
};

crack: ?Crack = null,
roll: ?Roll = null,
spikes: @import("engine:data/pool.zig").Of(Spike, max_spikes) = .{},

/// a respawn stops a rolling boulder
pub fn reset(self: *Boulderhead, _: Context) void {
    self.roll = null;
}

/// the crack and the roll run on after the move
pub fn step(self: *Boulderhead, context: Context, box: ?[4]i32) void {
    const scene = context.scene;
    const knocks = context.knocks;
    self.age_spikes(scene);
    self.run_crack(scene);
    self.roll_on(scene, knocks);

    const player = scene.player;
    if (context.held != .boulderhead or player.mode != .attack) return;
    const spec = player.spec();
    if (fight_weapon_boulderhead.pendulum(player.move) and spec.out(player.mode_ticks)) {
        const side = swing_side(player.dir, spec.motion);
        player.move_by(fixed.scale(side, fight_weapon_boulderhead.drag), scene.solid);
    }

    const blow_box = box orelse return;
    if (scene.blade_was_out) return;
    const impact = fixed.middle(blow_box);
    if (spec.motion == .boulderhead_slam) {
        crush(scene, knocks, impact, spec);
        ground_blow(scene, impact, crush_clods, Juice.leap_shake);
        scene.play_at(.boulderhead_crush_land, impact[0]);
    }
    if (player.move == .charged) {
        ground_blow(scene, impact, drop_clods, Juice.leap_shake_charged);
        scene.play_at(.boulderhead_quake, impact[0]);
    }
    const way = fixed.from_px(player.dir.way());
    if (player.move == .charged and scene.skilltree.has_class_art(.boulderhead)) {
        self.roll = .{ .from = impact, .way = way, .harm = Knocks.slam_harm(spec.damage) };
        scene.play_at(.boulderhead_grind, impact[0]);
    }
    if (player.move == .charged) self.crack = .{
        .at = impact - fixed.scale(way, fight_weapon_boulderhead.crack_back),
        .way = way,
        .level = scene.skilltree.blade_gain(.boulderhead),
        .damage = combat.leveled(spec.damage, scene.skilltree.blade_gain(.boulderhead)),
        .gain = scene.edge.bonus(.boulderhead),
        .poise = spec.poise,
        .struck = scene.swing.mobs,
        .dummy = scene.swing.landed,
    };
}

/// a pendulum swing throws sideways along its arc, leaning ahead; any other blow away from `from`
/// a way `one` long
pub fn knock_way(scene: Scene, i: usize, from: @Vector(2, i32)) @Vector(2, i32) {
    const player = scene.player;
    const ahead = fixed.from_px(player.dir.way());
    if (player.fighter() == .boulderhead and fight_weapon_boulderhead.pendulum(player.move)) {
        const side = swing_side(player.dir, player.spec().motion);
        const lean = fixed.hundredths(ahead, fight_weapon_boulderhead.knock_ahead);
        return fixed.unit_or(side + lean, ahead);
    }
    return fixed.unit_or(scene.mobs.middle(i) - from, ahead);
}

// the forehand runs toward the player's left, the back swing right; `one` long
fn swing_side(dir: SheetStrip.Dir, motion: combat.Motion) @Vector(2, i32) {
    const ahead = dir.way();
    const sign: i32 = if (motion == .boulderhead_back) -1 else 1;
    return fixed.from_px(.{ ahead[1] * sign, -ahead[0] * sign });
}

fn crush(scene: Scene, knocks: *Knocks, at: @Vector(2, i32), spec: combat.Spec) void {
    const mobs = scene.mobs;
    const ahead = fixed.from_px(scene.player.dir.way());
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const off = mobs.middle(i) - at;
        if (!fixed.within(off, .{ 0, 0 }, fight_weapon_boulderhead.crush_radius)) continue;
        const away = fixed.unit_or(off, ahead);
        knocks.hurl(
            scene,
            i,
            away,
            fight_weapon_boulderhead.crush_knock,
            Knocks.slam_harm(spec.damage),
        );
    }
}

const toppling: Fatigue.Blow = .{ .way = .in, .heavy = true };

// the crack ends once its last spikes are up (`rise_ticks`)
pub fn run_crack(self: *Boulderhead, scene: Scene) void {
    if (self.crack == null) return;
    const crack = &self.crack.?;
    defer {
        const spent = crack.run >= fight_weapon_boulderhead.crack_run and crack.rise_ticks == 0;
        if (spent) self.crack = null;
    }
    if (crack.run >= fight_weapon_boulderhead.crack_run) {
        crack.rise_ticks -|= 1;
    } else {
        const next = @min(
            crack.run + fight_weapon_boulderhead.crack_speed,
            fight_weapon_boulderhead.crack_run,
        );
        const open = open_to(scene, crack.*, next);
        if (open > crack.run) {
            lay_crack(scene, crack.*, open);
            self.raise_spikes(scene, crack.*, open);
        }
        if (open < next) meets_wall(scene, crack.*, open);
        crack.run = if (open < next) fight_weapon_boulderhead.crack_run else next;
    }
    for (&self.spikes.items) |*spike| {
        if (spike.up() and spike.age < spike_hits) spike_strike(scene, crack, spike.*);
    }
}

fn front_of(crack: Crack, along: i32) @Vector(2, i32) {
    return crack.at + fixed.scale(crack.way, along);
}

// a px at a time; no wall: `to`
fn open_to(scene: Scene, crack: Crack, to: i32) i32 {
    var along = crack.run;
    while (along < to) {
        const next = @min(along + fixed.one, to);
        const box = fixed.box_about(front_of(crack, next), .{ 2, 2 });
        if (world_grid.Tiles.first_solid_in(scene.solid, box) != null) return along;
        along = next;
    }
    return to;
}

fn meets_wall(scene: Scene, crack: Crack, along: i32) void {
    const front = front_of(crack, along);
    const back = system_fx_particle.angle_of(-crack.way);
    system_fx_particle.kick_up_ground(scene.parts, scene.vitals.wetness, front, back, 1.2, 4);
    scene.parts.spray(.clod, front, 1, wall_clods, back, 1.0, 1.2, 1.4);
    scene.parts.burst(.dust, front, 1, wall_clods, 0.8, 0.3);
    scene.play_at(.boulderhead_crack_wall, front[0]);
}

// the drop's blow with the whole bar, past any guard, each thing once a drop
fn spike_strike(scene: Scene, crack: *Crack, spike: Spike) void {
    const box = spike.foot();
    const mobs = scene.mobs;
    const sound = fight_hit.sounds_of(.boulderhead).hit;
    const honed = crack.damage + crack.gain;
    var met = mobs.meet(box, .base, &crack.struck);
    while (met.next()) |i| {
        const holds = if (mobs.row(i).guard) |guard| guard.holds else 0;
        const topple = @max(crack.poise, mobs.poise[i], holds);
        _ = fight_hit.hit_mob_plain(scene, i, toppling, .heavy, honed, topple, spike.at, sound);
    }
    if (!crack.dummy and fixed.overlaps(box, Dummy.body(game_overworld.built.dummy))) {
        crack.dummy = true;
        fight_hit.hit_dummy(scene, if (crack.way[0] < 0) -1 else 1, honed, .heavy);
    }
    for (game_overworld.built.obj_pos, 0..) |spot, i| {
        const missed = scene.progress.gone.isSet(i) or
            !fixed.overlaps(box, fight_hit.object_box(spot));
        if (missed) continue;
        _ = fight_hit.hit_object(scene, i);
    }
}

// one on the line (a px to either side by turns), a smaller pair either side every third spot;
// mid sized past a third of the run, tall past two thirds
fn raise_spikes(self: *Boulderhead, scene: Scene, crack: Crack, to: i32) void {
    const across = @Vector(2, i32){ -crack.way[1], crack.way[0] };
    const run = fight_weapon_boulderhead.crack_run;
    var k: i32 = 0;
    while (true) : (k += 1) {
        const along =
            fight_weapon_boulderhead.spike_first + k * fight_weapon_boulderhead.spike_every;
        if (along > to) break;
        if (along <= crack.run) continue;
        const on_line = front_of(crack, along);
        scene.play_at(.boulderhead_spike, on_line[0]);
        const size: u2 = size: {
            if (along < @divTrunc(run, 3)) break :size 0;
            if (along < @divTrunc(run * 2, 3)) break :size 1;
            break :size 2;
        };
        if (@rem(k, 3) == 2) {
            for ([_]i32{ -1, 1 }) |side| {
                const off = side * fight_weapon_boulderhead.spike_side;
                const at = on_line + fixed.scale(across, off);
                self.raise(scene, at, size -| 1, crack.level, side > 0);
            }
            continue;
        }
        const jog: i32 = if (@rem(k, 2) == 0) -fixed.one else fixed.one;
        const at = on_line + fixed.scale(across, jog);
        self.raise(scene, at, size, crack.level, @rem(k, 2) == 1);
    }
}

// its slot is the oldest one
fn raise(
    self: *Boulderhead,
    scene: Scene,
    spot: @Vector(2, i32),
    size: u2,
    level: u2,
    flip: bool,
) void {
    self.spikes.take().* = .{ .at = spot, .size = size, .level = level, .flip = flip, .age = 0 };
    const at = spot;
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

fn age_spikes(self: *Boulderhead, scene: Scene) void {
    for (&self.spikes.items) |*spike| {
        if (!spike.up()) continue;
        spike.age += 1;
        const tip = fight_weapon_boulderhead.spike_heights[spike.size];
        const at = spike.at;
        if (spike.age == spike_full) scene.parts.emit(.glint, at, tip, .{ 0, 0, 0 });
        if (spike.age == sink_from) scene.parts.burst(.dust, at, 1, 2, 0.5, 0.2);
        if (spike.age == spike_life) {
            scene.parts.burst(rubble(spike.level), at, tip / 2, 4, 0.9, 0.8);
        }
    }
}

fn rubble(level: u2) particle_kind.Id {
    return switch (level) {
        0 => .clod,
        1 => .shard,
        else => .tuft,
    };
}

/// the millstone is off the mast, rolling or being reeled in
pub fn rolling(self: *const Boulderhead, player: *const Player) bool {
    return self.roll != null and player.fighter() == .boulderhead;
}

// each mob it meets once: a blow of its own, then a knock away from its line
fn roll_on(self: *Boulderhead, scene: Scene, knocks: *Knocks) void {
    if (self.roll == null) return;
    const roll = &self.roll.?;
    defer if (roll.back and roll.out <= 0) {
        self.roll = null;
    };
    if (roll.back) {
        roll.out = @max(0, roll.out - fight_weapon_boulderhead.reel_speed);
        if (roll.out == 0) scene.play_at(.boulderhead_clink, roll.from[0]);
        return;
    }
    const next = roll.out + fight_weapon_boulderhead.roll_speed;
    const reach = next + fight_weapon_boulderhead.roll_reach;
    const tip = roll.from + fixed.scale(roll.way, reach);
    const ahead = fixed.box_about(tip, .{ 2, 2 });
    const walled = world_grid.Tiles.first_solid_in(scene.solid, ahead) != null;
    if (walled or next > fight_weapon_boulderhead.crack_run) {
        roll.back = true;
        scene.play_at(.boulderhead_reel, roll.at()[0]);
        return;
    }
    roll.out = next;
    const at = roll.at();
    const tuft_every = 8;
    if (@rem(@divTrunc(roll.out, fixed.one), tuft_every) == 0) {
        scene.parts.burst(.tuft, at, 1, 2, 0.6, 0.6);
    }
    const box = roll.box();
    const across = @Vector(2, i32){ -roll.way[1], roll.way[0] };
    const mobs = scene.mobs;
    var met = mobs.meet(box, .base, &roll.struck);
    while (met.next()) |i| {
        const side: i32 = if (fixed.dot(mobs.middle(i) - at, across) < 0) -1 else 1;
        const poise = mobs.row(i).poise;
        _ = fight_hit.hit_mob_plain(
            scene,
            i,
            .push,
            .heavy,
            roll.harm,
            poise,
            at,
            .boulderhead_hit,
        );
        const lean = fixed.hundredths(roll.way, fight_weapon_boulderhead.roll_lean);
        const aside = across * @as(@Vector(2, i32), @splat(side)) + lean;
        knocks.hurl(
            scene,
            i,
            fixed.unit_or(aside, across),
            fight_weapon_boulderhead.roll_knock,
            roll.harm,
        );
    }
}

const crush_clods = 6;
const drop_clods = 10;
const wall_clods = 4;
// px apart the crack's pieces lie, each a 2 px diagonal, `\` and `/` in turn, a second row
// beside it the other way round: a zig-zag two px wide
const crack_step = 2;

fn ground_blow(scene: Scene, at: @Vector(2, i32), clods: usize, jolt: u8) void {
    system_fx_particle.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        at,
        0,
        std.math.pi * 2,
        clods,
    );
    scene.parts.burst(.clod, at, 1, clods, 1.4, 1.4);
    scene.parts.burst(.dust, at, 1, clods, 1.0, 0.3);
    scene.juice.shake = @max(scene.juice.shake, jolt);
}

// FIXME wpx: a float bridge for a whole subpixel offset; fix: at + @abs of the way across
fn lay_crack(scene: Scene, crack: Crack, to: i32) void {
    const step_by = crack_step * fixed.one;
    const half: @Vector(2, i32) = @splat(fixed.one / 2);
    const way = fixed.to_float(crack.way);
    var k: i32 = std.math.divCeil(i32, crack.run, step_by) catch unreachable;
    while (k * step_by < to) : (k += 1) {
        const piece = front_of(crack, k * step_by) + half;
        const at = fixed.from_px(fixed.px(piece));
        const side = engine_particle.shifted(at, .{ @abs(way[1]), @abs(way[0]) });
        scene.parts.emit(if (@rem(k, 2) == 0) .crack else .crack_up, at, 0, .{ 0, 0, 0 });
        scene.parts.emit(if (@rem(k, 2) == 0) .crack_up else .crack, side, 0, .{ 0, 0, 0 });
    }
    const front = front_of(crack, to);
    system_fx_particle.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        front,
        system_fx_particle.angle_of(crack.way),
        0.9,
        2,
    );
    if (@rem(k, 2) == 0) scene.parts.burst(.clod, front, 1, 1, 0.8, 1.0);
}

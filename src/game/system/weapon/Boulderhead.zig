//! Boulderhead in play (kb/design/weapons.txt): the pendulum's drag and knock, the crush, the crack

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const FxJuice = @import("../../fx/Juice.zig");
const EntityMobs = @import("../../entity/Mobs.zig");
const fight_combat = @import("../../fight/combat.zig");
const EntityMobFatigue = @import("../../entity/mob/Fatigue.zig");
const world_grid = @import("../../world/grid.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const Knocks = @import("Knocks.zig");
const Player = @import("../../Player.zig");
const EntityDummy = @import("../../entity/Dummy.zig");
const fx_particle = @import("../fx/particle.zig");
const overworld = @import("../../overworld.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const fight_weapon_boulderhead = @import("../../fight/weapon/boulderhead.zig");
const fx_particle_kind = @import("../../fx/particle/kind.zig");

const Context = @import("Context.zig");

const Boulderhead = @This();

/// the earthquake drop's crack, from just short of the stone along `way` (`one` long); `run`:
/// subpixels its front has run, `rise_ticks`: the last spikes still rise after the run ends
const Crack = struct {
    at: engine_fixed.Vec,
    way: engine_fixed.Vec,
    run: i32 = 0,
    damage: u16,
    gain: u16,
    poise: u8,
    struck: EntityMobs.Set,
    dummy: bool = false,
    level: u2,
    rise_ticks: u8 = spike_hits,
};

/// `age` in ticks
pub const Spike = struct {
    at: engine_fixed.Vec = .{ 0, 0 },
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
    pub fn foot(self: Spike) [4]f32 {
        const width = fight_weapon_boulderhead.spike_widths[self.size];
        const at = engine_fixed.to_float(self.at);
        return .{ at[0] - width / 2, at[1] - 3, width, 6 };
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
    from: engine_fixed.Vec,
    way: engine_fixed.Vec,
    out: i32 = 0,
    back: bool = false,
    struck: EntityMobs.Set = .empty,
    harm: u16,

    pub fn at(self: Roll) engine_fixed.Vec {
        return self.from + engine_fixed.scale(self.way, self.out);
    }

    pub fn box(self: Roll) [4]f32 {
        const middle = engine_fixed.to_float(self.at());
        const reach = engine_fixed.float_of(fight_weapon_boulderhead.roll_reach);
        return .{ middle[0] - reach, middle[1] - reach / 2, 2 * reach, reach };
    }
};

crack: ?Crack = null,
roll: ?Roll = null,
spikes: @import("engine:data/Pool.zig").Pool(Spike, max_spikes) = .{},

/// a respawn stops a rolling boulder
pub fn reset(self: *Boulderhead, _: Context) void {
    self.roll = null;
}

/// the crack and the roll run on after the move
pub fn step(self: *Boulderhead, context: Context, box: ?[4]f32) void {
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
        const drag = engine_fixed.float_of(fight_weapon_boulderhead.drag);
        const each = engine_fixed.from_float(drag / @as(f32, @floatFromInt(spec.active)));
        player.move_by(engine_fixed.scale(side, each), scene.solid);
    }

    const blow_box = box orelse return;
    if (scene.blade_was_out) return;
    const impact = engine_fixed.from_floats(engine_vecmath.middle(blow_box));
    if (spec.motion == .boulderhead_slam) {
        crush(scene, knocks, impact, spec);
        ground_blow(scene, impact, crush_clods, FxJuice.leap_shake);
        scene.play_at(.boulderhead_crush_land, impact[0]);
    }
    if (player.move == .charged) {
        ground_blow(scene, impact, drop_clods, FxJuice.leap_shake_charged);
        scene.play_at(.boulderhead_quake, impact[0]);
    }
    const way = engine_fixed.from_px(player.dir.way());
    if (player.move == .charged and scene.skilltree.has_class_art(.boulderhead)) {
        self.roll = .{ .from = impact, .way = way, .harm = Knocks.slam_harm(spec.damage) };
        scene.play_at(.boulderhead_grind, impact[0]);
    }
    if (player.move == .charged) self.crack = .{
        .at = impact - engine_fixed.scale(way, fight_weapon_boulderhead.crack_back),
        .way = way,
        .level = scene.skilltree.blade_gain(.boulderhead),
        .damage = fight_combat.leveled(spec.damage, scene.skilltree.blade_gain(.boulderhead)),
        .gain = scene.edge.bonus(.boulderhead),
        .poise = spec.poise,
        .struck = scene.swing.mobs,
        .dummy = scene.swing.landed,
    };
}

/// a pendulum swing throws sideways along its arc, leaning ahead; any other blow away from `from`
/// a way `one` long
pub fn knock_way(scene: Scene, i: usize, from: engine_fixed.Vec) engine_fixed.Vec {
    const player = scene.player;
    const ahead = engine_fixed.from_px(player.dir.way());
    if (player.fighter() == .boulderhead and fight_weapon_boulderhead.pendulum(player.move)) {
        const side = swing_side(player.dir, player.spec().motion);
        const lean = engine_fixed.hundredths(ahead, fight_weapon_boulderhead.knock_ahead);
        return engine_fixed.unit_or(side + lean, ahead);
    }
    return engine_fixed.unit_or(scene.mobs.middle(i) - from, ahead);
}

// the forehand runs toward the player's left, the back swing right; `one` long
fn swing_side(dir: EngineSheetStrip.Dir, motion: fight_combat.Motion) engine_fixed.Vec {
    const ahead = dir.way();
    const sign: i32 = if (motion == .boulderhead_back) -1 else 1;
    return engine_fixed.from_px(.{ ahead[1] * sign, -ahead[0] * sign });
}

fn crush(scene: Scene, knocks: *Knocks, at: engine_fixed.Vec, spec: fight_combat.Spec) void {
    const mobs = scene.mobs;
    const ahead = engine_fixed.from_px(scene.player.dir.way());
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const off = mobs.middle(i) - at;
        if (!engine_fixed.within(off, .{ 0, 0 }, fight_weapon_boulderhead.crush_radius)) continue;
        const away = engine_fixed.unit_or(off, ahead);
        knocks.hurl(
            scene,
            i,
            away,
            fight_weapon_boulderhead.crush_knock,
            Knocks.slam_harm(spec.damage),
        );
    }
}

const toppling: EntityMobFatigue.Blow = .{ .way = .in, .heavy = true };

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

fn front_of(crack: Crack, along: i32) engine_fixed.Vec {
    return crack.at + engine_fixed.scale(crack.way, along);
}

// a px at a time; no wall: `to`
fn open_to(scene: Scene, crack: Crack, to: i32) i32 {
    var along = crack.run;
    while (along < to) {
        const next = @min(along + engine_fixed.one, to);
        const front = engine_fixed.to_float(front_of(crack, next));
        const box = [4]f32{ front[0] - 1, front[1] - 1, 2, 2 };
        if (world_grid.Tiles.first_solid_in(scene.solid, box) != null) return along;
        along = next;
    }
    return to;
}

fn meets_wall(scene: Scene, crack: Crack, along: i32) void {
    const front = front_of(crack, along);
    const at = engine_fixed.to_float(front);
    const way = engine_fixed.to_float(crack.way);
    const back = std.math.atan2(-way[1], -way[0]);
    fx_particle.kick_up_ground(scene.parts, scene.vitals.wetness, at, back, 1.2, 4);
    scene.parts.spray(.clod, at, 1, wall_clods, back, 1.0, 1.2, 1.4);
    scene.parts.burst(.dust, at, 1, wall_clods, 0.8, 0.3);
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
    if (!crack.dummy and engine_vecmath.overlaps(box, EntityDummy.body(overworld.baked.dummy))) {
        crack.dummy = true;
        fight_hit.hit_dummy(scene, if (crack.way[0] < 0) -1 else 1, honed, .heavy);
    }
    for (overworld.baked.obj_pos, 0..) |spot, i| {
        const missed = scene.progress.gone.isSet(i) or
            !engine_vecmath.overlaps(box, fight_hit.object_box(spot));
        if (missed) continue;
        _ = fight_hit.hit_object(scene, i);
    }
}

// one on the line (a px to either side by turns), a smaller pair either side every third spot;
// mid sized past a third of the run, tall past two thirds
fn raise_spikes(self: *Boulderhead, scene: Scene, crack: Crack, to: i32) void {
    const across = engine_fixed.Vec{ -crack.way[1], crack.way[0] };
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
                const at = on_line + engine_fixed.scale(across, off);
                self.raise(scene, at, size -| 1, crack.level, side > 0);
            }
            continue;
        }
        const jog: i32 = if (@rem(k, 2) == 0) -engine_fixed.one else engine_fixed.one;
        const at = on_line + engine_fixed.scale(across, jog);
        self.raise(scene, at, size, crack.level, @rem(k, 2) == 1);
    }
}

// its slot is the oldest one
fn raise(
    self: *Boulderhead,
    scene: Scene,
    spot: engine_fixed.Vec,
    size: u2,
    level: u2,
    flip: bool,
) void {
    self.spikes.take().* = .{ .at = spot, .size = size, .level = level, .flip = flip, .age = 0 };
    const at = engine_fixed.to_float(spot);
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
        const at = engine_fixed.to_float(spike.at);
        if (spike.age == spike_full) scene.parts.emit(.glint, at, tip, .{ 0, 0, 0 });
        if (spike.age == sink_from) scene.parts.burst(.dust, at, 1, 2, 0.5, 0.2);
        if (spike.age == spike_life) {
            scene.parts.burst(rubble(spike.level), at, tip / 2, 4, 0.9, 0.8);
        }
    }
}

fn rubble(level: u2) fx_particle_kind.Id {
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
    const ahead = engine_fixed.to_float(roll.from + engine_fixed.scale(roll.way, reach));
    const walled = world_grid.Tiles.first_solid_in(
        scene.solid,
        .{ ahead[0] - 1, ahead[1] - 1, 2, 2 },
    ) != null;
    if (walled or next > fight_weapon_boulderhead.crack_run) {
        roll.back = true;
        scene.play_at(.boulderhead_reel, roll.at()[0]);
        return;
    }
    roll.out = next;
    const at = roll.at();
    const tuft_every = 8;
    if (@rem(@divTrunc(roll.out, engine_fixed.one), tuft_every) == 0) {
        scene.parts.burst(.tuft, engine_fixed.to_float(at), 1, 2, 0.6, 0.6);
    }
    const box = roll.box();
    const across = engine_fixed.Vec{ -roll.way[1], roll.way[0] };
    const mobs = scene.mobs;
    var met = mobs.meet(box, .base, &roll.struck);
    while (met.next()) |i| {
        const side: i32 = if (engine_fixed.dot(mobs.middle(i) - at, across) < 0) -1 else 1;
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
        const lean = engine_fixed.hundredths(roll.way, fight_weapon_boulderhead.roll_lean);
        const aside = across * @as(engine_fixed.Vec, @splat(side)) + lean;
        knocks.hurl(
            scene,
            i,
            engine_fixed.unit_or(aside, across),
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

fn ground_blow(scene: Scene, spot: engine_fixed.Vec, clods: usize, jolt: u8) void {
    const at = engine_fixed.to_float(spot);
    fx_particle.kick_up_ground(scene.parts, scene.vitals.wetness, at, 0, std.math.pi * 2, clods);
    scene.parts.burst(.clod, at, 1, clods, 1.4, 1.4);
    scene.parts.burst(.dust, at, 1, clods, 1.0, 0.3);
    scene.juice.shake = @max(scene.juice.shake, jolt);
}

fn lay_crack(scene: Scene, crack: Crack, to: i32) void {
    const step_by = crack_step * engine_fixed.one;
    const half: engine_fixed.Vec = @splat(engine_fixed.one / 2);
    const way = engine_fixed.to_float(crack.way);
    var k: i32 = std.math.divCeil(i32, crack.run, step_by) catch unreachable;
    while (k * step_by < to) : (k += 1) {
        const piece = front_of(crack, k * step_by) + half;
        const at: @Vector(2, f32) = @floatFromInt(engine_fixed.px(piece));
        const side = @Vector(2, f32){ at[0] + @abs(way[1]), at[1] + @abs(way[0]) };
        scene.parts.emit(if (@rem(k, 2) == 0) .crack else .crack_up, at, 0, .{ 0, 0, 0 });
        scene.parts.emit(if (@rem(k, 2) == 0) .crack_up else .crack, side, 0, .{ 0, 0, 0 });
    }
    const front = engine_fixed.to_float(front_of(crack, to));
    fx_particle.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        front,
        std.math.atan2(way[1], way[0]),
        0.9,
        2,
    );
    if (@rem(k, 2) == 0) scene.parts.burst(.clod, front, 1, 1, 0.8, 1.0);
}

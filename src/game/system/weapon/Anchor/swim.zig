//! the anchor under the grass: the stick drives it round him, it lifts who stands there

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const ease = @import("engine:ease.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fight_form_pirate_anchor = @import("../../../fight/form/pirate/anchor.zig");
const game_overworld = @import("../../../overworld.zig");
const world_grid = @import("../../../world/grid.zig");
const input_control = @import("../../../input/control.zig");
const foe = @import("../foe.zig");
const Zone = @import("../Gun/Zone.zig");
const Context = @import("../Context.zig");
const Scene = @import("../../Scene.zig");
const Player = @import("../../../Player.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const entity_mob = @import("../../../entity/mob.zig");
const Anchor = @import("../Anchor.zig");
const Dive = @import("Dive.zig");
const Frame = @import("Frame.zig");
const impacts = @import("impacts.zig");
const AnchorDin = @import("Din.zig");
const leads = @import("leads.zig");

const Drive = fight_form_pirate_anchor.Drive;
const Shows = fight_form_pirate_anchor.Shows;

// its shank's half as it stands on end in the ground, px
const base = [4]i32{ -3, -2, 6, 4 };
const big_px = 11;
// the shallows stop it no farther off than this, px
const edge_px = 2;
const tug_px = 7;
// what a strip frame does, by the tick
const per_frame_ease = 0.225;
const strain_ease = 0.134;
// it stands from here down, px a tick; the first jerk and the next ones after so many ticks
const stands_px = 0.35;
const jerks_after = 10;
const jerks_every = 34;
const carries = 0.16;
/// px the hump's middle lifts a small one
pub const rides_up = 9;
const stumbles = 32;
const slab_every = [fight_form_pirate_anchor.levels]f32{ 34, 40, 52 };

pub const Slid = struct { at: [2]f32, blocked: [2]bool };

/// as far along `off` as walls let it
pub fn slides(scene: Scene, at: [2]f32, off: [2]f32) Slid {
    const from = fixed.from_floats(at);
    const slid = world_grid.Tiles.slide(scene.solid, from, fixed.from_floats(off), base);
    return .{ .at = fixed.to_float(slid.pos), .blocked = slid.blocked };
}

/// under the grass the water's edge stops it too
pub fn digs(scene: Scene, at: [2]f32, off: [2]f32) Slid {
    const parts = @max(1, @ceil(@max(@abs(off[0]), @abs(off[1])) / edge_px));
    const part = [2]f32{ off[0] / parts, off[1] / parts };
    var out: Slid = .{ .at = at, .blocked = .{ false, false } };
    for (0..@intFromFloat(parts)) |_| {
        const now = digs_on(scene, out.at, part);
        out.at = now.at;
        for (&out.blocked, now.blocked) |*blocked, stopped| blocked.* = blocked.* or stopped;
    }
    return out;
}

fn digs_on(scene: Scene, at: [2]f32, off: [2]f32) Slid {
    var out = slides(scene, at, off);
    if (wet(at) or !wet(out.at)) return out;
    inline for (0..2) |axis| {
        var alone = out.at;
        alone[axis] = at[axis];
        if (!wet(alone)) {
            out.at = alone;
            out.blocked[axis] = true;
            return out;
        }
    }
    return .{ .at = at, .blocked = .{ true, true } };
}

/// a place it may stand in
pub fn open_at(scene: Scene, at: [2]f32) bool {
    const px = fixed.px(fixed.from_floats(at));
    const box = [4]i32{ px[0] + base[0], px[1] + base[1], base[2], base[3] };
    return world_grid.Tiles.first_solid_in(scene.solid, box) == null;
}

fn wet(at: [2]f32) bool {
    const tile = game_overworld.tile_index(fixed.px(fixed.from_floats(at)));
    return game_overworld.grids.shallow.isSet(tile);
}

pub fn begins(anchor: *Anchor, scene: Scene, frame: Frame) void {
    anchor.dive = .{ .stage = 1, .staged_at = scene.tick, .hump = 0.9, .way = frame.dir.ahead() };
    anchor.furrow = .{ .to = anchor.ground };
}

/// `holds`: the key is still down, else it only runs out
pub fn step(anchor: *Anchor, context: Context, frame: Frame, holds: bool) void {
    const scene = context.scene;
    const dive = &anchor.dive.?;
    const gain = scene.player.gain;
    if (holds) {
        const stage = Drive.stage_at(dive.held, gain);
        dive.held += 1;
        if (stage > dive.stage) deeper(anchor, scene, stage);
    }
    const was = anchor.ground;
    // torn off it he drives it no more, it stays where it is
    if (!holds) dive.speed = .{ 0, 0 };
    // a jerk has him nearer for a moment: that neither gives it chain nor pushes it off
    const place: Frame = .{
        .feet = .{ frame.feet[0] - anchor.pull, frame.feet[1] },
        .dir = frame.dir,
    };
    if (dive.tips) |big| tips(anchor, scene, place, big) else if (holds) {
        steers(anchor, scene, place, stick_of(scene));
        meets_big(anchor, scene);
    }
    const moved = [2]f32{ anchor.ground[0] - was[0], anchor.ground[1] - was[1] };
    const swims = Frame.plane(was, anchor.ground);
    const far = Frame.long(swims);
    const rises = if (dive.tips != null) 1.02 else 0.64 + @min(0.4, far * 0.3);
    dive.swell = swells(anchor, scene.tick);
    dive.hump += (rises + dive.swell - dive.hump) * per_frame_ease;
    if (far > 0.2) turns(dive, .{ swims[0] / far, swims[1] / far });
    dive.swum += far;
    slabs(anchor, scene);
    lifts(anchor, scene, moved);
    if (holds) stands(anchor, scene, frame, far);
}

/// let go it gathers itself where it is
pub fn gathers(anchor: *Anchor, scene: Scene, frame: Frame) void {
    const dive = &anchor.dive.?;
    dive.swell = swells(anchor, scene.tick);
    dive.hump += (0.64 + dive.swell - dive.hump) * per_frame_ease;
    lifts(anchor, scene, .{ 0, 0 });
    if (dive.tips) |big| tips(anchor, scene, frame, big);
}

// eight ways, `one` long
fn stick_of(scene: Scene) [2]f32 {
    const x: f32 = @floatFromInt(input_control.axis(scene.held, .empty, .left, .right));
    const y: f32 = @floatFromInt(input_control.axis(scene.held, .empty, .up, .down));
    const slant: f32 = if (x != 0 and y != 0) std.math.sqrt1_2 else 1;
    return .{ x * slant, y * slant };
}

fn turns(dive: *Dive, to: [2]f32) void {
    const x = ease.lerp(dive.way[0], to[0], per_frame_ease);
    const y = ease.lerp(dive.way[1], to[1], per_frame_ease);
    const long = Frame.long(.{ x, y });
    dive.way = if (long < 0.01) to else .{ x / long, y / long };
}

// its own weight against the stick, and the chain: at its end only the way round him is left
fn steers(anchor: *Anchor, scene: Scene, frame: Frame, stick: [2]f32) void {
    const dive = &anchor.dive.?;
    const gain = scene.player.gain;
    const pace = Drive.pace[gain];
    const turn = Drive.turns[dive.stage - 1];
    dive.speed[0] += (stick[0] * pace - dive.speed[0]) * turn;
    dive.speed[1] += (stick[1] * pace * Drive.down_share - dive.speed[1]) * turn;
    const before = anchor.ground;
    goes(anchor, scene, .{ before[0] + dive.speed[0], before[1] + dive.speed[1] });

    const off = Frame.plane(frame.feet, anchor.ground);
    const far = Frame.long(off);
    const reach = Drive.reach[gain];
    const tight = far > reach;
    if (tight or far < Drive.nearest) {
        const out: [2]f32 = if (far < 0.01) dive.way else .{ off[0] / far, off[1] / far };
        const to: f32 = if (tight) reach else Drive.nearest;
        const down = dive.speed[1] * Frame.deep;
        const outwards = dive.speed[0] * out[0] + down * out[1];
        if (tight and outwards > 0.6 and !dive.taut) strains(anchor, scene, frame);
        var round = down * out[0] - dive.speed[0] * out[1];
        const wanted = stick[1] * out[0] - stick[0] * out[1];
        round += if (@abs(wanted) > 0.12)
            (std.math.copysign(pace * @min(1, 0.45 + @abs(wanted)), wanted) - round) * turn
        else
            -round * per_frame_ease;
        dive.speed = .{ -out[1] * round, out[0] * round * Frame.flat };
        goes(anchor, scene, .{
            frame.feet[0] + out[0] * to,
            frame.feet[1] + out[1] * to * Frame.flat,
        });
        // a wall between it and the way round: it stays where it was
        const still_far = Frame.long(Frame.plane(frame.feet, anchor.ground));
        if (tight and still_far > reach + 0.01 and still_far > far) anchor.ground = before;
    }
    dive.taut = tight;
}

fn goes(anchor: *Anchor, scene: Scene, to: [2]f32) void {
    const dive = &anchor.dive.?;
    const off = [2]f32{ to[0] - anchor.ground[0], to[1] - anchor.ground[1] };
    const slid = digs(scene, anchor.ground, off);
    anchor.ground = slid.at;
    inline for (0..2) |axis| if (slid.blocked[axis]) {
        dive.speed[axis] = 0;
    };
}

fn strains(anchor: *Anchor, scene: Scene, frame: Frame) void {
    anchor.dive.?.strain += 0.5;
    anchor.hums(5);
    AnchorDin.strains(anchor, scene);
    impacts.shakes(scene, 3);
    anchor.leaves(scene, 0, .{
        .kind = .dirt,
        .at = frame.field(6, 0),
        .up = 1,
        .look = frame.dir.ahead(),
        .count = 5,
        .power = 1.6,
    });
}

// links, a jolt, two throws of water, three sods: the ground is another one from here on
fn deeper(anchor: *Anchor, scene: Scene, stage: u2) void {
    const dive = &anchor.dive.?;
    dive.stage = stage;
    dive.staged_at = scene.tick;
    anchor.lit = stage;
    anchor.lit_at = scene.tick;
    anchor.hums(4);
    impacts.shakes(scene, 2 + @as(u8, stage));
    const at = anchor.ground;
    anchor.leaves(scene, 0, .{ .kind = .links, .at = anchor.fist_at, .up = anchor.fist_up });
    anchor.leaves(scene, 0, .{
        .kind = .splash,
        .at = .{ at[0], at[1] + 1 },
        .stage = stage,
        .size = if (stage == 2) 0.62 else 0.9,
        .count = 6,
    });
    if (stage == 3) anchor.leaves(scene, 0, .{
        .kind = .splash,
        .at = .{ at[0], at[1] + 1 },
        .stage = 2,
        .size = 0.6,
        .count = 5,
    });
    const around = [3][2]f32{ .{ -13, 3 }, .{ 13, 3.6 }, .{ 2.6, -6.6 } };
    for (around) |off| anchor.leaves(scene, 0, .{
        .kind = .slab,
        .at = .{ at[0] + off[0], at[1] + off[1] },
        .look = .{ if (off[0] > 0) 1 else -1, 0 },
        .stage = stage,
        .size = (5 + @as(f32, @floatFromInt(stage))) / 8,
        .life = 16,
    });
    anchor.track.lay(scene.tick, .{
        .kind = .pool,
        .from = at,
        .to = .{ at[0], at[1] + 0.5 },
        .wide = if (stage == 2) 9 else 15,
        .stage = stage,
        .life = 20,
    });
}

// over a new stage, over a jerk, and as it gathers itself to spring
fn swells(anchor: *const Anchor, tick: u32) f32 {
    const dive = &anchor.dive.?;
    if (anchor.phase == .spring) return 0.16 * @as(f32, @floatFromInt(@min(4, anchor.age / 2 + 1)));
    var out: f32 = 0;
    if (dive.stage > 1) out = 0.5 * left(tick -| dive.staged_at, 16);
    if (dive.jerked_at) |at| out = @max(out, 0.3 * left(tick -| at, 14));
    return out;
}

fn left(gone: u32, of: f32) f32 {
    return 1 - ease.out(.cubic, @min(1, @as(f32, @floatFromInt(gone)) / of));
}

// what stands on a post, a tripod or its own spring; a boss would be one of them
fn tippable(mobs: *const Mobs, i: usize) bool {
    const kind = mobs.row(i);
    return kind.beam == null and kind.decoy == null and !kind.winding;
}

const free_states: std.EnumSet(entity_mob.State) = .initMany(&.{
    .patrol, .alert, .chase, .windup, .lunge, .recover,
});

// tipped back it does nothing of its own; false: it is about something nothing stops
fn stays_tipped(scene: Scene, i: usize) bool {
    if (foe.takes(scene, i)) return true;
    if (!free_states.contains(scene.mobs.state[i])) return false;
    // no grab takes a banger: held off its feet it is as after a blow of its own
    scene.mobs.state[i] = .recover;
    scene.mobs.timer[i] = 3;
    scene.mobs.aim[i] = .{ 0, 0 };
    return true;
}

// the first big one it comes under stops it, those that stand fast are like a wall to it
fn meets_big(anchor: *Anchor, scene: Scene) void {
    const dive = &anchor.dive.?;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i) or foe.light(scene.mobs, i)) continue;
        const feet = fixed.px_float(scene.mobs.feet(i));
        const off = Frame.plane(feet, anchor.ground);
        const near = big_px + Zone.stout(scene.mobs, i);
        if (@abs(off[0]) >= near or @abs(off[1]) >= near) continue;
        const far = Frame.long(off);
        if (far >= near) continue;
        if (!tippable(scene.mobs, i)) {
            const out: [2]f32 = if (far < 0.01) .{ -dive.way[0], -dive.way[1] } else .{
                off[0] / far,
                off[1] / far,
            };
            const into = dive.speed[0] * out[0] + dive.speed[1] * Frame.deep * out[1];
            if (into < 0) {
                dive.speed[0] -= into * out[0];
                dive.speed[1] -= into * out[1] * Frame.flat;
            }
            const speed = dive.speed;
            goes(anchor, scene, .{
                feet[0] + out[0] * near,
                feet[1] + out[1] * near * Frame.flat,
            });
            dive.speed = speed;
            continue;
        }
        if (dive.tipped or !stays_tipped(scene, i)) continue;
        dive.tipped = true;
        dive.tips = @intCast(i);
        dive.tipping = 0;
        dive.speed = .{ 0, 0 };
        anchor.leaves(scene, 0, .{
            .kind = .hole,
            .at = feet,
            .stage = dive.stage,
            .size = 0.65,
            .count = 4,
        });
        impacts.shakes(scene, 5);
        AnchorDin.knocks(anchor, scene);
        return;
    }
}

fn tips(anchor: *Anchor, scene: Scene, frame: Frame, big: u8) void {
    const dive = &anchor.dive.?;
    dive.speed = .{ 0, 0 };
    dive.tipping += 1;
    const feet = fixed.px_float(scene.mobs.feet(big));
    const off = Frame.long(Frame.plane(anchor.ground, feet));
    const over_it = off < 2 * (big_px + Zone.stout(scene.mobs, big));
    const held = scene.mobs.alive(big) and over_it and dive.tipping <= Drive.holds_big and
        stays_tipped(scene, big);
    if (!held) {
        dive.tips = null;
        return;
    }
    const to = leads.mixed(anchor.ground, feet, per_frame_ease);
    const reach = Drive.reach[scene.player.gain];
    if (Frame.long(Frame.plane(frame.feet, to)) < reach) goes(anchor, scene, to);
}

/// 0 at the hump's rim, 1 over its middle
pub fn over(anchor: *const Anchor, mobs: *const Mobs, i: usize, gain: usize) f32 {
    const off = Frame.plane(anchor.ground, fixed.px_float(mobs.feet(i)));
    const wide = Drive.rides(gain);
    return @max(0, 1 - (off[0] * off[0] + off[1] * off[1]) / (wide * wide));
}

// a small one rides on it a part of its way, off it again it stumbles
fn lifts(anchor: *Anchor, scene: Scene, moved: [2]f32) void {
    const dive = &anchor.dive.?;
    var riders: Mobs.Set = .empty;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !foe.light(scene.mobs, i)) continue;
        if (foe.slips(scene.mobs, i)) continue;
        if (over(anchor, scene.mobs, i, scene.player.gain) <= 0) continue;
        if (anchor.tosses.height(i, scene.tick) > rides_up) continue;
        if (!foe.takes(scene, i)) continue;
        riders.set(i);
        scene.mobs.aim[i] = fixed.from_floats(.{ moved[0] * carries, moved[1] * carries });
    }
    let_off(scene, dive.riders.differenceWith(riders));
    dive.riders = riders;
}

pub fn let_off(scene: Scene, riders: Mobs.Set) void {
    var gone = riders.iterator(.{});
    while (gone.next()) |i| {
        if (scene.mobs.alive(i)) scene.mobs.grab(i, scene.player.feet_middle(), stumbles);
    }
}

fn slabs(anchor: *Anchor, scene: Scene) void {
    const dive = &anchor.dive.?;
    if (dive.swum - dive.slab_at <= slab_every[dive.stage - 1]) return;
    dive.slab_at = dive.swum;
    const side: f32 = if (@mod(@floor(dive.swum), 2) == 1) 1 else -1;
    const way = dive.way;
    const back = way[0] * 10 + way[1] * side * 9;
    const up = -way[1] * 10 + way[0] * side * 9;
    anchor.leaves(scene, 0, .{
        .kind = .slab,
        .at = .{ anchor.ground[0] - back, anchor.ground[1] + up * Frame.flat },
        .look = .{ if (way[0] != 0) -side else 1, 0 },
        .stage = dive.stage,
        .size = (4 + @as(f32, @floatFromInt(scene.player.gain))) / 8,
        .life = 13,
    });
}

// he turns to it by himself, leans by its pull, and jerks at it where it stands
fn stands(anchor: *Anchor, scene: Scene, frame: Frame, far: f32) void {
    const dive = &anchor.dive.?;
    const player = scene.player;
    const off = Frame.plane(frame.feet, anchor.ground);
    const long = @max(0.01, Frame.long(off));
    faces(anchor, player);

    // by the strip frame, as its strain was
    const out = 2 * (dive.speed[0] * off[0] + dive.speed[1] * Frame.deep * off[1]) / long;
    const weight = 0.45 * @min(1, long / Drive.reach[player.gain]);
    const pulls = weight + 0.15 * std.math.clamp(out, -1, 3);
    dive.strain = std.math.clamp(dive.strain + (pulls - dive.strain) * strain_ease, -1, 3);

    dive.still = if (dive.tips != null or far < stands_px) dive.still +| 1 else 0;
    const jerk = if (dive.still < jerks_after) null else (dive.still - jerks_after) % jerks_every;
    if (jerk == 0) jerks(anchor, scene);
    player.niche.anchor.steer = shows(dive, jerk);
    pulled(anchor, scene, jerk);
}

// the tick of his steering's strip
fn shows(dive: *const Dive, jerk: ?u16) u8 {
    if (jerk) |at| {
        if (at < Shows.jerk_ticks) return Shows.jerked + @as(u8, @intCast(at));
        const dug = at - Shows.jerk_ticks;
        if (dug < Shows.dug_ticks) return Shows.dug_in + @as(u8, @intCast(dug));
    }
    if (dive.still > 0) return Shows.stands;
    if (dive.taut) return Shows.taut;
    return Shows.runs + @as(u8, @intCast(dive.held % (2 * Shows.strides)));
}

/// he turns to where it is by himself; up and down give way to the side sooner than back
pub fn faces(anchor: *const Anchor, player: *Player) void {
    const frame: Frame = .of(player);
    const off = Frame.plane(frame.feet, anchor.ground);
    const leans: f32 = if (frame.upright()) 1.1 else 1.7;
    player.dir = if (@abs(off[1]) > @abs(off[0]) * leans)
        (if (off[1] > 0) SheetStrip.Dir.down else .up)
    else
        (if (off[0] > 0) SheetStrip.Dir.right else .left);
}

fn jerks(anchor: *Anchor, scene: Scene) void {
    anchor.dive.?.jerked_at = scene.tick;
    anchor.hums(5);
    anchor.din.jerks_at(anchor, scene);
    impacts.shakes(scene, 2);
    anchor.leaves(scene, 0, .{
        .kind = .dirt,
        .at = anchor.ground,
        .up = 5,
        .stage = anchor.dive.?.stage,
        .count = 6,
        .power = 1.7,
    });
    const player = scene.player;
    const look = player.dir.ahead();
    const feet = Frame.of(player);
    // he is dragged a step, then his heels go in
    anchor.leaves(scene, 6, .{
        .kind = .dirt,
        .at = feet.field(8, 0),
        .up = 1,
        .look = look,
        .count = 5,
        .power = 1.6,
    });
}

// from the side a jerk takes him a step with it, then he goes back but for a px
fn pulled(anchor: *Anchor, scene: Scene, jerk: ?u16) void {
    const player = scene.player;
    const rests = std.math.clamp(anchor.pull, -1, 1);
    const tugs = jerk orelse Shows.jerk_ticks < Shows.jerk_ticks;
    const to = if (!tugs) rests else switch (player.dir) {
        .left => -tug_px,
        .right => tug_px,
        .up, .down => rests,
    };
    if (to == anchor.pull) return;
    const before = player.pos[0];
    player.move_by(.{ fixed.from_float((to - anchor.pull) * per_frame_ease), 0 }, scene.solid);
    anchor.pull += fixed.float_of(player.pos[0] - before);
}

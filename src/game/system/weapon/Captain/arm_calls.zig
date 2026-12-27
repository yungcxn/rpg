//! the arms of the deep at work: each comes up, slams, lifts, holds up or ties, then it sinks

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const world_grid = @import("../../../world/grid.zig");
const fight_form_pirate_captain = @import("../../../fight/form/pirate/captain.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const foe = @import("../foe.zig");
const Zone = @import("../Gun/Zone.zig");
const Gun = @import("../Gun.zig");
const Captain = @import("../Captain.zig");
const Arms = @import("Arms.zig");
const foe_strikes = @import("foe_strikes.zig");

const harm = fight_form_pirate_captain.harm;
const Arm = Arms.Arm;

const frame_ticks = 2;
/// px to each side of a slam
const slam_side = 12;
/// a tied one breaks free of so many blows, after so many ticks
const tied_blows = 3;
const tied_ticks = 120;
/// px beside a foe an arm comes up, by whom it is for
const beside = 15;
const beside_small = 14;
const beside_big = 20;
/// it closes on nobody who has gone so far from where it came up
const reaches = 30;
/// strip frames from its fall to its blow
const falls = 3;

/// an arm is for land alone: over water or in a wall none comes
pub fn land(scene: Scene, at: [2]f32) bool {
    const x: i32 = @intFromFloat(at[0]);
    const y: i32 = @intFromFloat(at[1]);
    if (scene.wetness.is_over_water(.{ x, y })) return false;
    return world_grid.Tiles.first_solid_in(scene.solid, .{ x - 4, y - 3, 8, 6 }) == null;
}

const Call = struct {
    deed: Arms.Deed,
    by: Arms.By,
    at: [2]f32,
    look: [2]f32,
    size: f64 = 1,
    /// strip frame it is drawn back on, falls or closes round one on
    rears: u8 = 0,
    does: u8,
    lies: u8 = 5,
    mob: ?u8 = null,
};

fn rises(captain: *Captain, scene: Scene, call: Call) ?*Arm {
    if (!land(scene, call.at)) return null;
    const arm = captain.arms.room() orelse return null;
    const level = scene.player.gain + 1;
    // it comes as it is, field by field: it is over what a move carries in place
    arm.live = true;
    arm.deed = call.deed;
    arm.by = call.by;
    arm.level = level;
    arm.tick = scene.tick;
    arm.rears = call.rears;
    arm.does = call.does;
    arm.lies = call.lies;
    arm.mob = call.mob;
    arm.closed = null;
    arm.freed = null;
    arm.lift = 0;
    arm.blows = 0;
    arm.hangs = call.at;
    arm.feet = if (call.mob) |mob| fixed.px_float(scene.mobs.feet(mob)) else call.at;
    arm.kraken = .init(
        .{ call.at[0], call.at[1] },
        .{ call.look[0], call.look[1] },
        level,
        call.size,
        captain.arms.count,
    );
    captain.arms.count +%= 1;
    const share: f32 = @floatFromInt(level);
    captain.leaves(scene, 0, .{
        .kind = .splash,
        .at = call.at,
        .size = 0.8 + 0.15 * share,
        .count = 7,
    });
    captain.leaves(scene, 0, .{ .kind = .thud, .at = call.at, .size = 0.8 });
    slabs(captain, scene, call.at, .{ 9, 5 }, 7, 0, 2);
    foe_strikes.shakes(scene, 6);
    captain.din.rises(scene, arm);
    return arm;
}

const Off = struct { x: f32, y: f32 };
const ringed = [4]Off{ .{ .x = -1, .y = 0 }, .{ .x = -0.5, .y = 1 }, .{ .x = 0.5, .y = 1 }, .{
    .x = 1,
    .y = 0,
} };

// four sods on edge round it, each `wait` ticks after the last
fn slabs(
    captain: *Captain,
    scene: Scene,
    at: [2]f32,
    half: [2]f32,
    high: f32,
    life: u8,
    wait: u32,
) void {
    var waits: u32 = 0;
    for (ringed) |off| {
        captain.leaves(scene, waits, .{
            .kind = .slab,
            .at = .{ at[0] + off.x * half[0], at[1] + off.y * half[1] },
            .look = .{ if (off.x < 0) -1 else 1, 0 },
            .size = high,
            .life = life,
        });
        waits += wait;
    }
}

/// px ahead on the field: up and down the screen a way is .8 as long
pub fn far(scene: Scene, px: f32) f32 {
    return switch (scene.player.dir) {
        .left, .right => px,
        .up, .down => px * 0.8,
    };
}

/// so far ahead of his feet and across
pub fn ahead(scene: Scene, px: f32, across: f32) [2]f32 {
    const feet = fixed.px_float(scene.player.feet_middle());
    const look = scene.player.dir.ahead();
    const on = far(scene, px);
    return switch (scene.player.dir) {
        .left, .right => .{ feet[0] + look[0] * on, feet[1] + across },
        .up, .down => .{ feet[0] + across, feet[1] + look[1] * on },
    };
}

/// the second light: one beside his swing, over with it, flat along the grass
pub fn lashes(captain: *Captain, scene: Scene) void {
    const px = [_]f32{ 42, 48, 58 };
    _ = rises(captain, scene, .{
        .deed = .slams,
        .by = .swing,
        .at = ahead(scene, px[scene.player.gain], 4),
        .look = scene.player.dir.ahead(),
        .size = 1.08,
        .does = 6,
        .lies = 4,
    });
}

/// the spyglass let go: one beyond the spot, at the third level one before it, toward each other
pub fn claps(captain: *Captain, scene: Scene, spot: [2]f32) void {
    const look = scene.player.dir.ahead();
    const sides = [2]struct { off: f32, across: f32, way: f32 }{
        .{ .off = 20, .across = 4, .way = -1 },
        .{ .off = -26, .across = -4, .way = 1 },
    };
    for (sides[0..scene.player.gain]) |one| {
        const off = far(scene, one.off);
        const upright = look[0] == 0;
        _ = rises(captain, scene, .{
            .deed = .slams,
            .by = .glass,
            .at = .{
                spot[0] + look[0] * off + if (upright) one.across else 0,
                spot[1] + look[1] * off + if (upright) 0 else one.across,
            },
            .look = .{ look[0] * one.way, look[1] * one.way },
            .size = 0.8,
            .does = 13,
        });
    }
}

const Found = struct { mobs: [2]u8 = undefined, count: usize = 0 };

/// the third light: they take the nearest ahead; true: a comet falls into their hands
pub fn grabs(captain: *Captain, scene: Scene) bool {
    const mobs = scene.mobs;
    const gain = scene.player.gain;
    const most: usize = if (gain == 0) 1 else 2;
    const him = fixed.px_float(scene.player.feet_middle());
    const look = scene.player.dir.ahead();
    var got: Found = .{};
    var nearest: [2]f32 = @splat(std.math.inf(f32));
    for (0..mobs.n) |i| {
        const at = fixed.px_float(mobs.feet(i));
        const place = Zone.along(look, .{ at[0] - him[0], at[1] - him[1] });
        if (place[0] <= far(scene, 24) or place[0] >= far(scene, 125)) continue;
        if (@abs(place[1]) >= 14 or !free(captain, scene, i)) continue;
        const first = place[0] < nearest[0];
        if (!first and place[0] >= nearest[1]) continue;
        const slot: usize = if (first) 0 else 1;
        if (first) {
            nearest[1] = nearest[0];
            got.mobs[1] = got.mobs[0];
        }
        nearest[slot] = place[0];
        got.mobs[slot] = @intCast(i);
        got.count = @min(2, got.count + 1);
    }
    got.count = @min(got.count, most);
    const big_first = got.count > 0 and !foe.light(mobs, got.mobs[0]);
    const comet = gain == 2 and !big_first;
    for (0..most) |nth| {
        if (nth < got.count) {
            takes(captain, scene, got.mobs[nth], if (comet) .holds_up else .lifts);
            continue;
        }
        _ = rises(captain, scene, .{
            .deed = .slams,
            .by = .butt,
            .at = ahead(scene, 62 + 32 * @as(f32, @floatFromInt(nth)), 3),
            .look = look,
            .rears = if (comet) 0 else 3,
            // under a comet it comes down with it
            .does = if (comet) 19 else 8,
        });
    }
    return comet;
}

fn takes(captain: *Captain, scene: Scene, mob: u8, deed: Arms.Deed) void {
    const small = foe.light(scene.mobs, mob);
    const at = fixed.px_float(scene.mobs.feet(mob));
    const side: f32 = if (captain.to_left) -1 else 1;
    const grips: u8 = if (deed == .lifts) 8 else 3;
    _ = rises(captain, scene, .{
        .deed = if (small) deed else .ties,
        .by = .butt,
        .at = .{ at[0] - beside * side, at[1] + 3 },
        .look = .{ side, 0 },
        .rears = if (small) 3 else 0,
        .does = if (small) grips else 4,
        .mob = mob,
    });
}

/// blue lit: two come up in the patch before the last salvo, the big ones first
pub fn holds_for(captain: *Captain, scene: Scene, spot: [2]f32, radius: f32) void {
    const mobs = scene.mobs;
    var left: usize = 2;
    for ([_]bool{ true, false }) |big| for (0..mobs.n) |i| {
        if (left == 0) return;
        if (foe.light(mobs, i) == big or !free(captain, scene, i)) continue;
        const at = fixed.px_float(mobs.feet(i));
        if (@abs(at[0] - spot[0]) >= radius + 14) continue;
        if (@abs(at[1] - spot[1]) >= radius * 0.5 + 8) continue;
        left -= 1;
        const off: f32 = if (big) beside_big else beside_small;
        const side: f32 = if (captain.to_left) -1 else 1;
        _ = rises(captain, scene, .{
            .deed = if (big) .ties else .holds_up,
            .by = .ship,
            .at = .{ at[0] - off * side, at[1] + 2 },
            .look = .{ side, 0 },
            .does = 2,
            .mob = @intCast(i),
        });
    };
}

// nobody holds it, a hand can take it
fn free(captain: *Captain, scene: Scene, i: usize) bool {
    const mobs = scene.mobs;
    if (!mobs.alive(i) or mobs.asleep(i) or captain.arms.of(@intCast(i)) != null) return false;
    return !slips(mobs, i);
}

// no arm gets hold of it: a small one no hand takes, a big one in the air
fn slips(mobs: *const Mobs, i: usize) bool {
    return if (foe.light(mobs, i)) foe.slips(mobs, i) else mobs.aloft(i);
}

/// one more blow on a tied one: it may be free of it now
pub fn takes_blow(arm: *Arm, tick: u32) void {
    if (arm.deed != .ties) return;
    arm.blows += 1;
    if (arm.blows >= tied_blows) lets_go(arm, tick);
}

/// whom it holds is free, it goes back into the ground
pub fn lets_go(arm: *Arm, tick: u32) void {
    if (arm.mob != null and arm.closed != null) arm.freed = tick;
    // bands are a tied one's alone
    if (arm.deed != .ties) arm.closed = null;
    arm.mob = null;
    arm.deed = .sinks;
    arm.kraken.sink();
}

/// all of them, or those called `by`
pub fn all_let_go(captain: *Captain, tick: u32, by: ?Arms.By) void {
    for (&captain.arms.list) |*arm| {
        if (!arm.live or arm.deed == .sinks) continue;
        if (by == null or arm.by == by.?) lets_go(arm, tick);
    }
}

pub fn step(captain: *Captain, context: Context) void {
    const scene = context.scene;
    for (&captain.arms.list) |*arm| {
        if (!arm.live) continue;
        const passed = scene.tick - arm.tick;
        if (passed % frame_ticks == 0) {
            works(captain, context, arm, passed / frame_ticks);
            arm.kraken.step();
            drips(captain, scene, arm, passed / frame_ticks);
        }
        if (arm.deed == .sinks) {
            if (arm.kraken.over() and arm.bands(scene.tick, 0) == null) arm.live = false;
            continue;
        }
        keeps(scene, arm);
    }
}

// a drop off it every fourth strip frame while it is out: from its end and its middle in turn
fn drips(captain: *Captain, scene: Scene, arm: *const Arm, frame: u32) void {
    if (frame % 4 != 0 or arm.kraken.out <= 0.6) return;
    const from = if (frame % 8 == 0) arm.kraken.tip() else arm.kraken.middle();
    if (from.up <= 0) return;
    captain.leaves(scene, 0, .{
        .kind = .water,
        .at = .{ @floatCast(from.at[0]), @floatCast(from.at[1]) },
        .up = @floatCast(from.up),
        .count = 1,
    });
}

// a strip frame of its deed: each pose is taken on its frame
fn works(captain: *Captain, context: Context, arm: *Arm, frame: u32) void {
    const scene = context.scene;
    const kraken = &arm.kraken;
    const does = arm.does;
    if (frame == arm.rears and frame < does) {
        kraken.take(if (arm.by == .swing) .swing else .rear, 0.16);
    }
    switch (arm.deed) {
        .slams => {
            const lands = does + falls;
            if (frame == does) kraken.take(.down, 0.42);
            if (frame == lands) slams(captain, context, arm);
            if (frame == lands + arm.lies) kraken.take(null, 0.1);
            if (frame == lands + arm.lies + 8) lets_go(arm, scene.tick);
        },
        .lifts => {
            const closes = does + 4;
            const down = closes + 10;
            if (frame == does) kraken.take(.grab, 0.3);
            if (frame == closes and !closes_round(captain, scene, arm)) return;
            if (frame == closes) kraken.take(.high, 0.15);
            if (frame == down) kraken.take(.down, 0.4);
            if (frame == down + falls) beats(captain, context, arm);
            if (frame == down + falls + 6) kraken.take(null, 0.12);
            if (frame == down + falls + 12) lets_go(arm, scene.tick);
        },
        .holds_up => {
            if (frame == does) kraken.take(.grab, 0.3);
            if (frame != does + 5) return;
            if (closes_round(captain, scene, arm)) kraken.take(.high, 0.15);
        },
        .ties => {
            if (frame == does) kraken.take(.legs, 0.3);
            if (frame == does + 4) _ = closes_round(captain, scene, arm);
        },
        .sinks => {},
    }
}

// false: it is out of its reach or gone, the arm sinks
fn closes_round(captain: *Captain, scene: Scene, arm: *Arm) bool {
    const mobs = scene.mobs;
    const mob = arm.mob orelse return false;
    const at = fixed.px_float(mobs.feet(mob));
    const x = at[0] - @as(f32, @floatCast(arm.kraken.at[0]));
    const y = at[1] - @as(f32, @floatCast(arm.kraken.at[1]));
    const there = mobs.alive(mob) and x * x + y * y <= reaches * reaches;
    const small = arm.deed != .ties;
    if (!there or slips(mobs, mob) or (small and !foe.takes(scene, mob))) {
        lets_go(arm, scene.tick);
        return false;
    }
    arm.closed = scene.tick;
    arm.kept = mobs.pos[mob];
    arm.faces = mobs.face[mob];
    captain.tosses.forget(mob);
    // those of the ship are lit by the blue they have used up
    if (arm.by != .ship) captain.strikes_power(scene, .arm);
    captain.leaves(scene, 0, .{ .kind = .splash, .at = at, .size = 0.5, .count = 5 });
    foe_strikes.stops(scene, 4);
    foe_strikes.shakes(scene, 6);
    captain.din.closes(scene, arm);
    return true;
}

// every tick: whom it holds hangs in it or stands where it was tied; a dead one is let go of
fn keeps(scene: Scene, arm: *Arm) void {
    const mobs = scene.mobs;
    const mob = arm.mob orelse return;
    if (mob >= mobs.n or !mobs.alive(mob)) return lets_go(arm, scene.tick);
    const closed = arm.closed orelse {
        arm.feet = fixed.px_float(mobs.feet(mob));
        return;
    };
    if (arm.deed == .ties) {
        if (mobs.aloft(mob) or scene.tick - closed >= tied_ticks) return lets_go(arm, scene.tick);
        mobs.pos[mob] = arm.kept;
        ties_way(scene, arm, mob);
        arm.feet = fixed.px_float(mobs.feet(mob));
        return;
    }
    const middle = arm.kraken.middle();
    arm.hangs = .{ @floatCast(middle.at[0]), @floatCast(middle.at[1]) };
    // it is held a little under its middle
    const held_at = 0.75 * fixed.to_float(mobs.feet(mob) - mobs.middle(mob))[1];
    arm.lift = @max(0, @as(f32, @floatCast(middle.up)) - held_at);
    const feet = fixed.from_floats(arm.hangs);
    foe.hold(scene, mob, feet + mobs.middle(mob) - mobs.feet(mob), 6 * fixed.one);
    if (!foe.gripped(mobs, mob)) lets_go(arm, scene.tick);
}

// it looks the way it was tied and strikes only there: who stands behind it is safe
fn ties_way(scene: Scene, arm: *const Arm, mob: u8) void {
    const mobs = scene.mobs;
    mobs.face[mob] = arm.faces;
    const winds = mobs.state[mob] == .windup;
    if (!winds and mobs.state[mob] != .lunge) return;
    const off = scene.player.feet_middle() - mobs.feet(mob);
    if (winds and fixed.dot(off, arm.faces) <= 0) {
        foe.wind(scene, mob, 2);
        return;
    }
    mobs.aim[mob] = fixed.scale(fixed.unit(arm.faces), fixed.len(mobs.aim[mob]));
}

/// the foes have gone their ways: who fell meanwhile is let go of, a tied one stands where it
/// stood and looks as it looked
pub fn holds_still(captain: *Captain, scene: Scene) void {
    for (&captain.arms.list) |*arm| {
        if (!arm.live) continue;
        const mob = arm.mob orelse continue;
        if (mob >= scene.mobs.n or !scene.mobs.alive(mob)) {
            lets_go(arm, scene.tick);
            continue;
        }
        if (arm.deed != .ties or arm.closed == null) continue;
        scene.mobs.pos[mob] = arm.kept;
        scene.mobs.face[mob] = arm.faces;
    }
}

// all its length at once
fn slams(captain: *Captain, context: Context, arm: *Arm) void {
    const scene = context.scene;
    const gain = arm.level - 1;
    const look = [2]f32{ @floatCast(arm.kraken.look[0]), @floatCast(arm.kraken.look[1]) };
    const at = [2]f32{ @floatCast(arm.kraken.at[0]), @floatCast(arm.kraken.at[1]) };
    const long = lies_px(arm);
    var met: Mobs.Set = .empty;
    var struck: Gun.Struck = .{};
    const zone: Zone = .lane(look, 0, long, slam_side);
    for (0..scene.mobs.n) |i| if (foe_strikes.meets(scene, i, at, zone)) {
        captain.pressed.press(@intCast(i), scene.tick);
    };
    _ = foe_strikes.strikes(captain, context, at, zone, &met, &struck, .{
        .harm = if (arm.by == .glass) harm.glass_arm[gain] else harm.arm[gain],
        .way = look,
        .px = 17,
        .big_px = 4.5,
        .ticks = 14,
        .lies = 46,
    });
    captain.strikes_power(scene, .arm);
    for (0..5) |nth| {
        const on = long * (0.22 + 0.17 * @as(f32, @floatFromInt(nth)));
        const spot = [2]f32{ at[0] + look[0] * on, at[1] + look[1] * on };
        captain.leaves(scene, 0, .{
            .kind = .slab,
            .at = spot,
            .look = .{ if (nth % 2 == 0) -1 else 1, 0 },
            .size = 6,
            .life = 22,
        });
        captain.leaves(scene, 0, .{ .kind = .water, .at = spot, .count = 4 });
        if (nth % 2 == 1) captain.leaves(scene, 0, .{ .kind = .thud, .at = spot, .size = 0.55 });
    }
    const end = long * 0.75;
    captain.leaves(scene, 0, .{
        .kind = .splash,
        .at = .{ at[0] + look[0] * end, at[1] + look[1] * end },
        .size = 0.75,
        .count = 5,
    });
    foe_strikes.stops(scene, 4);
    foe_strikes.shakes(scene, 2 * (4 + @as(u8, arm.level)));
    captain.din.slams(scene, arm.by, arm.level, at[0]);
}

/// px of the field it lies along: up and down the screen it is drawn shorter (Kraken.Laid)
fn lies_px(arm: *const Arm) f32 {
    const look = arm.kraken.look;
    if (look[1] == 0) return @floatCast(arm.kraken.length);
    return @floatCast(arm.kraken.length * @as(f64, if (look[1] < 0) 0.85 else 0.6));
}

fn beats(captain: *Captain, context: Context, arm: *Arm) void {
    const scene = context.scene;
    const mob = arm.mob orelse return;
    const at = fixed.px_float(scene.mobs.feet(mob));
    // out of the hand first: it lies there, no hold of it is left
    lets_drop(arm, scene.tick);
    foe_strikes.hits(captain, context, mob, at, .{
        .harm = harm.beaten[arm.level - 1],
        .poise = 3,
        .px = 0,
        .big_px = 0,
        .lies = 28,
    });
    captain.leaves(scene, 0, .{ .kind = .crater, .at = at, .size = 0.7, .count = 5 });
    captain.leaves(scene, 0, .{ .kind = .splash, .at = at, .size = 1, .count = 7 });
    foe_strikes.stops(scene, 4);
    foe_strikes.shakes(scene, 12);
    captain.din.slams(scene, arm.by, arm.level, at[0]);
}

fn lets_drop(arm: *Arm, tick: u32) void {
    arm.freed = tick;
    arm.mob = null;
    arm.lift = 0;
}

/// whom the arms called `by` hold up or tie, each once: they are out of it now
pub fn gives_up(captain: *Captain, scene: Scene, by: Arms.By, into: *Mobs.Set) void {
    for (&captain.arms.list) |*arm| {
        if (!arm.live or arm.by != by or arm.deed == .sinks) continue;
        if (by == .butt and arm.deed != .holds_up) continue;
        if (arm.mob) |mob| if (arm.closed != null) into.set(mob);
        arm.kraken.take(.down, if (by == .butt) 0.4 else 0.3);
        const pose = arm.kraken.pose;
        lets_go(arm, scene.tick);
        arm.kraken.pose = pose;
    }
}

//! his ship called, steered and let go: the patch, the salvos on their ticks, the shot of the tap

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const fight_form_pirate_captain = @import("../../../fight/form/pirate/captain.zig");
const broadside = @import("../../../art/form/pirate/captain/broadside.zig");
const canvas = @import("../../../art/form/pirate/captain/canvas.zig");
const coals = @import("../../../art/form/pirate/captain/coals.zig");
const Patch = @import("../../../art/form/pirate/captain/Patch.zig");
const Ship = @import("../../../art/form/pirate/captain/Ship.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Gun = @import("../Gun.zig");
const InHands = @import("../Gun/InHands.zig");
const Zone = @import("../Gun/Zone.zig");
const Captain = @import("../Captain.zig");
const arm_calls = @import("arm_calls.zig");
const ship_din = @import("ship_din.zig");
const foe_strikes = @import("foe_strikes.zig");

const Held = fight_form_pirate_captain.Held;
const harm = fight_form_pirate_captain.harm;
const levels = fight_form_pirate_captain.levels;

const frame_ticks = 2;
/// ticks a ball flies from the gun's mouth
const flies = broadside.flies * frame_ticks;
/// ticks from the bow's call to its shot
const nosing = 32;
const tap_px = 70;
const tap_wide = [levels]f32{ 14, 17, 20 };
const ball_deep = 11;
/// px her bow lies past where the tap's shot falls
const past_bow = 22;
/// px she hangs higher as he looks up the field
const higher = 30;
/// strip frames the patch still shows after it went out: its last glow, its last flame
const cools = 17;
/// a gun has a share of the patch's width
const shared = 0.78;

/// where the patch may lie from his feet: least and most, and where it is lit
const Reach = struct { low: [2]f32, high: [2]f32, lit: [2]f32 };

fn reach(scene: Scene, radius: f32) Reach {
    const half = 0.5 * @as(f32, @floatFromInt(Ship.lengths[scene.player.gain]));
    const farthest = 170 - radius;
    return switch (scene.player.dir) {
        .right => .{ .low = .{ 40, -16 }, .high = .{ farthest, 12 }, .lit = .{ 66, 0 } },
        .left => .{ .low = .{ -farthest, -16 }, .high = .{ -40, 12 }, .lit = .{ -66, 0 } },
        .down => .{ .low = .{ -half, 28 }, .high = .{ half, 70 }, .lit = .{ 0, 44 } },
        .up => .{ .low = .{ -half, -50 }, .high = .{ half, -26 }, .lit = .{ 0, -40 } },
    };
}

fn off_him(scene: Scene, off: [2]f32) [2]f32 {
    const feet = fixed.px_float(scene.player.feet_middle());
    return .{ feet[0] + off[0], feet[1] + off[1] };
}

/// the heavy goes on held: all of her comes, the grass is lit
pub fn calls(captain: *Captain, scene: Scene) void {
    const gain = scene.player.gain;
    const long: f64 = @floatFromInt(Ship.lengths[gain]);
    const ahead: f64 = switch (scene.player.dir) {
        .left, .right => Ship.stern_ahead[gain],
        // his ship's middle is over him
        .up, .down => -long / 2,
    };
    berths(captain, scene, ahead);
    captain.ship.come();
    captain.stage = 0;
    captain.fires.goals[ship_power] = 0.8;
    captain.fires.leap(.ship, 1.2);
    lights(captain, scene, off_him(scene, reach(scene, Patch.radii[0]).lit), Patch.radii[0]);
    ship_din.calls(captain, scene);
}

/// the heavy tapped: her bow alone, one shot
pub fn noses(captain: *Captain, scene: Scene) void {
    const gain = scene.player.gain;
    const long: f64 = @floatFromInt(Ship.lengths[gain]);
    const off: [2]f32 = switch (scene.player.dir) {
        .right => .{ tap_px, 0 },
        .left => .{ -tap_px, 0 },
        .down => .{ 0, tap_px * 0.8 },
        .up => .{ 0, -50 },
    };
    const ahead: f64 = if (off[0] == 0) 0 else tap_px;
    berths(captain, scene, ahead + past_bow - long);
    captain.ship.nose();
    captain.fires.leap(.ship, 1.3);
    captain.tapped = .{ .at = off_him(scene, off), .fires_at = scene.tick + nosing };
    lights(captain, scene, captain.tapped.?.at, 13);
}

const ship_power = 1;

// her place, stern so many px on the way her bow points; she who still closes comes out of the
// same cloud
fn berths(captain: *Captain, scene: Scene, ahead: f64) void {
    const ship = &captain.ship;
    const left = captain.to_left;
    const feet = fixed.px_float(scene.player.feet_middle());
    const side: f64 = if (left) -1 else 1;
    const up: f64 = Ship.waterline + @as(f64, if (scene.player.dir == .up) higher else 0);
    const at = [2]f64{ feet[0] + side * ahead, feet[1] + InHands.soles_px - up };
    if (!captain.there) {
        ship.level = scene.player.gain + 1;
        ship.t = 0;
        ship.way = .gone;
        ship.since = 0;
        ship.look = .{};
        ship.from = .{};
        ship.drift = 0;
        ship.heel = 0;
        ship.heeling = 0;
        ship.luff = 0;
        ship.hold = 0;
        ship.puff_count = 0;
        ship.lights = .{};
        for (&ship.guns) |*gun| gun.* = .{};
        for (&ship.due) |*due| due.* = null;
    } else if (ship.left == left) ship.look.x -= side * (at[0] - ship.at[0]);
    ship.at = at;
    ship.left = left;
    captain.there = true;
}

fn lights(captain: *Captain, scene: Scene, at: [2]f32, wants: f64) void {
    const patch = &captain.patch;
    patch.at = .{ at[0], at[1] };
    patch.level = scene.player.gain + 1;
    patch.speed = .{ 0, 0 };
    patch.radius = 6;
    patch.wants = wants;
    patch.lit = true;
    patch.t = 0;
    canvas.clear(@TypeOf(patch.hot[0]), &patch.hot);
    for (&patch.embers) |*ember| ember.* = null;
    captain.lit = true;
    captain.cold = 0;
}

/// every tick he steers, `ticks` into it
pub fn steers(captain: *Captain, scene: Scene, ticks: u32) void {
    const gain = scene.player.gain;
    ship_din.steers(captain, scene, ticks);
    for (Held.readies[0 .. gain + 1], 0..) |at, nth| if (ticks == at) {
        captain.patch.wants = Patch.radii[nth];
        _ = captain.ship.run_out(1 + 2 * (nth + 1), 1);
    };
    for (Held.orders[0 .. gain + 1], 1..) |at, stage| if (ticks == at) {
        orders(captain, scene, @intCast(stage));
    };
    // 26 before the first gun, or once the salvo before it is in: whom that throws they miss
    const last = Held.orders[gain];
    const lit = scene.tick < captain.lit_until[arm_power];
    const due = ticks + Held.arms_before >= last + Held.fires and ticks < last;
    if (gain == 0 or !lit or !due or !captain.patch.lit) return;
    if (captain.salvo) |one| if (scene.tick <= one.lands_at) return;
    const at = [2]f32{ @floatCast(captain.patch.at[0]), @floatCast(captain.patch.at[1]) };
    arm_calls.holds_for(captain, scene, at, @floatCast(captain.patch.wants));
    captain.goes_out(.arm);
}

const arm_power = 2;

/// every second tick: the fire goes after the stick
pub fn glides(captain: *Captain, scene: Scene, stick: [2]f32) void {
    if (!captain.lit) return;
    const patch = &captain.patch;
    if (patch.lit and captain.steering) patch.steer(.{ stick[0], stick[1] });
    if (!patch.lit) {
        captain.cold += 1;
        if (captain.cold > cools) {
            captain.lit = false;
            return;
        }
    }
    if (patch.lit and captain.steering) {
        const about = reach(scene, @floatCast(patch.radius));
        const low = off_him(scene, about.low);
        const high = off_him(scene, about.high);
        patch.step(.{ low[0], low[1] }, .{ high[0], high[1] });
    } else {
        patch.speed = .{ 0, 0 };
        patch.step(patch.at, patch.at);
    }
}

fn orders(captain: *Captain, scene: Scene, stage: u2) void {
    const count = 1 + 2 * @as(u8, stage);
    const fires_at = scene.tick + Held.fires;
    const first = captain.ship.run_out(count, 1);
    captain.stage = stage;
    ship_din.orders(captain, scene, stage);
    captain.salvo = .{
        .stage = stage,
        .at = undefined,
        .radius = undefined,
        .half = undefined,
        .hot = scene.player.gain > 0 and scene.tick < captain.lit_until[0],
        .first = @intCast(first),
        .count = count,
        .fires_at = fires_at,
        .lands_at = fires_at + fired_after(stage, count - 1) + flies,
    };
    reads(captain);
}

// the salvo falls where the patch lies now
fn reads(captain: *Captain) void {
    const salvo = &captain.salvo.?;
    const radius: f32 = @floatCast(captain.patch.radius);
    salvo.at = .{ @floatCast(captain.patch.at[0]), @floatCast(captain.patch.at[1]) };
    salvo.radius = radius;
    salvo.half = radius * shared;
}

// ticks from the first gun to gun `nth` as they go off: the third salvo's two at a time
fn fired_after(stage: u2, nth: u32) u32 {
    return if (stage < 3) nth * 4 else nth / 2 * 2;
}

// the gun that goes off as the `nth`, 0 at the stern: the third salvo's from both ends in, as in
// the strip
fn gun_of(stage: u2, nth: u8) u8 {
    const ends_in = [7]u8{ 0, 6, 1, 5, 2, 4, 3 };
    return if (stage < 3) nth else ends_in[nth];
}

/// key up, a blow, another hat: she goes, the fire dies; what is ordered falls
pub fn leaves(captain: *Captain, scene: Scene) void {
    ship_din.leaves(captain, scene);
    captain.fires.goals[ship_power] = 0;
    if (captain.lit) captain.patch.lit = false;
    const shoots = if (captain.tapped) |tapped| tapped.ordered else false;
    if (!shoots) captain.tapped = null;
    // the bow goes by itself once it has shot
    if (captain.there and !shoots) captain.ship.leave();
    const falls = if (captain.salvo) |*salvo| scene.tick <= salvo.lands_at else false;
    if (!falls) arm_calls.all_let_go(captain, scene.tick, .ship);
}

pub fn step(captain: *Captain, context: Context) void {
    const scene = context.scene;
    if (captain.tapped) |tapped| if (scene.tick == tapped.fires_at) {
        captain.tapped = null;
        captain.salvo = .{
            .stage = 0,
            .at = tapped.at,
            .radius = tap_wide[scene.player.gain],
            .half = 0,
            .hot = scene.player.gain > 0 and scene.tick < captain.lit_until[0],
            .fires_at = scene.tick,
            .lands_at = scene.tick + flies,
        };
        captain.fires.leap(.ship, 1.6);
    };
    if (captain.salvo == null) return;
    const salvo = &captain.salvo.?;
    if (salvo.stage > 0 and captain.patch.lit) {
        if (scene.tick + Held.fires - Held.reads <= salvo.fires_at) reads(captain);
    }
    while (salvo.fired < salvo.count) : (salvo.fired += 1) {
        if (scene.tick < salvo.fires_at + fired_after(salvo.stage, salvo.fired)) break;
        fires(captain, scene, salvo.fired);
    }
    for (0..salvo.count) |nth| {
        const at = salvo.fires_at + fired_after(salvo.stage, @intCast(nth)) + flies;
        if (scene.tick != at) continue;
        if (nth == 0) ship_din.strikes(captain, scene);
        if (nth == 0 and salvo.stage > 0) sinks(captain, scene);
        strikes(captain, context, gun_of(salvo.stage, @intCast(nth)));
    }
    if (scene.tick < salvo.lands_at) return;
    if (salvo.stage > 0) lands(captain, context) else lands_one(captain, scene);
    // the last of them: guns in, fire out, she lies there and creaks
    if (salvo.stage > scene.player.gain) {
        captain.patch.lit = false;
        for (&captain.ship.due) |*due| due.* = null;
    }
    if (salvo.stage == 0) captain.patch.lit = false;
    captain.salvo = null;
}

// where ball `gun` of the salvo strikes the ground
fn falls_at(captain: *const Captain, gun: u8) [2]f32 {
    const salvo = &captain.salvo.?;
    if (salvo.stage == 0) return salvo.at;
    const deeper = [3]f32{ 0, 5, -4 };
    const per_gun = [4]f32{ 0, 1.0 / 2.0, 1.0 / 4.0, 1.0 / 6.0 };
    const share = @as(f32, @floatFromInt(gun)) * per_gun[salvo.stage] - 0.5;
    const side: f32 = if (captain.ship.left) -1 else 1;
    return .{
        salvo.at[0] + side * share * 2 * salvo.half,
        salvo.at[1] + deeper[gun % 3],
    };
}

fn fires(captain: *Captain, scene: Scene, nth: u8) void {
    const salvo = &captain.salvo.?;
    const ship = &captain.ship;
    const tap = salvo.stage == 0;
    const gun = gun_of(salvo.stage, nth);
    const port: ?usize = if (tap) null else salvo.first + gun;
    const mouth = ship.mouth(port);
    const at = falls_at(captain, gun);
    captain.guns.fire(scene.tick, .{
        .level = ship.level,
        .from = mouth,
        .line = ship.line(),
        .to = .{ at[0], at[1] + InHands.soles_px },
        .ploughs = if (tap) 5 else 3 + 2 * @as(u32, salvo.stage),
        .hot = salvo.hot,
    });
    // the bow's is her own (Ship.follow)
    if (!tap) ship.fire(gun + salvo.first, 0.8 + 0.2 * @as(f64, @floatFromInt(salvo.stage)));
    if (nth == 0) {
        captain.fires.leap(.ship, 1.8);
        ship_din.fires(captain, scene, salvo.stage);
    }
    foe_strikes.shakes(scene, 2 * (1 + @as(u8, ship.level) / 2));
}

const throws = [levels + 1]foe_strikes.Blow{
    .{ .harm = 0, .px = 20, .big_px = 11, .up = 8, .ticks = 25, .lies = 35 },
    .{ .harm = 0, .poise = 3, .px = 14, .big_px = 8, .up = 7, .ticks = 23, .lies = 45 },
    .{ .harm = 0, .poise = 3, .px = 26, .big_px = 12, .up = 12, .ticks = 30, .lies = 38 },
    .{ .harm = 0, .poise = 3, .px = 48, .big_px = 17, .up = 23, .ticks = 42, .lies = 26 },
};
const burning = 52;

fn blow_of(captain: *const Captain, gain: usize) foe_strikes.Blow {
    const salvo = &captain.salvo.?;
    var blow = throws[salvo.stage];
    blow.harm = if (salvo.stage == 0) harm.tap[gain] else harm.salvo[salvo.stage - 1];
    if (salvo.hot) blow.burns = burning;
    return blow;
}

/// the ground the patch covers as it was read
fn covers(captain: *const Captain) Zone {
    const radius = captain.salvo.?.radius;
    if (captain.salvo.?.stage == 0) return .round(.{ 0, 0 }, radius, ball_deep);
    return .round(.{ 0, 0 }, radius + 5, radius / 2 + 5);
}

// one ball is down: who stands under it and in the patch
fn strikes(captain: *Captain, context: Context, gun: u8) void {
    const scene = context.scene;
    const salvo = &captain.salvo.?;
    const at = falls_at(captain, gun);
    const level = captain.ship.level;
    const own: Zone = .round(.{ 0, 0 }, 11 + 3 * @as(f32, @floatFromInt(level)), ball_deep);
    const patch = covers(captain);
    const blow = blow_of(captain, level - 1);
    for (0..scene.mobs.n) |i| {
        if (salvo.met.isSet(i) or !foe_strikes.meets(scene, i, salvo.at, patch)) continue;
        if (salvo.stage > 0 and !foe_strikes.meets(scene, i, at, own)) continue;
        meets(captain, context, i, blow);
    }
    const quiet = salvo.stage > 1 and gun % 2 == 1 or Captain.is_over_water(scene, at);
    const flares = [levels]f32{ 0.5, 0.6, 0.7 };
    const strong = [levels + 1]f32{ 1.35, 1, 1.2, 1.4 };
    if (!quiet) captain.leaves(scene, 0, .{
        .kind = .flare,
        .power = if (salvo.hot) .ball else .ship,
        .at = at,
        .up = 5,
        .size = flares[level - 1] * strong[salvo.stage],
        .wide = 1.3,
    });
}

const Sunk = struct { gun: u8, punch: Captain.Punch };

// the holes a salvo punches into water: as many as lie side by side where it falls, each gun's
// ball comes down in one of them; the third salvo's last opens as the two beside it are shut
const punched = [levels + 1][]const Sunk{
    &.{},
    &.{.{ .gun = 1, .punch = .{ .wait = 4, .heard = 1 } }},
    &.{
        .{ .gun = 0, .punch = .{ .size = 0.85, .heard = 1 } },
        .{ .gun = 4, .punch = .{ .wait = 16, .size = 0.85, .heard = 2 } },
    },
    &.{
        .{ .gun = 0, .punch = .{ .heard = 1 } },
        .{ .gun = 6, .punch = .{ .wait = 4, .heard = 2 } },
        .{ .gun = 3, .punch = .{ .wait = 38, .heard = 3 } },
    },
};

fn sinks(captain: *Captain, scene: Scene) void {
    for (punched[captain.salvo.?.stage]) |one|
        _ = captain.sinks(scene, falls_at(captain, one.gun), one.punch);
}

fn meets(captain: *Captain, context: Context, i: usize, blow: foe_strikes.Blow) void {
    const salvo = &captain.salvo.?;
    salvo.met.set(i);
    // a salvo tears every arm of his off it
    if (salvo.stage > 0) if (captain.arms.of(@intCast(i))) |arm| {
        arm_calls.lets_go(arm, context.scene.tick);
    };
    foe_strikes.hits(captain, context, i, salvo.at, blow);
}

fn lands_one(captain: *Captain, scene: Scene) void {
    const at = captain.salvo.?.at;
    _ = captain.sinks(scene, at, .{ .heard = captain.ship.level });
    captain.leaves(scene, 0, .{ .kind = .thud, .at = at, .size = 0.9 });
    captain.leaves(scene, 0, .{
        .kind = .scorch,
        .at = at,
        .size = 6 + @as(f32, @floatFromInt(captain.ship.level)),
    });
    var on_dummy = false;
    Gun.cuts(scene, covers(captain).box(at), harm.tap[captain.ship.level - 1], .light, &on_dummy);
}

// the last ball is in: who stands in the patch and no ball met, whom the arms hold, the crown
fn lands(captain: *Captain, context: Context) void {
    const scene = context.scene;
    const salvo = &captain.salvo.?;
    const at = salvo.at;
    const blow = blow_of(captain, captain.ship.level - 1);
    var held: Mobs.Set = .empty;
    if (salvo.stage > scene.player.gain) arm_calls.gives_up(captain, scene, .ship, &held);
    const patch = covers(captain);
    for (0..scene.mobs.n) |i| {
        if (salvo.met.isSet(i)) continue;
        const there = held.isSet(i) or foe_strikes.meets(scene, i, at, patch);
        if (there) meets(captain, context, i, blow);
    }
    var on_dummy = false;
    Gun.cuts(scene, patch.box(at), blow.harm, .light, &on_dummy);
    const stage: f32 = @floatFromInt(salvo.stage);
    const crowns = [levels]f32{ 0.62, 0.95, 1.5 };
    const blacks = [levels]f32{ 8, 11, 17 };
    captain.leaves(scene, 0, .{
        .kind = .crown,
        .at = at,
        .size = crowns[salvo.stage - 1],
        .hot = salvo.hot or salvo.stage > 1,
    });
    captain.leaves(scene, 0, .{ .kind = .scorch, .at = at, .size = blacks[salvo.stage - 1] });
    if (salvo.stage == 1) {
        captain.leaves(scene, 0, .{ .kind = .thud, .at = at, .size = 0.8 });
    } else captain.leaves(scene, 0, .{
        .kind = .shock,
        .power = .ship,
        .at = at,
        .size = 16 + 10 * stage,
    });
    if (salvo.hot) for (coals.of_salvo(.{ at[0], at[1] }, salvo.half)) |bed| {
        captain.leaves_bed(scene, bed);
    };
    if (salvo.stage == 3) whole_broadside(captain, scene, at);
    foe_strikes.shakes(scene, 2 * (3 + @as(u8, salvo.stage)));
}

fn whole_broadside(captain: *Captain, scene: Scene, at: [2]f32) void {
    if (Captain.is_over_water(scene, at)) return;
    captain.leaves(scene, 0, .{
        .kind = .flare,
        .power = if (captain.salvo.?.hot) .ball else .ship,
        .at = at,
        .up = 3,
        .size = 1.7,
        .wide = 1.25,
        .high = 48,
        .life = 5,
    });
    const sods = [5][2]f32{ .{ -24, 0 }, .{ -14, 6 }, .{ 15, 6 }, .{ 25, 0 }, .{ 6, 8 } };
    for (sods, [5]u32{ 0, 2, 4, 0, 2 }) |off, waits| captain.leaves(scene, waits, .{
        .kind = .slab,
        .at = .{ at[0] + off[0], at[1] + off[1] },
        .look = .{ if (off[0] > 0) 1 else -1, 0 },
        .size = 9,
    });
    foe_strikes.stops(scene, 6);
}

test "captain: her third salvo goes off from both ends in, every gun of it once" {
    const t = std.testing;
    var fired: u7 = 0;
    for (0..7) |nth| {
        const gun = gun_of(3, @intCast(nth));
        try t.expectEqual(0, fired & @as(u7, 1) << @intCast(gun));
        fired |= @as(u7, 1) << @intCast(gun);
        if (nth < 2) try t.expect(gun == 0 or gun == 6);
    }
    try t.expectEqual(3, gun_of(3, 6));
    for (0..5) |nth| try t.expectEqual(nth, gun_of(2, @intCast(nth)));
}

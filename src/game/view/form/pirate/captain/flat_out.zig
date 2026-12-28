//! what of the captain is under all that stands: shades, fire, holes, black, furrows, then his ship

const std = @import("std");
const Lookout = @import("Lookout.zig");
const her_room = @import("her_room.zig");
const overhead = @import("overhead.zig");
const thrown_up = @import("thrown_up.zig");
const Strikes = @import("../../../../system/weapon/Captain/Strikes.zig").Mark;
const Turf = @import("../../../../art/form/pirate/anchor/Turf.zig");
const clods = @import("../../../../art/form/pirate/anchor/clods.zig");
const hole = @import("../../../../art/form/pirate/anchor/hole.zig");
const splash = @import("../../../../art/form/pirate/anchor/splash.zig");
const broadside = @import("../../../../art/form/pirate/captain/broadside.zig");
const burnt_ground = @import("../../../../art/form/pirate/captain/burnt_ground.zig");
const eyeglass = @import("../../../../art/form/pirate/captain/eyeglass.zig");
const sky_ball = @import("../../../../art/form/pirate/captain/sky_ball.zig");
const spit = @import("../../../../art/form/pirate/captain/spit.zig");
const gun_crown = @import("../../../../art/form/pirate/gun/crown.zig");
const fire_glow = @import("../../../../art/form/pirate/gun/piece/fire_glow.zig");

const under_all = 10_000;
// px its torn ground reaches to each side of a hole, of a crater
const hole_room = 8;
const crater_room = 26;
// strip frames the light of a ball lies on the grass
const lit_frames = 3;

pub fn add(seen: *const Lookout) void {
    const captain = seen.captain;
    overhead.behind_all(seen);
    const clean = seen.begin();
    const pen = seen.ground_seen.earth(clean);
    const shades = seen.ground_seen.shade(clean);
    if (captain.ship_there()) |ship| ship.draw_shadow(shades);
    if (captain.patch_there()) |patch| patch.draw(shades.lower(Lookout.soles_px));
    if (captain.spot) |*spot| if (spot.age(seen.tick)) |age|
        eyeglass.spot(
            seen.ground_seen.shade(seen.layer.pen()),
            Lookout.ground(spot.at),
            seen.level,
            age,
        );
    torn(seen, pen);
    for (&captain.marks.list) |*mark| if (mark.age(seen.tick)) |age| {
        const shone = seen.ground_seen.light(clean, Lookout.ground(mark.at));
        lying(pen, shone, mark, age);
        if (mark.kind == .hole) {
            const water = seen.ground_seen.on_water(clean);
            mark.water_hole().lies(water, Lookout.ground(mark.at), age);
        }
    };
    for (&captain.guns.list) |*shot| if (shot.age(seen.tick)) |age|
        broadside.earth(pen, shot.ball, .lying, age, shot.seed);
    for (&captain.arms.list) |*arm| if (arm.live) {
        var kraken = arm.kraken;
        kraken.at[1] += Lookout.soles_px;
        kraken.draw_under(pen);
    };
    for (&captain.falls.list) |*fall| if (fall.age(seen.tick)) |age|
        sky_ball.warning(shades, fall.shown(Lookout.soles_px), age);
    seen.put(seen.cam[1] - under_all);
}

fn lying(pen: anytype, shone: @TypeOf(pen), mark: *const Strikes, age: u32) void {
    const at = Lookout.ground(mark.at);
    const seed = mark.seed;
    switch (mark.kind) {
        .spit => spit.glow(shone, thrown_up.blow(mark), at[1], age),
        .flare => if (mark.high > 0) fire_glow.draw(shone, .{
            .at = at,
            .radius = mark.high,
            .color = .sand,
            .life = if (mark.life > 0) mark.life else lit_frames,
        }, age),
        .scorch => burnt_ground.scorch(pen, at, mark.size, age, seed),
        .scratch => {
            const look = Lookout.wide(mark.look);
            burnt_ground.scratch(pen, at, look, mark.level, age, seed);
        },
        .crown => gun_crown.lies(pen, at, thrown_up.crown_of(mark), age, seed),
        .shock => clods.shock(pen, at, mark.size, switch (mark.power) {
            .ball => .sand,
            .ship => .snow,
            .arm => .sky,
        }, age, seed),
        .splash => splash.drops(pen, at, thrown_up.tongues(mark), .lying, age, seed),
        .thud => thrown_up.clumps(pen, mark, .lying, age),
        .water => thrown_up.water(pen, mark, .lying, age),
        .crater => hole.draw(pen, at, thrown_up.crater(mark), .lying, age, seed),
        .flake, .coals, .slab, .cut, .hole => {},
    }
}

// where a sheet has to begin and end to hold all of it
const Room = struct {
    low: [2]f64 = @splat(std.math.inf(f64)),
    high: [2]f64 = @splat(-std.math.inf(f64)),

    fn hold(room: *Room, at: [2]f64, px: f64) void {
        for (&room.low, &room.high, at) |*low, *high, own| {
            low.* = @min(low.*, own - px);
            high.* = @max(high.*, own + px);
        }
    }
};

// 40 KB of it on the stack: gone before the rest is drawn
noinline fn torn(seen: *const Lookout, pen: anytype) void {
    var room: Room = .{};
    for (&seen.captain.marks.list) |*mark| {
        if (mark.age(seen.tick) == null) continue;
        if (mark.kind == .cut) room.hold(Lookout.ground(mark.at), hole_room);
        if (mark.kind == .crater) room.hold(Lookout.ground(mark.at), crater_room);
    }
    for (&seen.captain.guns.list) |*shot| {
        const age = shot.age(seen.tick) orelse continue;
        if (age <= broadside.flies) continue;
        room.hold(shot.ball.to, hole_room);
        room.hold(shot.ball.at(shot.ball.life() - 1).ground, hole_room);
    }
    if (room.low[0] > room.high[0]) return;
    // more than fits: what is ahead of him to the right of its left end stays
    var turf: Turf = undefined;
    turf.begin(room.low, room.high);
    for (&seen.captain.guns.list, 0..) |*shot, slot| if (shot.age(seen.tick)) |age|
        her_room.ploughed.tear(&turf, slot, shot, age);
    for (&seen.captain.marks.list) |*mark| {
        const age = mark.age(seen.tick) orelse continue;
        const at = Lookout.ground(mark.at);
        if (mark.kind == .cut) turf.hole(at, mark.size, .{}, .{ .age = age });
        if (mark.kind == .crater)
            turf.crater(at, thrown_up.crater(mark), .{ .age = age }, mark.seed);
    }
    turf.lay(pen, 0, seen.t());
}

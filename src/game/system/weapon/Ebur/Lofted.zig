//! what Ebur's second light shot into the sky: where it comes down, whom it nails, what stays

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Pool = @import("engine:data/pool.zig").Of;
const SheetStrip = @import("engine:sheet/Strip.zig");
const weapon_ebur_high = @import("../../../art/weapon/ebur/high.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Shots = @import("../../../entity/Shots.zig");
const Dummy = @import("../../../entity/Dummy.zig");
const game_overworld = @import("../../../overworld.zig");
const world_ground = @import("../../../world/ground.zig");
const fight_hit = @import("../../fight/hit.zig");
const fight_shot = @import("../../fight/shot.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");
const recipe = @import("recipe");

const Lofted = @This();

volleys: Pool(Volley, most) = .{},

/// a volley goes up every 20 ticks at the quickest of a mashed chain that skips no light, its
/// marks lie 92: the oldest mark goes first
pub const most = 6;
// the arrows of a volley at the top level
const arrows_most = 3;
const film_ticks = weapon_ebur_high.film_ticks;

// px ahead of his feet the middle one comes down: a side, up and down (the ground seen aslant)
const far = 62;
const far_deep = 48;
// ticks from the string to the ground: pressed in the chain, the fan's middle is there by then;
// off the held draw it goes up lower
const flight = 44;
const flight_held = 26;
// ticks an arrow comes down after the one before it
const apart = 2 * film_ticks;
// what an arrow nails round its point, px
const wide = 13;
const deep = 11;
// ticks the air of the fall is heard before the first is down (audio/recipe/weapon/ebur/spire.zig)
const heard_ticks = 17;
// it is pressed to the ground for so long
const pinned_ticks = 30;
const press_poise = 2;
// px round the spot in which the held draw's low arrow nails a struck foe until the high ones land
const nailed_wide = 26;
const nailed_deep = 16;

/// what an arrow came down on
pub const Floor = enum { turf, water, wall };

pub const Volley = struct {
    /// his feet as he loosed, and where the middle arrow comes down
    from: [2]f32 = .{ 0, 0 },
    to: [2]f32 = .{ 0, 0 },
    dir: SheetStrip.Dir = .right,
    level: u2 = 0,
    age: u16 = std.math.maxInt(u16),
    held: bool = false,
    harm: u16 = 0,
    struck: Mobs.Set = .empty,
    dummy: bool = false,
    floors: [arrows_most]Floor = @splat(.turf),
    surfaces: [arrows_most]world_ground.Surface = @splat(.grass),

    pub const mark_ticks = 46 * film_ticks;

    pub fn live(volley: Volley) bool {
        return volley.age < volley.lands(volley.arrows() - 1) + mark_ticks;
    }

    pub fn arrows(volley: *const Volley) usize {
        return @as(usize, @min(volley.level, 2)) + 1;
    }

    /// the tick arrow `k` strikes the ground
    pub fn lands(volley: *const Volley, k: usize) u16 {
        const up: u16 = if (volley.held) flight_held else flight;
        return up + apart * @as(u16, @intCast(k));
    }

    /// where arrow `k` comes down
    pub fn spot(volley: *const Volley, k: usize) [2]f32 {
        const sideways = volley.dir == .left or volley.dir == .right;
        const off: [2]f32 = switch (volley.level) {
            0 => .{ 0, 0 },
            1 => if (sideways)
                ([2][2]f32{ .{ -9, -5 }, .{ 9, 6 } })[k]
            else
                ([2][2]f32{ .{ -7, -3 }, .{ 7, 3 } })[k],
            2, 3 => ([3][2]f32{ .{ -16, 3 }, .{ 0, -7 }, .{ 16, 6 } })[k],
        };
        return .{ volley.to[0] + off[0], volley.to[1] + off[1] };
    }
};

/// the high arrows leave the bow
pub fn loose(self: *Lofted, scene: Scene, level: u2, harm: u16, held: bool) void {
    const player = scene.player;
    const feet = fixed.px_float(player.feet_middle());
    const off: [2]f32 = switch (player.dir) {
        .right => .{ far, 0 },
        .left => .{ -far, 0 },
        .up => .{ 0, -far_deep },
        .down => .{ 0, far_deep },
    };
    const volley = self.volleys.take();
    volley.* = .{
        .from = feet,
        .to = .{ feet[0] + off[0], feet[1] + off[1] },
        .dir = player.dir,
        .level = level,
        .age = 0,
        .held = held,
        .harm = harm,
    };
    arm_sound.heard(scene, arm_sound.id("ebur_climbs", voice(volley), 0), feet, 0);
    for (0..volley.arrows()) |k| {
        const at = fixed.px(fixed.from_floats(volley.spot(k)));
        const tile = game_overworld.tile_index(at);
        volley.surfaces[k] = game_overworld.grids.surface[tile];
        const walled = scene.solid.isSet(tile);
        const dry: Floor = if (walled) .wall else .turf;
        volley.floors[k] = if (scene.wetness.is_water(at)) .water else dry;
    }
}

// whose sounds it has, as it was loosed
fn voice(volley: *const Volley) usize {
    return @min(volley.level, 2);
}

fn thuds(scene: Scene, volley: *const Volley, k: usize) void {
    const id = switch (k) {
        0 => arm_sound.id("ebur_down1", voice(volley), 0),
        1 => if (volley.level == 1) recipe.Id.ebur_down2_2 else .ebur_down2_3,
        2 => recipe.Id.ebur_down3_3,
        else => unreachable,
    };
    arm_sound.heard(scene, id, volley.spot(k), 0);
}

pub fn step(self: *Lofted, scene: Scene) void {
    for (&self.volleys.items) |*volley| {
        if (!volley.live()) continue;
        volley.age += 1;
        if (volley.held) nails(scene, volley);
        if (volley.age + heard_ticks == volley.lands(0)) {
            arm_sound.heard(scene, arm_sound.id("ebur_comes", voice(volley), 0), volley.to, 0);
        }
        for (0..volley.arrows()) |k| {
            if (volley.age == volley.lands(k)) comes_down(scene, volley, k);
        }
    }
}

// whom the low arrow struck near the spot stays there until the first high one is down
fn nails(scene: Scene, volley: *const Volley) void {
    const down = volley.lands(0);
    if (volley.age >= down) return;
    for (0..scene.mobs.n) |i| {
        if (scene.mobs.alive(i) and covers(scene, i, volley.to, nailed_wide, nailed_deep)) {
            scene.mobs.pin(i, down - volley.age + 1);
        }
    }
}

fn covers(scene: Scene, i: usize, at: [2]f32, across: f32, down: f32) bool {
    const feet = fixed.px_float(.{ scene.mobs.middle(i)[0], scene.mobs.foot_y(i) });
    // a wide one is met by its side
    const half: f32 = @floatFromInt(@divTrunc(@max(0, scene.mobs.row(i).body[2] - 14), 2));
    return @abs(feet[0] - at[0]) <= across + half and @abs(feet[1] - at[1]) <= down;
}

fn comes_down(scene: Scene, volley: *Volley, k: usize) void {
    const spot = volley.spot(k);
    const at = fixed.from_floats(spot);
    const shake: u8 = if (volley.level >= 2) 3 else 2;
    scene.juice.shake = @max(scene.juice.shake, shake);

    const arrow = Shots.specs.getPtrConst(if (volley.level >= 2) .light_arrow else .arrow);
    for (0..scene.mobs.n) |i| {
        const meets = scene.mobs.alive(i) and !volley.struck.isSet(i) and
            covers(scene, i, spot, wide, deep);
        if (!meets) continue;
        volley.struck.set(i);
        if (!fight_hit.hit_mob(scene, i, .flown, volley.harm, press_poise, at, arrow.hit)) continue;
        if (!scene.mobs.alive(i)) continue;
        scene.mobs.pin(i, pinned_ticks);
        fight_shot.inflict(scene, i, arrow);
    }
    const dummy = Dummy.feet(game_overworld.built.dummy);
    const from_dummy = fixed.px_float(dummy);
    const on_dummy = @abs(from_dummy[0] - spot[0]) <= wide and
        @abs(from_dummy[1] - spot[1]) <= deep;
    if (on_dummy and !volley.dummy) {
        volley.dummy = true;
        fight_hit.hit_dummy(scene, if (volley.dir == .left) -1 else 1, volley.harm, .flown);
    }
    const corner = fixed.px(at) - @Vector(2, i32){ wide, deep };
    fight_hit.hit_objects(scene, .{ corner[0], corner[1], 2 * wide, 2 * deep }, .flown);
    thuds(scene, volley, k);
    sheds(scene, volley, k, at);
}

// what flies as it strikes, by level and by what it came down on
fn sheds(scene: Scene, volley: *const Volley, k: usize, at: @Vector(2, i32)) void {
    const parts = scene.parts;
    switch (volley.floors[k]) {
        .water => {
            parts.burst(.fleck, at, 1, 8, 0.8, 1.6);
            return;
        },
        .wall => parts.burst(.arrow_puff, at, 2, 1, 0, 0),
        .turf => parts.burst(.dust, at, 1, 4 + 2 * @as(usize, volley.level), 0.8, 0.5),
    }
    switch (volley.level) {
        0 => {
            parts.burst(.chalk, at, 6, 6, 0.7, 0.7);
            parts.burst(.feather, at, 10, 3, 0.5, 0.9);
        },
        1 => {
            parts.burst(.ember, at, 3, 7, 1.2, 1.2);
            parts.burst(.ember_flake, at, 6, 3, 0.7, 1);
        },
        2, 3 => parts.burst(.light_mote, at, 3, 7, 1.2, 1),
    }
}

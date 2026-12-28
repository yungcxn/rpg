//! the cyborg's buster as drawn on the world: the load at its muzzle, its shots, the hung sphere

const daylight = @import("engine:daylight.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const load = @import("../../../fight/form/cyborg/load.zig");
const Beat = @import("../../../fight/form/cyborg/buster.zig").Beat;
const Worlds = @import("../../../system/weapon/Buster/Worlds.zig");
const Sphere = @import("../../../system/weapon/Buster/Sphere.zig");
const flown = @import("../../../system/weapon/Buster/flown.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const blink = @import("../../blink.zig");
const Purse = @import("Purse.zig");
const Air = @import("buster/Air.zig");
const beat = @import("buster/beat.zig");
const loaded = @import("buster/loaded.zig");
const in_flight = @import("buster/in_flight.zig");

/// the most sprites a frame, what is past it is not drawn
pub const max_sprites = 1000;

/// a foe the last blow threw is off the ground
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const buster = &game.runs.buster;
    if (buster.awake) sprite.* = cell.off_ground(sprite.*, buster.height(i, game.tick));
}

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    var purse: Purse = .{ .sorted = sorted, .layer = layer, .left = max_sprites };
    draws(&purse, game, body, feet_key);
}

/// spent in the purse's order, what is past it is not drawn
pub fn draws(purse: *Purse, game: *const Game, body: layout.Sprite, feet_key: f32) void {
    const buster = &game.runs.buster;
    if (!buster.awake) return;
    const player = &game.player;
    const feet = fixed.px_float(player.feet_middle());
    const air: Air = .{
        .game = game,
        .buster = buster,
        .purse = purse,
        .body = body,
        .feet = .{ feet[0], feet[1] },
        .feet_key = feet_key,
        .dir = player.dir,
        .shown = !blink.off(game),
    };
    beat.add(air);
    if (player.in_hand() == .buster) loaded.add(air);
    in_flight.add(air);
}

/// by stage, the tap first; by rings, none first
const stage_lights = [load.stages + 1]u32{
    0xff9a50, 0xff9a50, 0x58a8ff, 0xffa040, 0x68b8ff, 0xf060b0,
};
const ring_lights = [4]u32{ 0x58a8ff, 0x58a8ff, 0xff7840, 0xe878d8 };

/// by night all of it lights the land and him; what is great also lifts the grass under it a step,
/// by day too, where a light alone shows nothing and a warm one is a mesh of dots
pub fn lights(game: *const Game, sun: [3]f32, out: []layout.Light) usize {
    const buster = &game.runs.buster;
    if (!buster.awake) return 0;
    var shines: Shines = .{ .out = out, .sun = sun };
    const player = &game.player;
    if (loaded.shown_stage(player)) |stage| {
        const feet = fixed.px_float(player.feet_middle());
        const ahead = player.dir.ahead();
        const far = Worlds.from_feet[stage];
        const at = [2]f32{ feet[0] + far * ahead[0], feet[1] + far * ahead[1] };
        const size: f32 = @floatFromInt(stage);
        shines.add(at, player.dir, 0, .{
            .radius = 24 + 6 * size,
            .color = stage_lights[stage],
            .lifts = if (stage < 3) 0 else 4 + 4 * size,
        });
    }
    for (&buster.worlds.list) |*world| {
        const share = shot_share(world);
        const size: f32 = @floatFromInt(world.stage);
        const flies = world.phase == .flies or world.phase == .passes;
        const lifts: f32 = if (flies) 8 + 3 * size else 12 + 5 * size;
        shines.add(world.at, world.dir, world.way, .{
            .radius = (26 + 5 * size) * share,
            .color = stage_lights[world.stage],
            .lifts = if (world.stage < 3) 0 else lifts * share,
        });
    }
    for (&buster.spheres, 0..) |*sphere, i| {
        const his = buster.mine == @as(u8, @intCast(i)) and player.mode == .attack;
        const bite = if (his) bite_lifts(Beat.bitten(player.move, player.mode_ticks)) else 0;
        shines.add(sphere.at, sphere.dir, sphere.way, .{
            .radius = sphere_radius(sphere) + bite,
            .color = ring_lights[sphere.rings],
            .lifts = lifts_under(sphere) + bite,
        });
    }
    return shines.n;
}

fn shot_share(world: *const Worlds.World) f32 {
    const stage: f32 = @floatFromInt(world.stage);
    return switch (world.phase) {
        .none => 0,
        .flies, .passes => 1,
        .lands, .spent => fades(world.age, 24 + 4 * stage),
    };
}

fn sphere_radius(sphere: *const Sphere) f32 {
    const rings: f32 = @floatFromInt(sphere.rings);
    return switch (sphere.phase) {
        .none => 0,
        .hangs, .creeps => 36 + 3 * rings,
        .held, .flies => 46,
        .sticks => 34 + 6 * @as(f32, @floatFromInt(sphere.slammed)),
        .bursts => (52 + 6 * rings) * fades(sphere.age, 24),
        .pops, .spent => 32 * fades(sphere.age, 14),
    };
}

/// the claws bite: it flares, then stays lit as long as a press counts
fn bite_lifts(bitten: ?u32) f32 {
    const ticks = bitten orelse return 0;
    return 14 + 12 * fades(@intCast(ticks), 8);
}

/// half as wide as the light on the grass under it: its rings make it, a press flares it up
fn lifts_under(sphere: *const Sphere) f32 {
    const rings: f32 = @floatFromInt(sphere.rings);
    if (sphere.rings == 0) return 0;
    return switch (sphere.phase) {
        .none, .pops, .spent => 0,
        .hangs => 10 + 4 * rings + 8 * fades(sphere.since_ring, 12),
        .creeps => 8 + 4 * rings,
        .held, .flies => 26,
        .sticks => 14 + 4 * @as(f32, @floatFromInt(sphere.slammed)),
        .bursts => (26 + 4 * rings) * fades(sphere.age, 22),
    };
}

fn fades(age: u16, over: f32) f32 {
    return @max(0, 1 - @as(f32, @floatFromInt(age)) / over);
}

const Shine = struct { radius: f32, color: u32, lifts: f32 };

const Shines = struct {
    out: []layout.Light,
    sun: [3]f32,
    n: usize = 0,

    /// over the ground px `at` of what has gone `way` px from him along `dir`
    fn add(shines: *Shines, at: [2]f32, dir: SheetStrip.Dir, way: f32, how: Shine) void {
        if (how.radius >= 1) shines.one(at, how.radius, daylight.by_night(how.color, shines.sun));
        if (how.lifts < 4) return;
        const seen = flown.seen(at, dir, way);
        const under = [2]f32{ @floatCast(seen[0]), @floatCast(seen[1] + Air.height) };
        shines.one(under, how.lifts, layout.raises);
    }

    fn one(shines: *Shines, at: [2]f32, radius: f32, color: u32) void {
        if (color == 0 or shines.n == shines.out.len) return;
        shines.out[shines.n] = .{
            .x = at[0],
            .y = at[1],
            .radius = radius,
            .color = color,
            .height = 10,
        };
        shines.n += 1;
    }
};

test {
    _ = @import("test_buster_drawn.zig");
}

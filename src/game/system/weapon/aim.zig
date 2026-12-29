//! a ranged class's aim: the prey ahead it draws its shots onto, a living mob or the dummy

const fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Player = @import("../../Player.zig");
const game_overworld = @import("../../overworld.zig");

/// the pull and Kittygun's pounce take the training dummy as prey like a mob
pub const Prey = union(enum) { mob: u8, dummy };

/// where prey stands: its middle over its feet, the line a shot's ground track must meet
pub fn ground(mobs: *const Mobs, body: Prey) @Vector(2, i32) {
    return switch (body) {
        .mob => |i| .{ mobs.middle(i)[0], mobs.foot_y(i) },
        .dummy => Dummy.feet(game_overworld.built.dummy),
    };
}

/// its body's middle, where a claw or a blow meets it
pub fn middle(scene: Scene, body: Prey) @Vector(2, i32) {
    return switch (body) {
        .mob => |i| scene.mobs.middle(i),
        .dummy => Dummy.hit_point(game_overworld.built.dummy),
    };
}

pub fn alive(mobs: *const Mobs, body: Prey) bool {
    return switch (body) {
        .mob => |i| mobs.alive(i),
        .dummy => true,
    };
}

/// the nearest prey within `reach` subpixels of the feet whose way leaves the facing by less
/// than the angle of cosine `least`
pub fn nearest_ahead(player: *const Player, mobs: *const Mobs, least: f32, reach: i32) ?Prey {
    var best: ?Prey = null;
    var nearest = reach;
    for (0..mobs.n + 1) |i| {
        const body: Prey = if (i == mobs.n) .dummy else .{ .mob = @intCast(i) };
        if (!alive(mobs, body)) continue;
        const to = ground(mobs, body) - player.feet_middle();
        const away = fixed.len(to);
        const along: f32 = @floatFromInt(fixed.dot(to, player.dir.way()));
        if (away > nearest or along <= least * @as(f32, @floatFromInt(away))) continue;
        nearest = away;
        best = body;
    }
    return best;
}

/// onto the prey's ground from `from` (the ground under the shot's start), else along the
/// facing: a way `one` long
pub fn toward(scene: Scene, body: ?Prey, from: @Vector(2, i32)) @Vector(2, i32) {
    const facing = fixed.from_px(scene.player.dir.way());
    const target = body orelse return facing;
    return fixed.unit(ground(scene.mobs, target) - from);
}

/// the mob a body is, none for the dummy
pub fn mob(body: ?Prey) ?u8 {
    return switch (body orelse return null) {
        .mob => |i| i,
        .dummy => null,
    };
}

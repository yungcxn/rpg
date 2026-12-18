//! a ranged class's aim: the prey ahead it draws its shots onto, a living mob or the dummy

const engine_fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");
const EntityDummy = @import("../../entity/Dummy.zig");
const overworld = @import("../../overworld.zig");

/// the pull and Kittygun's pounce take the training dummy as prey like a mob
pub const Prey = union(enum) { mob: u8, dummy };

/// where prey stands: its middle over its feet, the line a shot's ground track must meet
pub fn ground(scene: Scene, body: Prey) engine_fixed.Vec {
    return switch (body) {
        .mob => |i| .{ scene.mobs.middle(i)[0], scene.mobs.foot_y(i) },
        .dummy => engine_fixed.from_floats(EntityDummy.feet(overworld.baked.dummy)),
    };
}

/// its body's middle, where a claw or a blow meets it
pub fn middle(scene: Scene, body: Prey) engine_fixed.Vec {
    return switch (body) {
        .mob => |i| scene.mobs.middle(i),
        .dummy => engine_fixed.from_floats(overworld.baked.dummy + EntityDummy.hit_at),
    };
}

pub fn alive(scene: Scene, body: Prey) bool {
    return switch (body) {
        .mob => |i| scene.mobs.alive(i),
        .dummy => true,
    };
}

/// the nearest prey within `reach` subpixels of the feet whose way leaves the facing by less
/// than the angle of cosine `least`
pub fn nearest_ahead(scene: Scene, least: f32, reach: i32) ?Prey {
    var best: ?Prey = null;
    var nearest = reach;
    for (0..scene.mobs.n + 1) |i| {
        const body: Prey = if (i == scene.mobs.n) .dummy else .{ .mob = @intCast(i) };
        if (!alive(scene, body)) continue;
        const to = ground(scene, body) - scene.player.feet_middle();
        const away = engine_fixed.len(to);
        const along: f32 = @floatFromInt(engine_fixed.dot(to, scene.player.dir.way()));
        if (away > nearest or along <= least * @as(f32, @floatFromInt(away))) continue;
        nearest = away;
        best = body;
    }
    return best;
}

/// onto the prey's ground from `from` (the ground under the shot's start), else along the
/// facing: a way `one` long
pub fn toward(scene: Scene, body: ?Prey, from: engine_fixed.Vec) engine_fixed.Vec {
    const facing = engine_fixed.from_px(scene.player.dir.way());
    const target = body orelse return facing;
    return engine_fixed.unit(ground(scene, target) - from);
}

/// the mob a body is, none for the dummy
pub fn mob(body: ?Prey) ?u8 {
    return switch (body orelse return null) {
        .mob => |i| i,
        .dummy => null,
    };
}

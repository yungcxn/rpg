//! what the umbrella's point and light strike: the nearest body in a box, one blow on it

const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../../fight/combat.zig");
const Shots = @import("../../../entity/Shots.zig");
const Dummy = @import("../../../entity/Dummy.zig");
const game_overworld = @import("../../../overworld.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../../fight/hit.zig");
const Context = @import("../Context.zig");
const foe = @import("../foe.zig");

pub const Target = fight_hit.Target;

const hurl_speed = fixed.sub(3);

pub fn bit(target: Target) usize {
    return switch (target) {
        .dummy => Shots.dummy_bit,
        .mob => |i| i,
        .object => unreachable,
    };
}

/// the first living body in `box` along `dir` that `struck` does not hold, the dummy too
pub fn nearest(
    scene: Scene,
    box: [4]i32,
    dir: SheetStrip.Dir,
    struck: Shots.Struck,
) ?Target {
    var best: ?Target = null;
    var near: i64 = 0;
    for (0..scene.mobs.n + 1) |i| {
        const target: Target = if (i == scene.mobs.n) .dummy else .{ .mob = @intCast(i) };
        if (struck.isSet(bit(target)) or !meets(scene, target, box)) continue;
        const far = @reduce(.Add, @as(@Vector(2, i64), ground(scene, target)) * dir.way());
        if (best != null and far >= near) continue;
        near = far;
        best = target;
    }
    return best;
}

pub fn meets(scene: Scene, target: Target, box: [4]i32) bool {
    return switch (target) {
        .dummy => fixed.overlaps(box, Dummy.body(game_overworld.built.dummy)),
        .mob => |i| scene.mobs.alive(i) and fixed.overlaps(box, scene.mobs.body_of(i)),
        .object => unreachable,
    };
}

pub fn ground(scene: Scene, target: Target) @Vector(2, i32) {
    return switch (target) {
        .dummy => Dummy.feet(game_overworld.built.dummy),
        .mob => |i| scene.mobs.feet(i),
        .object => unreachable,
    };
}

/// a big body stops what the umbrella throws, a small one is thrown aside
pub fn stops(scene: Scene, target: Target) bool {
    return switch (target) {
        .dummy => true,
        .mob => |i| !foe.light(scene.mobs, i),
        .object => unreachable,
    };
}

/// `hurls`: the way a light body flies off, null: it stays
pub const Blow = struct {
    harm: u16,
    poise: u8,
    weight: combat.Weight,
    from: @Vector(2, i32),
    hurls: ?@Vector(2, i32) = null,
};

pub fn strike(context: Context, target: Target, blow: Blow) void {
    const scene = context.scene;
    const i = switch (target) {
        .dummy => {
            const side: i8 = if (ground(scene, target)[0] < blow.from[0]) -1 else 1;
            return fight_hit.hit_dummy(scene, side, blow.harm, blow.weight);
        },
        .mob => |i| i,
        .object => unreachable,
    };
    const went_in =
        fight_hit.hit_mob(scene, i, blow.weight, blow.harm, blow.poise, blow.from, null);
    const way = blow.hurls orelse return;
    if (!went_in or !scene.mobs.alive(i) or !foe.light(scene.mobs, i)) return;
    context.knocks.hurl(scene, i, way * @as(@Vector(2, i32), @splat(fixed.one)), hurl_speed, 2);
}

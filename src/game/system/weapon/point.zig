//! what an arm's point, light or held foe strikes: the nearest body in a box, its way, one blow

const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const Shots = @import("../../entity/Shots.zig");
const Dummy = @import("../../entity/Dummy.zig");
const game_overworld = @import("../../overworld.zig");
const world_grid = @import("../../world/grid.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const Context = @import("Context.zig");
const foe = @import("foe.zig");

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

/// it is there and not felled yet
pub fn stands(scene: Scene, target: Target) bool {
    return switch (target) {
        .dummy => true,
        .mob => |i| scene.mobs.alive(i),
        .object => unreachable,
    };
}

/// nothing holds a foe for certain: it still stands within `px` of where it was struck
pub fn stays(scene: Scene, target: Target, at: [2]f32, px: f32) bool {
    if (!stands(scene, target)) return false;
    const off = fixed.px_float(ground(scene, target)) - @as(@Vector(2, f32), at);
    return @reduce(.Add, off * off) <= px * px;
}

pub fn ground(scene: Scene, target: Target) @Vector(2, i32) {
    return switch (target) {
        .dummy => Dummy.feet(game_overworld.built.dummy),
        .mob => |i| scene.mobs.feet(i),
        .object => unreachable,
    };
}

/// a big body stops what is thrown at it, a small one is thrown aside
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

/// a ground px on its way
pub fn go(at: *[2]f32, dir: SheetStrip.Dir, far: f32) void {
    const ahead = dir.ahead();
    at.* = .{ at[0] + ahead[0] * far, at[1] + ahead[1] * far };
}

/// whence what flies `dir` strikes
pub fn back_of(at: [2]f32, dir: SheetStrip.Dir) [2]f32 {
    var out = at;
    go(&out, dir, -24);
    return out;
}

/// px from `at` along `dir` till a wall stands in the way, `far` if none does
pub fn free_way(scene: Scene, at: [2]f32, dir: SheetStrip.Dir, far: f32) f32 {
    var gone: f32 = 0;
    while (gone < far) {
        const next = @min(gone + 1, far);
        var to = at;
        go(&to, dir, next);
        if (walled(scene, to)) return gone;
        gone = next;
    }
    return far;
}

/// whether that ground is no way on; what a blow breaks is no wall
pub fn walled(scene: Scene, at: [2]f32) bool {
    const x: i32 = @intFromFloat(@round(at[0]));
    const y: i32 = @intFromFloat(@round(at[1]));
    const box = [4]i32{ x - 2, y - 2, 4, 3 };
    const solid = world_grid.Tiles.first_solid_in(scene.solid, box) != null;
    return solid and !fight_hit.gives_way(scene, box);
}

//! the staff's light: thrusts, blows, the wheel, what each level sheds, the opened ground

const std = @import("std");
const shaft_fit = @import("shaft_fit.zig");
const ease = @import("engine:ease.zig");
const kit = @import("../kit.zig");
const pole = @import("pole.zig");
const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const Color = shaft_fit.Color;
const float = shaft_fit.float;
const since = shaft_fit.since;
const ground = shaft_fit.ground;

pub fn face(pose: shaft_fit.Pose, deg: f64) f64 {
    return if (pose.flip) 180 - deg else deg;
}

/// in his hand at the pose's angle
pub fn held(c: Canvas, cast: shaft_fit.Cast, pose: shaft_fit.Pose, look: pole.Look) !void {
    _ = try gripped(c, cast, pose, look);
}

/// the same; the roots of its two leaves, the leading one last
pub fn gripped(
    c: Canvas,
    cast: shaft_fit.Cast,
    pose: shaft_fit.Pose,
    look: pole.Look,
) ![2][2]f64 {
    const hand = shaft_fit.hand(cast, pose, "fist");
    const roots = try pole.locked(c, cast, hand, face(pose, pose.deg), pose.slide, look);
    pole.close(c, cast, pose, "fist");
    return roots;
}

pub fn flung_leaf(c: Canvas, from: [2]f64, to: f64, age: usize, level: usize) void {
    cyborg_drawn.staff_fire.flung_leaf(c, from, .{ 1, 0 }, to - from[0], age, .{ .level = level });
}

/// a thrust's torn air: a clean point in front, a comb behind
pub fn lance(
    c: Canvas,
    from: f64,
    to: f64,
    y: f64,
    age: usize,
    thick: f64,
    level: usize,
) void {
    const way: f64 = if (to > from) 1 else -1;
    cyborg_drawn.shaft.lance(c, .{ from, y }, .{ way, 0 }, @abs(to - from), age, thick, level);
}

pub const Blow = cyborg_drawn.staff_fire.Blow;

pub const blow = cyborg_drawn.staff_fire.blow;

pub const Shed = cyborg_drawn.staff_fire.Shed;

pub const shed = cyborg_drawn.staff_fire.shed;

pub const arc = cyborg_drawn.staff_fire.arc;

pub const Wheel = struct { at: [2]f64, deg: f64, span: f64 = 130, fat: f64 = 5 };

/// the staff turned round its middle, two commas of light behind its leaves
pub fn wheel(c: Canvas, cast: shaft_fit.Cast, w: Wheel, look: pole.Look) !void {
    for ([_]f64{ 0, 180 }) |add| shaft_fit.sweep(c, .{
        .at = w.at,
        .rx = pole.reach + 1,
        .ry = pole.reach + 1,
        .a0 = w.deg + add - w.span,
        .a1 = w.deg + add,
        .thick = w.fat,
        .bands = pole.accents[look.level].bands,
        .strands = true,
        .floor = 63,
    });
    _ = try pole.locked(c, cast, w.at, w.deg, 0, look);
}

pub const fading = cyborg_drawn.staff_fire.fading;

/// even steps of 30 degrees a frame that the shaft's 24 angles hold, from level to level
pub fn stepped(age: usize) f64 {
    return ([_]f64{ 0, 26.565, 63.435 })[(age + 1) % 3] + 90 * float((age + 1) / 3);
}

/// the way the leaves went since the last frame, when the staff turned fast in his hand
pub fn wake(
    c: Canvas,
    cast: shaft_fit.Cast,
    poses: []const shaft_fit.Pose,
    t: usize,
    level: usize,
) void {
    if (t == 0) return;
    const pose = poses[t];
    const deg = pole.snap(face(pose, pose.deg));
    const old = pole.snap(face(poses[t - 1], poses[t - 1].deg));
    // half a turn more is the same staff
    const went = @mod(deg - old + 90, 180) - 90;
    if (@abs(went) < 20) return;
    const middle = shaft_fit.tip(shaft_fit.hand(cast, pose, "fist"), deg, -pose.slide);
    for ([_]f64{ 0, 180 }) |add| shaft_fit.sweep(c, .{
        .at = middle,
        .rx = pole.reach,
        .ry = pole.reach,
        .a0 = deg + add - went * 1.5,
        .a1 = deg + add,
        .thick = 5,
        .bands = pole.accents[level].dying,
        .strands = true,
        .floor = 63,
    });
}

/// the machine arm stretched out to where he holds it, the fist closed over the steel
pub fn stretched(c: Canvas, cast: shaft_fit.Cast, from: [2]f64, to: [2]f64) !void {
    const layer = try kit.fresh(cast);
    kit.bar(layer, from, to, 3, 2, &.{ .purple, .navy });
    for (0..3) |row| for (0..3) |column| {
        const tone: Color = if (row == 0 and column < 2) .snow else .purple;
        layer.put(to[0] - 1 + float(column), to[1] - 1 + float(row), tone);
    };
    kit.lay(c, layer, .ink, 63);
}

pub fn split(c: Canvas, x: f64, age: usize, ways: []const [2]f64, level: usize) void {
    if (age > 34) return;
    var far: f64 = 0;
    for (ways) |way| far = @max(far, @abs(way[0]));
    shaft_fit.glow(c, x, ground, (far + 8) * (1 - float(age) / 35));
    cyborg_drawn.staff_fire.split(c, .{ x, ground }, .{ 1, 0 }, age, ways, level);
}

pub const Leaf = cyborg_drawn.staff_fire.Leaf;

pub fn stands_up(c: Canvas, cast: shaft_fit.Cast, at: [2]f64, age: usize, leaf: Leaf) !void {
    cyborg_drawn.staff_fire.stands_up(c, try pole.wide_scratch(c, cast, at[0]), at, age, leaf);
}
pub const Fire = cyborg_drawn.staff_fire.Fire;

pub const burning = cyborg_drawn.staff_fire.burning;

pub fn earth(c: Canvas, x: f64, age: usize, seed: usize, big: f64) void {
    cyborg_drawn.staff_fire.earth(c, .{ x, ground }, 1, age, seed, big);
}

/// what a crab spits at him: a drop with a tail
pub fn spit(c: Canvas, at: [2]f64, way: f64, t: usize, ours: bool) void {
    const rim: Color = if (ours) .sky else .orange;
    const tail: Color = if (ours) .purple else .rust;
    c.disc(at[0], at[1], 2.5, .ink, 1);
    c.disc(at[0], at[1], 1.6, rim, 1);
    c.put(at[0] + way, at[1], .snow);
    c.put(at[0], at[1] - 1, .snow);
    for (0..3) |k| {
        const back = 4 + float(k) * 2;
        const wave: f64 = if ((t / 2 + k) % 2 == 0) 0 else 1;
        c.put(at[0] - way * back, at[1] + wave - 0.5, tail);
        c.put(at[0] - way * (back - 1), at[1] + wave - 0.5, if (k == 0) rim else tail);
    }
}

/// flat copies of him where he just was
pub fn ghosts(
    c: Canvas,
    cast: shaft_fit.Cast,
    poses: []const shaft_fit.Pose,
    t: usize,
    level: usize,
) void {
    for (pole.accents[level].ghosts, 1..) |tone, k| {
        const old = poses[t -| k * 2];
        if (@abs(old.x - poses[t].x) + @abs(old.lift - poses[t].lift) < 3) continue;
        shaft_fit.ghost(c, cast, old, tone, 0.62 - 0.16 * float(k));
    }
}

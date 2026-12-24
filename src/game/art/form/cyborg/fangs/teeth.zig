//! the fangs, their jaws, streaks and wounds, a look a level

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const fang_blade = @import("fang_blade.zig");
const Color = palette.Color;

/// the weapon stays pink and violet; a level adds an accent in edge, trail and what flies off
pub const Look = struct {
    // a smear from its edge in and from its head to its tail
    bands: []const Color,
    dying: []const Color,
    lens: []const Color = &.{ .purple, .pink, .snow },
    embers: []const Color,
    shape: fang_blade.Shape,
    // the fang's outer edge and its barbs
    edge: ?Color = null,
    barbs: usize = 0,
};

pub const looks = [3]Look{
    .{
        .bands = &.{ .snow, .snow, .pink, .pink, .purple },
        .dying = &.{ .pink, .purple, .purple },
        .embers = &.{ .snow, .pink, .pink, .purple },
        .shape = .sliver,
    },
    .{
        .bands = &.{ .sky, .snow, .pink, .purple, .blue },
        .dying = &.{ .sky, .blue, .blue },
        .embers = &.{ .snow, .sky, .sky, .blue },
        .shape = .sickle,
        .edge = .sky,
        .barbs = 1,
    },
    .{
        .bands = &.{ .sand, .snow, .pink, .pink, .purple },
        .dying = &.{ .sand, .pink, .purple },
        .embers = &.{ .snow, .sand, .sand, .orange, .rust },
        .shape = .tooth,
        .edge = .sand,
        .barbs = 2,
    },
};

/// a hooked tooth of light in a dark grip with a brass guard
pub fn fang(
    on: anytype,
    from: [2]f64,
    deg: f64,
    grown: f64,
    hook: f64,
    hot: bool,
    look: Look,
) void {
    const pen = cyborg_ink.in_light(on, if (hot) &.{ .pink, .snow } else &.{});
    if (grown < 0.1) return;
    const root = fang_blade.tip(from, deg, 1);
    fang_blade.blade(pen, root, deg, .{
        .len = 13 * grown,
        .half = &.{ 1.6, 2.5, 2.4, 1.7, 0.5 },
        .bow = 2.2 * hook,
        .ramp = if (hot) &.{ .pink, .snow } else look.lens,
    });
    if (look.edge) |edge| if (grown > 0.6) {
        for (0..look.barbs) |k| {
            const at = fang_blade.tip(root, deg, (8.5 - 3 * cyborg_ink.float(k)) * grown);
            const out = fang_blade.tip(at, deg + 90 * hook, 2.5);
            fang_blade.blade(pen, out, deg + 140 * hook, .{
                .len = 4,
                .half = &.{ 1, 0.5 },
                .ramp = &.{edge},
            });
        }
        const waist = fang_blade.tip(root, deg, 8.5 * grown);
        const near = fang_blade.tip(waist, deg + 90 * hook, 3.4);
        const end = fang_blade.tip(root, deg, 13 * grown);
        cyborg_ink.line(pen, near[0], near[1], end[0], end[1], &.{edge});
    };
    const back = fang_blade.tip(from, deg, -2.6);
    cyborg_ink.line(pen, back[0], back[1], root[0], root[1], &.{ .ink, .navy });
    for ([2]f64{ -90, 90 }) |way| {
        const guard = fang_blade.tip(root, deg + way, 1.6);
        pen.put(guard[0], guard[1], .sand);
    }
}

pub const eaten = [_]f64{ 0, 0, 0, 0.22, 0.45, 0.66, 0.84 };

/// a straight cut left in the air on his way, eaten from where he came
pub fn streak(pen: anytype, from: [2]f64, to: [2]f64, age: usize, wide: f64, look: Look) void {
    if (age >= eaten.len) return;
    const long = trig.hypot(to[0] - from[0], to[1] - from[1]);
    const deg = trig.atan2(to[1] - from[1], to[0] - from[0]) * 180 / std.math.pi;
    const w = wide * (1 - 0.12 * cyborg_ink.float(age));
    // never longer than 62 px: a long way is a light that runs along it
    const runs = long * 0.62 + long * 0.38 * cyborg_ink.float(age);
    const head = if (long > 62) @min(long, runs) else long;
    const tail = @max(head - 62, long * eaten[age]);
    if (head - tail < 2) return;
    fang_blade.blade(pen, fang_blade.tip(from, deg, tail), deg, .{
        .len = head - tail,
        .half = &.{ 0.5, w * 0.35, w * 0.7, w, 0.5 },
        .ramp = if (age < 3) look.lens else &.{ .purple, .pink },
    });
}

/// the wound: a lens across the foe with a dark rim, then its ends draw in
pub fn wound(pen: anytype, at: [2]f64, age: usize, deg: f64, size: f64, look: Look) void {
    if (age > 6) return;
    const half = size * ([_]f64{ 1, 1.15, 1.15, 0.95, 0.75, 0.5, 0.3 })[age];
    const w = size * ([_]f64{ 0.2, 0.18, 0.15, 0.12, 0.1, 0.07, 0.05 })[age];
    fang_blade.blade(pen, fang_blade.tip(at, deg + 180, half), deg, .{
        .len = half * 2,
        .half = &.{ 0.5, w * 0.7, w, w * 0.6, 0.5 },
        .bow = size * 0.1,
        .ramp = if (age < 3) look.lens else &.{ .purple, .pink },
    });
}

/// two rows of teeth, open at the back, that shut on a foe from above and below and leave him
/// seen between them; `way` is where he looks
pub const Jaws = struct {
    ground: f64 = 56,
    size: f64 = 19,
    teeth: usize = 3,
    // how far each row stands off on the first frame, of its size
    open: f64 = 0.45,
    // on the outside: a second row of teeth, or a rim in the level's colour
    crest: enum { none, spines, rim } = .none,
};

pub fn jaws(pen: anytype, at: [2]f64, way: f64, age: usize, j: Jaws, look: Look) void {
    if (age >= eaten.len) return;
    const size = j.size;
    const apart = size * ([_]f64{ j.open, 0.22, 0.16, 0.18, 0.22, 0.28, 0.36 })[age];
    const back = at[0] - way * size * 0.2;
    const tooth: []const Color = if (look.edge) |edge| &.{ edge, .snow } else look.lens;
    for ([2]f64{ -1, 1 }) |row| {
        // the lower row is flatter, or it would close under the ground
        const high: f64 = if (row > 0) 0.42 else 0.66;
        const middle_y = at[1] + row * apart;
        const from = row * 142;
        const to = row * 14;
        fang_blade.sweep(pen, .{
            .floor = j.ground + 1,
            .at = .{ back, middle_y },
            .rx = size,
            .ry = size * high,
            .a0 = if (way > 0) from else 180 - from,
            .a1 = if (way > 0) to else 180 - to,
            .thick = size * 0.3,
            .eat = eaten[age],
            .bands = if (age < 3) look.bands else look.dying,
        });
        if (age > 4) continue;
        if (j.crest == .rim) fang_blade.sweep(pen, .{
            .floor = j.ground + 1,
            .at = .{ back, middle_y },
            .rx = size + 2,
            .ry = size * high + 2,
            .a0 = if (way > 0) from else 180 - from,
            .a1 = if (way > 0) to else 180 - to,
            .thick = 2.4,
            .blunt = true,
            .bands = &.{ tooth[0], tooth[0], .orange },
        });
        if (j.crest == .spines and row < 0) for (0..4) |k| {
            const a = (24 + 24 * cyborg_ink.float(k)) * std.math.pi / 180.0;
            const root: [2]f64 = .{
                back + way * trig.cos(a) * size,
                middle_y - trig.sin(a) * size * high,
            };
            fang_blade.blade(pen, root, -90 + way * (66 - 24 * cyborg_ink.float(k)), .{
                .len = 7 - 1.2 * cyborg_ink.float(age),
                .half = &.{ 1.7, 1.1, 0.5 },
                .ramp = tooth,
            });
        };
        for (0..j.teeth) |k| {
            const a = (36 + 30 * cyborg_ink.float(k)) * std.math.pi / 180.0;
            const root: [2]f64 = .{
                back + way * trig.cos(a) * size * 0.82,
                middle_y + row * trig.sin(a) * size * high * 0.79,
            };
            if (root[1] > j.ground + 1) continue;
            fang_blade.blade(pen, root, -90 * row + 16 * way * row, .{
                .len = size * (0.4 - 0.05 * cyborg_ink.float(k)) *
                    (1 - 0.18 * cyborg_ink.float(age -| 1)),
                .half = &.{ 1.9, 1.3, 0.5 },
                .ramp = if (age < 3) tooth else look.dying[0..2],
            });
        }
    }
}

/// a fang on its way, turning, a short smear after it
pub fn flying(
    pen: anytype,
    from: [2]f64,
    to: [2]f64,
    age: usize,
    long: usize,
    floor: f64,
    look: Look,
) void {
    if (age >= long) return;
    const u = cyborg_ink.float(age + 1) / cyborg_ink.float(long);
    const at: [2]f64 = .{ from[0] + (to[0] - from[0]) * u, from[1] + (to[1] - from[1]) * u };
    const way: f64 = if (to[0] > from[0]) 1 else -1;
    fang_blade.sweep(pen, .{
        .floor = floor,
        .at = at,
        .rx = 9,
        .ry = 8,
        .a0 = cyborg_ink.float(age) * 110 * way - 190 * way,
        .a1 = cyborg_ink.float(age) * 110 * way,
        .thick = 6,
        .bands = &.{ .snow, .pink, .purple },
    });
    // from his hand on, never across him
    const behind = @min(24, @abs(at[0] - from[0]) + 2);
    streak(pen, .{ at[0] - way * behind, at[1] }, .{ at[0] - way * 4, at[1] }, 1, 1.6, look);
}

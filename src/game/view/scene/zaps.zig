//! the charge's lightning arcs: a jagged line from the zapping mob to the zapped one

// re-forked every other tick and dark on some ticks, so it flickers; snow while fresh, sky as
// it fades
const std = @import("std");
const art = @import("../../art/art.zig");
const palette = @import("palette");
const particles = @import("../../land/particles.zig");
const Game = @import("../../Game.zig");
const Dynamic = @import("dynamic.zig");
const Zaps = Game.Zaps;

pub const most_dots = 300;
pub const max_sprites = Zaps.max * most_dots;
// px between the arc's joints, and how far a joint strays off the straight line
const joint_px = 6;
const stray = 3;
const most_joints = 16;
const lit = [Zaps.ticks]bool{ true, true, false, true, true, false, true, false };
const fresh_ticks = 3;
// drawn over the bodies it joins
const over_px = 12;
const branch_px = 4;
const light_radius = 28;
const light_color = 0xa8d8ff;

pub fn add(dyn: *Dynamic, game: *const Game) void {
    for (game.zaps.arcs) |a| {
        if (!a.live() or !lit[a.age]) continue;
        var joints: [most_joints + 1][2]f32 = undefined;
        const n = path(a, &joints);
        const fresh = a.age < fresh_ticks or (a.bold and a.age < 2 * fresh_ticks);
        const color: palette.Color = if (fresh) .snow else .sky;
        const cell = particles.shape_cell(.dot, color, true);
        const key = @max(a.from[1], a.to[1]) + over_px;
        var dots: usize = 0;
        for (joints[0..n], joints[1 .. n + 1], 0..) |p, q, k| {
            line(dyn, p, q, cell, key, &dots);
            if (!a.bold) continue;
            // a strike's column: thick at the top where it leaves the sky, thinning to the ground
            const wide = width(k, n);
            for (1..wide) |w| {
                const side: f32 = if (w % 2 == 1) 1 else -1;
                const off = side * @as(f32, @floatFromInt((w + 1) / 2));
                line(dyn, .{ p[0] + off, p[1] }, .{ q[0] + off, q[1] }, cell, key, &dots);
            }
        }
        line(dyn, joints[n / 2], branch(a, joints[n / 2]), cell, key, &dots);
    }
}

// px across a bold column's k-th of n segments: 4 at the top, down to 1 near the ground
fn width(k: usize, n: usize) usize {
    return bold_top - (bold_top - 1) * k / @max(n - 1, 1);
}

const bold_top = 4;

/// a small crawling lightning from `from` to `to`: jagged anew each call by `seed`, the forked
/// bolts' look (no round sprite)
pub fn bolt(dyn: *Dynamic, from: [2]f32, to: [2]f32, seed: u32, color: palette.Color) void {
    const a: Zaps.Arc = .{ .from = from, .to = to, .age = 0, .seed = @truncate(seed) };
    var joints: [most_joints + 1][2]f32 = undefined;
    const n = path(a, &joints);
    const cell = particles.shape_cell(.dot, color, true);
    var dots: usize = 0;
    for (joints[0..n], joints[1 .. n + 1]) |p, q| line(dyn, p, q, cell, to[1] + over_px, &dots);
}

fn line(dyn: *Dynamic, p: [2]f32, q: [2]f32, cell: u32, key: f32, dots: *usize) void {
    const steps: usize = @intFromFloat(@max(@abs(q[0] - p[0]), @abs(q[1] - p[1]), 1));
    for (0..steps) |s| {
        if (dots.* == most_dots) return;
        const f = @as(f32, @floatFromInt(s)) / @as(f32, @floatFromInt(steps));
        const x = @round(p[0] + (q[0] - p[0]) * f) - particles.origin[0];
        const y = @round(p[1] + (q[1] - p[1]) * f) - particles.origin[1];
        dyn.add_keyed(art.sprite(x, y, cell, 1, 1), key);
        dots.* += 1;
    }
}

// a short side fork off the arc's middle joint, to one side or the other by the fork's hash
fn branch(a: Zaps.Arc, from: [2]f32) [2]f32 {
    const d = [2]f32{ a.to[0] - a.from[0], a.to[1] - a.from[1] };
    const len = @max(std.math.hypot(d[0], d[1]), 1);
    const side: f32 = if ((a.seed +% a.age / 2) & 1 == 0) 1 else -1;
    const u = [2]f32{ d[0] / len, d[1] / len };
    return .{
        from[0] + (u[0] - side * u[1]) * branch_px,
        from[1] + (u[1] + side * u[0]) * branch_px,
    };
}

/// the light a fresh arc throws where it lands, none once it fades
pub fn light(a: Zaps.Arc) ?art.Light {
    if (!a.live() or a.age >= fresh_ticks) return null;
    return .{ .x = a.to[0], .y = a.to[1], .radius = light_radius, .color = light_color };
}

// the arc's joints, its ends fixed, the ones between strayed off the line by a hash of its seed
// and age (a new fork every other tick); the joint count
fn path(a: Zaps.Arc, out: *[most_joints + 1][2]f32) usize {
    const d = [2]f32{ a.to[0] - a.from[0], a.to[1] - a.from[1] };
    const len = @max(std.math.hypot(d[0], d[1]), 1);
    const across = [2]f32{ -d[1] / len, d[0] / len };
    const n: usize = std.math.clamp(@as(usize, @intFromFloat(len / joint_px)), 2, most_joints);
    // a short bolt strays less: a crawl, not a scribble
    const reach: u32 = if (len < 2 * joint_px) 1 else stray;
    const fork: u32 = a.seed +% a.age / 2;
    for (0..n + 1) |k| {
        const f = @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(n));
        const h = (fork *% 0x9E3779B1) ^ (@as(u32, @intCast(k)) *% 0x85EBCA6B);
        const wobble: i32 = @intCast((h >> 7) % (2 * reach + 1));
        const strayed = wobble - @as(i32, @intCast(reach));
        const off: f32 = if (k == 0 or k == n) 0 else @floatFromInt(strayed);
        const at = [2]f32{ a.from[0] + d[0] * f, a.from[1] + d[1] * f };
        out[k] = .{ at[0] + across[0] * off, at[1] + across[1] * off };
    }
    return n;
}

test "an arc's ends sit on the two mobs, its joints stray at most 3 px, it re-forks as it ages" {
    const t = std.testing;
    var joints: [most_joints + 1][2]f32 = undefined;
    const a: Zaps.Arc = .{ .from = .{ 100, 100 }, .to = .{ 160, 100 }, .age = 0, .seed = 77 };
    const n = path(a, &joints);
    try t.expectEqual(@as(usize, 10), n);
    try t.expectEqual(a.from, joints[0]);
    try t.expectEqual(a.to, joints[n]);
    for (joints[0 .. n + 1]) |j| try t.expect(@abs(j[1] - 100) <= stray);
    var later = a;
    later.age = 2;
    var moved: [most_joints + 1][2]f32 = undefined;
    _ = path(later, &moved);
    var differs = false;
    for (joints[1..n], moved[1..n]) |p, q| differs = differs or p[1] != q[1];
    try t.expect(differs);
}

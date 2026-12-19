//! the charge's lightning arcs: a jagged line from the zapping mob to the zapped one

// re-forked every other tick and dark on some ticks, so it flickers; snow while fresh, sky as
// it fades
const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const palette = @import("palette");
const fx_particle = @import("../../fx/particle.zig");
const EngineSorted = @import("engine:Sorted.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const SystemWeaponZaps = @import("../../system/weapon/Zaps.zig");
const engine_vecmath = @import("engine:vecmath.zig");

pub const most_dots = 300;
pub const max_sprites = SystemWeaponZaps.max * most_dots;
// px between the arc's joints, and how far a joint strays off the straight line
const joint_px = 6;
const stray = 3;
const most_joints = 16;
const lit = [SystemWeaponZaps.ticks]bool{ true, true, false, true, true, false, true, false };
const fresh_ticks = 3;
// drawn over the bodies it joins
const over_px = 12;
const branch_px = 4;
const light_radius = 28;
const light_color = 0xa8d8ff;

pub fn add(sorted: *EngineSorted, zaps: *const SystemWeaponZaps) void {
    for (zaps.arcs.items) |arc| {
        if (!arc.live() or !lit[arc.age]) continue;
        var joints: [most_joints + 1][2]f32 = undefined;
        const segments = path(arc, &joints);
        const fresh = arc.age < fresh_ticks or (arc.bold and arc.age < 2 * fresh_ticks);
        const color: palette.Color = if (fresh) .snow else .sky;
        const cell = fx_particle.shape_cell(.dot, color, true);
        const key = @max(end(arc.from)[1], end(arc.to)[1]) + over_px;
        var dots: usize = 0;
        for (joints[0..segments], joints[1 .. segments + 1], 0..) |from, to, segment| {
            line(sorted, from, to, cell, key, &dots);
            if (!arc.bold) continue;
            // a strike's column: thick at the top where it leaves the sky, thinning to the ground
            const wide = width(segment, segments);
            for (1..wide) |strand| {
                const side: f32 = if (strand % 2 == 1) 1 else -1;
                const off = side * @as(f32, @floatFromInt((strand + 1) / 2));
                const strand_from = [2]f32{ from[0] + off, from[1] };
                line(sorted, strand_from, .{ to[0] + off, to[1] }, cell, key, &dots);
            }
        }
        line(sorted, joints[segments / 2], branch(arc, joints[segments / 2]), cell, key, &dots);
    }
}

// px across a bold column's k-th of n segments: 4 at the top, down to 1 near the ground
fn width(segment: usize, segments: usize) usize {
    return bold_top - (bold_top - 1) * segment / @max(segments - 1, 1);
}

const bold_top = 4;

/// a line of `cell` dots from `from` to `to` sorted at `key`, counting them in `dots` (none past
/// `most_dots`)
pub fn line(
    sorted: *EngineSorted,
    from: [2]f32,
    to: [2]f32,
    cell: u32,
    key: f32,
    dots: *usize,
) void {
    const steps: usize = @intFromFloat(@max(@abs(to[0] - from[0]), @abs(to[1] - from[1]), 1));
    for (0..steps) |step| {
        if (dots.* == most_dots) return;
        const share = @as(f32, @floatFromInt(step)) / @as(f32, @floatFromInt(steps));
        const x = @round(from[0] + (to[0] - from[0]) * share) - fx_particle.origin[0];
        const y = @round(from[1] + (to[1] - from[1]) * share) - fx_particle.origin[1];
        sorted.add_keyed(engine_sheet_cell.sprite(x, y, cell, 1, 1), key);
        dots.* += 1;
    }
}

// a short side fork off the arc's middle joint, to one side or the other by the fork's hash
fn branch(arc: SystemWeaponZaps.Arc, from: [2]f32) [2]f32 {
    const along = end(arc.to) - end(arc.from);
    const len = @max(engine_vecmath.len(along), 1);
    const side: f32 = if ((arc.seed +% arc.age / 2) & 1 == 0) 1 else -1;
    const unit = [2]f32{ along[0] / len, along[1] / len };
    return .{
        from[0] + (unit[0] - side * unit[1]) * branch_px,
        from[1] + (unit[1] + side * unit[0]) * branch_px,
    };
}

/// the light a fresh arc throws where it lands, none once it fades
pub fn light(arc: SystemWeaponZaps.Arc) ?engine_shader_layout.Light {
    if (!arc.live() or arc.age >= fresh_ticks) return null;
    const to = end(arc.to);
    return .{ .x = to[0], .y = to[1], .radius = light_radius, .color = light_color };
}

// the whole px an end lies in
fn end(at: engine_fixed.Vec) @Vector(2, f32) {
    return @floatFromInt(engine_fixed.px(at));
}

// the arc's joints, its ends fixed, the ones between strayed off the line by a hash of its seed
// and age (a new fork every other tick); the joint count
fn path(arc: SystemWeaponZaps.Arc, out: *[most_joints + 1][2]f32) usize {
    const from = end(arc.from);
    const along = end(arc.to) - from;
    const len = @max(engine_vecmath.len(along), 1);
    const across = [2]f32{ -along[1] / len, along[0] / len };
    const fit: usize = @intFromFloat(len / joint_px);
    const segments = std.math.clamp(fit, 2, most_joints);
    // a short bolt strays less: a crawl, not a scribble
    const reach: u32 = if (len < 2 * joint_px) 1 else stray;
    const fork: u32 = arc.seed +% arc.age / 2;
    for (0..segments + 1) |joint| {
        const share = @as(f32, @floatFromInt(joint)) / @as(f32, @floatFromInt(segments));
        const hash = (fork *% 0x9E3779B1) ^ (@as(u32, @intCast(joint)) *% 0x85EBCA6B);
        const wobble: i32 = @intCast((hash >> 7) % (2 * reach + 1));
        const strayed = wobble - @as(i32, @intCast(reach));
        const off: f32 = if (joint == 0 or joint == segments) 0 else @floatFromInt(strayed);
        const at = [2]f32{ from[0] + along[0] * share, from[1] + along[1] * share };
        out[joint] = .{ at[0] + across[0] * off, at[1] + across[1] * off };
    }
    return segments;
}

test "an arc's ends sit on the two mobs, its joints stray at most 3 px, it re-forks as it ages" {
    const t = std.testing;
    var joints: [most_joints + 1][2]f32 = undefined;
    const arc: SystemWeaponZaps.Arc = .{
        .from = engine_fixed.from_px(.{ 100, 100 }),
        .to = engine_fixed.from_px(.{ 160, 100 }),
        .age = 0,
        .seed = 77,
    };
    const segments = path(arc, &joints);
    try t.expectEqual(@as(usize, 10), segments);
    try t.expectEqual([2]f32{ 100, 100 }, joints[0]);
    try t.expectEqual([2]f32{ 160, 100 }, joints[segments]);
    for (joints[0 .. segments + 1]) |joint| try t.expect(@abs(joint[1] - 100) <= stray);
    var later = arc;
    later.age = 2;
    var moved: [most_joints + 1][2]f32 = undefined;
    _ = path(later, &moved);
    var differs = false;
    for (joints[1..segments], moved[1..segments]) |before, after| {
        differs = differs or before[1] != after[1];
    }
    try t.expect(differs);
}

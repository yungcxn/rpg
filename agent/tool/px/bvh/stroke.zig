//! the fast strokes of a joint in a bvh motion (a swing's wind up, peak and follow through)

const std = @import("std");
const bvh = @import("../bvh.zig");

// a fast stretch of a joint's path against the root: from the speed low before its peak
// to the one after; its travel in the body's axes at `from` (forward, right, up) in rest
// heights, the hips' turn in degrees (+: to the body's left)
pub const Stroke = struct {
    from: usize,
    peak: usize,
    to: usize,
    // rest heights per second, smoothed over 0.1 s
    speed: f64,
    // the frames around the peak at half its speed or more (a smear's frames)
    fast: [2]usize,
    travel: [3]f64,
    turn: f64,
    // the hips: ground travel forward, the lowest point under the start (rest heights)
    step: f64,
    dip: f64,
};

// the strokes of `joint` whose speed peaks over `min` rest heights per second; a peak is
// the fastest frame within 0.15 s, the stroke between it and its neighbours ends at the
// slowest frame between them
pub fn strokes(gpa: std.mem.Allocator, motion: bvh.Motion, joint: usize, min: f64) ![]Stroke {
    const n = motion.frames;
    const rel = try gpa.alloc([3]f64, n);
    defer gpa.free(rel);
    const fwd = try gpa.alloc([2]f64, n);
    defer gpa.free(fwd);
    const root = try gpa.alloc([3]f64, n);
    defer gpa.free(root);
    for (0..n) |f| {
        const pos = try bvh.positions(gpa, motion, f);
        defer gpa.free(pos);
        for (&rel[f], pos[joint], pos[0]) |*r, p, o| r.* = p - o;
        fwd[f] = bvh.forward(motion, pos);
        root[f] = pos[0];
    }
    const tall = try bvh.rest_height(gpa, motion);
    const speed = try gpa.alloc(f64, n);
    defer gpa.free(speed);
    speed[0] = 0;
    for (1..n) |f| {
        var d: f64 = 0;
        for (rel[f], rel[f - 1]) |a, b| d += (a - b) * (a - b);
        speed[f] = @sqrt(d) / motion.frame_time / tall;
    }
    const half = frames_in(motion, 0.05);
    const smooth = try gpa.alloc(f64, n);
    defer gpa.free(smooth);
    for (smooth, 0..) |*s, f| {
        const lo = f -| half;
        const hi = @min(n, f + half + 1);
        var sum: f64 = 0;
        for (speed[lo..hi]) |x| sum += x;
        s.* = sum / @as(f64, @floatFromInt(hi - lo));
    }
    const reach = frames_in(motion, 0.15);
    var peaks: std.ArrayList(usize) = .empty;
    defer peaks.deinit(gpa);
    for (1..n) |f| {
        if (smooth[f] < min or smooth[f] <= smooth[f - 1]) continue;
        const window = smooth[f -| reach..@min(n, f + reach + 1)];
        if (smooth[f] >= std.mem.max(f64, window)) try peaks.append(gpa, f);
    }
    const out = try gpa.alloc(Stroke, peaks.items.len);
    for (peaks.items, out, 0..) |p, *s, k| {
        // the outer ends: past every dip that stays over half the peak (jitter)
        const half_peak = smooth[p] / 2;
        var a = p;
        if (k == 0) {
            while (a > 0 and (smooth[a - 1] <= smooth[a] or smooth[a] > half_peak)) a -= 1;
        } else a = peaks.items[k - 1] + std.mem.indexOfMin(f64, smooth[peaks.items[k - 1]..p]);
        var b = p;
        if (k + 1 == peaks.items.len) {
            while (b + 1 < n and (smooth[b + 1] <= smooth[b] or smooth[b] > half_peak)) b += 1;
        } else b = p + std.mem.indexOfMin(f64, smooth[p..peaks.items[k + 1]]);
        const d = [3]f64{ rel[b][0] - rel[a][0], rel[b][1] - rel[a][1], rel[b][2] - rel[a][2] };
        const f = fwd[a];
        var turn_deg = (std.math.atan2(fwd[a][1], fwd[a][0]) -
            std.math.atan2(fwd[b][1], fwd[b][0])) * 180 / std.math.pi;
        if (turn_deg > 180) turn_deg -= 360;
        if (turn_deg < -180) turn_deg += 360;
        var fast = [2]usize{ p, p };
        while (fast[0] > a and smooth[fast[0] - 1] >= half_peak) fast[0] -= 1;
        while (fast[1] < b and smooth[fast[1] + 1] >= half_peak) fast[1] += 1;
        var low = root[a][1];
        for (root[a .. b + 1]) |r| low = @min(low, r[1]);
        const hips = [2]f64{ root[b][0] - root[a][0], root[b][2] - root[a][2] };
        s.* = .{
            .from = a,
            .peak = p,
            .to = b,
            .speed = smooth[p],
            .fast = fast,
            .travel = .{
                (d[0] * f[0] + d[2] * f[1]) / tall,
                (-d[0] * f[1] + d[2] * f[0]) / tall,
                d[1] / tall,
            },
            .turn = turn_deg,
            .step = (hips[0] * f[0] + hips[1] * f[1]) / tall,
            .dip = (low - root[a][1]) / tall,
        };
    }
    return out;
}

fn frames_in(motion: bvh.Motion, seconds: f64) usize {
    return @max(1, @as(usize, @intFromFloat(@round(seconds / motion.frame_time))));
}

test "strokes: one fast arm raise between still frames, its travel forward and up" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();
    var motion = try bvh.parse(allocator, bvh.sample);
    const frames = 60;
    const values = try allocator.alloc(f64, frames * motion.channels);
    // the right arm's x rotation (its second channel): still, 0 to -90 in frames 20 to 30
    // (smoothed over 0.1 s the fast part spreads 6 frames each way)
    const arm_x = motion.joints[bvh.find(motion, "RightArm").?].first + 1;
    for (0..frames) |f| {
        const v = values[f * motion.channels ..][0..motion.channels];
        @memcpy(v, motion.frame(0));
        v[arm_x] = -90 * @min(1, @as(f64, @floatFromInt(f -| 20)) / 10);
    }
    motion.values = values;
    motion.frames = frames;
    const s = try strokes(allocator, motion, bvh.find(motion, "RightHand").?, 0.5);
    try std.testing.expectEqual(@as(usize, 1), s.len);
    try std.testing.expect(s[0].from <= 20 and s[0].to >= 30);
    try std.testing.expect(s[0].peak > 20 and s[0].peak < 30);
    try std.testing.expect(s[0].travel[0] > 0.2 and s[0].travel[2] > 0.2);
    try std.testing.expectApproxEqAbs(@as(f64, 0), s[0].turn, 1e-9);
    try std.testing.expect(s[0].fast[0] >= 14 and s[0].fast[1] <= 36);
    try std.testing.expect(s[0].fast[0] < s[0].peak and s[0].peak < s[0].fast[1]);
    try std.testing.expectEqual(@as(f64, 0), s[0].step);
    try std.testing.expectEqual(@as(f64, 0), s[0].dip);
}

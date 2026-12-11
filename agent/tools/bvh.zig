//! bvh motion capture for pose guides: joint tree, forward kinematics, view projection
// FIXME: 682 lines of four things: the bvh parse, forward kinematics on its own Mat math, the
// stroke finder and the view plus a raster (plot, line: one more line drawer beside Canvas
// line and blade_hits seg); used by px/pose.zig only: the drawing joins the one Grid lib, the
// matrix math the shared vector helpers (machines/robots/vec.zig thread), the rest goes to px

const std = @import("std");

pub const Channel = enum { xpos, ypos, zpos, xrot, yrot, zrot };

pub const Joint = struct {
    name: []const u8,
    parent: ?usize,
    offset: [3]f64,
    channels: [6]Channel = undefined,
    n_channels: usize = 0,
    // index of its first channel in a frame's values
    first: usize = 0,
};

pub const Motion = struct {
    joints: []Joint,
    frames: usize,
    frame_time: f64,
    // frames * channels values, frame after frame
    values: []f64,
    channels: usize,

    pub fn frame(m: Motion, f: usize) []const f64 {
        return m.values[f * m.channels ..][0..m.channels];
    }
};

// joints in file order (parents first); end sites are joints named `<parent>_end`
pub fn parse(gpa: std.mem.Allocator, text: []const u8) !Motion {
    var it = std.mem.tokenizeAny(u8, text, " \t\r\n");
    var joints: std.ArrayList(Joint) = .empty;
    var stack: std.ArrayList(usize) = .empty;
    defer stack.deinit(gpa);
    var channels: usize = 0;
    try expect(&it, "HIERARCHY");
    while (it.next()) |word| {
        if (eql(word, "ROOT") or eql(word, "JOINT") or eql(word, "End")) {
            const end = eql(word, "End");
            const name_word = it.next() orelse return error.Bvh;
            const parent: ?usize = if (stack.items.len > 0) stack.getLast() else null;
            const name = if (end)
                try std.fmt.allocPrint(gpa, "{s}_end", .{joints.items[parent.?].name})
            else
                name_word;
            try expect(&it, "{");
            try expect(&it, "OFFSET");
            var j: Joint = .{ .name = name, .parent = parent, .offset = undefined };
            for (&j.offset) |*o| o.* = try number(&it);
            if (!end) {
                try expect(&it, "CHANNELS");
                j.n_channels = @intFromFloat(try number(&it));
                if (j.n_channels > 6) return error.Bvh;
                j.first = channels;
                channels += j.n_channels;
                for (j.channels[0..j.n_channels]) |*c| c.* = try channel(it.next());
            }
            try joints.append(gpa, j);
            try stack.append(gpa, joints.items.len - 1);
        } else if (eql(word, "}")) {
            _ = stack.pop() orelse return error.Bvh;
        } else if (eql(word, "MOTION")) break else return error.Bvh;
    }
    try expect(&it, "Frames:");
    const frames: usize = @intFromFloat(try number(&it));
    try expect(&it, "Frame");
    try expect(&it, "Time:");
    const frame_time = try number(&it);
    if (!(frame_time > 0)) return error.Bvh;
    const values = try gpa.alloc(f64, frames * channels);
    for (values) |*v| v.* = try number(&it);
    return .{
        .joints = try joints.toOwnedSlice(gpa),
        .frames = frames,
        .frame_time = frame_time,
        .values = values,
        .channels = channels,
    };
}

fn eql(a: []const u8, b: []const u8) bool {
    return std.mem.eql(u8, a, b);
}

fn expect(it: anytype, word: []const u8) !void {
    if (!eql(it.next() orelse return error.Bvh, word)) return error.Bvh;
}

fn number(it: anytype) !f64 {
    return std.fmt.parseFloat(f64, it.next() orelse return error.Bvh) catch error.Bvh;
}

fn channel(word: ?[]const u8) !Channel {
    const names = [_][]const u8{
        "Xposition", "Yposition", "Zposition", "Xrotation", "Yrotation", "Zrotation",
    };
    const w = word orelse return error.Bvh;
    for (names, 0..) |n, i| if (eql(w, n)) return @fromBackingInt(@intCast(i));
    return error.Bvh;
}

const Mat = [3][3]f64;
const identity: Mat = .{ .{ 1, 0, 0 }, .{ 0, 1, 0 }, .{ 0, 0, 1 } };

fn mul(a: Mat, b: Mat) Mat {
    var out: Mat = undefined;
    for (0..3) |r| for (0..3) |c| {
        out[r][c] = a[r][0] * b[0][c] + a[r][1] * b[1][c] + a[r][2] * b[2][c];
    };
    return out;
}

fn apply(m: Mat, v: [3]f64) [3]f64 {
    var out: [3]f64 = undefined;
    for (0..3) |r| out[r] = m[r][0] * v[0] + m[r][1] * v[1] + m[r][2] * v[2];
    return out;
}

fn rotation(axis: Channel, deg: f64) Mat {
    const a = deg * std.math.pi / 180;
    const c = @cos(a);
    const s = @sin(a);
    return switch (axis) {
        .xrot => .{ .{ 1, 0, 0 }, .{ 0, c, -s }, .{ 0, s, c } },
        .yrot => .{ .{ c, 0, s }, .{ 0, 1, 0 }, .{ -s, 0, c } },
        .zrot => .{ .{ c, -s, 0 }, .{ s, c, 0 }, .{ 0, 0, 1 } },
        else => identity,
    };
}

// world positions of every joint at frame f (y up); rotations apply in channel order
pub fn positions(gpa: std.mem.Allocator, m: Motion, f: usize) ![][3]f64 {
    return solve(gpa, m, m.frame(f));
}

// the skeleton with every channel at zero (cmu: a t pose, standing height)
pub fn rest_positions(gpa: std.mem.Allocator, m: Motion) ![][3]f64 {
    const zero = try gpa.alloc(f64, m.channels);
    defer gpa.free(zero);
    @memset(zero, 0);
    return solve(gpa, m, zero);
}

fn solve(gpa: std.mem.Allocator, m: Motion, v: []const f64) ![][3]f64 {
    const out = try gpa.alloc([3]f64, m.joints.len);
    const rot = try gpa.alloc(Mat, m.joints.len);
    defer gpa.free(rot);
    for (m.joints, 0..) |j, i| {
        var local = identity;
        var shift = j.offset;
        for (j.channels[0..j.n_channels], 0..) |c, k| {
            const x = v[j.first + k];
            switch (c) {
                .xpos => shift[0] += x,
                .ypos => shift[1] += x,
                .zpos => shift[2] += x,
                else => local = mul(local, rotation(c, x)),
            }
        }
        const p = j.parent orelse {
            rot[i] = local;
            out[i] = shift;
            continue;
        };
        rot[i] = mul(rot[p], local);
        const d = apply(rot[p], shift);
        out[i] = .{ out[p][0] + d[0], out[p][1] + d[1], out[p][2] + d[2] };
    }
    return out;
}

pub const Side = enum { left, right, center };

// `Left...`/`L` + capital (cmu: LHipJoint, LThumb), likewise right
pub fn side(name: []const u8) Side {
    const base = if (std.mem.lastIndexOfScalar(u8, name, ':')) |i| name[i + 1 ..] else name;
    if (std.mem.startsWith(u8, base, "Left")) return .left;
    if (std.mem.startsWith(u8, base, "Right")) return .right;
    if (base.len > 1 and std.ascii.isUpper(base[1])) {
        if (base[0] == 'L') return .left;
        if (base[0] == 'R') return .right;
    }
    return .center;
}

pub fn find(m: Motion, suffix: []const u8) ?usize {
    for (m.joints, 0..) |j, i| if (std.mem.endsWith(u8, j.name, suffix)) return i;
    return null;
}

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
pub fn strokes(gpa: std.mem.Allocator, m: Motion, joint: usize, min: f64) ![]Stroke {
    const n = m.frames;
    const rel = try gpa.alloc([3]f64, n);
    defer gpa.free(rel);
    const fwd = try gpa.alloc([2]f64, n);
    defer gpa.free(fwd);
    const root = try gpa.alloc([3]f64, n);
    defer gpa.free(root);
    for (0..n) |f| {
        const pos = try positions(gpa, m, f);
        defer gpa.free(pos);
        for (&rel[f], pos[joint], pos[0]) |*r, p, o| r.* = p - o;
        fwd[f] = forward(m, pos);
        root[f] = pos[0];
    }
    const still = try rest_positions(gpa, m);
    defer gpa.free(still);
    const tall = top(still) - floor(still);
    const speed = try gpa.alloc(f64, n);
    defer gpa.free(speed);
    speed[0] = 0;
    for (1..n) |f| {
        var d: f64 = 0;
        for (rel[f], rel[f - 1]) |a, b| d += (a - b) * (a - b);
        speed[f] = @sqrt(d) / m.frame_time / tall;
    }
    const half = frames_in(m, 0.05);
    const smooth = try gpa.alloc(f64, n);
    defer gpa.free(smooth);
    for (smooth, 0..) |*s, f| {
        const lo = f -| half;
        const hi = @min(n, f + half + 1);
        var sum: f64 = 0;
        for (speed[lo..hi]) |x| sum += x;
        s.* = sum / @as(f64, @floatFromInt(hi - lo));
    }
    const reach = frames_in(m, 0.15);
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

fn frames_in(m: Motion, seconds: f64) usize {
    return @max(1, @as(usize, @intFromFloat(@round(seconds / m.frame_time))));
}

pub const Facing = enum { down, up, right, left };

// where the pose lands: the root's ground point at the canvas `feet`, the rest skeleton
// `height` px from the feet to the top, the body turned to face `facing`
pub const View = struct {
    yaw: f64,
    ground: [2]f64,
    floor: f64,
    scale: f64,
    feet: [2]f64,

    // the same view with the ground point under `root` on the feet (a cycle in place)
    pub fn anchored(v: View, root: [3]f64) View {
        const g = turn(v, root);
        var out = v;
        out.ground = .{ g[0], g[2] };
        return out;
    }
};

// depth toward the viewer shows at this share (the game's 3/4 view draws bodies upright)
pub const depth_squash = 0.5;

// the body's forward on the ground (x, z), unit length: up x the hip line, from the
// shallowest left and right joints off the root's vertical (cmu: LHipJoint sits on the
// root, so LeftUpLeg); a skeleton without sides faces +z
pub fn forward(m: Motion, pos: []const [3]f64) [2]f64 {
    var pick = [2]?usize{ null, null };
    var depth = [2]usize{ std.math.maxInt(usize), std.math.maxInt(usize) };
    for (m.joints, pos, 0..) |j, p, i| {
        const s: usize = switch (side(j.name)) {
            .left => 0,
            .right => 1,
            .center => continue,
        };
        if (@abs(p[0] - pos[0][0]) + @abs(p[2] - pos[0][2]) < 1e-6) continue;
        var d: usize = 0;
        var at = j.parent;
        while (at) |k| : (at = m.joints[k].parent) d += 1;
        if (d >= depth[s]) continue;
        pick[s] = i;
        depth[s] = d;
    }
    const l = pick[0] orelse return .{ 0, 1 };
    const r = pick[1] orelse return .{ 0, 1 };
    const right = [2]f64{ pos[r][0] - pos[l][0], pos[r][2] - pos[l][2] };
    const n = @sqrt(right[0] * right[0] + right[1] * right[1]);
    if (n == 0) return .{ 0, 1 };
    return .{ right[1] / n, -right[0] / n };
}

// the view of frames `from` to `to` turned to `facing`: forward is the mean over those
// frames (a swing turns the hips through its target), the scale from the rest skeleton,
// the floor and the root's ground point from frame `from`
pub fn view_of(
    gpa: std.mem.Allocator,
    m: Motion,
    from: usize,
    to: usize,
    facing: Facing,
    height: f64,
    feet: [2]f64,
) !View {
    var fwd = [2]f64{ 0, 0 };
    for (from..to + 1) |f| {
        const pos = try positions(gpa, m, f);
        defer gpa.free(pos);
        const d = forward(m, pos);
        fwd = .{ fwd[0] + d[0], fwd[1] + d[1] };
    }
    const want: [2]f64 = switch (facing) {
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
        .right => .{ 1, 0 },
        .left => .{ -1, 0 },
    };
    const still = try rest_positions(gpa, m);
    defer gpa.free(still);
    const ref = try positions(gpa, m, from);
    defer gpa.free(ref);
    const tall = top(still) - floor(still);
    const v: View = .{
        .yaw = std.math.atan2(want[1], want[0]) - std.math.atan2(fwd[1], fwd[0]),
        .ground = .{ 0, 0 },
        .floor = floor(ref),
        .scale = if (tall > 0) height / tall else 1,
        .feet = feet,
    };
    return v.anchored(ref[0]);
}

fn floor(pos: []const [3]f64) f64 {
    var lo: f64 = std.math.inf(f64);
    for (pos) |p| lo = @min(lo, p[1]);
    return lo;
}

fn top(pos: []const [3]f64) f64 {
    var hi: f64 = -std.math.inf(f64);
    for (pos) |p| hi = @max(hi, p[1]);
    return hi;
}

// a point turned about the vertical axis by the view's yaw
fn turn(v: View, p: [3]f64) [3]f64 {
    const c = @cos(v.yaw);
    const s = @sin(v.yaw);
    return .{ p[0] * c - p[2] * s, p[1], p[0] * s + p[2] * c };
}

// canvas x, y of a world point, and its depth (larger: nearer the viewer)
pub fn project(v: View, p: [3]f64) [3]f64 {
    const t = turn(v, p);
    const gx = (t[0] - v.ground[0]) * v.scale;
    const gy = (t[2] - v.ground[1]) * v.scale * depth_squash;
    const h = (t[1] - v.floor) * v.scale;
    return .{ v.feet[0] + gx, v.feet[1] + gy - h, t[2] };
}

pub const Colors = struct { left: u8, right: u8, center: u8, hand: u8 };

// the bones (parent to joint) far to near in their side's color, the right hand marked
pub fn draw(
    gpa: std.mem.Allocator,
    px: []u8,
    w: usize,
    h: usize,
    m: Motion,
    screen: []const [3]f64,
    colors: Colors,
) !void {
    const order = try gpa.alloc(usize, m.joints.len);
    defer gpa.free(order);
    for (order, 0..) |*o, i| o.* = i;
    const Depth = struct {
        fn nearer(s: []const [3]f64, a: usize, b: usize) bool {
            return s[a][2] < s[b][2];
        }
    };
    std.mem.sort(usize, order, screen, Depth.nearer);
    for (order) |i| {
        const p = m.joints[i].parent orelse continue;
        var s = side(m.joints[i].name);
        if (s == .center) s = side(m.joints[p].name);
        const c = switch (s) {
            .left => colors.left,
            .right => colors.right,
            .center => colors.center,
        };
        line(px, w, h, screen[p], screen[i], c);
    }
    if (find(m, "RightHand")) |i| plot(px, w, h, screen[i][0], screen[i][1], colors.hand);
}

fn plot(px: []u8, w: usize, h: usize, x: f64, y: f64, c: u8) void {
    const ix = @round(x);
    const iy = @round(y);
    if (ix < 0 or iy < 0 or ix >= @as(f64, @floatFromInt(w))) return;
    if (iy >= @as(f64, @floatFromInt(h))) return;
    px[@as(usize, @intFromFloat(iy)) * w + @as(usize, @intFromFloat(ix))] = c;
}

fn line(px: []u8, w: usize, h: usize, a: [3]f64, b: [3]f64, c: u8) void {
    const steps: usize = @intFromFloat(@ceil(@max(@abs(b[0] - a[0]), @abs(b[1] - a[1]))));
    for (0..steps + 1) |k| {
        const n: f64 = @floatFromInt(@max(steps, 1));
        const t = @as(f64, @floatFromInt(k)) / n;
        plot(px, w, h, a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, c);
    }
}

// a stick figure facing +z, right arm raised forward in frame 1
const sample =
    \\HIERARCHY
    \\ROOT Hips
    \\{
    \\  OFFSET 0 0 0
    \\  CHANNELS 6 Xposition Yposition Zposition Zrotation Xrotation Yrotation
    \\  JOINT LeftUpLeg
    \\  {
    \\    OFFSET 1 0 0
    \\    CHANNELS 3 Zrotation Xrotation Yrotation
    \\    End Site
    \\    {
    \\      OFFSET 0 -9 0
    \\    }
    \\  }
    \\  JOINT RightUpLeg
    \\  {
    \\    OFFSET -1 0 0
    \\    CHANNELS 3 Zrotation Xrotation Yrotation
    \\    End Site
    \\    {
    \\      OFFSET 0 -9 0
    \\    }
    \\  }
    \\  JOINT Spine
    \\  {
    \\    OFFSET 0 1 0
    \\    CHANNELS 3 Zrotation Xrotation Yrotation
    \\    JOINT Head
    \\    {
    \\      OFFSET 0 7 0
    \\      CHANNELS 3 Zrotation Xrotation Yrotation
    \\      End Site
    \\      {
    \\        OFFSET 0 2 0
    \\      }
    \\    }
    \\    JOINT RightArm
    \\    {
    \\      OFFSET -2 6 0
    \\      CHANNELS 3 Zrotation Xrotation Yrotation
    \\      JOINT RightForeArm
    \\      {
    \\        OFFSET 0 -3 0
    \\        CHANNELS 3 Zrotation Xrotation Yrotation
    \\        JOINT RightHand
    \\        {
    \\          OFFSET 0 -3 0
    \\          CHANNELS 3 Zrotation Xrotation Yrotation
    \\        }
    \\      }
    \\    }
    \\  }
    \\}
    \\MOTION
    \\Frames: 2
    \\Frame Time: 0.0083333
    \\0 9 0 0 0 0  0 0 0  0 0 0  0 0 0  0 0 0  0 0 0  0 0 0  0 0 0
    \\0 9 0 0 0 0  0 0 0  0 0 0  0 0 0  0 0 0  0 -90 0  0 0 0  0 0 0
;

test "parse: joints in order with end sites, channels counted, frames read" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const m = try parse(arena.allocator(), sample);
    try std.testing.expectEqual(@as(usize, 11), m.joints.len);
    try std.testing.expectEqualStrings("LeftUpLeg_end", m.joints[2].name);
    try std.testing.expectEqual(@as(usize, 27), m.channels);
    try std.testing.expectEqual(@as(usize, 2), m.frames);
    try std.testing.expectError(error.Bvh, parse(arena.allocator(), "HIERARCHY ROOT"));
}

test "forward kinematics: the arm hangs, then points forward after -90 about x" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const m = try parse(a, sample);
    const hand = find(m, "RightHand").?;
    const rest = try positions(a, m, 0);
    try std.testing.expectEqual([3]f64{ -2, 10, 0 }, .{
        @round(rest[hand][0]), @round(rest[hand][1]), @round(rest[hand][2]),
    });
    const up = try positions(a, m, 1);
    // rotating the hanging arm -90 about x swings it toward +z (forward)
    try std.testing.expectApproxEqAbs(@as(f64, 16), up[hand][1], 1e-9);
    try std.testing.expectApproxEqAbs(@as(f64, 6), up[hand][2], 1e-9);
}

test "view: feet on the canvas spot, the body scaled to the height, facing turned" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const m = try parse(a, sample);
    const pos = try positions(a, m, 1);
    const feet = [2]f64{ 24, 40 };
    const down = try view_of(a, m, 1, 1, .down, 30, feet);
    const foot = project(down, pos[2]);
    try std.testing.expectApproxEqAbs(@as(f64, 40), foot[1], 1e-9);
    const right = try view_of(a, m, 1, 1, .right, 30, feet);
    // facing right, the arm held forward reaches right of the hips
    const hand = project(right, pos[find(m, "RightHand").?]);
    try std.testing.expect(hand[0] > feet[0] + 8);
    const head = project(down, pos[find(m, "Head_end").?]);
    try std.testing.expectApproxEqAbs(@as(f64, 10), head[1], 1e-9);
    // in place: the hips moved 5 forward (down on screen), anchored they stay put
    var moved = pos[0];
    moved[2] += 5;
    try std.testing.expect(project(down, moved)[1] > project(down, pos[0])[1] + 3);
    const still = project(down.anchored(moved), moved);
    try std.testing.expectApproxEqAbs(project(down, pos[0])[1], still[1], 1e-9);
}

// the head of a real cmu file (cgspeed's bvh of 02_07), trimmed to the legs: the hip
// joints sit on the root, rotations go z y x, the frame time has no leading zero; frame 0
// is the rest pose, frame 1 has the hips turned 90 degrees about y
const cmu_head =
    \\HIERARCHY
    \\ROOT Hips
    \\{
    \\  OFFSET 0.00000 0.00000 0.00000
    \\  CHANNELS 6 Xposition Yposition Zposition Zrotation Yrotation Xrotation
    \\  JOINT LHipJoint
    \\  {
    \\    OFFSET 0 0 0
    \\    CHANNELS 3 Zrotation Yrotation Xrotation
    \\    JOINT LeftUpLeg
    \\    {
    \\      OFFSET 1.65674 -1.80282 0.62477
    \\      CHANNELS 3 Zrotation Yrotation Xrotation
    \\      End Site
    \\      {
    \\        OFFSET 2.59720 -7.13576 0.00000
    \\      }
    \\    }
    \\  }
    \\  JOINT RHipJoint
    \\  {
    \\    OFFSET 0 0 0
    \\    CHANNELS 3 Zrotation Yrotation Xrotation
    \\    JOINT RightUpLeg
    \\    {
    \\      OFFSET -1.61070 -1.80282 0.62476
    \\      CHANNELS 3 Zrotation Yrotation Xrotation
    \\      End Site
    \\      {
    \\        OFFSET -2.59502 -7.12977 0.00000
    \\      }
    \\    }
    \\  }
    \\}
    \\MOTION
    \\Frames: 2
    \\Frame Time: .0083333
    \\9.9324 17.6232 -3.5891 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
    \\9.9324 17.6232 -3.5891 0 90 0 0 0 0 0 0 0 0 0 0 0 0 0
;

test "cmu: facing from the legs past the zero offset hip joints, leading dot frame time" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const m = try parse(a, cmu_head);
    try std.testing.expectApproxEqAbs(@as(f64, 1.0 / 120.0), m.frame_time, 1e-6);
    const still = forward(m, try positions(a, m, 0));
    try std.testing.expectApproxEqAbs(@as(f64, 1), still[1], 1e-2);
    // turned +90 about y the body faces +x (the old hip line, both hip joints on the
    // root, had no direction)
    const turned = forward(m, try positions(a, m, 1));
    try std.testing.expectApproxEqAbs(@as(f64, 1), turned[0], 1e-2);
    try std.testing.expectApproxEqAbs(@as(f64, 0), turned[1], 1e-2);
}

test "strokes: one fast arm raise between still frames, its travel forward and up" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    var m = try parse(a, sample);
    const frames = 60;
    const values = try a.alloc(f64, frames * m.channels);
    // the right arm's x rotation (its second channel): still, 0 to -90 in frames 20 to 30
    // (smoothed over 0.1 s the fast part spreads 6 frames each way)
    const arm_x = m.joints[find(m, "RightArm").?].first + 1;
    for (0..frames) |f| {
        const v = values[f * m.channels ..][0..m.channels];
        @memcpy(v, m.frame(0));
        v[arm_x] = -90 * @min(1, @as(f64, @floatFromInt(f -| 20)) / 10);
    }
    m.values = values;
    m.frames = frames;
    const s = try strokes(a, m, find(m, "RightHand").?, 0.5);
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

test "side: left and right by name, cmu short forms, rig prefixes" {
    try std.testing.expectEqual(Side.left, side("LeftForeArm"));
    try std.testing.expectEqual(Side.left, side("LHipJoint"));
    try std.testing.expectEqual(Side.right, side("mixamorig:RightHand"));
    try std.testing.expectEqual(Side.center, side("LowerBack"));
}

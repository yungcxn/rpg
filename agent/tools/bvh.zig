// bvh motion capture for pose guides: the joint tree, forward kinematics per frame, and a
// projection into the game's view (a point at ground x, y and height h shows at x, y - h;
// depth toward the viewer squashed) scaled to the player. std only.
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
    const out = try gpa.alloc([3]f64, m.joints.len);
    const rot = try gpa.alloc(Mat, m.joints.len);
    defer gpa.free(rot);
    const v = m.frame(f);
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

pub const Facing = enum { down, up, right, left };

// where the pose lands: the root's ground point at the canvas `feet`, `height` px from the
// feet to the top joint at the reference frame, the body turned to face `facing`
pub const View = struct {
    yaw: f64,
    ground: [2]f64,
    floor: f64,
    scale: f64,
    feet: [2]f64,
};

// depth toward the viewer shows at this share (the game's 3/4 view draws bodies upright)
pub const depth_squash = 0.5;

// the view that turns frame f's body (hips left to right, y up) to `facing`
pub fn view_of(m: Motion, pos: []const [3]f64, facing: Facing, height: f64, feet: [2]f64) View {
    var l: ?usize = null;
    var r: ?usize = null;
    for (m.joints, 0..) |j, i| {
        if (j.parent != 0) continue;
        switch (side(j.name)) {
            .left => l = l orelse i,
            .right => r = r orelse i,
            .center => {},
        }
    }
    // forward = up x right
    var fwd = [2]f64{ 0, 1 };
    if (l != null and r != null) {
        const right = [2]f64{ pos[r.?][0] - pos[l.?][0], pos[r.?][2] - pos[l.?][2] };
        fwd = .{ right[1], -right[0] };
    }
    const want: [2]f64 = switch (facing) {
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
        .right => .{ 1, 0 },
        .left => .{ -1, 0 },
    };
    var lo: f64 = std.math.inf(f64);
    var hi: f64 = -std.math.inf(f64);
    for (pos) |p| {
        lo = @min(lo, p[1]);
        hi = @max(hi, p[1]);
    }
    var v: View = .{
        .yaw = std.math.atan2(want[1], want[0]) - std.math.atan2(fwd[1], fwd[0]),
        .ground = .{ 0, 0 },
        .floor = lo,
        .scale = if (hi > lo) height / (hi - lo) else 1,
        .feet = feet,
    };
    const g = turn(v, pos[0]);
    v.ground = .{ g[0], g[2] };
    return v;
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
    const down = view_of(m, pos, .down, 30, feet);
    const foot = project(down, pos[2]);
    try std.testing.expectApproxEqAbs(@as(f64, 40), foot[1], 1e-9);
    const right = view_of(m, pos, .right, 30, feet);
    // facing right, the arm held forward reaches right of the hips
    const hand = project(right, pos[find(m, "RightHand").?]);
    try std.testing.expect(hand[0] > feet[0] + 8);
    const top = project(down, pos[find(m, "Head_end").?]);
    try std.testing.expectApproxEqAbs(@as(f64, 10), top[1], 1e-9);
}

test "side: left and right by name, cmu short forms, rig prefixes" {
    try std.testing.expectEqual(Side.left, side("LeftForeArm"));
    try std.testing.expectEqual(Side.left, side("LHipJoint"));
    try std.testing.expectEqual(Side.right, side("mixamorig:RightHand"));
    try std.testing.expectEqual(Side.center, side("LowerBack"));
}

//! bvh motion capture: the joint tree, forward kinematics, the body's facing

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

    pub fn frame(self: Motion, index: usize) []const f64 {
        return self.values[index * self.channels ..][0..self.channels];
    }
};

// joints in file order (parents first); end sites are joints named `<parent>_end`
pub fn parse(gpa: std.mem.Allocator, text: []const u8) !Motion {
    var words = std.mem.tokenizeAny(u8, text, " \t\r\n");
    var joints: std.ArrayList(Joint) = .empty;
    var stack: std.ArrayList(usize) = .empty;
    defer stack.deinit(gpa);
    var channels: usize = 0;
    try expect(&words, "HIERARCHY");
    while (words.next()) |word| {
        if (eql(word, "ROOT") or eql(word, "JOINT") or eql(word, "End")) {
            const end = eql(word, "End");
            const name_word = words.next() orelse return error.Bvh;
            const parent: ?usize = if (stack.items.len > 0) stack.getLast() else null;
            const name = if (end)
                try std.fmt.allocPrint(gpa, "{s}_end", .{joints.items[parent.?].name})
            else
                name_word;
            try expect(&words, "{");
            try expect(&words, "OFFSET");
            var j: Joint = .{ .name = name, .parent = parent, .offset = undefined };
            for (&j.offset) |*o| o.* = try number(&words);
            if (!end) {
                try expect(&words, "CHANNELS");
                j.n_channels = @intFromFloat(try number(&words));
                if (j.n_channels > 6) return error.Bvh;
                j.first = channels;
                channels += j.n_channels;
                for (j.channels[0..j.n_channels]) |*c| c.* = try channel(words.next());
            }
            try joints.append(gpa, j);
            try stack.append(gpa, joints.items.len - 1);
        } else if (eql(word, "}")) {
            _ = stack.pop() orelse return error.Bvh;
        } else if (eql(word, "MOTION")) break else return error.Bvh;
    }
    try expect(&words, "Frames:");
    const frames: usize = @intFromFloat(try number(&words));
    try expect(&words, "Frame");
    try expect(&words, "Time:");
    const frame_time = try number(&words);
    if (!(frame_time > 0)) return error.Bvh;
    const values = try gpa.alloc(f64, frames * channels);
    for (values) |*v| v.* = try number(&words);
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

fn expect(words: anytype, word: []const u8) !void {
    if (!eql(words.next() orelse return error.Bvh, word)) return error.Bvh;
}

fn number(words: anytype) !f64 {
    return std.fmt.parseFloat(f64, words.next() orelse return error.Bvh) catch error.Bvh;
}

fn channel(word: ?[]const u8) !Channel {
    const names = [_][]const u8{
        "Xposition", "Yposition", "Zposition", "Xrotation", "Yrotation", "Zrotation",
    };
    const w = word orelse return error.Bvh;
    for (names, 0..) |n, i| if (eql(w, n)) return @fromBackingInt(@intCast(i));
    return error.Bvh;
}

const identity: [3][3]f64 = .{ .{ 1, 0, 0 }, .{ 0, 1, 0 }, .{ 0, 0, 1 } };

fn mul(a: [3][3]f64, b: [3][3]f64) [3][3]f64 {
    var out: [3][3]f64 = undefined;
    for (0..3) |r| for (0..3) |c| {
        out[r][c] = a[r][0] * b[0][c] + a[r][1] * b[1][c] + a[r][2] * b[2][c];
    };
    return out;
}

fn apply(m: [3][3]f64, v: [3]f64) [3]f64 {
    var out: [3]f64 = undefined;
    for (0..3) |r| out[r] = m[r][0] * v[0] + m[r][1] * v[1] + m[r][2] * v[2];
    return out;
}

fn rotation(axis: Channel, deg: f64) [3][3]f64 {
    const a = deg * std.math.pi / 180;
    const c = @cos(a);
    const s = @sin(a);
    return switch (axis) {
        .xrot => .{ .{ 1, 0, 0 }, .{ 0, c, -s }, .{ 0, s, c } },
        .yrot => .{ .{ c, 0, s }, .{ 0, 1, 0 }, .{ -s, 0, c } },
        .zrot => .{ .{ c, -s, 0 }, .{ s, c, 0 }, .{ 0, 0, 1 } },
        .xpos, .ypos, .zpos => identity,
    };
}

// world positions of every joint at frame f (y up); rotations apply in channel order
pub fn positions(gpa: std.mem.Allocator, motion: Motion, frame_index: usize) ![][3]f64 {
    return solve(gpa, motion, motion.frame(frame_index));
}

// the skeleton with every channel at zero (cmu: a t pose, standing height)
pub fn rest_positions(gpa: std.mem.Allocator, motion: Motion) ![][3]f64 {
    const zero = try gpa.alloc(f64, motion.channels);
    defer gpa.free(zero);
    @memset(zero, 0);
    return solve(gpa, motion, zero);
}

fn solve(gpa: std.mem.Allocator, motion: Motion, v: []const f64) ![][3]f64 {
    const out = try gpa.alloc([3]f64, motion.joints.len);
    const rot = try gpa.alloc([3][3]f64, motion.joints.len);
    defer gpa.free(rot);
    for (motion.joints, 0..) |j, i| {
        var local = identity;
        var shift = j.offset;
        for (j.channels[0..j.n_channels], 0..) |c, k| {
            const x = v[j.first + k];
            switch (c) {
                .xpos => shift[0] += x,
                .ypos => shift[1] += x,
                .zpos => shift[2] += x,
                .xrot, .yrot, .zrot => local = mul(local, rotation(c, x)),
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

pub fn find(motion: Motion, suffix: []const u8) ?usize {
    for (motion.joints, 0..) |j, i| if (std.mem.endsWith(u8, j.name, suffix)) return i;
    return null;
}

// the body's forward on the ground (x, z), unit length: up x the hip line, from the
// shallowest left and right joints off the root's vertical (cmu: LHipJoint sits on the
// root, so LeftUpLeg); a skeleton without sides faces +z
pub fn forward(motion: Motion, pos: []const [3]f64) [2]f64 {
    var pick = [2]?usize{ null, null };
    var depth = [2]usize{ std.math.maxInt(usize), std.math.maxInt(usize) };
    for (motion.joints, pos, 0..) |j, p, i| {
        const s: usize = switch (side(j.name)) {
            .left => 0,
            .right => 1,
            .center => continue,
        };
        if (@abs(p[0] - pos[0][0]) + @abs(p[2] - pos[0][2]) < 1e-6) continue;
        var d: usize = 0;
        var at = j.parent;
        while (at) |k| : (at = motion.joints[k].parent) d += 1;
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

pub fn floor(pos: []const [3]f64) f64 {
    var lo: f64 = std.math.inf(f64);
    for (pos) |p| lo = @min(lo, p[1]);
    return lo;
}

fn top(pos: []const [3]f64) f64 {
    var hi: f64 = -std.math.inf(f64);
    for (pos) |p| hi = @max(hi, p[1]);
    return hi;
}

// the rest skeleton from its lowest to its highest joint (the unit of strokes and views)
pub fn rest_height(gpa: std.mem.Allocator, motion: Motion) !f64 {
    const still = try rest_positions(gpa, motion);
    defer gpa.free(still);
    return top(still) - floor(still);
}

// a stick figure facing +z, right arm raised forward in frame 1 (the tests' motion)
pub const sample =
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
    const motion = try parse(arena.allocator(), sample);
    try std.testing.expectEqual(@as(usize, 11), motion.joints.len);
    try std.testing.expectEqualStrings("LeftUpLeg_end", motion.joints[2].name);
    try std.testing.expectEqual(@as(usize, 27), motion.channels);
    try std.testing.expectEqual(@as(usize, 2), motion.frames);
    try std.testing.expectError(error.Bvh, parse(arena.allocator(), "HIERARCHY ROOT"));
}

test "forward kinematics: the arm hangs, then points forward after -90 about x" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();
    const motion = try parse(allocator, sample);
    const hand = find(motion, "RightHand").?;
    const rest = try positions(allocator, motion, 0);
    try std.testing.expectEqual([3]f64{ -2, 10, 0 }, .{
        @round(rest[hand][0]), @round(rest[hand][1]), @round(rest[hand][2]),
    });
    const up = try positions(allocator, motion, 1);
    // rotating the hanging arm -90 about x swings it toward +z (forward)
    try std.testing.expectApproxEqAbs(@as(f64, 16), up[hand][1], 1e-9);
    try std.testing.expectApproxEqAbs(@as(f64, 6), up[hand][2], 1e-9);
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
    const allocator = arena.allocator();
    const motion = try parse(allocator, cmu_head);
    try std.testing.expectApproxEqAbs(@as(f64, 1.0 / 120.0), motion.frame_time, 1e-6);
    const still = forward(motion, try positions(allocator, motion, 0));
    try std.testing.expectApproxEqAbs(@as(f64, 1), still[1], 1e-2);
    // turned +90 about y the body faces +x (the old hip line, both hip joints on the
    // root, had no direction)
    const turned = forward(motion, try positions(allocator, motion, 1));
    try std.testing.expectApproxEqAbs(@as(f64, 1), turned[0], 1e-2);
    try std.testing.expectApproxEqAbs(@as(f64, 0), turned[1], 1e-2);
}

test "side: left and right by name, cmu short forms, rig prefixes" {
    try std.testing.expectEqual(Side.left, side("LeftForeArm"));
    try std.testing.expectEqual(Side.left, side("LHipJoint"));
    try std.testing.expectEqual(Side.right, side("mixamorig:RightHand"));
    try std.testing.expectEqual(Side.center, side("LowerBack"));
}

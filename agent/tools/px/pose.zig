const std = @import("std");
const draw = @import("../draw.zig");
const bvh = @import("../bvh.zig");
const cli = @import("../cli.zig");
const Grid = @import("../Grid.zig");
const Ctx = @import("Ctx.zig");
const args = @import("args.zig");

const pose_height = 29;

const pose_size = 48;

const pose_feet = [2]f64{ 24, 40 };

fn print_strokes(gpa: std.mem.Allocator, out: *std.Io.Writer, m: bvh.Motion, min: f64) !void {
    const hand = bvh.find(m, "RightHand") orelse return error.Usage;
    const s = try bvh.strokes(gpa, m, hand, min);
    try out.print("# from to peak frames fast speed(h/s) forward right up (h) turn(deg, +left)" ++
        " way, hips step dip (h)\n", .{});
    const ways = [3][2][]const u8{ .{ "in", "out" }, .{ "left", "right" }, .{ "down", "up" } };
    for (s) |k| {
        var axis: usize = 0;
        for (1..3) |i| if (@abs(k.travel[i]) > @abs(k.travel[axis])) {
            axis = i;
        };
        const way = ways[axis][@intFromBool(k.travel[axis] > 0)];
        const fmt = "{d} {d} {d} {d} {d}-{d} {d:.2} {d:.2} {d:.2} {d:.2} {d:.0} {s}," ++
            " {d:.2} {d:.2}\n";
        try out.print(fmt, .{
            k.from,      k.to,        k.peak,      k.to - k.from, k.fast[0], k.fast[1], k.speed,
            k.travel[0], k.travel[1], k.travel[2], k.turn,        way,       k.step,    k.dip,
        });
    }
}

fn pose(
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    m: bvh.Motion,
    facing: bvh.Facing,
    frames: []const usize,
    in_place: bool,
) !Grid {
    const last = frames[frames.len - 1];
    const v = try bvh.view_of(gpa, m, frames[0], last, facing, pose_height, pose_feet);
    try out.print("# source frames", .{});
    for (frames) |f| try out.print(" {d}", .{f});
    try out.print("\n", .{});
    const w = pose_size * frames.len;
    const px = try gpa.alloc(u8, w * pose_size);
    @memset(px, 0);
    const frame = try gpa.alloc(u8, pose_size * pose_size);
    const screen = try gpa.alloc([3]f64, m.joints.len);
    const colors: bvh.Colors = .{
        .left = Grid.glyph_index('b').?,
        .right = Grid.glyph_index('r').?,
        .center = Grid.glyph_index('g').?,
        .hand = Grid.glyph_index('W').?,
    };
    const hand = bvh.find(m, "RightHand");
    const elbow = bvh.find(m, "RightForeArm");
    for (frames, 0..) |f, k| {
        const pos = try bvh.positions(gpa, m, f);
        const at = if (in_place) v.anchored(pos[0]) else v;
        for (pos, screen) |p, *s| s.* = bvh.project(at, p);
        @memset(frame, 0);
        try bvh.draw(gpa, frame, pose_size, pose_size, m, screen, colors);
        for (0..pose_size) |y| {
            const row = frame[y * pose_size ..][0..pose_size];
            @memcpy(px[y * w + k * pose_size ..][0..pose_size], row);
        }
        if (hand != null and elbow != null) {
            const hp = screen[hand.?];
            const ep = screen[elbow.?];
            const deg = std.math.atan2(hp[1] - ep[1], hp[0] - ep[0]) * 180 / std.math.pi;
            try out.print("# frame hand {d:.0} {d:.0} ang {d:.0}\n", .{ hp[0], hp[1], deg });
        }
    }
    return .{ .w = w, .h = pose_size, .px = px };
}

pub fn command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    const io = c.io;
    const cwd = std.Io.Dir.cwd();
    if (a.len < 2 or a.len > 6) return args.usage(out);
    const text = try cwd.readFileAlloc(io, a[0], arena, .unlimited);
    const m = try bvh.parse(arena, text);
    if (std.mem.eql(u8, a[1], "info")) {
        try out.print("frames {d}, {d:.4} s each, joints:", .{ m.frames, m.frame_time });
        for (m.joints) |j| try out.print(" {s}", .{j.name});
        try out.print("\n", .{});
        return;
    }
    if (std.mem.eql(u8, a[1], "strokes")) {
        const min = if (a.len > 2) try cli.float(f64, a[2]) else 0.8;
        return print_strokes(arena, out, m, min);
    }
    if (a.len < 4) return args.usage(out);
    const facing = std.meta.stringToEnum(bvh.Facing, a[1]) orelse return args.usage(out);
    var frames: std.ArrayList(usize) = .empty;
    const keys = std.mem.eql(u8, a[2], "keys");
    if (keys) {
        var it = std.mem.splitScalar(u8, a[3], ',');
        while (it.next()) |f| try frames.append(arena, try cli.number(usize, f));
    } else {
        if (a.len < 5) return args.usage(out);
        const from = try cli.number(usize, a[2]);
        const to = try cli.number(usize, a[3]);
        const count = try cli.number(usize, a[4]);
        if (count == 0 or from > to) return args.usage(out);
        for (0..count) |k| {
            const step = if (count == 1) 0 else (to - from) * k / (count - 1);
            try frames.append(arena, from + step);
        }
    }
    const opt: usize = if (keys) 4 else 5;
    const in_place = a.len == opt + 1 and std.mem.eql(u8, a[opt], "inplace");
    if (a.len != opt + @intFromBool(in_place)) return args.usage(out);
    const f = frames.items;
    if (!std.sort.isSorted(usize, f, {}, std.sort.asc(usize))) return args.usage(out);
    if (f[f.len - 1] >= m.frames) return args.usage(out);
    try Grid.print(out, try pose(arena, out, m, facing, f, in_place));
}

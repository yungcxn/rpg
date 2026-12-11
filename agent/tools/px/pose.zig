//! px pose: mocap pose guides from a bvh file

const std = @import("std");
const draw = @import("art").draw;
const bvh = @import("../bvh.zig");
const cli = @import("art").cli;
const Grid = @import("art").Grid;
const Ctx = @import("Ctx.zig");
const args = @import("args.zig");
const overlay = @import("art").overlay;

// FIXME: draw and args are imported and never used; the frames joined side by side below are
// the strip join of compose.zig and tools/art/blade.zig again
const pose_height = 29;

const default_min_speed = 0.8;

const pose_size = overlay.overlay_px;

const pose_feet = [2]f64{ overlay.overlay_px / 2, overlay.overlay_feet };

fn print_strokes(gpa: std.mem.Allocator, out: *std.Io.Writer, motion: bvh.Motion, min: f64) !void {
    const hand = bvh.find(motion, "RightHand") orelse return error.Usage;
    const found = try bvh.strokes(gpa, motion, hand, min);
    try out.print("# from to peak frames fast speed(h/s) forward right up (h) turn(deg, +left)" ++
        " way, hips step dip (h)\n", .{});
    const ways = [3][2][]const u8{ .{ "in", "out" }, .{ "left", "right" }, .{ "down", "up" } };
    for (found) |stroke| {
        var axis: usize = 0;
        for (1..3) |i| if (@abs(stroke.travel[i]) > @abs(stroke.travel[axis])) {
            axis = i;
        };
        const way = ways[axis][@intFromBool(stroke.travel[axis] > 0)];
        const fmt = "{d} {d} {d} {d} {d}-{d} {d:.2} {d:.2} {d:.2} {d:.2} {d:.0} {s}," ++
            " {d:.2} {d:.2}\n";
        try out.print(fmt, .{
            stroke.from,      stroke.to,        stroke.peak,  stroke.to - stroke.from,
            stroke.fast[0],   stroke.fast[1],   stroke.speed, stroke.travel[0],
            stroke.travel[1], stroke.travel[2], stroke.turn,  way,
            stroke.step,      stroke.dip,
        });
    }
}

fn pose(
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    motion: bvh.Motion,
    facing: bvh.Facing,
    frames: []const usize,
    in_place: bool,
) !Grid {
    const last = frames[frames.len - 1];
    const view = try bvh.view_of(gpa, motion, frames[0], last, facing, pose_height, pose_feet);
    try out.print("# source frames", .{});
    for (frames) |source_frame| try out.print(" {d}", .{source_frame});
    try out.print("\n", .{});
    const w = pose_size * frames.len;
    const px = try gpa.alloc(u8, w * pose_size);
    @memset(px, 0);
    const frame = try gpa.alloc(u8, pose_size * pose_size);
    const screen = try gpa.alloc([3]f64, motion.joints.len);
    const colors: bvh.Colors = .{
        .left = Grid.glyph_index('b').?,
        .right = Grid.glyph_index('r').?,
        .center = Grid.glyph_index('g').?,
        .hand = Grid.glyph_index('W').?,
    };
    const hand = bvh.find(motion, "RightHand");
    const elbow = bvh.find(motion, "RightForeArm");
    for (frames, 0..) |source_frame, k| {
        const pos = try bvh.positions(gpa, motion, source_frame);
        const at = if (in_place) view.anchored(pos[0]) else view;
        for (pos, screen) |joint, *dest| dest.* = bvh.project(at, joint);
        @memset(frame, 0);
        try bvh.draw(gpa, frame, pose_size, pose_size, motion, screen, colors);
        for (0..pose_size) |y| {
            const row = frame[y * pose_size ..][0..pose_size];
            @memcpy(px[y * w + k * pose_size ..][0..pose_size], row);
        }
        if (hand != null and elbow != null) {
            const hand_pos = screen[hand.?];
            const elbow_pos = screen[elbow.?];
            const dx = hand_pos[0] - elbow_pos[0];
            const dy = hand_pos[1] - elbow_pos[1];
            const deg = std.math.atan2(dy, dx) * 180 / std.math.pi;
            try out.print("# frame hand {d:.0} {d:.0} ang {d:.0}\n", .{
                hand_pos[0], hand_pos[1], deg,
            });
        }
    }
    return .{ .w = w, .h = pose_size, .px = px };
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    if (words.len < 2 or words.len > 6) return error.Usage;
    const text = try cwd.readFileAlloc(io, words[0], arena, .unlimited);
    const motion = try bvh.parse(arena, text);
    if (std.mem.eql(u8, words[1], "info")) {
        try out.print("frames {d}, {d:.4} s each, joints:", .{ motion.frames, motion.frame_time });
        for (motion.joints) |j| try out.print(" {s}", .{j.name});
        try out.print("\n", .{});
        return;
    }
    if (std.mem.eql(u8, words[1], "strokes")) {
        const min = if (words.len > 2) try cli.float(f64, words[2]) else default_min_speed;
        return print_strokes(arena, out, motion, min);
    }
    if (words.len < 4) return error.Usage;
    const facing = std.meta.stringToEnum(bvh.Facing, words[1]) orelse return error.Usage;
    var frames: std.ArrayList(usize) = .empty;
    const keys = std.mem.eql(u8, words[2], "keys");
    if (keys) {
        var it = std.mem.splitScalar(u8, words[3], ',');
        while (it.next()) |key| try frames.append(arena, try cli.number(usize, key));
    } else {
        if (words.len < 5) return error.Usage;
        const from = try cli.number(usize, words[2]);
        const to = try cli.number(usize, words[3]);
        const count = try cli.number(usize, words[4]);
        if (count == 0 or from > to) return error.Usage;
        for (0..count) |k| {
            const step = if (count == 1) 0 else (to - from) * k / (count - 1);
            try frames.append(arena, from + step);
        }
    }
    const args_end: usize = if (keys) 4 else 5;
    const in_place = words.len == args_end + 1 and std.mem.eql(u8, words[args_end], "inplace");
    if (words.len != args_end + @intFromBool(in_place)) return error.Usage;
    const sources = frames.items;
    if (!std.sort.isSorted(usize, sources, {}, std.sort.asc(usize))) return error.Usage;
    if (sources[sources.len - 1] >= motion.frames) return error.Usage;
    try Grid.print(out, try pose(arena, out, motion, facing, sources, in_place));
}

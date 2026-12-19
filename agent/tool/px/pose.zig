//! px pose: mocap pose guides from a bvh file

const std = @import("std");
const bvh = @import("bvh.zig");
const BvhView = @import("bvh/View.zig");
const stroke = @import("bvh/stroke.zig");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const art = @import("art");

const pose_height = 29;

const default_min_speed = 0.8;

const pose_feet = [2]f64{ art.overlay.px / 2, art.overlay.feet };

fn print_strokes(gpa: std.mem.Allocator, out: *std.Io.Writer, motion: bvh.Motion, min: f64) !void {
    const hand = bvh.find(motion, "RightHand") orelse return error.Usage;
    const found = try stroke.strokes(gpa, motion, hand, min);
    try out.print("# from to peak frames fast speed(h/s) forward right up (h) turn(deg, +left)" ++
        " way, hips step dip (h)\n", .{});
    const ways = [3][2][]const u8{ .{ "in", "out" }, .{ "left", "right" }, .{ "down", "up" } };
    for (found) |bone_stroke| {
        var axis: usize = 0;
        for (1..3) |i| if (@abs(bone_stroke.travel[i]) > @abs(bone_stroke.travel[axis])) {
            axis = i;
        };
        const way = ways[axis][@intFromBool(bone_stroke.travel[axis] > 0)];
        const fmt = "{d} {d} {d} {d} {d}-{d} {d:.2} {d:.2} {d:.2} {d:.2} {d:.0} {s}," ++
            " {d:.2} {d:.2}\n";
        try out.print(fmt, .{
            bone_stroke.from,                  bone_stroke.to,        bone_stroke.peak,
            bone_stroke.to - bone_stroke.from, bone_stroke.fast[0],   bone_stroke.fast[1],
            bone_stroke.speed,                 bone_stroke.travel[0], bone_stroke.travel[1],
            bone_stroke.travel[2],             bone_stroke.turn,      way,
            bone_stroke.step,                  bone_stroke.dip,
        });
    }
}

fn pose(
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    motion: bvh.Motion,
    facing: BvhView.Facing,
    frames: []const usize,
    in_place: bool,
) !art.Grid {
    const last = frames[frames.len - 1];
    const view = try BvhView.of(gpa, motion, frames[0], last, facing, pose_height, pose_feet);
    try out.print("# source frames", .{});
    for (frames) |source_frame| try out.print(" {d}", .{source_frame});
    try out.print("\n", .{});
    const cell = art.overlay.px;
    const strip = try art.Grid.init(gpa, cell * frames.len, cell);
    const frame = try art.Grid.init(gpa, cell, cell);
    const screen = try gpa.alloc([3]f64, motion.joints.len);
    const colors: BvhView.Colors = .{
        .left = .blue,
        .right = .red,
        .center = .green,
        .hand = .snow,
    };
    const hand = bvh.find(motion, "RightHand");
    const elbow = bvh.find(motion, "RightForeArm");
    for (frames, 0..) |source_frame, k| {
        const pos = try bvh.positions(gpa, motion, source_frame);
        const at = if (in_place) view.anchored(pos[0]) else view;
        for (pos, screen) |joint, *dest| dest.* = at.project(joint);
        @memset(frame.px, 0);
        try BvhView.draw(gpa, frame, motion, screen, colors);
        strip.blit(frame, @intCast(k * cell), 0);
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
    return strip;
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
        const min = if (words.len > 2) try art.cli.float(f64, words[2]) else default_min_speed;
        return print_strokes(arena, out, motion, min);
    }
    if (words.len < 4) return error.Usage;
    const facing = std.meta.stringToEnum(BvhView.Facing, words[1]) orelse return error.Usage;
    var frames: std.ArrayList(usize) = .empty;
    const keys = std.mem.eql(u8, words[2], "keys");
    if (keys) {
        var tokens = std.mem.splitScalar(u8, words[3], ',');
        while (tokens.next()) |key| try frames.append(arena, try art.cli.number(usize, key));
    } else {
        if (words.len < 5) return error.Usage;
        const from = try art.cli.number(usize, words[2]);
        const to = try art.cli.number(usize, words[3]);
        const count = try art.cli.number(usize, words[4]);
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
    try art.Grid.print(out, try pose(arena, out, motion, facing, sources, in_place));
}

pub const commands = [_]PxCommand{
    .{
        .name = "pose",
        .args = "<bvh> info | <bvh> strokes [min] | <bvh> <down|up|right|left> <from> <to> " ++
            "<count> [inplace] | <bvh> <facing> keys <f1,f2,..> [inplace]",
        .help =
        \\mocap pose guides (`bvh.zig`): `count` frames from `from` to `to` (or the listed key
        \\frames, ascending) as 48x48 stick figures (left limbs blue, right red, spine green,
        \\right hand snow), feet at 24,40 like the sword overlays, scaled to the player; facing:
        \\the hips' mean over the frames; inplace: the hips stay on the feet spot (cycles); `#
        \\frame hand .. ang ..` lines above the grid are blade spec lines (right hand, forearm
        \\angle); strokes: the right hand's speed peaks over `min` body heights per second
        \\(0.8), their frames and travel
        ,
        .run = command,
    },
};

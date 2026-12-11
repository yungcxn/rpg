//! px rakespec: a claws spec from a shot's paw and shoulder marks

const std = @import("std");
const raster = @import("../raster.zig");
const cli = @import("art").cli;
const Ctx = @import("Ctx.zig");
const overlay = @import("art").blade.overlay;
const overlay_feet = overlay.overlay_feet;
const overlay_px = overlay.overlay_px;
const turn = overlay.turn;
const unit = overlay.unit;
const args = @import("args.zig");

// FIXME: args is imported and never used
const rake_thick = 4;

const rake_gap = 5;

const rake_thin = 3;

const rake_stagger = 2;

const rake_claw_px = 2;

const rake_strike_share = 0.55;

const glint_ahead_px = 2;

const Paw = struct { wrist: [2]f32, ang: f32, next: [2]f32, shoulder: [2]f32 };

const RakeArc = struct {
    center: [2]f32,
    radius: f32,
    from: f32,
    to: f32,
    glint: [2]f32,
    lunge: bool = false,
};

fn claw_tip(paw: Paw, heading: [2]f32) [2]f32 {
    return .{ paw.wrist[0] + heading[0] * rake_claw_px, paw.wrist[1] + heading[1] * rake_claw_px };
}

fn paw_rake(paw: Paw, len: f32, flat_radius: f32) RakeArc {
    const deg = 180.0 / std.math.pi;
    const dir = unit(paw.ang);
    const tip = claw_tip(paw, dir);
    const out = [2]f32{ tip[0] - paw.shoulder[0], tip[1] - paw.shoulder[1] };
    const out_len = @sqrt(out[0] * out[0] + out[1] * out[1]);
    const normal = [2]f32{ out[0] / out_len, out[1] / out_len };
    const delta = [2]f32{ paw.next[0] - paw.wrist[0], paw.next[1] - paw.wrist[1] };
    const spin: f32 = if (normal[0] * delta[1] - normal[1] * delta[0] < 0) -1 else 1;
    const rim = flat_radius + rake_gap + rake_thick / 2.0;
    const to = std.math.atan2(normal[1], normal[0]) * deg + spin * rake_stagger / flat_radius * deg;
    const ahead = [2]f32{ -normal[1] * spin, normal[0] * spin };
    return .{
        .center = .{ tip[0] - normal[0] * flat_radius, tip[1] - normal[1] * flat_radius },
        .radius = rim,
        .from = to - spin * len / rim * deg,
        .to = to,
        .glint = .{ tip[0] + ahead[0] * glint_ahead_px, tip[1] + ahead[1] * glint_ahead_px },
    };
}

fn paw_line(paw: Paw, deg_to: f32, lunge: bool, len: f32, flat_radius: f32, mid_x: f32) RakeArc {
    const deg = 180.0 / std.math.pi;
    const heading = unit(paw.ang);
    const tip = claw_tip(paw, heading);
    const dir = unit(deg_to);
    const back: f32 = if (lunge) 0 else len;
    const tail = [2]f32{ tip[0] - dir[0] * back, tip[1] - dir[1] * back };
    const head = [2]f32{ tail[0] + dir[0] * len, tail[1] + dir[1] * len };
    const side: f32 = if ((mid_x - tip[0]) * -dir[1] >= 0) 1 else -1;
    const off = @sqrt(@max(flat_radius * flat_radius - len * len / 4, 0));
    const center = [2]f32{
        (tail[0] + head[0]) / 2 - dir[1] * side * off,
        (tail[1] + head[1]) / 2 + dir[0] * side * off,
    };
    const from = std.math.atan2(tail[1] - center[1], tail[0] - center[0]) * deg;
    const to = from + turn(from, std.math.atan2(head[1] - center[1], head[0] - center[0]) * deg);
    return .{
        .center = center,
        .radius = flat_radius + rake_gap + rake_thick / 2.0,
        .from = from,
        .to = to,
        .glint = .{ tip[0] + dir[0] * glint_ahead_px, tip[1] + dir[1] * glint_ahead_px },
        .lunge = lunge,
    };
}

test "rakespec toward: from the claw tips to the target, bowed toward the middle" {
    const paw: Paw = .{ .wrist = .{ 10, 20 }, .ang = 90, .next = .{ 0, 0 }, .shoulder = .{ 0, 0 } };
    const arc = paw_line(paw, 90, true, 12, 20, 24);
    try std.testing.expect(arc.center[0] > 10 and arc.to < arc.from);
    try std.testing.expectApproxEqAbs(@as(f32, 10), arc.glint[0], 1e-4);
    try std.testing.expectApproxEqAbs(@as(f32, 24), arc.glint[1], 1e-4);
}

fn overlay_mark(frame_marks: []const raster.Mark, key: []const u8, at: [2]f32) !raster.Mark {
    for (frame_marks) |mark| if (std.mem.eql(u8, mark.key, key))
        return .{ .key = key, .x = mark.x + at[0], .y = mark.y + at[1], .ang = mark.ang };
    return error.NoMark;
}

// FIXME: the blade spec syntax is printed here (and by px bladespec) and parsed in
// tools/art/blade.zig: one Spec type with print and parse (blade.zig FIXME) keeps the writer
// and the reader in step; the [2]f32 math above is the vector helpers thread again
fn print_rake(out: *std.Io.Writer, arc: RakeArc, from: f32, thick: u32, tail: []const u8) !void {
    try out.print(" rake {d:.1} {d:.1} {d:.1} {d:.0} {d:.0} {d} {d} {d} {s}", .{
        arc.center[0], arc.center[1], arc.radius, from, arc.to, thick, rake_gap, rake_stagger, tail,
    });
}

fn print_strike(out: *std.Io.Writer, arc: RakeArc, from: f32, to: f32) !void {
    var part = arc;
    part.to = to;
    try print_rake(out, part, from, rake_thin, "iWWi");
}

fn rake_spec(out: *std.Io.Writer, arcs: []const RakeArc) !void {
    try out.writeAll("frame\nframe");
    for (arcs) |arc| {
        const part = (arc.to - arc.from) * rake_strike_share;
        if (arc.lunge) try print_strike(out, arc, arc.from, arc.from + part) else {
            try print_strike(out, arc, arc.to - part, arc.to);
        }
    }
    try out.writeAll("\nframe");
    for (arcs) |arc| try print_rake(out, arc, arc.from, rake_thick, "iWWi");
    for (arcs) |arc| try out.print(" glint {d:.1} {d:.1}", .{ arc.glint[0], arc.glint[1] });
    try out.writeAll("\nframe");
    for (arcs) |arc| try print_rake(out, arc, arc.from, rake_thin, "ii 0.5");
    try out.writeAll("\nframe\n");
}

test "rakespec: the head at the claw tips, the tail back along the swing" {
    const arc = paw_rake(.{
        .wrist = .{ 10, 0 },
        .ang = 0,
        .next = .{ 10, 5 },
        .shoulder = .{ 0, 0 },
    }, 20, 20);
    try std.testing.expectApproxEqAbs(@as(f32, -8), arc.center[0], 1e-4);
    try std.testing.expect(arc.to > 0 and arc.from < 0);
    const span: f32 = 20.0 / 27.0 * 180.0 / std.math.pi;
    try std.testing.expectApproxEqAbs(span, arc.to - arc.from, 1e-3);
    try std.testing.expectEqual([2]f32{ 12, 2 }, arc.glint);
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    if (words.len < 5) return error.Usage;
    const text = try cwd.readFileAlloc(io, words[0], arena, .unlimited);
    const shot = try raster.parse(arena, text, words[1]);
    if (shot.marks.len < 3) return error.NeedThreeFrames;
    const len: f32 = @floatCast(try cli.float(f64, words[2]));
    const flat: f32 = @floatCast(try cli.float(f64, words[3]));
    const lunge = words.len > 6 and std.mem.eql(u8, words[4], "toward");
    const line = lunge or (words.len > 6 and std.mem.eql(u8, words[4], "along"));
    const target: f32 = if (line) @floatCast(try cli.float(f64, words[5])) else 0;
    const paws = words[if (line) 6 else 4..];
    const ox = (@as(f32, overlay_px) - @as(f32, @floatFromInt(shot.w))) / 2;
    const oy = @as(f32, overlay_feet) - @as(f32, @floatFromInt(shot.h));
    const arcs = try arena.alloc(RakeArc, paws.len);
    for (paws, arcs) |paw_name, *arc| {
        if (!std.mem.startsWith(u8, paw_name, "paw")) return error.Usage;
        const shoulder = try std.mem.concat(arena, u8, &.{ "shoulder", paw_name[3..] });
        const wrist_mark = try overlay_mark(shot.marks[1], paw_name, .{ ox, oy });
        const next_mark = try overlay_mark(shot.marks[2], paw_name, .{ ox, oy });
        const shoulder_mark = try overlay_mark(shot.marks[1], shoulder, .{ ox, oy });
        const paw: Paw = .{
            .wrist = .{ wrist_mark.x, wrist_mark.y },
            .ang = wrist_mark.ang,
            .next = .{ next_mark.x, next_mark.y },
            .shoulder = .{ shoulder_mark.x, shoulder_mark.y },
        };
        const mid: f32 = overlay_px / 2;
        const aim = if (wrist_mark.x > mid) 180 - target else target;
        arc.* = if (line) paw_line(paw, aim, lunge, len, flat, mid) else paw_rake(paw, len, flat);
    }
    try out.print("# claw rakes from {s} paw marks (`px rakespec`)\nsize {d} {d}\n", .{
        words[1], overlay_px, overlay_px,
    });
    try rake_spec(out, arcs);
}

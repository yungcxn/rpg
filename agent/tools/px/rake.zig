const std = @import("std");
const raster = @import("../raster.zig");
const cli = @import("../cli.zig");
const Ctx = @import("Ctx.zig");
const overlay = @import("overlay.zig");
const overlay_feet = overlay.overlay_feet;
const overlay_px = overlay.overlay_px;
const turn = overlay.turn;
const unit = overlay.unit;
const args = @import("args.zig");

const rake_thick = 4;

const rake_gap = 5;

const rake_stagger = 2;

const rake_claw_px = 2;

const rake_strike_share = 0.55;

const glint_ahead_px = 2;

const Paw = struct { wrist: [2]f32, ang: f32, next: [2]f32, shoulder: [2]f32 };

const RakeArc = struct {
    c: [2]f32,
    radius: f32,
    from: f32,
    to: f32,
    glint: [2]f32,
    lunge: bool = false,
};

fn paw_rake(p: Paw, len: f32, r: f32) RakeArc {
    const deg = 180.0 / std.math.pi;
    const u = unit(p.ang);
    const tip = [2]f32{ p.wrist[0] + u[0] * rake_claw_px, p.wrist[1] + u[1] * rake_claw_px };
    const out = [2]f32{ tip[0] - p.shoulder[0], tip[1] - p.shoulder[1] };
    const l = @sqrt(out[0] * out[0] + out[1] * out[1]);
    const n = [2]f32{ out[0] / l, out[1] / l };
    const d = [2]f32{ p.next[0] - p.wrist[0], p.next[1] - p.wrist[1] };
    const spin: f32 = if (n[0] * d[1] - n[1] * d[0] < 0) -1 else 1;
    const rim = r + rake_gap + rake_thick / 2.0;
    const to = std.math.atan2(n[1], n[0]) * deg + spin * rake_stagger / r * deg;
    const ahead = [2]f32{ -n[1] * spin, n[0] * spin };
    return .{
        .c = .{ tip[0] - n[0] * r, tip[1] - n[1] * r },
        .radius = rim,
        .from = to - spin * len / rim * deg,
        .to = to,
        .glint = .{ tip[0] + ahead[0] * glint_ahead_px, tip[1] + ahead[1] * glint_ahead_px },
    };
}

fn paw_line(p: Paw, deg_to: f32, lunge: bool, len: f32, r: f32, mid_x: f32) RakeArc {
    const deg = 180.0 / std.math.pi;
    const a = unit(p.ang);
    const tip = [2]f32{ p.wrist[0] + a[0] * rake_claw_px, p.wrist[1] + a[1] * rake_claw_px };
    const u = unit(deg_to);
    const back: f32 = if (lunge) 0 else len;
    const tail = [2]f32{ tip[0] - u[0] * back, tip[1] - u[1] * back };
    const head = [2]f32{ tail[0] + u[0] * len, tail[1] + u[1] * len };
    const side: f32 = if ((mid_x - tip[0]) * -u[1] >= 0) 1 else -1;
    const off = @sqrt(@max(r * r - len * len / 4, 0));
    const c = [2]f32{
        (tail[0] + head[0]) / 2 - u[1] * side * off,
        (tail[1] + head[1]) / 2 + u[0] * side * off,
    };
    const from = std.math.atan2(tail[1] - c[1], tail[0] - c[0]) * deg;
    const to = from + turn(from, std.math.atan2(head[1] - c[1], head[0] - c[0]) * deg);
    return .{
        .c = c,
        .radius = r + rake_gap + rake_thick / 2.0,
        .from = from,
        .to = to,
        .glint = .{ tip[0] + u[0] * glint_ahead_px, tip[1] + u[1] * glint_ahead_px },
        .lunge = lunge,
    };
}

test "rakespec toward: from the claw tips to the target, bowed toward the middle" {
    const p: Paw = .{ .wrist = .{ 10, 20 }, .ang = 90, .next = .{ 0, 0 }, .shoulder = .{ 0, 0 } };
    const a = paw_line(p, 90, true, 12, 20, 24);
    try std.testing.expect(a.c[0] > 10 and a.to < a.from);
    try std.testing.expectApproxEqAbs(@as(f32, 10), a.glint[0], 1e-4);
    try std.testing.expectApproxEqAbs(@as(f32, 24), a.glint[1], 1e-4);
}

fn overlay_mark(ms: []const raster.Mark, key: []const u8, at: [2]f32) !raster.Mark {
    for (ms) |m| if (std.mem.eql(u8, m.key, key))
        return .{ .key = key, .x = m.x + at[0], .y = m.y + at[1], .ang = m.ang };
    return error.NoMark;
}

fn print_rake(out: *std.Io.Writer, a: RakeArc, from: f32, thick: u32, tail: []const u8) !void {
    try out.print(" rake {d:.1} {d:.1} {d:.1} {d:.0} {d:.0} {d} {d} {d} {s}", .{
        a.c[0], a.c[1], a.radius, from, a.to, thick, rake_gap, rake_stagger, tail,
    });
}

fn print_strike(out: *std.Io.Writer, a: RakeArc, from: f32, to: f32) !void {
    var part = a;
    part.to = to;
    try print_rake(out, part, from, 3, "iWWi");
}

fn rake_spec(out: *std.Io.Writer, arcs: []const RakeArc) !void {
    try out.writeAll("frame\nframe");
    for (arcs) |a| {
        const part = (a.to - a.from) * rake_strike_share;
        if (a.lunge) try print_strike(out, a, a.from, a.from + part) else {
            try print_strike(out, a, a.to - part, a.to);
        }
    }
    try out.writeAll("\nframe");
    for (arcs) |a| try print_rake(out, a, a.from, rake_thick, "iWWi");
    for (arcs) |a| try out.print(" glint {d:.1} {d:.1}", .{ a.glint[0], a.glint[1] });
    try out.writeAll("\nframe");
    for (arcs) |a| try print_rake(out, a, a.from, 3, "ii 0.5");
    try out.writeAll("\nframe\n");
}

test "rakespec: the head at the claw tips, the tail back along the swing" {
    const a = paw_rake(.{
        .wrist = .{ 10, 0 },
        .ang = 0,
        .next = .{ 10, 5 },
        .shoulder = .{ 0, 0 },
    }, 20, 20);
    try std.testing.expectApproxEqAbs(@as(f32, -8), a.c[0], 1e-4);
    try std.testing.expect(a.to > 0 and a.from < 0);
    const span: f32 = 20.0 / 27.0 * 180.0 / std.math.pi;
    try std.testing.expectApproxEqAbs(span, a.to - a.from, 1e-3);
    try std.testing.expectEqual([2]f32{ 12, 2 }, a.glint);
}

pub fn command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    const io = c.io;
    const cwd = std.Io.Dir.cwd();
    if (a.len < 5) return args.usage(out);
    const text = try cwd.readFileAlloc(io, a[0], arena, .unlimited);
    const shot = try raster.parse(arena, text, a[1]);
    if (shot.marks.len < 3) return error.NeedThreeFrames;
    const len: f32 = @floatCast(try cli.float(f64, a[2]));
    const flat: f32 = @floatCast(try cli.float(f64, a[3]));
    const lunge = a.len > 6 and std.mem.eql(u8, a[4], "toward");
    const line = lunge or (a.len > 6 and std.mem.eql(u8, a[4], "along"));
    const target: f32 = if (line) @floatCast(try cli.float(f64, a[5])) else 0;
    const paws = a[if (line) 6 else 4..];
    const ox = (@as(f32, overlay_px) - @as(f32, @floatFromInt(shot.w))) / 2;
    const oy = @as(f32, overlay_feet) - @as(f32, @floatFromInt(shot.h));
    const arcs = try arena.alloc(RakeArc, paws.len);
    for (paws, arcs) |paw, *arc| {
        if (!std.mem.startsWith(u8, paw, "paw")) return args.usage(out);
        const shoulder = try std.mem.concat(arena, u8, &.{ "shoulder", paw[3..] });
        const w = try overlay_mark(shot.marks[1], paw, .{ ox, oy });
        const n = try overlay_mark(shot.marks[2], paw, .{ ox, oy });
        const s = try overlay_mark(shot.marks[1], shoulder, .{ ox, oy });
        const p: Paw = .{
            .wrist = .{ w.x, w.y },
            .ang = w.ang,
            .next = .{ n.x, n.y },
            .shoulder = .{ s.x, s.y },
        };
        const mid: f32 = overlay_px / 2;
        const aim = if (w.x > mid) 180 - target else target;
        arc.* = if (line) paw_line(p, aim, lunge, len, flat, mid) else paw_rake(p, len, flat);
    }
    try out.print("# claw rakes from {s} paw marks (`px rakespec`)\nsize 48 48\n", .{a[1]});
    try rake_spec(out, arcs);
}

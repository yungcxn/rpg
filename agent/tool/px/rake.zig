//! px rakespec: a claws spec from a shot's paw and shoulder marks

const std = @import("std");
const Ctx = @import("Ctx.zig");
const Command = @import("Command.zig");
const art = @import("art");
const engine_vecmath = @import("engine:vecmath.zig");
const palette = @import("palette");
const RasterShot = @import("raster/Shot.zig");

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
    const dir = engine_vecmath.heading(paw.ang);
    const tip = claw_tip(paw, dir);
    const normal = engine_vecmath.unit(.{ tip[0] - paw.shoulder[0], tip[1] - paw.shoulder[1] });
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
    const heading = engine_vecmath.heading(paw.ang);
    const tip = claw_tip(paw, heading);
    const dir = engine_vecmath.heading(deg_to);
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
    const to = from + engine_vecmath.turn(
        from,
        std.math.atan2(head[1] - center[1], head[0] - center[0]) * deg,
    );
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

fn overlay_mark(
    frame_marks: []const RasterShot.Mark,
    key: []const u8,
    at: [2]f32,
) !RasterShot.Mark {
    for (frame_marks) |mark| if (std.mem.eql(u8, mark.key, key))
        return .{ .key = key, .x = mark.x + at[0], .y = mark.y + at[1], .ang = mark.ang };
    return error.NoMark;
}

const strike_bands = [_]palette.Color{ .pink, .snow, .snow, .pink };

const fade_bands = [_]palette.Color{ .pink, .pink };

const fade_erode = 0.5;

fn tenth(value: f32) f64 {
    return @round(@as(f64, value) * 10) / 10;
}

fn rake_mark(
    arc: RakeArc,
    from: f32,
    to: f32,
    thick: f64,
    bands: []const palette.Color,
    erode: f64,
) art.blade.Mark {
    return .{ .rake = .{
        .cx = tenth(arc.center[0]),
        .cy = tenth(arc.center[1]),
        .radius = tenth(arc.radius),
        .from = @round(from),
        .to = @round(to),
        .thick = thick,
        .gap = rake_gap,
        .stagger = rake_stagger,
        .bands = bands,
        .erode = erode,
    } };
}

// five frames: still, the strike's head (or a lunge's start), the full rakes with their glints,
// the rakes fading, still
fn rake_spec(gpa: std.mem.Allocator, arcs: []const RakeArc) !art.blade.Spec {
    const strike = try gpa.alloc(art.blade.Mark, arcs.len);
    const full = try gpa.alloc(art.blade.Mark, arcs.len * 2);
    const fade = try gpa.alloc(art.blade.Mark, arcs.len);
    for (arcs, strike, fade, 0..) |arc, *head, *faded, i| {
        const part = (arc.to - arc.from) * rake_strike_share;
        const from = if (arc.lunge) arc.from else arc.to - part;
        const to = if (arc.lunge) arc.from + part else arc.to;
        head.* = rake_mark(arc, from, to, rake_thin, &strike_bands, 0);
        full[i] = rake_mark(arc, arc.from, arc.to, rake_thick, &strike_bands, 0);
        full[arcs.len + i] = .{ .glint = .{ tenth(arc.glint[0]), tenth(arc.glint[1]) } };
        faded.* = rake_mark(arc, arc.from, arc.to, rake_thin, &fade_bands, fade_erode);
    }
    const frames = try gpa.dupe(art.blade.Frame, &.{
        .{ .marks = &.{}, .parts = .{} },
        .{ .marks = strike, .parts = .{} },
        .{ .marks = full, .parts = .{} },
        .{ .marks = fade, .parts = .{} },
        .{ .marks = &.{}, .parts = .{} },
    });
    return .{ .w = art.blade_overlay.px, .h = art.blade_overlay.px, .frames = frames, .edge = 1 };
}

test "rakespec text: the strike's head, the full rakes and glints, the fade" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const paw: Paw = .{
        .wrist = .{ 23.37, 20.44 },
        .ang = 33.3,
        .next = .{ 26.1, 25.2 },
        .shoulder = .{ 15.2, 12.7 },
    };
    const arcs = [_]RakeArc{ paw_rake(paw, 12, 24), paw_line(paw, 60, true, 12, 24, 24) };
    var buf: [1024]u8 = undefined;
    var out: std.Io.Writer = .fixed(&buf);
    try art.blade.print(&out, try rake_spec(arena, &arcs));
    try std.testing.expectEqualStrings(
        \\size 48 48
        \\frame
        \\frame rake 7.2 5.5 31 35 47 3 5 2 iWWi rake 7.9 38.4 31 -44 -29 3 5 2 iWWi
        \\frame rake 7.2 5.5 31 25 47 4 5 2 iWWi rake 7.9 38.4 31 -44 -16 4 5 2 iWWi glint 23.7 23
    ++ " glint 26 23.3\n" ++
        \\frame rake 7.2 5.5 31 25 47 3 5 2 ii 0.5 rake 7.9 38.4 31 -44 -16 3 5 2 ii 0.5
        \\frame
        \\
    , out.buffered());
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
    const shot = try RasterShot.parse(arena, text, words[1]);
    if (shot.marks.len < 3) return error.NeedThreeFrames;
    const len: f32 = @floatCast(try art.cli.float(f64, words[2]));
    const flat: f32 = @floatCast(try art.cli.float(f64, words[3]));
    const lunge = words.len > 6 and std.mem.eql(u8, words[4], "toward");
    const line = lunge or (words.len > 6 and std.mem.eql(u8, words[4], "along"));
    const target: f32 = if (line) @floatCast(try art.cli.float(f64, words[5])) else 0;
    const paws = words[if (line) 6 else 4..];
    const ox = (@as(f32, art.blade_overlay.px) - @as(f32, @floatFromInt(shot.w))) / 2;
    const oy = @as(f32, art.blade_overlay.feet) - @as(f32, @floatFromInt(shot.h));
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
        const mid: f32 = art.blade_overlay.px / 2;
        const aim = if (wrist_mark.x > mid) 180 - target else target;
        arc.* = if (line) paw_line(paw, aim, lunge, len, flat, mid) else paw_rake(paw, len, flat);
    }
    try out.print("# claw rakes from {s} paw marks (`px rakespec`)\n", .{words[1]});
    try art.blade.print(out, try rake_spec(arena, arcs));
}

pub const commands = [_]Command{
    .{
        .name = "rakespec",
        .args = "<file.tri> <shot> <len> <radius> [toward|along <deg>] <paw>...",
        .help =
        \\print a claws spec (see `blade`) from a shot's paw and shoulder marks (`paw`,
        \\`paw_l`: `shoulder`, `shoulder_l`): per paw three marks `len` px long, the head at the
        \\claw tips on body frame 1, the arc turning about the shoulder as the paw goes on to
        \\frame 2, flattened to `radius`; a glint at contact; toward: a lunge, from the claw
        \\tips toward <deg> (the target; for a paw left of the middle, mirrored for one right of
        \\it), bowed toward the middle; along: straight, ending at the claw tips
        ,
        .run = command,
    },
};

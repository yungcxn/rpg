const std = @import("std");
const draw = @import("../draw.zig");
const raster = @import("../raster.zig");
const cli = @import("../cli.zig");
const Grid = @import("../Grid.zig");
const Ctx = @import("Ctx.zig");
const overlay = @import("overlay.zig");
const overlay_x = overlay.overlay_x;
const overlay_y = overlay.overlay_y;
const overlay_px = overlay.overlay_px;
const turn = overlay.turn;
const unit = overlay.unit;
const args = @import("args.zig");

const blade_bands = "Wyyb";

const blade_smear_tail = 0.35;

fn blades(gpa: std.mem.Allocator, text: []const u8) !Grid {
    var w: usize = 0;
    var h: usize = 0;
    var frames: std.ArrayList([]u8) = .empty;
    var bands: [blade_bands.len]u8 = undefined;
    for (blade_bands, &bands) |ch, *b| b.* = Grid.glyph_index(ch).?;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \r\t");
        if (line.len == 0 or line[0] == '#') continue;
        var it = std.mem.tokenizeScalar(u8, line, ' ');
        const op = it.next().?;
        if (std.mem.eql(u8, op, "size")) {
            w = try cli.number(usize, it.next() orelse return error.Usage);
            h = try cli.number(usize, it.next() orelse return error.Usage);
            continue;
        }
        if (!std.mem.eql(u8, op, "frame") or w == 0) return error.Usage;
        const f = try gpa.alloc(u8, w * h);
        @memset(f, 0);
        var b: draw.Blade = .{ .hand = .{ 0, 0 }, .deg = 0 };
        var held = false;
        var behind: ?f64 = null;
        const g: Grid = .{ .w = w, .h = h, .px = f };
        while (it.next()) |key| {
            if (std.mem.eql(u8, key, "hand")) {
                const hx = try cli.float(f64, it.next() orelse return error.Usage);
                b.hand = .{ hx, try cli.float(f64, it.next() orelse return error.Usage) };
                held = true;
            } else if (std.mem.eql(u8, key, "rake")) {
                var v: [8]f64 = undefined;
                for (&v) |*x| x.* = try cli.float(f64, it.next() orelse return error.Usage);
                const names = it.next() orelse return error.Usage;
                const colors = try gpa.alloc(u8, names.len);
                for (names, colors) |ch, *c| c.* = Grid.glyph_index(ch) orelse return error.Usage;
                const erode = std.fmt.parseFloat(f64, it.peek() orelse "") catch null;
                if (erode != null) _ = it.next();
                draw.rake(g, .{
                    .erode = erode orelse 0,
                    .cx = v[0],
                    .cy = v[1],
                    .radius = v[2],
                    .from = v[3],
                    .to = v[4],
                    .thick = v[5],
                    .gap = v[6],
                    .stagger = v[7],
                    .bands = colors,
                });
            } else if (std.mem.eql(u8, key, "glint")) {
                const gx = try cli.float(f64, it.next() orelse return error.Usage);
                draw.glint(g, .{ gx, try cli.float(f64, it.next() orelse return error.Usage) });
            } else if (std.mem.eql(u8, key, "ang")) {
                b.deg = try cli.float(f64, it.next() orelse return error.Usage);
            } else if (std.mem.eql(u8, key, "style")) {
                const name = it.next() orelse return error.Usage;
                b.style = std.meta.stringToEnum(draw.Style, name) orelse return error.Usage;
            } else if (std.mem.eql(u8, key, "len")) {
                b.len = try cli.number(usize, it.next() orelse return error.Usage);
            } else if (std.mem.eql(u8, key, "streak")) {
                behind = try cli.float(f64, it.next() orelse return error.Usage);
            } else if (std.mem.eql(u8, key, "smear")) {
                var v: [6]f32 = undefined;
                for (&v) |*x| {
                    x.* = @floatCast(try cli.float(f64, it.next() orelse return error.Usage));
                }
                const sm = try draw.smear(gpa, .{
                    .w = w,
                    .h = h,
                    .cx = v[0],
                    .cy = v[1],
                    .radius = v[2],
                    .from = v[3],
                    .to = v[4],
                    .thick = v[5],
                    .tail = blade_smear_tail,
                    .bands = &bands,
                });
                for (f, sm.px) |*d, sp| if (sp != 0) {
                    d.* = sp;
                };
            } else return error.Usage;
        }
        if (held) {
            draw.blade(g, b);
            if (behind) |px_back| draw.streak(g, b, px_back);
        }
        try frames.append(gpa, f);
    }
    const n = frames.items.len;
    if (n == 0) return error.Usage;
    const px = try gpa.alloc(u8, w * n * h);
    for (frames.items, 0..) |f, i| for (0..h) |y| {
        @memcpy(px[y * w * n + i * w ..][0..w], f[y * w ..][0..w]);
    };
    return .{ .w = w * n, .h = h, .px = px };
}

const BladeWeapon = enum { sword, great, saber };

const phase_body = [5]usize{ 0, 1, 1, 2, 3 };

const min_smear_deg = 40;

const min_stab_px = 3;

const max_stab_px = 12;

const default_len = (draw.Blade{ .hand = .{ 0, 0 }, .deg = 0 }).len;

fn overflow(hand: [2]f32, u: [2]f32, reach: f32) f32 {
    const last = @as(f32, overlay_px) - 0.5;
    var over: f32 = 0;
    for (0..2) |i| {
        const end = hand[i] + u[i] * reach;
        if (end > last) over = @max(over, (end - last) / u[i]);
        if (end < -0.5) over = @max(over, (end + 0.5) / u[i]);
    }
    return @ceil(over);
}

fn blade_spec(out: *std.Io.Writer, hands: [4]raster.Mark, w: BladeWeapon) !void {
    const look: draw.Blade = switch (w) {
        .sword => .{ .hand = .{ 0, 0 }, .deg = 0 },
        .great => .{ .hand = .{ 0, 0 }, .deg = 0, .len = 14, .style = .great },
        .saber => .{ .hand = .{ 0, 0 }, .deg = 0, .style = .saber },
    };
    const smear_r: u32 = if (w == .great) 18 else 14;
    const thick: u32 = if (w == .great) 6 else 5;
    const aim = unit(hands[1].ang);
    const drive = (hands[1].x - hands[0].x) * aim[0] + (hands[1].y - hands[0].y) * aim[1];
    const stab = @abs(turn(hands[0].ang, hands[1].ang)) < min_smear_deg and
        drive >= min_stab_px;
    const tip: f32 = @floatCast(draw.tip(look));
    const grip: f32 = @floatCast(draw.grip(look.style));
    for (phase_body, 0..) |b, phase| {
        const h = hands[b];
        var ang = @round(h.ang);
        if (phase == 2) ang = if (stab)
            @round(hands[1].ang)
        else
            @round(h.ang + turn(h.ang, hands[2].ang) / 2);
        const u = unit(ang);
        const hand = [2]f32{ @round(h.x + overlay_x), @round(h.y + overlay_y) };
        const over = if (stab) overflow(hand, u, tip + 1) else 0;
        const slide = @min(over, grip - 1);
        const x = @round(hand[0] - u[0] * slide);
        const y = @round(hand[1] - u[1] * slide);
        const len = look.len - @as(usize, @intFromFloat(over - slide));
        try out.print("frame hand {d} {d} ang {d}", .{ x, y, ang });
        if (len != default_len) try out.print(" len {d}", .{len});
        if (look.style != .rusty) try out.print(" style {t}", .{look.style});
        const streak = @round(@min(drive, max_stab_px));
        if (phase == 1 and stab) try out.print(" streak {d}", .{streak});
        const swept = turn(hands[0].ang, h.ang);
        if (phase == 1 and @abs(swept) >= min_smear_deg) {
            const from = @round(hands[0].ang);
            try out.print(" smear {d} {d} {d} {d} {d} {d}", .{
                x, y, smear_r, from, from + @round(swept), thick,
            });
        }
        try out.writeByte('\n');
    }
}

test "bladespec: a stab streaks its extension, holds its angle, stays in the overlay" {
    const mark = struct {
        fn at(x: f32, y: f32, ang: f32) raster.Mark {
            return .{ .key = "hand", .x = x, .y = y, .ang = ang };
        }
    }.at;
    var buf: [512]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    const hands = [4]raster.Mark{
        mark(4, 21, 85), mark(7, 25, 90), mark(5, 23, 80), mark(4, 25, -90),
    };
    try blade_spec(&w, hands, .great);
    try std.testing.expectEqualStrings(
        \\frame hand 20 28 ang 85 len 14 style great
        \\frame hand 23 31 ang 90 style great streak 4
        \\frame hand 23 31 ang 90 style great
        \\frame hand 21 29 ang 80 len 13 style great
        \\frame hand 20 33 ang -90 len 14 style great
        \\
    , w.buffered());
}

test "blade spec: frames side by side, the smear under the blade, bad lines rejected" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const g = try blades(arena,
        \\# two frames
        \\size 48 48
        \\frame hand 17 26 ang -120
        \\frame hand 30 28 ang -45 smear 30 28 14 -140 -45 5
        \\frame hand 20 28 ang 0 streak 6
        \\frame rake 10 10 30 0 90 2.5 4 0 Wi
    );
    try std.testing.expectEqual(@as(usize, 192), g.w);
    var raked: usize = 0;
    for (0..48) |y| for (144..192) |x| {
        raked += @intFromBool(g.at(x, y) == Grid.glyph_index('W').?);
    };
    try std.testing.expect(raked > 10);
    try std.testing.expectEqual(Grid.glyph_index('y').?, g.at(96 + 17, 28));
    var rim: usize = 0;
    for (0..48) |y| for (48..96) |x| {
        rim += @intFromBool(g.at(x, y) == Grid.glyph_index('W').? and g.at(x - 48, y) == 0);
    };
    try std.testing.expect(rim > 10);
    try std.testing.expectError(error.Usage, blades(arena, "frame hand 1 2\n"));
    try std.testing.expectError(error.Usage, blades(arena, "size 8 8\nframe ang\n"));
}

pub fn blade_command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    const io = c.io;
    const cwd = std.Io.Dir.cwd();
    if (a.len != 1) return args.usage(out);
    const text = try cwd.readFileAlloc(io, a[0], arena, .unlimited);
    try Grid.print(out, try blades(arena, text));
}

pub fn spec_command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    const io = c.io;
    const cwd = std.Io.Dir.cwd();
    if (a.len != 3) return args.usage(out);
    const text = try cwd.readFileAlloc(io, a[0], arena, .unlimited);
    const shot = try raster.parse(arena, text, a[1]);
    const weapon = std.meta.stringToEnum(BladeWeapon, a[2]) orelse return args.usage(out);
    var hands: [4]raster.Mark = undefined;
    if (shot.marks.len != hands.len) return error.NeedFourFrames;
    for (shot.marks, &hands) |ms, *hd| {
        for (ms) |m| if (std.mem.eql(u8, m.key, "hand")) {
            hd.* = m;
        };
    }
    try out.print("# {s} from {s} hand marks (`px bladespec`)\nsize 48 48\n", .{
        @tagName(weapon), a[1],
    });
    try blade_spec(out, hands, weapon);
}

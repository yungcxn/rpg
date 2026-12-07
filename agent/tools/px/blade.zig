//! px blade: sword overlay frames from a spec and a shot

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
const Room = overlay.Room;
const args = @import("args.zig");

const blade_bands = "Wyyb";

const blade_smear_tail = 0.35;

// a spec's coordinates are in the body's frame (`size`); the room around it shifts them
pub fn blades(gpa: std.mem.Allocator, text: []const u8, room: Room) !Grid {
    var w: usize = 0;
    var h: usize = 0;
    const left: f64 = @floatFromInt(room.left);
    const up: f64 = @floatFromInt(room.up);
    var frames: std.ArrayList([]u8) = .empty;
    var bands: [blade_bands.len]u8 = undefined;
    for (blade_bands, &bands) |glyph, *band| band.* = Grid.glyph_index(glyph).?;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \r\t");
        if (line.len == 0 or line[0] == '#') continue;
        var it = std.mem.tokenizeScalar(u8, line, ' ');
        const op = it.next().?;
        if (std.mem.eql(u8, op, "size")) {
            w = try cli.number(usize, it.next() orelse return error.Usage) + room.left + room.right;
            h = try cli.number(usize, it.next() orelse return error.Usage) + room.up + room.down;
            continue;
        }
        if (!std.mem.eql(u8, op, "frame") or w == 0) return error.Usage;
        const frame_px = try gpa.alloc(u8, w * h);
        @memset(frame_px, 0);
        var sword: draw.Blade = .{ .hand = .{ 0, 0 }, .deg = 0 };
        var held = false;
        var behind: ?f64 = null;
        const grid: Grid = .{ .w = w, .h = h, .px = frame_px };
        while (it.next()) |key| {
            if (std.mem.eql(u8, key, "hand")) {
                const hx = try cli.float(f64, it.next() orelse return error.Usage) + left;
                const hy = try cli.float(f64, it.next() orelse return error.Usage) + up;
                sword.hand = .{ hx, hy };
                held = true;
            } else if (std.mem.eql(u8, key, "rake")) {
                var params: [8]f64 = undefined;
                for (&params) |*value| {
                    value.* = try cli.float(f64, it.next() orelse return error.Usage);
                }
                const names = it.next() orelse return error.Usage;
                const colors = try gpa.alloc(u8, names.len);
                for (names, colors) |glyph, *color| {
                    color.* = Grid.glyph_index(glyph) orelse return error.Usage;
                }
                const erode = std.fmt.parseFloat(f64, it.peek() orelse "") catch null;
                if (erode != null) _ = it.next();
                draw.rake(grid, .{
                    .erode = erode orelse 0,
                    .cx = params[0] + left,
                    .cy = params[1] + up,
                    .radius = params[2],
                    .from = params[3],
                    .to = params[4],
                    .thick = params[5],
                    .gap = params[6],
                    .stagger = params[7],
                    .bands = colors,
                });
            } else if (std.mem.eql(u8, key, "glint")) {
                const gx = try cli.float(f64, it.next() orelse return error.Usage) + left;
                const gy = try cli.float(f64, it.next() orelse return error.Usage) + up;
                draw.glint(grid, .{ gx, gy });
            } else if (std.mem.eql(u8, key, "ang")) {
                sword.deg = try cli.float(f64, it.next() orelse return error.Usage);
            } else if (std.mem.eql(u8, key, "style")) {
                const name = it.next() orelse return error.Usage;
                sword.style = std.meta.stringToEnum(draw.Style, name) orelse return error.Usage;
            } else if (std.mem.eql(u8, key, "len")) {
                sword.len = try cli.number(usize, it.next() orelse return error.Usage);
            } else if (std.mem.eql(u8, key, "streak")) {
                behind = try cli.float(f64, it.next() orelse return error.Usage);
            } else if (std.mem.eql(u8, key, "smear")) {
                var params: [6]f32 = undefined;
                for (&params) |*value| {
                    value.* = @floatCast(try cli.float(f64, it.next() orelse return error.Usage));
                }
                const smear_grid = try draw.smear(gpa, .{
                    .w = w,
                    .h = h,
                    .cx = params[0] + @as(f32, @floatCast(left)),
                    .cy = params[1] + @as(f32, @floatCast(up)),
                    .radius = params[2],
                    .from = params[3],
                    .to = params[4],
                    .thick = params[5],
                    .tail = blade_smear_tail,
                    .bands = &bands,
                });
                for (frame_px, smear_grid.px) |*dest, smear_px| if (smear_px != 0) {
                    dest.* = smear_px;
                };
            } else return error.Usage;
        }
        if (held) {
            draw.blade(grid, sword);
            if (behind) |px_back| draw.streak(grid, sword, px_back);
        }
        try frames.append(gpa, frame_px);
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

const great_len = 14;

const great_smear_radius = 18;

const sword_smear_radius = 14;

const great_thick = 6;

const sword_thick = 5;

const phase_contact = 1;

const phase_follow = 2;

const max_stab_px = 12;

const default_len = (draw.Blade{ .hand = .{ 0, 0 }, .deg = 0 }).len;

// how far a stab's reach passes the cell, whose border px stay clear (ink there reads as cut)
fn overflow(hand: [2]f32, dir: [2]f32, reach: f32) f32 {
    const room = overlay.cell_room;
    const first = [2]f32{
        0.5 - @as(f32, @floatFromInt(room.left)),
        0.5 - @as(f32, @floatFromInt(room.up)),
    };
    const last = [2]f32{
        @as(f32, @floatFromInt(overlay_px + room.right)) - 1.5,
        @as(f32, @floatFromInt(overlay_px + room.down)) - 1.5,
    };
    var over: f32 = 0;
    for (0..2) |i| {
        const end = hand[i] + dir[i] * reach;
        if (end > last[i]) over = @max(over, (end - last[i]) / dir[i]);
        if (end < first[i]) over = @max(over, (end - first[i]) / dir[i]);
    }
    return @ceil(over);
}

fn blade_spec(out: *std.Io.Writer, hands: [4]raster.Mark, weapon: BladeWeapon) !void {
    const look: draw.Blade = switch (weapon) {
        .sword => .{ .hand = .{ 0, 0 }, .deg = 0 },
        .great => .{ .hand = .{ 0, 0 }, .deg = 0, .len = great_len, .style = .great },
        .saber => .{ .hand = .{ 0, 0 }, .deg = 0, .style = .saber },
    };
    const smear_radius: u32 = if (weapon == .great) great_smear_radius else sword_smear_radius;
    const thick: u32 = if (weapon == .great) great_thick else sword_thick;
    const aim = unit(hands[1].ang);
    const drive = (hands[1].x - hands[0].x) * aim[0] + (hands[1].y - hands[0].y) * aim[1];
    const stab = @abs(turn(hands[0].ang, hands[1].ang)) < min_smear_deg and
        drive >= min_stab_px;
    const tip: f32 = @floatCast(draw.tip(look));
    const grip: f32 = @floatCast(draw.grip(look.style));
    for (phase_body, 0..) |body_frame, phase| {
        const hand_mark = hands[body_frame];
        var ang = @round(hand_mark.ang);
        if (phase == phase_follow) ang = if (stab)
            @round(hands[1].ang)
        else
            @round(hand_mark.ang + turn(hand_mark.ang, hands[2].ang) / 2);
        const dir = unit(ang);
        const hand = [2]f32{ @round(hand_mark.x + overlay_x), @round(hand_mark.y + overlay_y) };
        const over = if (stab) overflow(hand, dir, tip + 1) else 0;
        const slide = @min(over, grip - 1);
        const x = @round(hand[0] - dir[0] * slide);
        const y = @round(hand[1] - dir[1] * slide);
        const len = look.len - @as(usize, @intFromFloat(over - slide));
        try out.print("frame hand {d} {d} ang {d}", .{ x, y, ang });
        if (len != default_len) try out.print(" len {d}", .{len});
        if (look.style != .rusty) try out.print(" style {t}", .{look.style});
        const streak = @round(@min(drive, max_stab_px));
        if (phase == phase_contact and stab) try out.print(" streak {d}", .{streak});
        const swept = turn(hands[0].ang, hand_mark.ang);
        if (phase == phase_contact and @abs(swept) >= min_smear_deg) {
            const from = @round(hands[0].ang);
            try out.print(" smear {d} {d} {d} {d} {d} {d}", .{
                x, y, smear_radius, from, from + @round(swept), thick,
            });
        }
        try out.writeByte('\n');
    }
}

test "bladespec: a stab streaks its extension, holds its angle, stays off the cell's border" {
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
        \\frame hand 20 29 ang 85 len 14 style great
        \\frame hand 23 33 ang 90 len 14 style great streak 4
        \\frame hand 23 33 ang 90 len 14 style great
        \\frame hand 21 31 ang 80 len 14 style great
        \\frame hand 20 33 ang -90 len 14 style great
        \\
    , w.buffered());

    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const deep = [4]raster.Mark{
        mark(4, 40, 90), mark(7, 48, 90), mark(24, 25, 0), mark(4, 25, -90),
    };
    for ([_]BladeWeapon{ .sword, .great, .saber }) |weapon| {
        var spec_buf: [512]u8 = undefined;
        var spec: std.Io.Writer = .fixed(&spec_buf);
        try spec.writeAll("size 48 48\n");
        try blade_spec(&spec, deep, weapon);
        const g = try blades(arena, spec.buffered(), overlay.cell_room);
        const cell_w = g.w / phase_body.len;
        for (0..g.h) |y| for (0..g.w) |x| {
            const border = x % cell_w == 0 or x % cell_w == cell_w - 1 or y == 0 or y == g.h - 1;
            if (border) try std.testing.expectEqual(@as(u8, 0), g.at(x, y));
        };
    }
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
    , .{});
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
    try std.testing.expectError(error.Usage, blades(arena, "frame hand 1 2\n", .{}));
    try std.testing.expectError(error.Usage, blades(arena, "size 8 8\nframe ang\n", .{}));
}

test "the cell's room only adds px: cropped to the frame, every frame draws as without it" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const spec =
        \\size 48 48
        \\frame hand 30 31 ang -45 smear 30 31 14 -140 -45 5
        \\frame hand 23 31 ang 87 len 14 style great streak 4
        \\frame hand 29 26 ang -86 style saber smear 29 26 18 -108 -64 3
        \\frame rake 23.4 20.4 25.0 3 35 4 5 2 iWWi glint 38.2 30.9
    ;
    const plain = try blades(arena, spec, .{});
    const room = overlay.cell_room;
    const roomy = try blades(arena, spec, room);
    const frame_w = roomy.w / 4;
    for (0..4) |f| for (0..overlay_px) |y| for (0..overlay_px) |x| {
        const at = roomy.at(f * frame_w + room.left + x, room.up + y);
        try std.testing.expectEqual(plain.at(f * overlay_px + x, y), at);
    };
}

pub fn blade_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    if (words.len != 1 and words.len != 5) return error.Usage;
    const text = try cwd.readFileAlloc(io, words[0], arena, .unlimited);
    var room = overlay.cell_room;
    if (words.len == 5) inline for (.{ "left", "right", "up", "down" }, 1..) |side, i| {
        @field(room, side) = try cli.number(usize, words[i]);
    };
    try Grid.print(out, try blades(arena, text, room));
}

pub fn spec_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    if (words.len != 3) return error.Usage;
    const text = try cwd.readFileAlloc(io, words[0], arena, .unlimited);
    const shot = try raster.parse(arena, text, words[1]);
    const weapon = std.meta.stringToEnum(BladeWeapon, words[2]) orelse return error.Usage;
    var hands: [4]raster.Mark = undefined;
    if (shot.marks.len != hands.len) return error.NeedFourFrames;
    for (shot.marks, &hands) |frame_marks, *slot| {
        for (frame_marks) |mark| if (std.mem.eql(u8, mark.key, "hand")) {
            slot.* = mark;
        };
    }
    try out.print("# {s} from {s} hand marks (`px bladespec`)\nsize {d} {d}\n", .{
        @tagName(weapon), words[1], overlay_px, overlay_px,
    });
    try blade_spec(out, hands, weapon);
}

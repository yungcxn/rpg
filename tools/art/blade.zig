//! the blade specs drawn: a weapon's blade, smear and thrust band per frame in its level look

const std = @import("std");
const cli = @import("cli.zig");
const Grid = @import("Grid.zig");
const palette = @import("palette");
const blade_looks = @import("blade/looks.zig");
const blade_paint = @import("blade/paint.zig");
const blade_saber = @import("blade/saber.zig");
const blade_overlay = @import("blade/overlay.zig");
const blade_room = @import("blade_room");

// a frame line's parts, drawn when the line ends: smear, thrust band, blade, in that order;
// coordinates as the spec writes them, in the body's frame (`size`)
pub const Parts = struct {
    hand: ?[2]f64 = null,
    deg: ?f64 = null,
    len: ?usize = null,
    style: Style = .{ .weapon = .hedgecutter },
    streak: bool = false,
    smear: ?[6]f32 = null,
    from: f32 = -std.math.inf(f32),
    edge: ?f32 = null,
    fists: [2]?[2]f64 = .{ null, null },
};

// a spec's blade: a weapon's level look, or a cyborg beam (`blade_saber.blade`)
const Style = union(enum) { weapon: blade_looks.Weapon, beam: blade_saber.Style };

// a claw rake or a glint, drawn in line order before the frame's parts
pub const Mark = union(enum) { rake: blade_paint.Rake, glint: [2]f64 };

pub const Frame = struct { marks: []const Mark, parts: Parts };

/// a blade spec parsed: the body frame's size, its frames, and the side its edge leads on (+1
/// where its first smear turns the way angles grow)
pub const Spec = struct { w: usize, h: usize, frames: []const Frame, edge: f32 };

fn parse_style(name: []const u8) !Style {
    if (std.meta.stringToEnum(blade_looks.Weapon, name)) |weapon| return .{ .weapon = weapon };
    return .{ .beam = std.meta.stringToEnum(blade_saber.Style, name) orelse return error.Usage };
}

fn next_float(words: anytype) !f64 {
    return cli.float(f64, words.next() orelse return error.Usage);
}

pub fn parse(gpa: std.mem.Allocator, text: []const u8) !Spec {
    var w: usize = 0;
    var h: usize = 0;
    var edge: ?f32 = null;
    var frames: std.ArrayList(Frame) = .empty;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \r\t");
        if (line.len == 0 or line[0] == '#') continue;
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const word = words.next().?;
        if (std.mem.eql(u8, word, "size")) {
            w = try cli.number(usize, words.next() orelse return error.Usage);
            h = try cli.number(usize, words.next() orelse return error.Usage);
            continue;
        }
        if (!std.mem.eql(u8, word, "frame") or w == 0) return error.Usage;
        var marks: std.ArrayList(Mark) = .empty;
        var parts: Parts = .{};
        while (words.next()) |key| {
            if (std.mem.eql(u8, key, "hand")) {
                parts.hand = .{ try next_float(&words), try next_float(&words) };
            } else if (std.mem.eql(u8, key, "rake")) {
                var params: [8]f64 = undefined;
                for (&params) |*value| value.* = try next_float(&words);
                const names = words.next() orelse return error.Usage;
                const colors = try gpa.alloc(palette.Color, names.len);
                for (names, colors) |glyph, *color| {
                    const index = Grid.glyph_index(glyph) orelse return error.Usage;
                    if (index == Grid.hole) return error.Usage;
                    color.* = @fromBackingInt(@intCast(index));
                }
                const erode = std.fmt.parseFloat(f64, words.peek() orelse "") catch null;
                if (erode != null) _ = words.next();
                try marks.append(gpa, .{ .rake = .{
                    .erode = erode orelse 0,
                    .cx = params[0],
                    .cy = params[1],
                    .radius = params[2],
                    .from = params[3],
                    .to = params[4],
                    .thick = params[5],
                    .gap = params[6],
                    .stagger = params[7],
                    .bands = colors,
                } });
            } else if (std.mem.eql(u8, key, "glint")) {
                const glint = .{ try next_float(&words), try next_float(&words) };
                try marks.append(gpa, .{ .glint = glint });
            } else if (std.mem.eql(u8, key, "ang")) {
                parts.deg = try next_float(&words);
            } else if (std.mem.eql(u8, key, "style")) {
                parts.style = try parse_style(words.next() orelse return error.Usage);
            } else if (std.mem.eql(u8, key, "len")) {
                parts.len = try cli.number(usize, words.next() orelse return error.Usage);
            } else if (std.mem.eql(u8, key, "from")) {
                parts.from = @floatCast(try next_float(&words));
            } else if (std.mem.eql(u8, key, "edge")) {
                parts.edge = @floatCast(try next_float(&words));
            } else if (std.mem.eql(u8, key, "fist")) {
                const k: usize = @intFromBool(parts.fists[0] != null);
                if (parts.fists[k] != null) return error.Usage;
                parts.fists[k] = .{ try next_float(&words), try next_float(&words) };
            } else if (std.mem.eql(u8, key, "streak")) {
                parts.streak = true;
            } else if (std.mem.eql(u8, key, "smear")) {
                var params: [6]f32 = undefined;
                for (&params) |*value| value.* = @floatCast(try next_float(&words));
                parts.smear = params;
                if (edge == null) edge = if (params[4] < params[3]) -1 else 1;
            } else return error.Usage;
        }
        try frames.append(gpa, .{ .marks = try marks.toOwnedSlice(gpa), .parts = parts });
    }
    if (frames.items.len == 0) return error.Usage;
    return .{ .w = w, .h = h, .frames = try frames.toOwnedSlice(gpa), .edge = edge orelse 1 };
}

/// a spec as text `parse` reads back: size, then a frame line each, its marks first; numbers in
/// their shortest form (a writer rounds them first to the precision it means)
pub fn print(out: *std.Io.Writer, spec: Spec) !void {
    try out.print("size {d} {d}\n", .{ spec.w, spec.h });
    for (spec.frames) |frame| {
        try out.writeAll("frame");
        for (frame.marks) |mark| switch (mark) {
            .rake => |rake| {
                try out.print(" rake {d} {d} {d} {d} {d} {d} {d} {d} ", .{
                    rake.cx, rake.cy,    rake.radius, rake.from,
                    rake.to, rake.thick, rake.gap,    rake.stagger,
                });
                for (rake.bands) |color| try out.writeByte(Grid.glyphs[@backingInt(color)]);
                if (rake.erode != 0) try out.print(" {d}", .{rake.erode});
            },
            .glint => |at| try out.print(" glint {d} {d}", .{ at[0], at[1] }),
        };
        const parts = frame.parts;
        if (parts.hand) |at| try out.print(" hand {d} {d}", .{ at[0], at[1] });
        if (parts.deg) |deg| try out.print(" ang {d}", .{deg});
        if (parts.len) |len| try out.print(" len {d}", .{len});
        switch (parts.style) {
            .weapon => |weapon| if (weapon != .hedgecutter) try out.print(" style {t}", .{weapon}),
            .beam => |beam| try out.print(" style {t}", .{beam}),
        }
        if (parts.streak) try out.writeAll(" streak");
        if (parts.smear) |p| try out.print(" smear {d} {d} {d} {d} {d} {d}", .{
            p[0], p[1], p[2], p[3], p[4], p[5],
        });
        if (parts.from != -std.math.inf(f32)) try out.print(" from {d}", .{parts.from});
        if (parts.edge) |edge| try out.print(" edge {d}", .{edge});
        for (parts.fists) |fist| if (fist) |at| try out.print(" fist {d} {d}", .{ at[0], at[1] });
        try out.writeByte('\n');
    }
}

/// a spec's frames side by side, each in the body frame plus the room around it; a weapon's
/// blade, smear and thrust band draw in the look of `level` (blade/looks.zig), as `as` when
/// given (a weapon swinging another's arcs: blade_pack.zig borrows)
pub fn draw(
    gpa: std.mem.Allocator,
    spec: Spec,
    room: blade_room.Room,
    level: blade_room.Look,
    as: ?blade_looks.Weapon,
) !Grid {
    const w = spec.w + room.left + room.right;
    const h = spec.h + room.up + room.down;
    const left: f64 = @floatFromInt(room.left);
    const up: f64 = @floatFromInt(room.up);
    const frame_count = spec.frames.len;
    const strip = try Grid.init(gpa, w * frame_count, h);
    const grid = try Grid.init(gpa, w, h);
    for (spec.frames, 0..) |frame, i| {
        @memset(grid.px, 0);
        for (frame.marks) |mark| switch (mark) {
            .rake => |rake| {
                var moved = rake;
                moved.cx += left;
                moved.cy += up;
                blade_paint.rake(grid, moved);
            },
            .glint => |at| blade_paint.glint(grid, .{ at[0] + left, at[1] + up }),
        };
        var parts = frame.parts;
        if (parts.hand) |at| parts.hand = .{ at[0] + left, at[1] + up };
        for (&parts.fists) |*fist| if (fist.*) |at| {
            fist.* = .{ at[0] + left, at[1] + up };
        };
        if (parts.smear) |*p| {
            p[0] += @floatCast(left);
            p[1] += @floatCast(up);
        }
        if (as) |weapon| if (parts.style == .weapon) {
            parts.style = .{ .weapon = weapon };
        };
        try draw_parts(gpa, grid, parts, parts.edge orelse spec.edge, level, i);
        strip.blit(grid, @intCast(i * w), 0);
    }
    return strip;
}

/// a spec text drawn in its own looks
pub fn blades(
    gpa: std.mem.Allocator,
    text: []const u8,
    room: blade_room.Room,
    level: blade_room.Look,
) !Grid {
    return draw(gpa, try parse(gpa, text), room, level, null);
}

// the recover frame: the hedge blades' edge shows honed
const recover_frame = 4;

// a beam's length when its frame gives none
const beam_len = 11;

fn draw_parts(
    gpa: std.mem.Allocator,
    grid: Grid,
    parts: Parts,
    edge: f32,
    level: blade_room.Look,
    frame: usize,
) !void {
    const weapon = switch (parts.style) {
        .beam => |beam| {
            if (parts.smear != null or parts.streak) return error.Usage;
            const hand = parts.hand orelse return;
            const len = parts.len orelse beam_len;
            const deg = parts.deg orelse 0;
            const spec: blade_saber.Blade = .{
                .hand = hand,
                .deg = deg,
                .len = len,
                .style = beam,
            };
            return blade_saber.blade(grid, spec);
        },
        .weapon => |weapon| weapon,
    };
    const look = blade_looks.look(weapon, level);
    const arcs = blade_looks.arcs.get(weapon);
    const full: f32 = @floatFromInt(arcs.len);
    const scale = @as(f32, @floatFromInt(parts.len orelse arcs.len)) / full;
    const reach = (blade_paint.tip(look) - look.start) * scale + look.start;
    if (parts.smear) |p| {
        try blade_paint.smear(gpa, grid, look, .{
            .center = .{ p[0], p[1] },
            .tail = p[3],
            .head = p[4],
            .radius = p[2] / arcs.smear_radius * reach,
            .thick = p[5] / arcs.thick,
        });
    }
    const hand = parts.hand orelse return;
    const pose: blade_paint.Pose = .{
        .hand = hand,
        .deg = parts.deg orelse 0,
        .scale = scale,
        .edge = edge,
        .frame = @intCast(frame),
        .hone = frame == recover_frame,
        .from = parts.from,
    };
    if (parts.streak) try blade_paint.thrust(gpa, grid, look, pose);
    try blade_paint.blade(gpa, grid, look, pose);
    for (parts.fists) |fist| {
        const at = fist orelse continue;
        blade_paint.fist(grid, .{ @intFromFloat(at[0]), @intFromFloat(at[1]) });
    }
}

// a weapon's farthest ink from the hand over its levels at a spec length: the point plus its
// outline, or a stab band's lead past it
pub fn reach_at(weapon: blade_looks.Weapon, len: usize) f32 {
    const full: f32 = @floatFromInt(blade_looks.arcs.get(weapon).len);
    const scale = @as(f32, @floatFromInt(len)) / full;
    var most: f32 = 0;
    for (0..blade_room.looks) |level| {
        const look = blade_looks.look(weapon, @intCast(level));
        const point = look.start + (blade_paint.tip(look) - look.start) * scale;
        most = @max(most, point + @max(1, look.lead));
    }
    return most;
}

// a weapon's shortest hilt over its levels: how far a stab's hand may slide back
pub fn hilt(weapon: blade_looks.Weapon) f32 {
    var least = std.math.floatMax(f32);
    for (0..blade_room.looks) |level| {
        least = @min(least, blade_looks.look(weapon, @intCast(level)).start);
    }
    return least;
}

test "blade spec: frames side by side, the smear under the blade, bad lines rejected" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const frames =
        \\# two frames
        \\size 48 48
        \\frame hand 17 26 ang -120
        \\frame hand 30 28 ang -45 smear 30 28 14 -140 -45 5
        \\frame hand 10 28 ang 0 streak
        \\frame rake 10 10 30 0 90 2.5 4 0 Wi
    ;
    const grid = try blades(arena, frames, .{}, 0);
    try std.testing.expectEqual(@as(usize, 192), grid.w);
    var raked: usize = 0;
    for (0..48) |y| for (144..192) |x| {
        raked += @intFromBool(grid.at(x, y) == Grid.glyph_index('W').?);
    };
    try std.testing.expect(raked > 10);
    const unstreaked = try std.mem.replaceOwned(u8, arena, frames, " streak", "");
    const plain = try blades(arena, unstreaked, .{}, 0);
    var banded: usize = 0;
    for (0..48) |y| for (96..144) |x| {
        banded += @intFromBool(grid.at(x, y) != plain.at(x, y));
    };
    try std.testing.expect(banded > 10);
    var rim: usize = 0;
    for (0..48) |y| for (48..96) |x| {
        rim += @intFromBool(grid.at(x, y) == Grid.glyph_index('W').? and grid.at(x - 48, y) == 0);
    };
    try std.testing.expect(rim > 10);
    try std.testing.expectError(error.Usage, blades(arena, "frame hand 1 2\n", .{}, 0));
    try std.testing.expectError(error.Usage, blades(arena, "size 8 8\nframe ang\n", .{}, 0));
}

test "the cell's room only adds px: cropped to the frame, every frame draws as without it" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const spec =
        \\size 48 48
        \\frame hand 30 31 ang -45 smear 30 31 14 -140 -45 5
        \\frame hand 23 18 ang 87 len 14 style bridgebreaker streak
        \\frame hand 29 26 ang -86 style glowy smear 29 26 18 -108 -64 3
        \\frame rake 23.4 20.4 25.0 3 35 4 5 2 iWWi glint 38.2 30.9
    ;
    const plain = try blades(arena, spec, .{}, 0);
    const room = blade_room.room;
    const roomy = try blades(arena, spec, room, 0);
    const frame_w = roomy.w / 4;
    for (0..4) |f| for (0..blade_overlay.px) |y| for (0..blade_overlay.px) |x| {
        const at = roomy.at(f * frame_w + room.left + x, room.up + y);
        try std.testing.expectEqual(plain.at(f * blade_overlay.px + x, y), at);
    };
}

test "blade spec: from hides the haft behind it, edge turns the hook over, fists lie on top" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const text =
        \\size 48 48
        \\frame hand 20 24 ang 0 style reach
        \\frame hand 20 24 ang 0 style reach from 2
        \\frame hand 20 24 ang 0 style reach edge -1
        \\frame hand 20 24 ang 0 style reach fist 14 24
    ;
    const grid = try blades(arena, text, .{}, 0);
    var left: [4]usize = @splat(48);
    var under: [4]usize = @splat(0);
    for (0..4) |f| for (0..48) |y| for (0..48) |x| {
        if (grid.px[y * grid.w + f * 48 + x] == 0) continue;
        left[f] = @min(left[f], x);
        if (y > 27) under[f] += 1;
    };
    try std.testing.expect(left[0] < 10 and left[1] >= 20 and left[2] == left[0]);
    try std.testing.expect(under[0] > 0 and under[2] == 0);
    const skin = @backingInt(palette.Color.orange);
    try std.testing.expectEqual(skin, grid.px[24 * grid.w + 3 * 48 + 13]);
    try std.testing.expect(grid.px[24 * grid.w + 13] != skin);
    try std.testing.expectError(error.Usage, blades(arena,
        \\size 48 48
        \\frame hand 20 24 ang 0 style reach fist 1 1 fist 2 2 fist 3 3
    , .{}, 0));
}

test "blade spec: print writes what parse reads back" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const text =
        \\size 48 48
        \\frame
        \\frame rake 7.2 5.5 31 25 47 4 5 2 iWWi glint 23.7 23 hand 20 29 ang 85 len 3
        \\frame rake 7.2 5.5 31 25 47 3 5 2 ii 0.5 hand 23 33 ang 90 style glowy streak
        \\frame hand 1 2 ang 3 smear 20 29 21 85 160 3 from 40 edge -1 fist 4 5 fist 6 7
        \\
    ;
    var buf: [1024]u8 = undefined;
    var out: std.Io.Writer = .fixed(&buf);
    try print(&out, try parse(arena, text));
    try std.testing.expectEqualStrings(text, out.buffered());
}

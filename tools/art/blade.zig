//! the blade specs drawn: a weapon's blade, smear and thrust band per frame in its level look

const std = @import("std");
const cli = @import("cli.zig");
const Grid = @import("Grid.zig");
pub const looks = @import("blade/looks.zig");
pub const paint = @import("blade/paint.zig");
pub const saber = @import("blade/saber.zig");
pub const overlay = @import("blade/overlay.zig");
const overlay_px = overlay.overlay_px;
const Room = overlay.Room;

// FIXME: the spec text is parsed three times: edge_side scans it for the first smear,
// blades_as reads it whole, tools/derive/blade_pack.zig grips_of reads hand and ang again: one
// parse into a Spec (size, frames of Parts) that drawing, the edge and the grips read
// a frame line's parts, drawn when the line ends: smear, thrust band, blade, in that order
const Parts = struct {
    hand: ?[2]f64 = null,
    deg: f64 = 0,
    len: ?usize = null,
    style: Style = .{ .weapon = .hedgecutter },
    streak: bool = false,
    smear: ?[6]f32 = null,
    from: f32 = -std.math.inf(f32),
    edge: ?f32 = null,
    fists: [2]?[2]i32 = .{ null, null },
};

// a spec's blade: a weapon's level look, or a cyborg beam (`saber.blade`)
const Style = union(enum) { weapon: looks.Weapon, beam: saber.Style };

fn parse_style(name: []const u8) !Style {
    if (std.meta.stringToEnum(looks.Weapon, name)) |weapon| return .{ .weapon = weapon };
    return .{ .beam = std.meta.stringToEnum(saber.Style, name) orelse return error.Usage };
}

// the side a spec's edge leads on: +1 where its first smear turns the way angles grow
fn edge_side(text: []const u8) f32 {
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (std.mem.startsWith(u8, std.mem.trimStart(u8, line, " \t"), "#")) continue;
        var words = std.mem.tokenizeAny(u8, line, " \r\t");
        while (words.next()) |word| if (std.mem.eql(u8, word, "smear")) {
            var params: [5]f64 = undefined;
            for (&params) |*value| {
                value.* = std.fmt.parseFloat(f64, words.next() orelse return 1) catch return 1;
            }
            return if (params[4] < params[3]) -1 else 1;
        };
    }
    return 1;
}

test "the edge leads the way the first smear turns; comments do not count" {
    try std.testing.expectEqual(1, edge_side("frame hand 1 1 ang 0 smear 1 1 14 -120 12 5"));
    try std.testing.expectEqual(-1, edge_side(
        \\# a smear rising 1 2 3 4 5
        \\frame hand 1 1 ang 0
        \\frame hand 1 1 ang 0 smear 1 1 14 165 8 5
    ));
    try std.testing.expectEqual(1, edge_side("frame hand 1 1 ang 0 streak 6"));
}

// a spec's coordinates are in the body's frame (`size`); the room around it shifts them. A
// weapon's blade, smear and thrust band draw in the look of `level` (blade/looks.zig)
pub fn blades(gpa: std.mem.Allocator, text: []const u8, room: Room, level: u2) !Grid {
    return blades_as(gpa, text, room, level, null);
}

/// the spec drawn as `as` (a weapon swinging another's arcs: blade_pack.zig borrows)
pub fn blades_as(
    gpa: std.mem.Allocator,
    text: []const u8,
    room: Room,
    level: u2,
    as: ?looks.Weapon,
) !Grid {
    var w: usize = 0;
    var h: usize = 0;
    const left: f64 = @floatFromInt(room.left);
    const up: f64 = @floatFromInt(room.up);
    const edge = edge_side(text);
    var frames: std.ArrayList([]u8) = .empty;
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
        const grid: Grid = .{ .w = w, .h = h, .px = frame_px };
        var parts: Parts = .{};
        while (it.next()) |key| {
            if (std.mem.eql(u8, key, "hand")) {
                const hx = try cli.float(f64, it.next() orelse return error.Usage) + left;
                const hy = try cli.float(f64, it.next() orelse return error.Usage) + up;
                parts.hand = .{ hx, hy };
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
                paint.rake(grid, .{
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
                paint.glint(grid, .{ gx, gy });
            } else if (std.mem.eql(u8, key, "ang")) {
                parts.deg = try cli.float(f64, it.next() orelse return error.Usage);
            } else if (std.mem.eql(u8, key, "style")) {
                parts.style = try parse_style(it.next() orelse return error.Usage);
            } else if (std.mem.eql(u8, key, "len")) {
                parts.len = try cli.number(usize, it.next() orelse return error.Usage);
            } else if (std.mem.eql(u8, key, "from")) {
                parts.from = @floatCast(try cli.float(f64, it.next() orelse return error.Usage));
            } else if (std.mem.eql(u8, key, "edge")) {
                parts.edge = @floatCast(try cli.float(f64, it.next() orelse return error.Usage));
            } else if (std.mem.eql(u8, key, "fist")) {
                const fx = try cli.float(f64, it.next() orelse return error.Usage) + left;
                const fy = try cli.float(f64, it.next() orelse return error.Usage) + up;
                const k: usize = @intFromBool(parts.fists[0] != null);
                if (parts.fists[k] != null) return error.Usage;
                parts.fists[k] = .{ @intFromFloat(fx), @intFromFloat(fy) };
                // FIXME: streak's number is read and thrown away, yet every spec writes one
                // (streak 4, streak 7): drop it from the syntax or give it its meaning
            } else if (std.mem.eql(u8, key, "streak")) {
                _ = try cli.float(f64, it.next() orelse return error.Usage);
                parts.streak = true;
            } else if (std.mem.eql(u8, key, "smear")) {
                var params: [6]f32 = undefined;
                for (&params) |*value| {
                    value.* = @floatCast(try cli.float(f64, it.next() orelse return error.Usage));
                }
                params[0] += @floatCast(left);
                params[1] += @floatCast(up);
                parts.smear = params;
            } else return error.Usage;
        }
        if (as) |weapon| if (parts.style == .weapon) {
            parts.style = .{ .weapon = weapon };
        };
        const way = parts.edge orelse edge;
        try draw_parts(gpa, grid, parts, way, level, frames.items.len);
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

// the recover frame: the hedge blades' edge shows honed
const recover_frame = 4;

fn draw_parts(
    gpa: std.mem.Allocator,
    grid: Grid,
    parts: Parts,
    edge: f32,
    level: u2,
    frame: usize,
) !void {
    const weapon = switch (parts.style) {
        .beam => |beam| {
            if (parts.smear != null or parts.streak) return error.Usage;
            const hand = parts.hand orelse return;
            const len = parts.len orelse default_len;
            const deg = parts.deg;
            const spec: saber.Blade = .{ .hand = hand, .deg = deg, .len = len, .style = beam };
            return saber.blade(grid, spec);
        },
        .weapon => |weapon| weapon,
    };
    const look = looks.look(weapon, level);
    const full: f32 = @floatFromInt(default_len_of(weapon));
    const scale = @as(f32, @floatFromInt(parts.len orelse default_len_of(weapon))) / full;
    const reach = (paint.tip(look) - look.start) * scale + look.start;
    if (parts.smear) |p| {
        const long = looks.long(weapon);
        const radius: f32 = if (long) long_smear_radius else sword_smear_radius;
        const thick: f32 = if (long) long_thick else sword_thick;
        try paint.smear(gpa, grid, look, .{
            .center = .{ p[0], p[1] },
            .tail = p[3],
            .head = p[4],
            .radius = p[2] / radius * reach,
            .thick = p[5] / thick,
        });
    }
    const hand = parts.hand orelse return;
    const pose: paint.Pose = .{
        .hand = hand,
        .deg = parts.deg,
        .scale = scale,
        .edge = edge,
        .frame = @intCast(frame),
        .hone = frame == recover_frame,
        .from = parts.from,
    };
    if (parts.streak) try paint.thrust(gpa, grid, look, pose);
    try paint.blade(gpa, grid, look, pose);
    for (parts.fists) |at| paint.fist(grid, at orelse continue);
}

pub fn default_len_of(weapon: looks.Weapon) usize {
    return if (looks.long(weapon)) long_len else default_len;
}

// a weapon's farthest ink from the hand over its levels at a spec length: the point plus its
// outline, or a stab band's lead past it
pub fn reach_at(weapon: looks.Weapon, len: usize) f32 {
    const scale = @as(f32, @floatFromInt(len)) / @as(f32, @floatFromInt(default_len_of(weapon)));
    var most: f32 = 0;
    for (0..looks.levels) |level| {
        const look = looks.look(weapon, @intCast(level));
        const point = look.start + (paint.tip(look) - look.start) * scale;
        most = @max(most, point + @max(1, look.lead));
    }
    return most;
}

// a weapon's shortest hilt over its levels: how far a stab's hand may slide back
pub fn hilt(weapon: looks.Weapon) f32 {
    var least = std.math.floatMax(f32);
    for (0..looks.levels) |level| least = @min(least, looks.look(weapon, @intCast(level)).start);
    return least;
}

// FIXME: six constants in two sets picked by looks.long(weapon) (here, draw_parts and
// agent/tools/px/blade.zig): per weapon length, smear radius and thickness fields in
// blade/looks.zig's weapon table (the one weapon table thread) instead of a great or sword fork
pub const long_len = 14;

pub const long_smear_radius = 18;

pub const sword_smear_radius = 14;

pub const long_thick = 6;

pub const sword_thick = 5;

pub const default_len = 11;

test "blade spec: frames side by side, the smear under the blade, bad lines rejected" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const frames =
        \\# two frames
        \\size 48 48
        \\frame hand 17 26 ang -120
        \\frame hand 30 28 ang -45 smear 30 28 14 -140 -45 5
        \\frame hand 10 28 ang 0 streak 6
        \\frame rake 10 10 30 0 90 2.5 4 0 Wi
    ;
    const g = try blades(arena, frames, .{}, 0);
    try std.testing.expectEqual(@as(usize, 192), g.w);
    var raked: usize = 0;
    for (0..48) |y| for (144..192) |x| {
        raked += @intFromBool(g.at(x, y) == Grid.glyph_index('W').?);
    };
    try std.testing.expect(raked > 10);
    const unstreaked = try std.mem.replaceOwned(u8, arena, frames, " streak 6", "");
    const plain = try blades(arena, unstreaked, .{}, 0);
    var banded: usize = 0;
    for (0..48) |y| for (96..144) |x| {
        banded += @intFromBool(g.at(x, y) != plain.at(x, y));
    };
    try std.testing.expect(banded > 10);
    var rim: usize = 0;
    for (0..48) |y| for (48..96) |x| {
        rim += @intFromBool(g.at(x, y) == Grid.glyph_index('W').? and g.at(x - 48, y) == 0);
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
        \\frame hand 23 18 ang 87 len 14 style bridgebreaker streak 4
        \\frame hand 29 26 ang -86 style wren smear 29 26 18 -108 -64 3
        \\frame rake 23.4 20.4 25.0 3 35 4 5 2 iWWi glint 38.2 30.9
    ;
    const plain = try blades(arena, spec, .{}, 0);
    const room = overlay.cell_room;
    const roomy = try blades(arena, spec, room, 0);
    const frame_w = roomy.w / 4;
    for (0..4) |f| for (0..overlay_px) |y| for (0..overlay_px) |x| {
        const at = roomy.at(f * frame_w + room.left + x, room.up + y);
        try std.testing.expectEqual(plain.at(f * overlay_px + x, y), at);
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
    const g = try blades(arena, text, .{}, 0);
    var left: [4]usize = @splat(48);
    var under: [4]usize = @splat(0);
    for (0..4) |f| for (0..48) |y| for (0..48) |x| {
        if (g.px[y * g.w + f * 48 + x] == 0) continue;
        left[f] = @min(left[f], x);
        if (y > 27) under[f] += 1;
    };
    try std.testing.expect(left[0] < 10 and left[1] >= 20 and left[2] == left[0]);
    try std.testing.expect(under[0] > 0 and under[2] == 0);
    const skin = @backingInt(@import("palette").Color.orange);
    try std.testing.expectEqual(skin, g.px[24 * g.w + 3 * 48 + 13]);
    try std.testing.expect(g.px[24 * g.w + 13] != skin);
    try std.testing.expectError(error.Usage, blades(arena,
        \\size 48 48
        \\frame hand 20 24 ang 0 style reach fist 1 1 fist 2 2 fist 3 3
    , .{}, 0));
}

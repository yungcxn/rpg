//! a shot file: vertices, triangles, marks and parts, parsed

const std = @import("std");
const Shot = @This();
const materials = @import("materials.zig");

w: usize,
h: usize,
ground: ?[3]f32 = null,
tris: [][]Tri,
marks: [][]Mark,
parts: []const Part = &.{},

pub const Vertex = struct { x: f32, y: f32, d: f32, n: [3]f32 };
pub const Tri = struct { part: u16, mat: u8, v: [3]Vertex };
pub const Mark = struct { key: []const u8, x: f32, y: f32, ang: f32 };

/// a mark as px raster prints it beside its grid, `# mark <key> <frame> <x> <y> <angle>` in
/// sheet px, and as the forms read it back
pub const MarkLine = struct {
    key: []const u8,
    frame: usize,
    x: f64,
    y: f64,
    angle: f64,

    pub fn print(out: *std.Io.Writer, mark: Mark, frame: usize, x: f32, y: f32) !void {
        const values = .{ mark.key, frame, x, y, mark.ang };
        try out.print("# mark {s} {d} {d:.1} {d:.1} {d:.0}\n", values);
    }

    /// null for any other line
    pub fn parse(line: []const u8) !?MarkLine {
        if (!std.mem.startsWith(u8, line, "# mark ")) return null;
        var words = std.mem.tokenizeScalar(u8, line["# mark ".len..], ' ');
        const key = words.next() orelse return error.BadMark;
        const frame = try std.fmt.parseInt(usize, words.next() orelse return error.BadMark, 10);
        var v: [3]f64 = undefined;
        for (&v) |*n| n.* = try std.fmt.parseFloat(f64, words.next() orelse return error.BadMark);
        return .{ .key = key, .frame = frame, .x = v[0], .y = v[1], .angle = v[2] };
    }
};
/// weld: a bit per weld group the part is in; two parts sharing a bit grow together
pub const Part = struct { name: []const u8, weld: u64 = 0 };
pub const Shots = std.StringArrayHashMapUnmanaged(Shot);

fn floats(words: *std.mem.TokenIterator(u8, .scalar), out: []f32) !void {
    for (out) |*value| {
        value.* = try std.fmt.parseFloat(f32, words.next() orelse return error.Short);
    }
}

// one shot's frames as the parse collects them
const Frames = struct {
    tris: std.ArrayList([]Tri) = .empty,
    marks: std.ArrayList([]Mark) = .empty,

    fn end(
        frames: *Frames,
        gpa: std.mem.Allocator,
        tris: *std.ArrayList(Tri),
        marks: *std.ArrayList(Mark),
    ) !void {
        try frames.tris.append(gpa, try tris.toOwnedSlice(gpa));
        try frames.marks.append(gpa, try marks.toOwnedSlice(gpa));
    }
};

/// every shot of a .tri file by its frame name, in one pass: the cell, ground and part lines
/// hold for all of them
pub fn parse_all(gpa: std.mem.Allocator, text: []const u8) !Shots {
    var w: usize = 16;
    var h: usize = 32;
    var ground: ?[3]f32 = null;
    var by_name: std.StringArrayHashMapUnmanaged(Frames) = .empty;
    var current: ?*Frames = null;
    var cur_tris: std.ArrayList(Tri) = .empty;
    var cur_marks: std.ArrayList(Mark) = .empty;
    var parts: std.ArrayList(Part) = .empty;
    var welds: std.ArrayList([]const u8) = .empty;
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const kind = words.next() orelse continue;
        if (std.mem.eql(u8, kind, "cell")) {
            w = try std.fmt.parseInt(usize, words.next() orelse "", 10);
            h = try std.fmt.parseInt(usize, words.next() orelse "", 10);
        } else if (std.mem.eql(u8, kind, "ground")) {
            var point: [3]f32 = undefined;
            try floats(&words, &point);
            ground = point;
        } else if (std.mem.eql(u8, kind, "part")) {
            const index = try std.fmt.parseInt(u16, words.next() orelse "", 10);
            if (index != parts.items.len) return error.PartOrder;
            var part: Part = .{ .name = words.next() orelse return error.Short };
            var groups = std.mem.tokenizeScalar(u8, words.next() orelse "", ',');
            while (groups.next()) |group| {
                const known = for (welds.items, 0..) |name, n| {
                    if (std.mem.eql(u8, name, group)) break n;
                } else null;
                if (known == null) {
                    if (welds.items.len == 64) return error.TooManyWelds;
                    try welds.append(gpa, group);
                }
                part.weld |= @as(u64, 1) << @intCast(known orelse welds.items.len - 1);
            }
            try parts.append(gpa, part);
        } else if (std.mem.eql(u8, kind, "frame")) {
            if (current) |frames| try frames.end(gpa, &cur_tris, &cur_marks);
            const entry = try by_name.getOrPutValue(gpa, words.next() orelse "", .{});
            current = entry.value_ptr;
        } else if (current == null) {
            continue;
        } else if (std.mem.eql(u8, kind, "mark")) {
            var pose: [3]f32 = undefined;
            const key = words.next() orelse return error.Short;
            try floats(&words, &pose);
            try cur_marks.append(gpa, .{ .key = key, .x = pose[0], .y = pose[1], .ang = pose[2] });
        } else if (std.mem.eql(u8, kind, "tri")) {
            const part = try std.fmt.parseInt(u16, words.next() orelse "", 10);
            const mat = materials.material_index(
                words.next() orelse "",
            ) orelse return error.NoMaterial;
            var tri: Tri = .{ .part = part, .mat = mat, .v = undefined };
            for (&tri.v) |*vertex| {
                var f: [6]f32 = undefined;
                try floats(&words, &f);
                vertex.* = .{ .x = f[0], .y = f[1], .d = f[2], .n = .{ f[3], f[4], f[5] } };
            }
            try cur_tris.append(gpa, tri);
        }
    }
    if (current) |frames| try frames.end(gpa, &cur_tris, &cur_marks);
    var shots: Shots = .empty;
    for (by_name.keys(), by_name.values()) |name, frames| {
        try shots.put(gpa, name, .{
            .w = w,
            .h = h,
            .ground = ground,
            .tris = frames.tris.items,
            .marks = frames.marks.items,
            .parts = parts.items,
        });
    }
    return shots;
}

/// one shot of a .tri file (parse_all for several)
pub fn parse(gpa: std.mem.Allocator, text: []const u8, shot: []const u8) !Shot {
    const shots = try parse_all(gpa, text);
    return shots.get(shot) orelse error.NoSuchShot;
}

test "parse picks one shot's frames and marks, the part names and weld groups" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const text =
        \\cell 8 8
        \\part 0 body trunk
        \\part 1 cap
        \\part 2 bough trunk,twig
        \\part 3 twig twig
        \\frame a 0
        \\mark hand 1 2 30
        \\tri 0 skin 0 0 0 0 0 1 4 0 0 0 0 1 0 4 0 0 0 1
        \\frame b 0
        \\tri 0 skin 0 0 0 0 0 1 4 0 0 0 0 1 0 4 0 0 0 1
        \\frame a 1
        \\tri 0 hair 0 0 0 0 0 1 4 0 0 0 0 1 0 4 0 0 0 1
    ;
    const s = try parse(arena.allocator(), text, "a");
    try t.expectEqual(@as(usize, 2), s.tris.len);
    try t.expectEqual(@as(f32, 30), s.marks[0][0].ang);
    try t.expectEqual(materials.material_index("hair").?, s.tris[1][0].mat);
    try t.expectEqualStrings("cap", s.parts[1].name);
    try t.expectEqual(@as(u64, 0), s.parts[1].weld);
    try t.expect(s.parts[0].weld & s.parts[2].weld != 0);
    try t.expect(s.parts[2].weld & s.parts[3].weld != 0);
    try t.expect(s.parts[0].weld & s.parts[3].weld == 0);
    const all = try parse_all(arena.allocator(), text);
    try t.expectEqual(@as(usize, 1), all.get("b").?.tris.len);
    try t.expectError(error.NoSuchShot, parse(arena.allocator(), text, "c"));
}

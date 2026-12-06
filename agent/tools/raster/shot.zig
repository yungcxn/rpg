//! a shot file: vertices, triangles, marks and parts, parsed

const std = @import("std");
const materials_lib = @import("materials.zig");
const material_index = materials_lib.material_index;

pub const Vertex = struct { x: f32, y: f32, d: f32, n: [3]f32 };
pub const Tri = struct { part: u16, mat: u8, v: [3]Vertex };
pub const Mark = struct { key: []const u8, x: f32, y: f32, ang: f32 };
pub const Part = struct { name: []const u8, weld: u16 = 0 };

pub const Shot = struct {
    w: usize,
    h: usize,
    ground: ?[3]f32 = null,
    tris: [][]Tri,
    marks: [][]Mark,
    parts: []const Part = &.{},
};

fn floats(it: *std.mem.TokenIterator(u8, .scalar), out: []f32) !void {
    for (out) |*value| value.* = try std.fmt.parseFloat(f32, it.next() orelse return error.Short);
}

pub fn parse(gpa: std.mem.Allocator, text: []const u8, shot: []const u8) !Shot {
    var w: usize = 16;
    var h: usize = 32;
    var ground: ?[3]f32 = null;
    var tris: std.ArrayList([]Tri) = .empty;
    var marks: std.ArrayList([]Mark) = .empty;
    var cur_tris: std.ArrayList(Tri) = .empty;
    var cur_marks: std.ArrayList(Mark) = .empty;
    var parts: std.ArrayList(Part) = .empty;
    var welds: std.ArrayList([]const u8) = .empty;
    var in_shot = false;
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var it = std.mem.tokenizeScalar(u8, line, ' ');
        const kind = it.next() orelse continue;
        if (std.mem.eql(u8, kind, "cell")) {
            w = try std.fmt.parseInt(usize, it.next() orelse "", 10);
            h = try std.fmt.parseInt(usize, it.next() orelse "", 10);
        } else if (std.mem.eql(u8, kind, "ground")) {
            var point: [3]f32 = undefined;
            try floats(&it, &point);
            ground = point;
        } else if (std.mem.eql(u8, kind, "part")) {
            const index = try std.fmt.parseInt(u16, it.next() orelse "", 10);
            if (index != parts.items.len) return error.PartOrder;
            var part: Part = .{ .name = it.next() orelse return error.Short };
            if (it.next()) |group| {
                const known = for (welds.items, 1..) |name, n| {
                    if (std.mem.eql(u8, name, group)) break n;
                } else null;
                if (known == null) try welds.append(gpa, group);
                part.weld = @intCast(known orelse welds.items.len);
            }
            try parts.append(gpa, part);
        } else if (std.mem.eql(u8, kind, "frame")) {
            if (in_shot) {
                try tris.append(gpa, try cur_tris.toOwnedSlice(gpa));
                try marks.append(gpa, try cur_marks.toOwnedSlice(gpa));
            }
            in_shot = std.mem.eql(u8, it.next() orelse "", shot);
        } else if (!in_shot) {
            continue;
        } else if (std.mem.eql(u8, kind, "mark")) {
            var pose: [3]f32 = undefined;
            const key = it.next() orelse return error.Short;
            try floats(&it, &pose);
            try cur_marks.append(gpa, .{ .key = key, .x = pose[0], .y = pose[1], .ang = pose[2] });
        } else if (std.mem.eql(u8, kind, "tri")) {
            const part = try std.fmt.parseInt(u16, it.next() orelse "", 10);
            const mat = material_index(it.next() orelse "") orelse return error.NoMaterial;
            var tri: Tri = .{ .part = part, .mat = mat, .v = undefined };
            for (&tri.v) |*vertex| {
                var f: [6]f32 = undefined;
                try floats(&it, &f);
                vertex.* = .{ .x = f[0], .y = f[1], .d = f[2], .n = .{ f[3], f[4], f[5] } };
            }
            try cur_tris.append(gpa, tri);
        }
    }
    if (in_shot) {
        try tris.append(gpa, try cur_tris.toOwnedSlice(gpa));
        try marks.append(gpa, try cur_marks.toOwnedSlice(gpa));
    }
    if (tris.items.len == 0) return error.NoSuchShot;
    return .{
        .w = w,
        .h = h,
        .ground = ground,
        .tris = tris.items,
        .marks = marks.items,
        .parts = parts.items,
    };
}

test "parse picks one shot's frames and marks, the part names and weld groups" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const text =
        \\cell 8 8
        \\part 0 body trunk
        \\part 1 cap
        \\part 2 bough trunk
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
    try t.expectEqual(material_index("hair").?, s.tris[1][0].mat);
    try t.expectEqualStrings("cap", s.parts[1].name);
    try t.expectEqual(@as(u16, 0), s.parts[1].weld);
    try t.expectEqual(s.parts[0].weld, s.parts[2].weld);
    try t.expect(s.parts[0].weld != 0);
}

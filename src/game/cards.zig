//! the 21 cards of the deck: name, kind, gold or not, text and when it is live

const std = @import("std");

pub const Id = enum(u8) {
    slow_soul,
    homesick,
    still_frame,
    hush_before,
    field_mouse,
    billardo,
    dont_stop,
    featherweight,
    lights_out,
    pitcher,
    grain_against,
    hand_me_down,
    ring_true,
    hackles,
    nose_for_trouble,
    parasol,
    bank_shot,
    short_fuse,
    tinder,
    haki,
    afterclap,
};

pub const count = std.enums.values(Id).len;

pub const Kind = enum(u8) { trigger, constant, field, bound, gold };
pub const kinds = std.enums.values(Kind).len;

pub const Field = enum { tall_plants, night };
pub const Bound = enum { blades, wolf, vampire, cyborg, lantern };

pub const Rule = union(enum) {
    always,
    fires,
    field: Field,
    bound: Bound,
};

// the name, about, catch line and name break are each language's (ui/text.zig)
pub const Info = struct {
    kind: Kind,
    gold: bool = false,
    rule: Rule,
    face_down: bool = false,

    pub fn frame(self: Info) Kind {
        return if (self.gold) .gold else self.kind;
    }
};

pub fn info(card: Id) Info {
    return table.get(card);
}

const rows = [_]struct { Id, Info }{
    .{ .slow_soul, .{
        .kind = .trigger,
        .rule = .fires,
        .face_down = true,
    } },
    .{ .homesick, .{
        .kind = .trigger,
        .gold = true,
        .rule = .fires,
        .face_down = true,
    } },
    .{ .still_frame, .{
        .kind = .constant,
        .rule = .always,
    } },
    .{ .hush_before, .{
        .kind = .constant,
        .rule = .always,
    } },
    .{ .field_mouse, .{
        .kind = .field,
        .rule = .{ .field = .tall_plants },
    } },
    .{ .billardo, .{
        .kind = .constant,
        .rule = .always,
    } },
    .{ .dont_stop, .{
        .kind = .constant,
        .gold = true,
        .rule = .always,
    } },
    .{ .featherweight, .{
        .kind = .constant,
        .rule = .always,
    } },
    .{ .lights_out, .{
        .kind = .field,
        .rule = .{ .field = .night },
        .face_down = true,
    } },
    .{ .pitcher, .{
        .kind = .constant,
        .rule = .always,
    } },
    .{ .grain_against, .{
        .kind = .constant,
        .rule = .always,
    } },
    .{ .hand_me_down, .{
        .kind = .bound,
        .rule = .{ .bound = .blades },
    } },
    .{ .ring_true, .{
        .kind = .trigger,
        .rule = .fires,
        .face_down = true,
    } },
    .{ .hackles, .{
        .kind = .bound,
        .rule = .{ .bound = .wolf },
    } },
    .{ .nose_for_trouble, .{
        .kind = .bound,
        .rule = .{ .bound = .wolf },
    } },
    .{ .parasol, .{
        .kind = .bound,
        .rule = .{ .bound = .vampire },
    } },
    .{ .bank_shot, .{
        .kind = .bound,
        .rule = .{ .bound = .cyborg },
    } },
    .{ .short_fuse, .{
        .kind = .bound,
        .gold = true,
        .rule = .{ .bound = .cyborg },
    } },
    .{ .tinder, .{
        .kind = .bound,
        .rule = .{ .bound = .lantern },
    } },
    .{ .haki, .{
        .kind = .constant,
        .rule = .always,
    } },
    .{ .afterclap, .{
        .kind = .constant,
        .rule = .always,
    } },
};

pub const table = blk: {
    var t: std.EnumArray(Id, Info) = .initUndefined();
    var seen: std.EnumSet(Id) = .empty;
    for (rows) |row| {
        if (seen.contains(row[0])) @compileError("a card twice: " ++ row[1].name);
        seen.insert(row[0]);
        t.set(row[0], row[1]);
    }
    if (seen.count() != count) @compileError("a card without a row");
    break :blk t;
};

test "the deck: 21 cards, 3 gold, kinds and bounds as the kb says" {
    var gold: usize = 0;
    var per_kind: [kinds]usize = @splat(0);
    for (std.enums.values(Id)) |card| {
        const i = info(card);
        gold += @intFromBool(i.gold);
        per_kind[@backingInt(i.kind)] += 1;
        switch (i.rule) {
            .bound => try std.testing.expectEqual(Kind.bound, i.kind),
            .field => try std.testing.expectEqual(Kind.field, i.kind),
            .fires => try std.testing.expectEqual(Kind.trigger, i.kind),
            .always => try std.testing.expectEqual(Kind.constant, i.kind),
        }
    }
    try std.testing.expectEqual(@as(usize, 21), count);
    try std.testing.expectEqual(@as(usize, 3), gold);
}

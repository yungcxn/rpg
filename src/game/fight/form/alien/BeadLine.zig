//! the Colony's line: the sting and the parts he took up, in the order they go

const BeadLine = @This();

const std = @import("std");

/// the sting is his own; the rest are what felled mobs leave
pub const Kind = enum { sting, grazer, crab, collie, kite, imp, wolf, vulture, skeleton };
/// beads a level of the weapon holds
pub const holds = [_]u3{ 3, 5, 7 };
pub const most = holds[holds.len - 1];

pub const Bead = struct {
    kind: Kind = .sting,
    /// its own as long as it is in the line
    id: u3 = 0,
    /// the lowest joined first
    joined: u32 = 0,
};

row: [most]Bead = @splat(.{}),
n: u3 = 1,
joins: u32 = 0,

pub fn beads(self: *const BeadLine) []const Bead {
    return self.row[0..self.n];
}

pub fn place_of(self: *const BeadLine, id: u3) ?usize {
    for (self.beads(), 0..) |bead, i| if (bead.id == id) return i;
    return null;
}

/// the first has done its trade
pub fn first_goes_last(self: *BeadLine) void {
    std.mem.rotate(Bead, self.row[0..self.n], 1);
}

/// the one that falls out next, null: the line is his sting alone
pub fn oldest(self: *const BeadLine) ?usize {
    var found: ?usize = null;
    for (self.beads(), 0..) |bead, i| {
        if (bead.kind == .sting) continue;
        if (found == null or bead.joined < self.row[found.?].joined) found = i;
    }
    return found;
}

/// `kind` joins at the end; past what `level` holds the oldest falls out: it
pub fn takes(self: *BeadLine, kind: Kind, level: u2) struct { id: u3, out: ?Bead } {
    const out: ?Bead = if (self.n >= holds[level - 1]) self.drop(self.oldest().?) else null;
    var free: u3 = 0;
    while (self.place_of(free) != null) free += 1;
    self.joins += 1;
    self.row[self.n] = .{ .kind = kind, .id = free, .joined = self.joins };
    self.n += 1;
    return .{ .id = free, .out = out };
}

fn drop(self: *BeadLine, at: usize) Bead {
    const gone = self.row[at];
    std.mem.copyForwards(Bead, self.row[at .. self.n - 1], self.row[at + 1 .. self.n]);
    self.n -= 1;
    return gone;
}

/// others of the first one's kind
pub fn alike(self: *const BeadLine) u3 {
    var count: u3 = 0;
    for (self.row[1..self.n]) |bead| count += @intFromBool(bead.kind == self.row[0].kind);
    return count;
}

test "the line: who is taken joins last, past its length the oldest goes, never the sting" {
    const t = std.testing;
    for (holds, 1..) |room, level| {
        var line: BeadLine = .{};
        for (0..40) |i| {
            const kind: Kind = @fromBackingInt(@intCast(1 + i % 8));
            const oldest_one: ?Bead = if (line.oldest()) |at| line.row[at] else null;
            const full = line.n == room;
            const own = line.takes(kind, @intCast(level));
            try t.expectEqual(if (full) oldest_one else null, own.out);
            try t.expectEqual(kind, line.row[line.n - 1].kind);
            try t.expect(line.n <= room);
            var seen: u8 = 0;
            var stings: usize = 0;
            for (line.beads()) |bead| {
                seen |= @as(u8, 1) << bead.id;
                stings += @intFromBool(bead.kind == .sting);
            }
            try t.expectEqual(line.n, @popCount(seen));
            try t.expectEqual(1, stings);
            if (i % 3 == 0) line.first_goes_last();
        }
    }
}

test "the line: whoever goes comes last, after a round all stand as before" {
    const t = std.testing;
    var line: BeadLine = .{};
    for ([_]Kind{ .crab, .kite, .crab, .imp }) |kind| _ = line.takes(kind, 2);
    const before = line;
    line.first_goes_last();
    try t.expectEqual(Kind.crab, line.row[0].kind);
    try t.expectEqual(1, line.alike());
    for (0..line.n - 1) |_| line.first_goes_last();
    try t.expectEqual(before, line);
}

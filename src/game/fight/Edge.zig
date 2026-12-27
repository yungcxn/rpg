//! the Hedgecutter's edge between moves: whetted by thirds, bright for a chain, rusted by a hurt

const std = @import("std");

const Edge = @This();

// strokes of the stone it has had, `whole` of them make it bright
thirds: u2 = 0,
// the bright blows left in it
blows: u2 = 0,

pub const whole = 3;
/// a chain's worth
pub const lasts = 3;

pub fn bright(self: Edge) bool {
    return self.blows > 0;
}

/// how far from hilt to tip it is whetted, 0 to 1
pub fn share(self: Edge) f64 {
    return @as(f64, @floatFromInt(self.thirds)) / whole;
}

/// the draw cut went through a foe
pub fn whet(self: *Edge) void {
    self.* = .{ .thirds = whole, .blows = lasts };
}

/// one stroke of the stone; true when it is bright now and was not
pub fn stroke(self: *Edge) bool {
    if (self.bright()) return false;
    self.thirds += 1;
    if (self.thirds < whole) return false;
    self.whet();
    return true;
}

/// a bright blow went through: the last one leaves it dull
pub fn spend(self: *Edge) void {
    self.blows -|= 1;
    if (self.blows == 0) self.thirds = 0;
}

pub fn hurt(self: *Edge) void {
    self.* = .{};
}

// every state it reaches by every event
test "edge walk: bright only by three strokes or the draw cut, for a chain, a hurt undoes all" {
    const t = std.testing;
    const Event = enum { whet, stroke, spend, hurt };
    var seen: [(whole + 1) * (lasts + 1)]Edge = undefined;
    seen[0] = .{};
    var len: usize = 1;
    var at: usize = 0;
    while (at < len) : (at += 1) for (std.enums.values(Event)) |event| {
        const edge = seen[at];
        var after = edge;
        switch (event) {
            .whet => after.whet(),
            .stroke => try t.expectEqual(after.stroke(), !edge.bright() and after.bright()),
            .spend => after.spend(),
            .hurt => after.hurt(),
        }
        try t.expectEqual(after.bright(), after.thirds == whole);
        if (event == .hurt) try t.expectEqual(Edge{}, after);
        if (event == .stroke and !edge.bright()) try t.expectEqual(edge.thirds + 1, after.thirds);
        const known = for (seen[0..len]) |one| {
            if (std.meta.eql(one, after)) break true;
        } else false;
        if (known) continue;
        seen[len] = after;
        len += 1;
    };
    // dull at no, one or two thirds; bright with one, two or three blows left
    try t.expectEqual(6, len);
}

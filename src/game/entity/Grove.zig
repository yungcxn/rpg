//! the trees a lumberjack runs among: each stands, is sawn into, falls the way he ran, is a stump

// the land's own trees are baked; these stand while he is awake, a solid tile each
// (system/fight/mob/lumberjack.zig plants and takes them)
const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const tile_grid = @import("engine:tile/grid.zig");

const Grove = @This();

/// a lumberjack's own
pub const each = 4;
/// past it nobody is given any
pub const max = 2 * each;

pub const Kind = enum(u8) { pine, apple, birch };
pub const State = enum(u8) { stands, falls, stump };

/// a trunk is sawn through at this
pub const through = 12;
/// ticks of a fall: it hangs a moment, tips, is down on the last of them
pub const hangs_ticks = 3;
pub const falls_ticks = hangs_ticks + 14;
/// then it lies there and goes, the stump stays
pub const lies_ticks = 60;

n: u8 = 0,
kind: [max]Kind = @splat(.pine),
state: [max]State = @splat(.stands),
tile: [max][2]i32 = @splat(.{ 0, 0 }),
/// the way he ran into it, so the way it falls
way: [max]SheetStrip.Dir = @splat(.right),
/// how far the saw is in, of `through`
cut: [max]u8 = @splat(0),
/// ticks since it began to fall
age: [max]u16 = @splat(0),
/// ticks it still trembles
shake: [max]u8 = @splat(0),
/// the lumberjack it stands for
by: [max]u8 = @splat(0),

pub fn add(self: *Grove, kind: Kind, tile: [2]i32, by: usize) void {
    if (self.n == max) return;
    const k = self.n;
    self.n += 1;
    self.kind[k] = kind;
    self.state[k] = .stands;
    self.tile[k] = tile;
    self.way[k] = .right;
    self.cut[k] = 0;
    self.age[k] = 0;
    self.shake[k] = 0;
    self.by[k] = @intCast(by);
}

/// tree `k` is gone, the last one takes its row
pub fn drop(self: *Grove, k: usize) void {
    self.n -= 1;
    const last = self.n;
    inline for (@typeInfo(Grove).@"struct".field_names) |field| {
        if (comptime std.mem.eql(u8, field, "n")) continue;
        @field(self, field)[k] = @field(self, field)[last];
    }
}

pub fn has(self: *const Grove, by: usize) bool {
    return std.mem.findScalar(u8, self.by[0..self.n], @intCast(by)) != null;
}

/// one of his still stands
pub fn any_stands(self: *const Grove, by: usize) bool {
    for (self.by[0..self.n], self.state[0..self.n]) |whose, state| {
        if (whose == by and state == .stands) return true;
    }
    return false;
}

// px under its tile's middle a trunk stands
const root = 6;

/// the spot of ground tree `k` stands on
pub fn feet(self: *const Grove, k: usize) @Vector(2, i32) {
    const half = layout.tile_px / 2;
    const corner: @Vector(2, i32) = tile_grid.corner_of(self.tile[k]);
    return fixed.from_px(corner + @Vector(2, i32){ half, half + root });
}

/// the box of its tile, whole px
pub fn box(self: *const Grove, k: usize) [4]i32 {
    const corner = tile_grid.corner_of(self.tile[k]);
    return .{ corner[0], corner[1], layout.tile_px, layout.tile_px };
}

/// the saw is through: it goes down
pub fn fell(self: *Grove, k: usize) void {
    self.cut[k] = through;
    self.state[k] = .falls;
    self.age[k] = 0;
    self.shake[k] = 0;
}

/// a tick of tree `k`; true: it came down in this one
pub fn step(self: *Grove, k: usize) bool {
    self.shake[k] -|= 1;
    if (self.state[k] != .falls) return false;
    self.age[k] += 1;
    if (self.age[k] == falls_ticks + lies_ticks) self.state[k] = .stump;
    return self.age[k] == falls_ticks;
}

// px about its spot of ground the crown and the trunk come down on: a box, left, top, w, h
const under = std.EnumArray(SheetStrip.Dir, [4]i32).init(.{
    .left = .{ -52, -7, 44, 14 },
    .right = .{ 8, -7, 44, 14 },
    .up = .{ -15, -28, 30, 18 },
    .down = .{ -14, 4, 28, 24 },
});

/// where it comes down, whole px
pub fn lands_on(self: *const Grove, k: usize) [4]i32 {
    const at = fixed.px(self.feet(k));
    const about = under.get(self.way[k]);
    return .{ at[0] + about[0], at[1] + about[1], about[2], about[3] };
}

test "a tree falls once, lies its while and leaves a stump; a dropped one's row goes to the last" {
    const t = std.testing;
    var grove: Grove = .{};
    for (0..max + 1) |k| grove.add(.birch, .{ @intCast(k), 3 }, k / each);
    try t.expectEqual(max, grove.n);
    try t.expect(grove.has(0) and grove.has(1) and !grove.has(2));
    grove.fell(1);
    var landed: usize = 0;
    for (0..falls_ticks + lies_ticks) |_| {
        try t.expect(grove.state[1] == .falls);
        landed += @intFromBool(grove.step(1));
    }
    try t.expect(landed == 1 and grove.state[1] == .stump and grove.state[0] == .stands);
    grove.drop(0);
    try t.expectEqual([2]i32{ max - 1, 3 }, grove.tile[0]);
    try t.expectEqual(max - 1, grove.n);
}

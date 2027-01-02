//! what the knife's hook pulls out of a foe: guts or cables, nodes with weight from hook to wound

// ported from agent/workfiles/art/weapons/dreck.py Innards: a step a film frame
const std = @import("std");
const trig = @import("engine:trig.zig");
const quick = @import("engine:quick.zig");

const Innards = @This();

kind: Kind = .guts,
level: u2 = 0,
/// the ground px under his feet, then under what lies; `up` px off it
nodes: [nodes_most]Node = @splat(.{}),
/// px of it that are out
out: f64 = 8,
long: f64 = 0,
/// the wound let go of it
loose: bool = false,
/// film frames since the hook let go, null: it is on the hook
fallen: ?u16 = null,
slapped: bool = false,
age: u16 = 0,
/// where it lies round, and which way it points
rests_at: [2]f64 = .{ 0, 0 },
mirrored: bool = false,
live: bool = false,

pub const Kind = enum { guts, cables };
const Node = struct { at: [3]f64 = .{ 0, 0, 0 }, was: [3]f64 = .{ 0, 0, 0 } };

const nodes_most = 80;
const guts_nodes = [3]usize{ 26, 40, 56 };
const cable_nodes = 20;
const cables = [3]usize{ 2, 3, 4 };
const long_by_level = [3]f64{ 40, 54, 78 };
/// px it takes on the ground to either side
const half_wide = std.enums.EnumArray(Kind, [3]f64).init(.{
    .guts = .{ 15, 22, 28 },
    .cables = .{ 18, 23, 25 },
});

/// film frames it lies there, then those it takes to go
pub const lies = 20;
pub const goes = 23;
// it has come to rest by then
const still_after = 26;

const weight = 0.14;
const eases = 16;

pub fn strands(self: *const Innards) usize {
    return if (self.kind == .guts) 1 else cables[self.level];
}

/// the nodes of one of them, from the hook to the wound
pub fn strand(self: *const Innards, i: usize) []const Node {
    const n = self.per_strand();
    return self.nodes[i * n ..][0..n];
}

fn own_strand(self: *Innards, i: usize) []Node {
    const n = self.per_strand();
    return self.nodes[i * n ..][0..n];
}

fn per_strand(self: *const Innards) usize {
    return if (self.kind == .guts) guts_nodes[self.level] else cable_nodes;
}

pub fn half(self: *const Innards) f64 {
    return half_wide.get(self.kind)[self.level];
}

/// 0 to 1: how far it has dried up or burned down
pub fn gone(self: *const Innards) f64 {
    const over: f64 = @floatFromInt((self.fallen orelse return 0) -| lies);
    return @min(1, over / goes);
}

/// the hook bit: it runs from there into the wound
pub fn hooks(
    self: *Innards,
    kind: Kind,
    level: u2,
    size: f64,
    hook: [3]f64,
    wound: [3]f64,
) void {
    self.kind = kind;
    self.level = level;
    self.long = long_by_level[level] * size;
    // field by field: the nodes are written below, no kilobytes cleared before
    const fresh: Innards = comptime .{};
    self.out = fresh.out;
    self.loose = fresh.loose;
    self.fallen = fresh.fallen;
    self.slapped = fresh.slapped;
    self.age = fresh.age;
    self.rests_at = fresh.rests_at;
    self.mirrored = fresh.mirrored;
    self.live = true;
    for (0..self.strands()) |i| {
        const nodes = self.own_strand(i);
        for (nodes, 0..) |*node, j| {
            const at = between(hook, wound, share_of(j, nodes.len));
            node.* = .{ .at = at, .was = at };
        }
    }
}

/// it comes free of the wound: the torn end whips after him
pub fn gives(self: *Innards, kick: f64) void {
    self.loose = true;
    for (0..self.strands()) |i| {
        const nodes = self.own_strand(i);
        const hook = nodes[0].at;
        for (nodes, 0..) |*node, j| {
            const pull = kick * quick.pow_wide(@max(1e-6, share_of(j, nodes.len)), 1.3);
            const way = [2]f64{ hook[0] - node.at[0], hook[1] - node.at[1] };
            const off = @max(1, trig.hypot(way[0], way[1]));
            node.was = .{
                node.at[0] - way[0] / off * pull,
                node.at[1] - way[1] / off * pull,
                node.at[2] - 0.3 * pull,
            };
        }
    }
}

/// the hook lets go too: it falls and comes to lie round `at`
pub fn drops(self: *Innards, at: [2]f64) void {
    if (self.fallen != null) return;
    self.loose = true;
    self.fallen = 0;
    self.rests_at = at;
    const nodes = self.strand(0);
    self.mirrored = nodes[nodes.len - 1].at[0] < nodes[0].at[0];
}

/// how it is led this film frame: fixed at the hook and in the wound, or thrown along an arc
pub const Led = struct {
    hook: [3]f64,
    wound: [3]f64,
    whip: ?Whip = null,
};

/// over his head and down ahead of him, its end comes last
pub const Whip = struct {
    /// degrees his end of it stands at, 180 behind him
    turned: f64,
    /// the way he faces on the screen, a px of it along the ground
    ahead: [2]f64,

    const long = 60;

    fn at(whip: Whip, share: f64, i: usize, hook: [3]f64) [3]f64 {
        const open = trig.sin(@min(1, (whip.turned + 40) / 200) * std.math.pi);
        const beside: f64 = @floatFromInt(5 * i);
        const degrees = whip.turned + 62 * share * open + beside * share;
        const angle = std.math.degreesToRadians(degrees);
        const reach = long * share;
        const along = trig.cos(angle) * reach;
        return .{
            hook[0] + whip.ahead[0] * along,
            hook[1] + whip.ahead[1] * along,
            @max(0, hook[2] + trig.sin(angle) * reach * 0.55),
        };
    }
};

/// a film frame on. `led` null: the hook let go of it
pub fn step(self: *Innards, led: ?Led) void {
    self.age +%= 1;
    if (self.fallen) |*frames| {
        frames.* += 1;
        if (frames.* > lies + goes) self.live = false;
        if (frames.* >= still_after) return;
    }
    for (0..self.strands()) |i| self.moves(i, led);
    if (self.fallen != null and !self.slapped) self.slapped = self.is_down();
}

fn moves(self: *Innards, i: usize, led: ?Led) void {
    const nodes = self.own_strand(i);
    const held: ?Led = if (self.fallen == null) led else null;
    if (held) |now| {
        if (now.whip) |whip| {
            for (nodes, 0..) |*node, j| stand(node, whip.at(share_of(j, nodes.len), i, now.hook));
            return;
        }
        if (!self.loose and distance(now.hook, now.wound) > self.out * 0.96) {
            return taut(nodes, i, now.hook, aside(now.wound, i));
        }
    }
    const link = @max(0.4, self.out / @as(f64, @floatFromInt(nodes.len - 1)));
    for (0..2) |_| {
        for (nodes, 0..) |*node, j| self.falls(node, i, j);
        const now = held orelse continue;
        const wound: ?[3]f64 = if (self.loose) null else aside(now.wound, i);
        for (0..eases) |_| {
            pinned(nodes, now.hook, wound);
            for (nodes[0 .. nodes.len - 1], nodes[1..]) |*here, *next| ties(here, next, link);
        }
        pinned(nodes, now.hook, wound);
    }
}

// most of it lies on the ground
fn is_down(self: *const Innards) bool {
    const nodes = self.strand(0);
    var down: usize = 0;
    for (nodes) |node| down += @intFromBool(node.at[2] < 1);
    return 10 * down > 6 * nodes.len;
}

// where a strand starts in the wound: they do not all come out of one point
fn aside(wound: [3]f64, i: usize) [3]f64 {
    const up = [4]f64{ 0, 2, -2, 1 };
    return .{ wound[0], wound[1], wound[2] + up[i] };
}

fn stand(node: *Node, at: [3]f64) void {
    node.* = .{ .at = at, .was = at };
}

// a line, a little heavy in its middle
fn taut(nodes: []Node, i: usize, hook: [3]f64, wound: [3]f64) void {
    const beside: f64 = @floatFromInt(i);
    const far = distance(hook, wound);
    const deep = 1.4 + 1.7 * beside + @max(0, far - 26) * 0.07;
    for (nodes, 0..) |*node, j| {
        const share = share_of(j, nodes.len);
        var to = between(hook, wound, share);
        to[2] -= deep * 4 * share * (1 - share);
        stand(node, between(node.at, to, 0.7));
    }
}

fn falls(self: *const Innards, node: *Node, i: usize, j: usize) void {
    const keeps: f64 = if (node.at[2] <= 0) 0.35 else 0.95;
    const was = node.at;
    for (&node.at, node.was) |*now, before| now.* += (now.* - before) * keeps;
    node.at[2] = @max(0, node.at[2] - weight);
    node.was = was;
    const frames = self.fallen orelse return;
    const fallen: f64 = @floatFromInt(frames);
    const drawn = if (node.at[2] > 1) @min(0.34, 0.05 + 0.02 * fallen) else 0.3;
    const to = self.rest(i, j);
    node.at[0] += (to[0] - node.at[0]) * drawn;
    node.at[1] += (to[1] - node.at[1]) * drawn;
}

fn pinned(nodes: []Node, hook: [3]f64, wound: ?[3]f64) void {
    nodes[0].at = hook;
    if (wound) |at| nodes[nodes.len - 1].at = at;
}

fn ties(here: *Node, next: *Node, link: f64) void {
    const far = distance(here.at, next.at);
    if (far <= link) return;
    const share = (far - link) / far * 0.5;
    for (&here.at, &next.at) |*a, *b| {
        const way = (b.* - a.*) * share;
        a.* += way;
        b.* -= way;
    }
}

// how one slack band lies: hairpin folds, uneven, never a ring
const folds = [3][]const [2]f64{
    &.{
        .{ -13, 4 }, .{ -9, 4 }, .{ -6, 1 }, .{ 0, -1 }, .{ 7, -4 }, .{ 9, -2 }, .{ 4, 1 },
        .{ -2, 3 },  .{ -2, 6 }, .{ 4, 5 },  .{ 8, 4 },  .{ 12, 5 }, .{ 15, 3 },
    },
    &.{
        .{ -21, 1 }, .{ -17, 3 }, .{ -13, 1 }, .{ -6, -3 }, .{ 1, -5 }, .{ 2, -2 }, .{ -5, 0 },
        .{ -12, 4 }, .{ -10, 6 }, .{ -3, 4 },  .{ 4, 1 },   .{ 6, -3 }, .{ 9, -4 }, .{ 10, 0 },
        .{ 5, 4 },   .{ 6, 7 },   .{ 12, 6 },  .{ 15, 2 },  .{ 18, 1 }, .{ 22, 3 },
    },
    &.{
        .{ -26, 6 }, .{ -22, 6 }, .{ -20, 2 }, .{ -14, 0 }, .{ -6, -3 }, .{ 0, -6 }, .{ 3, -4 },
        .{ -3, 0 },  .{ -13, 3 }, .{ -17, 6 }, .{ -13, 8 }, .{ -5, 5 },  .{ 2, 2 },  .{ 6, -3 },
        .{ 9, -5 },  .{ 11, -1 }, .{ 7, 3 },   .{ 0, 6 },   .{ 1, 9 },   .{ 8, 8 },  .{ 13, 5 },
        .{ 15, 0 },  .{ 19, -2 }, .{ 20, 2 },  .{ 17, 6 },  .{ 21, 8 },  .{ 25, 5 }, .{ 28, 6 },
    },
};
// how each cable lies: its waves' height and how far it is off to the side
const Wave = struct { high: f64, off: f64 };
const waves = [3][]const Wave{
    &.{ .{ .high = 3.483, .off = -2.381 }, .{ .high = 3.675, .off = -2.07 } },
    &.{
        .{ .high = 3.589, .off = -2.095 },
        .{ .high = 3.981, .off = -2.565 },
        .{ .high = 3.843, .off = -0.806 },
    },
    &.{
        .{ .high = 3.886, .off = -0.427 },
        .{ .high = 3.894, .off = -1.763 },
        .{ .high = 4.176, .off = 1.942 },
        .{ .high = 3.984, .off = -2.039 },
    },
};
const cable_half = [3]f64{ 17, 22, 24 };

// where node j of a strand comes to lie
fn rest(self: *const Innards, i: usize, j: usize) [2]f64 {
    const off = switch (self.kind) {
        .guts => folded[self.level][j],
        .cables => self.waved(i, share_of(j, cable_nodes)),
    };
    const x = if (self.mirrored) -off[0] else off[0];
    return .{ self.rests_at[0] + x, self.rests_at[1] + off[1] };
}

// at even steps along them
const folded = blk: {
    @setEvalBranchQuota(40_000);
    var out: [3][guts_most][2]f64 = undefined;
    for (&out, folds, guts_nodes) |*line, path, n| {
        var long: f64 = 0;
        for (path[0 .. path.len - 1], path[1..]) |a, b| long += length(a, b);
        for (0..n) |j| line[j] = px_on(path, long * share_of(j, n));
    }
    break :blk out;
};
const guts_most = guts_nodes[2];

fn length(a: [2]f64, b: [2]f64) f64 {
    return @sqrt((b[0] - a[0]) * (b[0] - a[0]) + (b[1] - a[1]) * (b[1] - a[1]));
}

fn px_on(path: []const [2]f64, px: f64) [2]f64 {
    var left = px;
    for (path[0 .. path.len - 1], path[1..]) |a, b| {
        const long = length(a, b);
        if (left > long) {
            left -= long;
            continue;
        }
        const on = left / long;
        return .{ a[0] + (b[0] - a[0]) * on, a[1] + (b[1] - a[1]) * on };
    }
    return path[path.len - 1];
}

fn waved(self: *const Innards, i: usize, share: f64) [2]f64 {
    const wave = waves[self.level][i];
    const nth: f64 = @floatFromInt(i);
    const many: f64 = @floatFromInt(self.strands());
    const spread = std.math.lerp(0.8, 4.4, @abs(share - 0.4) * 1.6);
    const turn = 0.4 + nth * 1.9 + share * (4.2 + 0.9 * nth);
    return .{
        cable_half[self.level] * (2 * share - 1) + wave.off,
        1 + (nth - many / 2 + 0.5) * spread + wave.high * trig.sin(turn),
    };
}

fn share_of(j: usize, n: usize) f64 {
    return @as(f64, @floatFromInt(j)) / @as(f64, @floatFromInt(n - 1));
}

fn between(a: [3]f64, b: [3]f64, share: f64) [3]f64 {
    return .{
        a[0] + (b[0] - a[0]) * share,
        a[1] + (b[1] - a[1]) * share,
        a[2] + (b[2] - a[2]) * share,
    };
}

pub fn distance(a: [3]f64, b: [3]f64) f64 {
    return trig.hypot(trig.hypot(a[0] - b[0], a[1] - b[1]), a[2] - b[2]);
}

test "innards: taut it is a line from hook to wound, let go it comes to lie where it is dropped" {
    const t = std.testing;
    const hook = [3]f64{ 10, 50, 9 };
    for (std.enums.values(Kind)) |kind| for (0..3) |level| {
        errdefer std.debug.print("{t} {d}\n", .{ kind, level });
        var rope: Innards = .{};
        rope.hooks(kind, @intCast(level), 1, hook, .{ 30, 50, 8 });
        for (0..20) |k| {
            const wound = [3]f64{ 30 + @as(f64, @floatFromInt(k)), 50, 8 };
            rope.out = distance(hook, wound);
            rope.step(.{ .hook = hook, .wound = wound });
        }
        const end = rope.strand(0)[rope.strand(0).len - 1].at;
        try t.expect(@abs(end[0] - 49) < 2);
        rope.gives(3);
        for (0..4) |_| rope.step(.{ .hook = hook, .wound = .{ 49, 50, 8 } });
        rope.drops(.{ 30, 53 });
        for (0..lies) |_| rope.step(null);
        for (0..rope.strands()) |i| for (rope.strand(i)) |node| {
            try t.expect(node.at[2] < 1);
            try t.expect(@abs(node.at[0] - 30) < rope.half() + 8 and
                @abs(node.at[1] - 53) < 14);
        };
        try t.expect(rope.live and rope.gone() == 0);
        for (0..goes + 1) |_| rope.step(null);
        try t.expect(!rope.live);
    };
}

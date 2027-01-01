//! the old things that stand on the painted land by hand, put down region by region

// each kind has a table of its own in things/; the ground under every foot is checked, a thing with
// no room stops the build and names the tile. rules and px: agent/workfiles/art/world/iron.txt,
// weight.txt, ends.txt, cherry.txt, land.txt
const std = @import("std");
const cliff = @import("cliff.zig");
const Source = @import("Source.zig");
const lay = @import("lay.zig");
const world_grid = @import("../world/grid.zig");
const layout = @import("engine:shader/layout.zig");
const cull = @import("engine:cull.zig");

const Site = @import("things/Site.zig");
const trees = @import("things/trees.zig");
const links = @import("things/links.zig");
const things_coast = @import("things/coast.zig");
const things_mast = @import("things/mast.zig");
const cable = @import("things/cable.zig");
const cover = @import("things/cover.zig");
const garden = @import("things/garden.zig");
const isle = @import("things/isle.zig");
const burnt = @import("things/burnt.zig");
const shambles = @import("things/shambles.zig");
const CableCar = @import("things/CableCar.zig");

pub const Error = Site.Error;

/// a giant whose trunk goes on to the top of the view: `middle` again every `step` px over its root
pub const Rising = extern struct { x: i32, foot: i32, step: i32, middle: layout.Sprite };

/// what moves by the clock, drawn by view/world/moving.zig
pub const Moving = struct {
    car: CableCar,
    koi: []const garden.Koi,
    /// the middle of the mast's crown line and the row it is sorted by
    mast: [3]i32,
    /// the humming line's spans, from the mast to the coast
    line: []const things_mast.Span,
    /// the stone lanterns' flames, px
    flames: []const [2]f32,
};

pub const Placed = struct {
    /// by their lowest row
    flats: std.ArrayList(layout.Sprite) = .empty,
    /// by `keys`: a mast's upper parts sort by its foot, not by their own lowest row
    standing: std.ArrayList(layout.Sprite) = .empty,
    /// the foot row each of `standing` sorts by, px
    keys: std.ArrayList(i32) = .empty,
    rising: std.ArrayList(Rising) = .empty,
    /// the solid tiles whose thing is taller than he is
    cover: *cliff.Solid,
    /// the tiles built up over the shore, no tide climbs them
    raised: *cliff.Solid,
    moving: Moving = undefined,
};

pub fn build(gpa: std.mem.Allocator, land: cliff.Land, out: *Placed) Error!void {
    const taken = try gpa.create(cliff.Solid);
    defer gpa.destroy(taken);
    taken.* = @splat(@splat(false));
    var site: Site = .{ .gpa = gpa, .land = land, .out = out, .taken = taken };
    defer site.stands.deinit(gpa);

    try trees.start(&site);
    try links.lay_all(&site);
    try trees.cherry(&site);
    try trees.stumps(&site);
    try things_coast.lay_all(&site);
    const crown = try things_mast.lay_all(&site);
    const car = try cable.lay_all(&site);
    try cover.lay_all(&site);
    try isle.lay_all(&site);
    burnt.lay_all(&site);
    shambles.lay_all(&site);
    const grown = try garden.lay_all(&site);
    out.moving = .{
        .car = car,
        .koi = grown.koi,
        .mast = crown,
        .line = site.line.items,
        .flames = grown.flames,
    };

    std.mem.sort(Site.Stand, site.stands.items, {}, key_above);
    for (site.stands.items) |one| {
        try out.standing.append(gpa, one.sprite);
        try out.keys.append(gpa, one.key);
    }
    std.mem.sort(layout.Sprite, out.flats.items, {}, bottom_above);
}

/// what a giant draws over its root down from row `top`: how many went into `out`
pub fn rise(giant: Rising, top: i32, out: []layout.Sprite) usize {
    var n: usize = 0;
    var row = giant.foot;
    while (row > top and n < out.len) : (n += 1) {
        row -= giant.step;
        out[n] = giant.middle;
        out[n].y = @floatFromInt(row - giant.step);
    }
    return n;
}

fn key_above(_: void, a: Site.Stand, b: Site.Stand) bool {
    return a.key < b.key;
}

fn bottom_above(_: void, a: layout.Sprite, b: layout.Sprite) bool {
    return cull.bottom(a) < cull.bottom(b);
}

const testing = std.testing;

const Bench = struct {
    source: Source,
    cells: lay.Cells,
    shown: lay.Shown,
    solid: cliff.Solid,
    cover: cliff.Solid,
    raised: cliff.Solid,
    taken: cliff.Solid,
    thirds: std.ArrayList(lay.Third),
    out: Placed,

    fn open(arena: std.mem.Allocator, kind: Source.Kind) !*Bench {
        const bench = try arena.create(Bench);
        bench.source = .{ .kind = @splat(@splat(kind)), .high = @splat(@splat(0)) };
        bench.cells = @splat(@splat(@splat(0)));
        bench.shown = @splat(@splat(0));
        bench.solid = @splat(@splat(false));
        bench.cover = @splat(@splat(false));
        bench.raised = @splat(@splat(false));
        bench.taken = @splat(@splat(false));
        bench.thirds = .empty;
        bench.out = .{ .cover = &bench.cover, .raised = &bench.raised };
        return bench;
    }

    fn site(bench: *Bench, arena: std.mem.Allocator) Site {
        return .{ .gpa = arena, .out = &bench.out, .taken = &bench.taken, .land = .{
            .source = &bench.source,
            .cells = &bench.cells,
            .shown = &bench.shown,
            .solid = &bench.solid,
            .thirds = &bench.thirds,
        } };
    }
};

test "a foot is refused on a road, in water, on a cliff, over a step and on another thing" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const bench = try Bench.open(arena.allocator(), .grass);
    var site = bench.site(arena.allocator());
    const foot: Site.Rect = .{ .x = 160, .y = 160, .w = 48, .h = 32 };
    try testing.expect(site.fits(foot, .land));
    for ([_]Source.Kind{ .road, .river, .sea, .bridge, .tree, .field }) |kind| {
        bench.source.kind[11][12] = kind;
        try testing.expect(!site.fits(foot, .land));
    }
    bench.source.kind[11][12] = .grass;
    bench.source.high[11][12] = 2;
    try testing.expect(!site.fits(foot, .land));
    bench.source.high[11][12] = 0;
    bench.shown[10][10] = lay.rock;
    try testing.expect(!site.fits(foot, .land));
    bench.shown[10][10] = 0;
    // a quay's paving is taken, yet he walks on it
    bench.taken[10][10] = true;
    try testing.expect(!site.fits(foot, .land));
    bench.taken[10][10] = false;
    try site.claim("a", foot, .land, .hides);
    try testing.expect(bench.solid[11][12] and bench.cover[10][10] and !bench.solid[12][12]);
    try testing.expect(!site.fits(.{ .x = 192, .y = 176, .w = 48, .h = 16 }, .land));
    const small: Site.Rect = .{ .x = 0, .y = 0, .w = 16, .h = 16 };
    const beside = site.near(.{ .x = 160, .y = 160 }, &.{small}, .land, 4);
    try testing.expectEqual(Site.Point{ .x = 160, .y = 144 }, beside.?);
}

test "a mast's parts all sort by its foot, a giant rises past the top of any view" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const bench = try Bench.open(arena.allocator(), .grass);
    var site = bench.site(arena.allocator());
    const foot = try things_mast.raise(&site);
    // its near guys stand before it, wires and rocks
    const near_rocks = foot.y + 33;
    for (site.stands.items) |one| {
        const is_rock = cull.bottom(one.sprite) == @as(f32, @floatFromInt(one.key));
        try testing.expect(one.key == foot.y or one.key == near_rocks or is_rock);
    }
    try trees.start(&site);
    try testing.expectEqual(3, bench.out.rising.items.len);
    var parts: [32]layout.Sprite = undefined;
    const giant = bench.out.rising.items[0];
    const n = rise(giant, giant.foot - 700, &parts);
    try testing.expect(parts[n - 1].y <= @as(f32, @floatFromInt(giant.foot - 700)));
    try testing.expectEqual(parts[0].y - 48, parts[1].y);
}

test "poles stand 3 to 6 tiles apart, never in a road, wires over every span" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const bench = try Bench.open(arena.allocator(), .lawn);
    for (0..world_grid.h) |y| for (886..891) |x| {
        bench.source.kind[y][x] = .road;
    };
    var site = bench.site(arena.allocator());
    var held: std.ArrayList(things_mast.Hold) = .empty;
    const from: things_mast.Hold = .{ .at = .{ .x = 888 * 16, .y = 400 * 16 }, .kind = .mast };
    const to: things_mast.Hold = .{ .at = .{ .x = 888 * 16, .y = 460 * 16 }, .kind = .tower };
    try things_mast.leg(&site, from, to, &held);
    try testing.expect(held.items.len > 10);
    const poles = held.items[1 .. held.items.len - 1];
    for (poles) |hold| {
        const x: usize = @intCast(@divFloor(hold.at.x, 16));
        try testing.expect(hold.kind == .pole and (x < 886 or x > 890));
    }
    for (poles[0 .. poles.len - 1], poles[1..]) |a, b| {
        const apart = b.at.y - a.at.y;
        try testing.expect(apart >= 3 * 16 and apart <= 6 * 16);
    }
    // a sprite a pole, the rest are its wires: from every hook down to the next, unbroken
    const wire_px = 2 * (to.at.y - from.at.y);
    const wires = site.stands.items.len - poles.len;
    try testing.expect(wires * layout.tile_px >= wire_px);
}

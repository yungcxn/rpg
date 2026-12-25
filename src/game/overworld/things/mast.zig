//! the mast, the humming line from it to the coast, the two lighthouses

const std = @import("std");
const Site = @import("Site.zig");
const wire = @import("wire.zig");
const Source = @import("../Source.zig");
const land_pack = @import("../../art/land/pack.zig");
const land_iron = @import("../../art/land/iron.zig");
const land_drawn = @import("../../art/land/drawn.zig");
const world_grid = @import("../../world/grid.zig");

/// what holds the wires; `hidden`: a wood stands there, he sees the wires over its crowns only
pub const Hold = struct {
    at: Site.Point,
    kind: enum { mast, pole, pylon, tower, hidden },
    turned: bool = false,
};

/// one wire between two holds, the one the spark runs on: `begin` px of way after the mast, `foot`
/// under its first hold. row = from + (to - from) t + 4 sag t (1 - t)
pub const Span = struct {
    from: [2]i32,
    to: [2]i32,
    sag: i32,
    key: i32,
    begin: i32,
    long: i32,
    foot: [2]i32,
    pole: bool,
    /// the pole is drawn the other way round: its torn wire hangs from its left arm
    turned: bool,

    pub fn at(one: Span, way: f32) [2]f32 {
        const t = way / @as(f32, @floatFromInt(one.long));
        const x: f32 = @floatFromInt(one.from[0]);
        const y: f32 = @floatFromInt(one.from[1]);
        const across: f32 = @floatFromInt(one.to[0] - one.from[0]);
        const down: f32 = @floatFromInt(one.to[1] - one.from[1]);
        const sag: f32 = @floatFromInt(one.sag);
        return .{ x + across * t, y + down * t + 4 * sag * t * (1 - t) };
    }
};

const mast_segs = 9;
const mast_high = mast_segs * 32;

/// the middle of the mast's crown line, and the row it is sorted by
pub fn lay_all(site: *Site) Site.Error![3]i32 {
    const foot = try raise(site);
    const coast = try tower(site, .{ 588, 831 }, 0);
    // the second one, by the river: the nearest open ground to the sketch's
    _ = try tower(site, .{ 336, 786 }, 24);

    var held: std.ArrayList(Hold) = .empty;
    defer held.deinit(site.gpa);
    var from: Hold = .{ .at = foot, .kind = .mast };
    for (corners) |tile| {
        const to = try corner(site, tile);
        try leg(site, from, to, &held);
        from = to;
    }
    try leg(site, from, .{ .at = coast, .kind = .tower }, &held);
    return .{ foot.x, foot.y - mast_high, foot.y };
}

const wire_gap = 13;

/// its foot: the ground line under its middle, where the road to it begins
pub fn raise(site: *Site) Site.Error!Site.Point {
    const at: Site.Point = .{ .x = 888 * Site.tile + 8, .y = 375 * Site.tile + 8 };
    try footing(site, "the mast", at);
    const top = at.y - mast_high;
    const climbs = (2 * mast_segs - 6) / 4;
    const back = land_pack.of(land_drawn.iron.climb_back);
    const front = land_pack.of(land_drawn.iron.climb_front);
    for (0..climbs) |i| try mast_part(site, at, back, -2, at.y - 48 - 64 * int(i));
    try lattice(site, at, mast_segs);
    for (0..climbs) |i| try mast_part(site, at, front, -2, at.y - 64 - 64 * int(i));
    try mast_part(site, at, land_pack.of(land_drawn.iron.mast_crown), -3, top + 5 * 16);
    try mast_part(site, at, land_pack.of(land_drawn.iron.rings), -3, top - 6 * 16);
    try mast_part(site, at, land_pack.of(land_drawn.iron.lamp), -1, top - 6 * 16);
    for ([_][2]i32{ .{ 92, -19 }, .{ 88, 33 } }) |off| for ([_]i32{ -1, 1 }) |side| {
        try guy(site, at, top, side * off[0], at.y + off[1]);
    };
    return at;
}

// the stone block a mast stands on
fn footing(site: *Site, name: []const u8, at: Site.Point) Site.Error!void {
    const base: Site.Rect = .{ .x = -33, .y = -16, .w = 66, .h = 40 };
    try site.claim(name, Site.from(at, base), .land, .hides);
    try mast_part(site, at, land_pack.of(land_drawn.iron.base), -3, at.y - 16);
}

fn lattice(site: *Site, at: Site.Point, segs: usize) !void {
    for (0..segs) |i| {
        const seg = if (i / 2 % 2 == 0)
            land_pack.of(land_drawn.iron.seg)
        else
            land_pack.of(land_drawn.iron.seg_white);
        try mast_part(site, at, seg, -1, at.y - 32 - 32 * int(i));
    }
}

/// a second mast that never grew past its first lengths
pub fn stump(site: *Site, tile: [2]i32) Site.Error!void {
    const at: Site.Point = .{ .x = tile[0] * Site.tile + 8, .y = tile[1] * Site.tile + 8 };
    try footing(site, "a mast's stump", at);
    try lattice(site, at, 2);
}

fn int(i: usize) i32 {
    return @intCast(i);
}

fn mast_part(site: *Site, at: Site.Point, part: land_pack.Piece, tiles: i32, y: i32) !void {
    try site.stand(at.y, Site.piece(part, at.x + tiles * Site.tile, y));
}

// a rock and its two wires to the mast, up to where they would cross its lattice
fn guy(site: *Site, at: Site.Point, top: i32, off: i32, foot: i32) !void {
    const x = at.x + off;
    const rock: Site.Rect = .{ .x = x - 8, .y = foot - 12, .w = 16, .h = 12 };
    try site.claim("a guy's rock", rock, .land, .low);
    const rock_x: f32 = @floatFromInt(x - 8);
    try site.stand(foot, land_iron.Old.rock.sprite(rock_x, @floatFromInt(foot - 16)));
    for ([_]i32{ 24, 150 }) |row| {
        const from = [2]i32{ x, foot - 7 };
        const rest = @divTrunc((from[1] - top - row) * wire_gap, @as(i32, @intCast(@abs(off))));
        try wire.hang(site, .{
            .from = from,
            .to = .{ at.x + @as(i32, if (off < 0) -wire_gap else wire_gap), top + row + rest },
            .key = @max(foot, at.y),
        });
    }
}

// its middle stands 68 px into the piece
const tower_middle = 68;

fn tower(site: *Site, tile: [2]i32, reach: i32) Site.Error!Site.Point {
    const foot: Site.Rect = .{ .x = -56, .y = -40, .w = 112, .h = 40 };
    const wanted: Site.Point = .{ .x = tile[0] * Site.tile + 8, .y = (tile[1] + 1) * Site.tile };
    const at = try site.found("a lighthouse", wanted, &.{foot}, .land, reach);
    try site.claim("a lighthouse", Site.from(at, foot), .land, .hides);
    const whole = land_pack.of(land_drawn.iron.tower);
    try site.stand(at.y, Site.piece(whole, at.x - tower_middle, at.y - 1 - whole.stands.?));
    return at;
}

// the sketch's way from the mast to the coast, a red pylon at each bend
const corners = [_][2]i32{
    .{ 828, 564 }, .{ 804, 636 }, .{ 762, 714 }, .{ 696, 762 }, .{ 636, 798 },
};
// two feet a side: he walks through under it
const pylon_feet = [_]Site.Rect{
    .{ .x = -34, .y = -24, .w = 16, .h = 24 }, .{ .x = 18, .y = -24, .w = 16, .h = 24 },
};
const pole_foot: Site.Rect = .{ .x = -5, .y = -10, .w = 10, .h = 10 };

fn corner(site: *Site, tile: [2]i32) Site.Error!Hold {
    const wanted = Site.foot_of(tile[0], tile[1]);
    const reach = 12;
    if (is_closed(site, wanted) and site.near(wanted, &pylon_feet, .land, reach) == null) {
        return .{ .at = wanted, .kind = .hidden };
    }
    const at = try site.found("a pylon", wanted, &pylon_feet, .land, reach);
    for (pylon_feet) |foot| try site.claim("a pylon", Site.from(at, foot), .land, .low);
    try site.stand(at.y, Site.on_foot(land_pack.of(land_drawn.iron.pylon), at.x, at.y));
    return .{ .at = at, .kind = .pylon };
}

// a wood nobody enters, or land nobody sees
fn is_closed(site: *Site, at: Site.Point) bool {
    return switch (kind_at(site, at)) {
        .none, .wood_mixed, .wood_groves, .wood_river, .wood_rowan, .wood_pine => true,
        .wood_shore, .giant_drowned, .giant_red, .giant_sakura, .wood_night, .log => true,
        .grass, .lawn, .heather, .moss, .road, .sand, .flat, .creek, .ebb, .stones => false,
        .field, .petals, .floor, .bog, .bridge, .sea, .river, .pool, .fall => false,
        .trunk, .tree, .wall, .stairs, .hollow => false,
    };
}

fn kind_at(site: *Site, at: Site.Point) Source.Kind {
    const x: usize = @intCast(std.math.clamp(@divFloor(at.x, Site.tile), 0, world_grid.w - 1));
    const y: usize = @intCast(std.math.clamp(@divFloor(at.y - 1, Site.tile), 0, world_grid.h - 1));
    return site.land.source.kind[y][x];
}

const pole_gap = 72;
// what he sees of a pylon's span: 6 to 11 tiles
const pylon_gap = 128;
const pole_reach = 5;

/// the poles between two holds, and the wires over all of them
pub fn leg(site: *Site, from: Hold, to: Hold, held: *std.ArrayList(Hold)) Site.Error!void {
    held.clearRetainingCapacity();
    try held.append(site.gpa, from);
    const way = [2]f32{
        @floatFromInt(to.at.x - from.at.x),
        @floatFromInt(to.at.y - from.at.y),
    };
    const long = std.math.hypot(way[0], way[1]);
    const count: usize = @round((long - 2 * pylon_gap) / pole_gap);
    for (0..count + 1) |i| {
        const step = (long - 2 * pylon_gap) / @as(f32, @floatFromInt(count));
        const t = (pylon_gap + step * @as(f32, @floatFromInt(i))) / long;
        const x: i32 = @round(way[0] * t);
        const y: i32 = @round(way[1] * t);
        const uneven: i32 = @intCast(Site.roll(x, y) % 17);
        const at: Site.Point = .{ .x = from.at.x + x, .y = from.at.y + y + uneven - 8 };
        try held.append(site.gpa, try pole(site, at, i % 2 == 1));
    }
    try held.append(site.gpa, to);
    for (held.items[0 .. held.items.len - 1], held.items[1..]) |a, b| try span(site, a, b);
}

fn pole(site: *Site, wanted: Site.Point, mirrored: bool) Site.Error!Hold {
    if (is_closed(site, wanted)) return .{ .at = wanted, .kind = .hidden };
    const at = try site.found("a pole", wanted, &.{pole_foot}, .land, pole_reach);
    try site.claim("a pole", Site.from(at, pole_foot), .land, .low);
    const stands: i32 = land_iron.Old.pole.piece().stands.?;
    const drawn_pole = land_iron.Old.pole.sprite(
        @floatFromInt(at.x - 8),
        @floatFromInt(at.y - 1 - stands),
    );
    try site.stand(at.y, Site.flipped_if(drawn_pole, mirrored));
    return .{ .at = at, .kind = .pole, .turned = mirrored };
}

fn span(site: *Site, a: Hold, b: Hold) !void {
    if (kind_at(site, a.at) == .none and kind_at(site, b.at) == .none) return;
    const way = std.math.hypot(
        @as(f32, @floatFromInt(b.at.x - a.at.x)),
        @as(f32, @floatFromInt(b.at.y - a.at.y)),
    );
    const is_long = a.kind == .pylon or b.kind == .pylon;
    const sag: i32 = @round(way / @as(f32, if (is_long) 11 else 9));
    for ([_]i32{ -1, 1 }) |side| {
        const from = hook(a, side);
        const to = hook(b, side);
        const key = @max(a.at.y, b.at.y);
        try wire.hang(site, .{ .from = from, .to = to, .sag = sag, .key = key });
        if (side == 1) continue;
        const begin = if (site.line.getLastOrNull()) |last| last.begin + last.long else 0;
        try site.line.append(site.gpa, .{
            .from = from,
            .to = to,
            .sag = sag,
            .key = key,
            .begin = begin,
            .long = @max(1, @as(i32, @round(way))),
            .foot = .{ a.at.x, a.at.y },
            .pole = a.kind == .pole,
            .turned = a.turned,
        });
    }
}

// where a wire hangs on what holds it, left or right of its middle
fn hook(hold: Hold, side: i32) [2]i32 {
    const off: [2]i32 = switch (hold.kind) {
        .pole, .hidden => .{ 5, 58 },
        .pylon => .{ 45, 86 },
        // the foot of its upper guys; the gallery under the lamp
        .mast => .{ wire_gap, mast_high - 150 },
        .tower => .{ 18, 160 },
    };
    return .{ hold.at.x + side * off[0], hold.at.y - off[1] };
}

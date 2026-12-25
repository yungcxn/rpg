//! the painted land laid into the builder: grounds, cliffs, ways, old things, woods, what is solid

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const world_ground = @import("../world/ground.zig");
const land_pack = @import("../art/land/pack.zig");
const Builder = @import("Builder.zig");
const Source = @import("Source.zig");
const cliff = @import("cliff.zig");
const Fall = @import("Fall.zig");
const lay = @import("lay.zig");
const things = @import("things.zig");
const ways = @import("ways.zig");
const sow = @import("woods/sow.zig");

/// before anything is put down by hand
pub fn build(gpa: std.mem.Allocator, builder: *Builder) !void {
    const source = builder.source;
    const shown = try gpa.create(lay.Shown);
    try cliff.mark(source, shown);
    try ways.mark(source, shown);
    var thirds = try lay.grounds(gpa, source, shown, &builder.cells);
    const land: cliff.Land = .{
        .source = source,
        .cells = &builder.cells,
        .shown = shown,
        .solid = &builder.solid,
        .thirds = &thirds,
    };
    builder.rims = try cliff.build(gpa, land);
    builder.rocky = builder.solid;

    var over: ways.Placed = .{};
    try ways.build(gpa, land, &over);
    var fallen: Fall.Placed = .{};
    try Fall.build(gpa, land, &fallen);
    builder.cover = builder.solid;
    var stood: things.Placed = .{ .cover = &builder.cover, .raised = &builder.raised };
    try things.build(gpa, land, &stood);
    close(source, builder);
    for (over.open.items) |at| {
        builder.solid[at[1]][at[0]] = false;
        builder.cover[at[1]][at[0]] = false;
    }

    for (thirds.items) |third| {
        const at = [2]f32{ @floatFromInt(third.at[0]), @floatFromInt(third.at[1]) };
        try builder.flats.append(gpa, land_pack.tile_sprite(
            third.cell,
            at[0] * layout.tile_px,
            at[1] * layout.tile_px,
        ));
    }
    try builder.flats.appendSlice(gpa, stood.flats.items);
    try over.flats.appendSlice(gpa, fallen.flats.items);
    builder.decks = over.flats.items;
    builder.sprays = fallen.sprays.items;
    for ([_][]const layout.Sprite{ over.standing.items, fallen.standing.items }) |list| {
        for (list) |one| try builder.stand(gpa, one, @intFromFloat(ways.foot(one)));
    }
    for (stood.standing.items, stood.keys.items) |one, key| try builder.stand(gpa, one, key);
    builder.rising = stood.rising.items;
    builder.moving = stood.moving;
    try sow.fill(gpa, source, &builder.seeds);
    for (&source.kind, 0..) |*row, y| for (row, 0..) |kind, x| {
        if (kind == .field and builder.is_bare(x, y)) builder.tall[y][x] = .wheat;
    };
}

// what stops him by its kind alone; the sea wall is laid with its stairs and quay
fn close(source: *const Source, builder: *Builder) void {
    for (&source.kind, 0..) |*row, y| for (row, 0..) |kind, x| {
        if (is_water(kind)) {
            builder.solid[y][x] = true;
            builder.cover[y][x] = false;
        } else if (is_closed(kind)) {
            builder.solid[y][x] = true;
            builder.cover[y][x] = true;
        }
    };
}

pub fn is_water(kind: Source.Kind) bool {
    return lay.is_deep(kind);
}

fn is_closed(kind: Source.Kind) bool {
    return is_wood(kind) or switch (kind) {
        .none, .trunk, .tree, .log => true,
        .grass, .lawn, .heather, .moss, .road, .sand, .flat, .creek, .ebb, .stones => false,
        .field, .petals, .floor, .bog, .bridge, .sea, .river, .pool, .fall => false,
        .wall, .stairs, .hollow => false,
        .wood_mixed, .wood_groves, .wood_river, .wood_rowan, .wood_pine, .wood_shore => false,
        .wood_night, .giant_drowned, .giant_red, .giant_sakura => false,
    };
}

pub fn is_wood(kind: Source.Kind) bool {
    return switch (kind) {
        .wood_mixed, .wood_groves, .wood_river, .wood_rowan, .wood_pine, .wood_shore => true,
        .wood_night, .giant_drowned, .giant_red, .giant_sakura => true,
        .none, .grass, .lawn, .heather, .moss, .road, .sand, .flat, .creek, .ebb, .stones => false,
        .field, .petals, .floor, .bog, .bridge, .sea, .river, .pool, .fall => false,
        .trunk, .tree, .wall, .stairs, .hollow, .log => false,
    };
}

/// water he wades through
pub fn is_shallow(kind: Source.Kind) bool {
    return kind == .creek or kind == .bog;
}

pub fn surface(kind: Source.Kind) world_ground.Surface {
    return switch (kind) {
        .road, .stairs, .stones, .wall => .path,
        .sand, .flat, .ebb => .sand,
        .bridge, .hollow, .log => .wood,
        .none, .grass, .lawn, .heather, .moss, .field, .petals, .floor, .tree, .trunk => .grass,
        .creek, .bog, .sea, .river, .pool, .fall => .grass,
        .wood_mixed, .wood_groves, .wood_river, .wood_rowan, .wood_pine, .wood_shore => .grass,
        .wood_night, .giant_drowned, .giant_red, .giant_sakura => .grass,
    };
}

test {
    _ = Fall;
    _ = ways;
    _ = sow;
}

//! the painted land shrunk to the map he opens: a px of the palette for each few tiles

const std = @import("std");
const palette = @import("palette");
const map_page = @import("../art/menu/map_page.zig");
const world_grid = @import("../world/grid.zig");
const Source = @import("Source.zig");

const side = map_page.tiles_a_px;
const w = map_page.size[0];
const h = map_page.size[1];

/// a byte a px, as tool/menu.zig reads it
pub const Picture = [h][w]u8;

comptime {
    if (w * side != world_grid.w or h * side != world_grid.h)
        @compileError("art/menu/map_page.zig size is not the land's");
}

// what is narrower than a px shows once it holds this many of its tiles, else it would break up
const thin = [_]struct { Source.Kind, u8 }{
    .{ .bridge, 4 }, .{ .road, 8 },  .{ .stairs, 8 },
    .{ .river, 9 },  .{ .creek, 9 }, .{ .wall, 11 },
};

// two colours by turns from px to px, or one
fn look_of(kind: Source.Kind) [2]palette.Color {
    return switch (kind) {
        .none => @splat(.ink),
        .grass, .moss, .floor => @splat(.green),
        .lawn => @splat(.lime),
        .heather => @splat(.purple),
        .petals => @splat(.pink),
        .field => @splat(.orange),
        .road, .stones, .stairs => @splat(.sand),
        .sand, .ebb, .flat => @splat(.peach),
        .sea, .pool => @splat(.blue),
        .river, .creek, .fall => @splat(.sky),
        .bog => @splat(.navy),
        .bridge => @splat(.red),
        .wall => @splat(.snow),
        .hollow, .log, .trunk => @splat(.wine),
        .wood_mixed, .wood_groves, .wood_river, .wood_shore, .tree => .{ .green, .navy },
        .wood_pine, .wood_night, .giant_drowned => .{ .navy, .green },
        .wood_rowan, .giant_red => .{ .rust, .green },
        .giant_sakura => .{ .pink, .purple },
    };
}

pub fn picture(source: *const Source, out: *Picture) void {
    for (out, 0..) |*row, y| for (row, 0..) |*px, x| {
        px.* = @backingInt(seen(source, x * side, y * side)[(x + y) % 2]);
    };
}

// the look of the square of tiles with its top left at x, y: a thin kind, else what most have
fn seen(source: *const Source, x: usize, y: usize) [2]palette.Color {
    var kinds: std.EnumArray(Source.Kind, u8) = .initFill(0);
    for (source.kind[y..][0..side]) |*row| {
        for (row[x..][0..side]) |kind| kinds.getPtr(kind).* += 1;
    }
    for (thin) |one| {
        const kind, const least = one;
        if (kinds.get(kind) >= least) return look_of(kind);
    }

    var most: u8 = 0;
    var best: [2]palette.Color = undefined;
    for (std.enums.values(Source.Kind)) |kind| {
        const look = look_of(kind);
        var share: u8 = 0;
        for (std.enums.values(Source.Kind)) |other| {
            if (std.meta.eql(look_of(other), look)) share += kinds.get(other);
        }
        if (share <= most) continue;
        most = share;
        best = look;
    }
    return best;
}

test "a px shows what most of its tiles are, a road through it before the grass, woods by turns" {
    const t = std.testing;
    const source = try t.allocator.create(Source);
    defer t.allocator.destroy(source);
    for (&source.kind) |*row| @memset(row, .grass);
    for (source.kind[0..side]) |*row| {
        @memset(row[side..][0..2], .road);
        @memset(row[2 * side ..][0..1], .road);
        @memset(row[3 * side ..][0 .. 2 * side], .wood_mixed);
        // two kinds of one look count together against a third
        @memset(row[5 * side ..][0..2], .sea);
        @memset(row[5 * side + 2 ..][0..2], .pool);
    }
    const out = try t.allocator.create(Picture);
    defer t.allocator.destroy(out);
    picture(source, out);
    const wanted = [_]palette.Color{ .green, .sand, .green, .navy, .green, .blue, .green };
    for (wanted, out[0][0..wanted.len]) |color, px| try t.expectEqual(@backingInt(color), px);
    try t.expectEqual(@backingInt(palette.Color.green), out[1][3]);
}

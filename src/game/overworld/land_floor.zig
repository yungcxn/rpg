//! the floor a px of the land shows: which ground, wood or stone, and its color there

const std = @import("std");
const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
const Wet = @import("Wet.zig");
const baked = @import("baked.zig");
const game_overworld = @import("../overworld.zig");
const land_pack = @import("../art/land/pack.zig");
const base_sheet = @import("../art/base/sheet.zig");
const reach_mark = @import("../art/reach_mark.zig");

pub const Shown = struct { floor: reach_mark.Floor, color: palette.Color };

const decks = game_overworld.built.decks;

/// the land in view: of the bridges only the pieces there are asked for a px
pub const View = struct {
    wet: Wet,
    near: [decks.len]u8 = undefined,
    n: usize = 0,

    pub fn of(wet: Wet, cam: [2]f32, view: [2]f32) View {
        var out: View = .{ .wet = wet };
        for (decks, 0..) |*deck, i| {
            const size: layout.Size = @bitCast(deck.size);
            const wide: f32 = @floatFromInt(@as(u32, size.w) * layout.tile_px);
            const high: f32 = @floatFromInt(@as(u32, size.h) * layout.tile_px);
            const away = deck.x > cam[0] + view[0] or deck.x + wide < cam[0] or
                deck.y > cam[1] + view[1] or deck.y + high < cam[1];
            if (away) continue;
            out.near[out.n] = @intCast(i);
            out.n += 1;
        }
        return out;
    }

    // a bridge is laid over the map's own tiles, the last piece on top
    fn deck_at(self: *const View, px: @Vector(2, i32)) ?Shown {
        for (0..self.n) |back| {
            const color = drawn_at(&decks[self.near[self.n - 1 - back]], px);
            if (color != .clear) return .{ .floor = of_deck(color), .color = color };
        }
        return null;
    }
};

/// null: a wall, a cliff, deep water, or a thing of the map lies over the ground there
pub fn at(land: *const View, px: @Vector(2, i32)) ?Shown {
    const grids = game_overworld.grids;
    const index = game_overworld.tile_index(px);
    if (grids.solid.isSet(index) or grids.cover.isSet(index)) return null;
    if (land.deck_at(px)) |deck| return deck;
    if (grids.ledge.isSet(index) or grids.water.isSet(index)) return null;
    const shown = of_tile(grids, index, .{
        @intCast(@mod(px[0], layout.tile_px)), @intCast(@mod(px[1], layout.tile_px)),
    }) orelse return null;
    return if (land.wet.depth(px) > 0) .{ .floor = .pool, .color = .sky } else shown;
}

/// the color a still sprite of the second page shows at a px of the land
fn drawn_at(sprite: *const layout.Sprite, px: @Vector(2, i32)) palette.Color {
    const size: layout.Size = @bitCast(sprite.size);
    const own: layout.Cell = @bitCast(sprite.cell);
    const wide = @as(i32, size.w) * layout.tile_px;
    const into = px - @Vector(2, i32){ @intFromFloat(sprite.x), @intFromFloat(sprite.y) };
    const high = @as(i32, size.h) * layout.tile_px;
    if (into[0] < 0 or into[1] < 0 or into[0] >= wide or into[1] >= high) return .clear;
    const page = layout.page_origin(layout.Size, "second_page", sprite.size) >> 16;
    const x: u32 = @intCast(if (own.flip) wide - 1 - into[0] else into[0]);
    return base_sheet.color(
        @as(u32, own.tx) * layout.tile_px + x,
        @as(u32, own.ty) * layout.tile_px + page + @as(u32, @intCast(into[1])),
    );
}

// boards, slabs, or the mound its end lies on
fn of_deck(color: palette.Color) reach_mark.Floor {
    return switch (color) {
        .green => .grass,
        .lime => .lawn,
        .purple => .heather,
        .wine, .red, .rust, .orange, .sand, .pink, .peach => .planks,
        .clear, .ink, .navy, .blue, .sky, .snow => .stone,
    };
}

/// the dry floor at a px of a tile
fn of_tile(grids: *const baked.Grids, index: usize, into: [2]u32) ?Shown {
    const under, const over = grids.cells[index];
    const surface = grids.surface[index];
    // boards laid on the ground, in a log
    if (surface == .wood) return .{ .floor = .planks, .color = .orange };
    const lying = texel(over, into);
    const ground = land_pack.ground_of(over);
    if (lying != .clear) return .{ .floor = .of(ground orelse return null), .color = lying };
    const color = texel(under, into);
    if (color == .clear) return null;
    if (land_pack.ground_of(under)) |own| return .{ .floor = .of(own), .color = color };
    const floor: reach_mark.Floor = switch (surface) {
        // the steps of a road up are sand
        .path => switch (color) {
            .sand, .orange, .rust => .road,
            .clear, .ink, .wine, .navy, .red, .green, .lime, .purple, .blue => .stone,
            .pink, .sky, .peach, .snow => .stone,
        },
        // the high land's rims bring its ground along
        .grass, .sand, .wood => switch (color) {
            .green => .grass,
            .lime => .lawn,
            .navy => .shade,
            .purple => .heather,
            .sand => .beach,
            .peach => .flat,
            .clear, .ink, .wine, .red, .rust, .orange, .blue, .pink, .sky, .snow => return null,
        },
    };
    return .{ .floor = floor, .color = color };
}

fn texel(bits: u32, into: [2]u32) palette.Color {
    const own: layout.Cell = @bitCast(bits);
    if (layout.get(layout.Cell, "present", bits) == 0) return .clear;
    const page = layout.page_origin(layout.Cell, "tint", bits) >> 16;
    return base_sheet.color(
        @as(u32, own.tx) * layout.tile_px + into[0],
        @as(u32, own.ty) * layout.tile_px + page + into[1],
    );
}

const testing = std.testing;

test "exhaustive: every px of every tile he can stand on has a floor or a thing lies over it" {
    const Look = struct { cells: [2]u32, surface: u8 };
    var looks: std.AutoHashMapUnmanaged(Look, void) = .empty;
    defer looks.deinit(testing.allocator);
    const grids = game_overworld.grids;
    var met: std.EnumSet(reach_mark.Floor) = .empty;
    for (&grids.cells, &grids.surface, 0..) |cells, surface, index| {
        const stops = grids.solid.isSet(index) or grids.cover.isSet(index) or
            grids.ledge.isSet(index) or grids.water.isSet(index);
        if (stops) continue;
        const look: Look = .{ .cells = cells, .surface = @backingInt(surface) };
        if ((try looks.getOrPut(testing.allocator, look)).found_existing) continue;
        for (0..layout.tile_px) |y| for (0..layout.tile_px) |x| {
            const into = [2]u32{ @intCast(x), @intCast(y) };
            if (of_tile(grids, index, into)) |shown| {
                met.insert(shown.floor);
                const mark = reach_mark.marks.get(shown.floor);
                try testing.expect(mark.color != shown.color or mark.tip != shown.color);
                continue;
            }
            // nothing there: only where a thing covers it, or on rock
            const covered = texel(cells[1], into) != .clear and
                land_pack.ground_of(cells[1]) == null;
            const is_rock = land_pack.ground_of(cells[0]) == null;
            if (covered or is_rock) continue;
            std.debug.print("tile {d} px {d},{d}: a ground without a floor\n", .{ index, x, y });
            return error.NoFloor;
        };
    }
    for (std.enums.values(reach_mark.Floor)) |floor| {
        if (met.contains(floor)) continue;
        std.debug.print("no place of the map shows {t}\n", .{floor});
        return error.FloorNowhere;
    }
}

test "exhaustive: every px of a bridge he can stand on is a floor whose marks show" {
    const grids = game_overworld.grids;
    var seen: usize = 0;
    for (decks) |*deck| {
        const size: layout.Size = @bitCast(deck.size);
        const left: i32 = @intFromFloat(deck.x);
        const top: i32 = @intFromFloat(deck.y);
        const land: View = .of(.sea_at(0), .{ deck.x, deck.y }, .{ 1, 1 });
        for (0..@as(usize, size.h) * layout.tile_px) |y| {
            for (0..@as(usize, size.w) * layout.tile_px) |x| {
                const into = @Vector(2, i32){ @intCast(x), @intCast(y) };
                const px = @Vector(2, i32){ left, top } + into;
                const index = game_overworld.tile_index(px);
                if (grids.solid.isSet(index) or grids.cover.isSet(index)) continue;
                if (drawn_at(deck, px) == .clear) continue;
                const shown = at(&land, px) orelse return error.NoFloor;
                const mark = reach_mark.marks.get(shown.floor);
                try testing.expect(mark.color != shown.color or mark.tip != shown.color);
                seen += 1;
            }
        }
    }
    try testing.expect(seen > 10_000);
}

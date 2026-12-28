//! the ground a frame of his is drawn on, each px by what is there: grass, bare earth, water

const std = @import("std");
const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
const Game = @import("../../../Game.zig");
const game_overworld = @import("../../../overworld.zig");
const Wet = @import("../../../overworld/Wet.zig");
const bare_ground = @import("bare_ground.zig");
const Weave = @import("../../../art/form/pirate/flag/Cloth/Weave.zig");
const Color = palette.Color;

const Ground = @This();

/// the most runs his things shade of it a frame
pub const max_shades = 900;

wet: Wet,
/// some of what is seen is water, is bare earth: else no px asks
has_water: bool = false,
has_bare: bool = false,

/// `cam`: the view's corner on the field
pub fn of(game: *const Game, cam: [2]f32) Ground {
    var ground: Ground = .{ .wet = .of(&game.counters) };
    const corner = [2]i32{ @intFromFloat(@floor(cam[0])), @intFromFloat(@floor(cam[1])) };
    // one more than fit: a tile is cut by the view's far edge
    const across = layout.max_art[0] / layout.tile_px + 2;
    const down = layout.max_art[1] / layout.tile_px + 2;
    for (0..down) |row| for (0..across) |column| {
        const tile = game_overworld.tile_index(.{
            corner[0] + @as(i32, @intCast(column * layout.tile_px)),
            corner[1] + @as(i32, @intCast(row * layout.tile_px)),
        });
        ground.has_water = ground.has_water or ground.wet.reaches(tile);
        ground.has_bare = ground.has_bare or game_overworld.grids.surface[tile] != .grass;
    };
    return ground;
}

/// the water at one place, where nothing else of the ground is asked
pub const Sea = struct {
    wet: bool,
    /// px of who stands there that are under it, as the shader sinks him (engine shader/water.zig)
    dip: f32,

    pub fn at(game: *const Game, place: [2]f64) Sea {
        const wet: Wet = .of(&game.counters);
        const px = [2]i32{ Weave.px_of(place[0]), Weave.px_of(place[1]) };
        const deep = @as(f32, @floatFromInt(wet.depth(px))) * (layout.sunk_px / @as(f32, Wet.step));
        return .{
            .wet = wet.is_over_water(px),
            .dip = @floor(std.math.clamp(deep, 0, layout.max_dip)),
        };
    }
};

/// a place on the screen's ground
pub fn is_wet(ground: Ground, at: [2]f64) bool {
    return ground.has_water and
        ground.wet.is_over_water(.{ Weave.px_of(at[0]), Weave.px_of(at[1]) });
}

/// what of a thing its px are
const Part = enum {
    /// torn out of the ground, lying on it: water has none of it
    earth,
    /// its green is the shade of whatever is there, water too
    shade,
    /// lying on the water: the shore has none of it
    water,
    /// in the colors of its own place; no earth is thrown up out of water
    stands,
};

pub fn earth(ground: Ground, pen: anytype) Pen(@TypeOf(pen)) {
    return .{ .pen = pen, .ground = ground, .part = .earth };
}

pub fn on_water(ground: Ground, pen: anytype) Pen(@TypeOf(pen)) {
    return .{ .pen = pen, .ground = ground, .part = .water };
}

pub fn shade(ground: Ground, pen: anytype) Pen(@TypeOf(pen)) {
    return .{ .pen = pen, .ground = ground, .part = .shade };
}

/// the light a fire at `at` throws on the ground, water too
pub fn light(ground: Ground, pen: anytype, at: [2]f64) Pen(@TypeOf(pen)) {
    return .{ .pen = bare_ground.shone(pen, at), .ground = ground, .part = .stands };
}

/// what comes up from `at` or stands there
pub fn stands(ground: Ground, pen: anytype, at: [2]f64) Pen(@TypeOf(pen)) {
    return .{ .pen = bare_ground.on(pen, at), .ground = ground, .part = .stands };
}

/// what swells or spouts out of the ground itself, on water water does
pub fn wells(ground: Ground, pen: anytype, at: [2]f64) Pen(@TypeOf(pen)) {
    var out = ground.stands(pen, at);
    if (ground.is_wet(at)) out.pen.remap = &watery;
    return out;
}

const watery = blk: {
    var map = palette.bare_ground;
    map[@backingInt(Color.lime)] = .sky;
    map[@backingInt(Color.green)] = .blue;
    map[@backingInt(Color.orange)] = .sky;
    map[@backingInt(Color.rust)] = .blue;
    map[@backingInt(Color.wine)] = .navy;
    break :blk map;
};

fn Pen(comptime Inner: type) type {
    return struct {
        pen: Inner,
        ground: Ground,
        part: Part,
        /// px all of it is drawn lower: a place of the field on the screen
        down: f64 = 0,
        /// weed: its green is no grass
        is_weed: bool = false,

        const Self = @This();

        pub fn lower(on: Self, px: f64) Self {
            var out = on;
            out.down = px;
            return out;
        }

        pub fn put(on: Self, x: f64, given: f64, color: Color) void {
            const y = given + on.down;
            if (on.part == .water) {
                if (on.ground.is_wet(.{ x, y })) on.pen.put(x, y, color);
                return;
            }
            const is_turf = !on.is_weed and (color == .lime or color == .green);
            const keeps_color = switch (on.part) {
                .earth => !is_turf and !on.ground.has_water,
                .shade => keeps: {
                    if (color == .green) return on.pen.shade(x, y);
                    break :keeps !is_turf;
                },
                .stands, .water => true,
            };
            const is_lawn = !on.ground.has_water and !on.ground.has_bare;
            if (keeps_color or is_lawn) return on.pen.put(x, y, color);
            if (on.ground.is_wet(.{ x, y })) {
                // lit blades: on water its own shade
                if (on.part == .shade) on.pen.put(x, y, .blue);
                return;
            }
            const pen = if (is_turf) bare_ground.on(on.pen, .{ x, y }) else on.pen;
            pen.put(x, y, color);
        }

        /// as Weave.put_row asks: tile by tile where some of it is turf
        pub fn put_row(on: Self, given: [2]i32, mask: u64, row: *const [Weave.word]u8) void {
            const at = [2]i32{ given[0], given[1] + Weave.px_of(on.down) };
            if (on.part == .shade) {
                const dark = bits(row, .green) & mask;
                on.shade_row(at, dark);
                const rest = mask & ~dark;
                if (rest != 0) on.put_seen(at, rest, row);
            } else on.put_seen(at, mask, row);
        }

        fn shade_row(on: Self, at: [2]i32, mask: u64) void {
            if (comptime std.meta.hasMethod(Inner, "shade_row")) return on.pen.shade_row(at, mask);
            var left = mask;
            while (left != 0) : (left &= left - 1)
                on.pen.shade(@floatFromInt(at[0] + @as(i32, @ctz(left))), @floatFromInt(at[1]));
        }

        fn put_seen(on: Self, at: [2]i32, mask: u64, row: *const [Weave.word]u8) void {
            if (on.part == .water) return Weave.put_row(on.pen, at, on.wet_bits(at, mask), row);
            const is_lawn = !on.ground.has_water and !on.ground.has_bare;
            if (on.part == .stands or is_lawn) return Weave.put_row(on.pen, at, mask, row);
            const green = (bits(row, .lime) | bits(row, .green)) & mask;
            const turf = if (on.is_weed) 0 else green;
            const wet = on.wet_bits(at, if (on.part == .earth) mask else turf);
            if (wet != 0 and on.part == .shade) {
                const water: [Weave.word]u8 = @splat(@backingInt(Color.blue));
                Weave.put_row(on.pen, at, wet, &water);
            }
            Weave.put_row(on.pen, at, mask & ~turf & ~wet, row);
            var left = turf & ~wet;
            while (left != 0) {
                const x = at[0] + @as(i32, @ctz(left));
                const past = @divFloor(x, layout.tile_px) * layout.tile_px + layout.tile_px - at[0];
                const tile = if (past < Weave.word)
                    (@as(u64, 1) << @intCast(past)) - 1
                else
                    ~@as(u64, 0);
                const place = [2]f64{ @floatFromInt(x), @floatFromInt(at[1]) };
                Weave.put_row(bare_ground.on(on.pen, place), at, left & tile, row);
                left &= ~tile;
            }
        }

        fn wet_bits(on: Self, at: [2]i32, asked: u64) u64 {
            if (!on.ground.has_water) return 0;
            var out: u64 = 0;
            var left = asked;
            while (left != 0) : (left &= left - 1) {
                const x = at[0] + @as(i32, @ctz(left));
                if (on.ground.wet.is_over_water(.{ x, at[1] })) out |= left & ~(left - 1);
            }
            return out;
        }

        pub fn in_light(on: Self, burning: []const Color) Self {
            var out = on;
            out.pen = on.pen.in_light(burning);
            return out;
        }

        /// cyborg_ink.in_shade asks: what it draws green is a shade from now on
        pub fn shades(on: Self) Self {
            var out = on;
            out.part = .shade;
            return out;
        }

        /// anchor/own_green.zig asks
        pub fn own_green(on: Self) Self {
            var out = on;
            out.pen.remap = null;
            out.is_weed = true;
            return out;
        }

        /// crumbs.draw asks before it throws earth up
        pub fn has_earth(on: Self, at: [2]f64) bool {
            return !on.ground.is_wet(at);
        }
    };
}

fn bits(row: *const [Weave.word]u8, color: Color) u64 {
    const colors: @Vector(Weave.word, u8) = row.*;
    return @bitCast(colors == @as(@TypeOf(colors), @splat(@backingInt(color))));
}

test {
    _ = @import("test_ground.zig");
}

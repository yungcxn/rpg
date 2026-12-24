//! a tile grid of any size: its collision grid, the box tests and the stepped mover over it
const std = @import("std");
const Bresenham = @import("engine:Bresenham.zig");
const bits = @import("engine:data/bits.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");

pub fn Of(comptime width: u32, comptime height: u32) type {
    return struct {
        pub const w = width;
        pub const h = height;
        /// one bit a tile, row by row
        pub const Solid = bits.Of(w * h);

        /// the first solid tile under a box of whole px, row by row
        pub fn first_solid_in(solid: *const Solid, box: [4]i32) ?[2]i32 {
            const left = tile_of(box[0]);
            const top = tile_of(box[1]);
            const right = tile_of(box[0] + box[2] - 1);
            const bottom = tile_of(box[1] + box[3] - 1);
            var tile_y = top;
            while (tile_y <= bottom) : (tile_y += 1) {
                var tile_x = left;
                while (tile_x <= right) : (tile_x += 1) {
                    if (is_solid_in(solid, tile_x, tile_y)) return .{ tile_x, tile_y };
                }
            }
            return null;
        }

        pub fn is_solid_in(solid: *const Solid, tile_x: i32, tile_y: i32) bool {
            const outside = tile_x < 0 or tile_y < 0 or tile_x >= w or tile_y >= h;
            if (outside) return true;
            return solid.isSet(@as(usize, @intCast(tile_y)) * w + @as(usize, @intCast(tile_x)));
        }

        /// from `at` (px) to the middle of the nearest set tile, of those at most `reach` columns
        /// and rows off
        pub fn nearest_in(
            set: *const Solid,
            at: @Vector(2, f32),
            comptime reach: i32,
        ) ?@Vector(2, f32) {
            const middle = [2]i32{ tile_of(@floor(at[0])), tile_of(@floor(at[1])) };
            const left = @max(0, middle[0] - reach);
            const right = @min(w - 1, middle[0] + reach);
            if (left > right) return null;
            var best: ?@Vector(2, f32) = null;
            var best_squared: f32 = std.math.floatMax(f32);
            var tile_y = @max(0, middle[1] - reach);
            while (tile_y <= @min(h - 1, middle[1] + reach)) : (tile_y += 1) {
                const first: usize = @intCast(tile_y * w + left);
                var tiles = set.run(first, @intCast(right - left + 1));
                while (tiles != 0) : (tiles &= tiles - 1) {
                    const tile = @Vector(2, f32){
                        tile_pos(left + @ctz(tiles)),
                        tile_pos(tile_y),
                    };
                    const offset = tile + @as(@Vector(2, f32), @splat(layout.tile_px / 2)) - at;
                    const squared = @reduce(.Add, offset * offset);
                    if (squared >= best_squared) continue;
                    best_squared = squared;
                    best = offset;
                }
            }
            return best;
        }

        /// where a slide ends, in subpixels, and the axes a wall stopped
        const Slid = struct { pos: @Vector(2, i32), blocked: [2]bool };

        /// a box (x and y from the position's px, w and h, in px, each at least 1) moved by
        /// `step` subpixels: px by px along the line (engine Bresenham), an axis stopping at
        /// the first px whose leading edge enters a solid tile, snug against it; an axis never
        /// stopped keeps its subpixels; only entered tiles are tested, so nothing tunnels and a
        /// box overlapping a wall can still leave it (proofs/Proofs/Slide.lean)
        pub fn slide(
            solid: *const Solid,
            pos: @Vector(2, i32),
            step: @Vector(2, i32),
            box: [4]i32,
        ) Slid {
            const target = pos + step;
            var at = fixed.px(pos);
            var blocked = [2]bool{ false, false };
            var line: Bresenham = .init(at, fixed.px(target));
            var previous = line.next().?;
            while (line.next()) |point| {
                inline for (0..2) |axis| {
                    const delta = point[axis] - previous[axis];
                    if (delta != 0 and !blocked[axis]) {
                        if (enters_solid(solid, at, axis, delta, box)) {
                            blocked[axis] = true;
                        } else at[axis] += delta;
                    }
                }
                if (blocked[0] and blocked[1]) break;
                previous = point;
            }
            var end = target;
            inline for (0..2) |axis| if (blocked[axis]) {
                const snug: i32 = if (step[axis] > 0) fixed.one - 1 else 0;
                end[axis] = fixed.from_px(at)[axis] + snug;
            };
            return .{ .pos = end, .blocked = blocked };
        }

        // a box at px `at` stepping one px (`delta` +-1) along `axis`: whether its new leading
        // column or row lies in a tile the box did not cover and that tile is solid
        fn enters_solid(
            solid: *const Solid,
            at: @Vector(2, i32),
            comptime axis: usize,
            delta: i32,
            box: [4]i32,
        ) bool {
            const across = 1 - axis;
            const low = at[axis] + box[axis];
            const edge = if (delta > 0) low + box[2 + axis] - 1 else low;
            const entered = @divFloor(edge + delta, layout.tile_px);
            if (entered == @divFloor(edge, layout.tile_px)) return false;
            const side = at[across] + box[across];
            const last = @divFloor(side + box[2 + across] - 1, layout.tile_px);
            var tile = @divFloor(side, layout.tile_px);
            while (tile <= last) : (tile += 1) {
                const hit = if (axis == 0)
                    is_solid_in(solid, entered, tile)
                else
                    is_solid_in(solid, tile, entered);
                if (hit) return true;
            }
            return false;
        }
    };
}

/// the tile a whole px lies in
pub fn tile_of(px: i32) i32 {
    return @divFloor(px, layout.tile_px);
}

/// a tile's top left corner in whole px
pub fn corner_of(tile: [2]i32) [2]i32 {
    return .{ tile[0] * layout.tile_px, tile[1] * layout.tile_px };
}

pub fn tile_pos(t: i32) f32 {
    return @floatFromInt(t * layout.tile_px);
}

test "a slide stops snug at a wall, keeps the free axis and tunnels through nothing" {
    const Small = Of(4, 4);
    var solid: Small.Solid = .empty;
    solid.set(1 * 4 + 2);
    const box = [4]i32{ 0, 0, 8, 8 };
    const tile = layout.tile_px;
    const start = fixed.from_px(.{ tile, tile });

    const fast = Small.slide(&solid, start, .{ 3 * tile * fixed.one, 5 }, box);
    try std.testing.expectEqual([2]bool{ true, false }, fast.blocked);
    try std.testing.expectEqual(@Vector(2, i32){ 2 * tile - 8, tile }, fixed.px(fast.pos));
    try std.testing.expectEqual(fixed.one - 1, @mod(fast.pos[0], fixed.one));
    try std.testing.expectEqual(start[1] + 5, fast.pos[1]);

    const free = Small.slide(&solid, start, .{ -fixed.sub(3.5), fixed.sub(20.25) }, box);
    try std.testing.expectEqual([2]bool{ false, false }, free.blocked);
    const free_way = @Vector(2, i32){ -fixed.sub(3.5), fixed.sub(20.25) };
    try std.testing.expectEqual(start + free_way, free.pos);

    const stuck = fixed.from_px(.{ 2 * tile + 2, tile + 2 });
    const out = Small.slide(&solid, stuck, .{ 0, fixed.sub(3) }, box);
    try std.testing.expectEqual([2]bool{ false, false }, out.blocked);
    const edge = Small.slide(&solid, fixed.from_px(.{ 0, 0 }), .{ -fixed.one, 0 }, box);
    try std.testing.expectEqual([2]bool{ true, false }, edge.blocked);
    try std.testing.expectEqual(@as(i32, 0), edge.pos[0]);
}

test "the nearest set tile, as a walk over all of them finds it, none past the reach" {
    const Field = Of(70, 40);
    const reach = 8;
    var prng = std.Random.DefaultPrng.init(7);
    const random = prng.random();
    for (0..200) |round| {
        var set: Field.Solid = .empty;
        for (0..round / 8) |_| set.set(random.uintLessThan(usize, Field.w * Field.h));
        const at = @Vector(2, f32){
            random.float(f32) * (Field.w + 40) * layout.tile_px - 20 * layout.tile_px,
            random.float(f32) * (Field.h + 40) * layout.tile_px - 20 * layout.tile_px,
        };
        var want: f32 = std.math.floatMax(f32);
        for (0..Field.w * Field.h) |i| {
            if (!set.isSet(i)) continue;
            const tile = [2]i32{ @intCast(i % Field.w), @intCast(i / Field.w) };
            const away = @abs(@Vector(2, i32){
                tile[0] - tile_of(@floor(at[0])),
                tile[1] - tile_of(@floor(at[1])),
            });
            if (@reduce(.Max, away) > reach) continue;
            const offset = @Vector(2, f32){ tile_pos(tile[0]) + 8, tile_pos(tile[1]) + 8 } - at;
            want = @min(want, @reduce(.Add, offset * offset));
        }
        const got = if (Field.nearest_in(&set, at, reach)) |offset|
            @reduce(.Add, offset * offset)
        else
            std.math.floatMax(f32);
        try std.testing.expectEqual(want, got);
    }
}

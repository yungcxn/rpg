//! the werewolf's night as drawn: its blots, the stars still in it, claws out of its edge, him

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const cell = @import("engine:sheet/cell.zig");
const Rng = @import("engine:Rng.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const base_run = @import("../../../art/base/run.zig");
const Night = @import("../../../system/weapon/Night.zig");
const player_form_wolf = @import("../../../player/form/wolf.zig");
const key_bias = @import("../../key_bias.zig");

const Fx = wolf_pack.Of(.nightfx);
const stars_most = 220;
/// the most flat sprites a frame: each blot and its rim, the stars over them
pub const max_ground = 2 * Night.blots_most + stars_most;

const dark = wolf_pack.layer_named(.night, "dark").?;
const lit = wolf_pack.layer_named(.night, "lit").?;
const hole = wolf_pack.layer_named(.night, wolf_pack.hole).?;

/// a layer of his weapon's sheet as he stands: drawn, not now, the day's hole the stars show in
pub const Part = enum { plain, burns, none, stars };
pub fn part_of(layer: u8, in_dark: bool) Part {
    if (layer == hole) return .stars;
    if (layer == lit) return if (in_dark) .burns else .none;
    return if (layer == dark) .none else .plain;
}

// a star in a field of so many px, some fields have none
const field = 6;
const Star = struct { x: i32, y: i32, color: palette.Color };
// what share of the fields has one, of 256, by level
const starry = [wolf_pack.levels]u32{ 77, 159, 205 };
const bright = 77;
const star_salt = 0x57a2;

// the star of the field at `column`, `row` of the world, null: none, or it blinks just now
fn star_of(column: i32, row: i32, level: u2, tick: u32) ?Star {
    const seed = @as(u32, @bitCast(column)) *% 73_856_093 ^ @as(u32, @bitCast(row)) *% 19_349_663;
    const hash = Rng.hash(seed, star_salt);
    const share = hash & 255;
    if (share >= starry[level - 1]) return null;
    // out for 12 ticks of each 64
    if ((tick + (hash >> 20)) % 64 < 12) return null;
    const bright_color: palette.Color = if (level == 1) .pink else .snow;
    return .{
        .x = column * field + @as(i32, @intCast((hash >> 8) % field)),
        .y = row * field + @as(i32, @intCast((hash >> 12) % field)),
        .color = if (share < bright) bright_color else .sky,
    };
}

fn star_sprite(star: Star) layout.Sprite {
    const x: f32 = @floatFromInt(star.x);
    const y: f32 = @floatFromInt(star.y - base_run.row);
    const dot = cell.sprite(x, y, cell.at(base_run.tx, base_run.ty), 1, 1);
    return cell.unlit(cell.flat(cell.tinted(dot, @backingInt(star.color))));
}

/// the stars of the world's own night where the hole `piece` is open, his feet at `feet`
pub fn stars(
    sorted: *Sorted,
    piece: wolf_pack.Piece,
    feet: [2]f32,
    flip: bool,
    level: u2,
    tick: u32,
    key: f32,
) void {
    const opening: wolf_pack.Hole = .of(piece);
    const width: i32 = opening.size[0];
    const height: i32 = opening.size[1];
    const across = @as(i32, opening.at[0]);
    const left = @as(i32, @intFromFloat(@floor(feet[0]))) +
        if (flip) 1 - across - width else across;
    const top = @as(i32, @intFromFloat(@floor(feet[1]))) + opening.at[1];
    var row = @divFloor(top, field);
    while (row * field < top + height) : (row += 1) {
        var column = @divFloor(left, field);
        while (column * field < left + width) : (column += 1) {
            const star = star_of(column, row, level, tick) orelse continue;
            const x = star.x - left;
            const y = star.y - top;
            if (x < 0 or y < 0 or x >= width or y >= height) continue;
            const from: usize = @intCast(if (flip) width - 1 - x else x);
            if (opening.open(from, @intCast(y))) sorted.add_keyed(star_sprite(star), key);
        }
    }
}

/// night on the ground, its stars in it
pub fn add_blots(sorted: *Sorted, blots: []const Night.Blot, level: u2, tick: u32) void {
    // every rim under every blot: only the edge of them all is left to see
    for ([2][2]Fx.Move{ .{ .rim0, .rim1 }, .{ .blot0, .blot1 } }) |kinds| {
        for (blots, 0..) |*blot, i| {
            if (!blot.live()) continue;
            const strip = Fx.strip(kinds[i % 2], level, .right);
            const round: i32 = @intFromFloat(@round(blot.now));
            const nth: u16 = @intCast(std.math.clamp(round - 2, 0, strip.count - 1));
            const at = [2]f32{ @round(blot.at[0]), @round(blot.at[1]) };
            for (wolf_pack.pieces(&wolf_pack.frames[strip.first + nth])) |piece| {
                const drawn = player_form_wolf.placed_piece(piece, at, false);
                sorted.add_ground(cell.unlit(cell.flat(drawn)));
            }
        }
    }
    add_stars(sorted, blots, level, tick);
}

pub fn add(sorted: *Sorted, night: *const Night, tick: u32) void {
    if (!night.awake) return;
    add_blots(sorted, &night.blots, night.level, tick);
    for (&night.motes) |*mote| if (mote.live()) {
        const at = [2]f32{ @round(mote.at[0]), @round(mote.at[1] - mote.at[2]) };
        put(sorted, mote.frame(), at, false, mote.at[1] + key_bias.shot);
    };
    for (&night.slashes) |*slash| {
        const strip = slash.shown() orelse continue;
        const at = fixed.px_float(slash.at);
        const frame = &wolf_pack.frames[strip.first + wolf_pack.frame_at(strip, slash.age)];
        const raised = [2]f32{ at[0], at[1] - @as(f32, @floatFromInt(slash.up)) };
        // it goes past who is struck: they stand before it
        put(sorted, frame, raised, slash.flip, at[1] - key_bias.shot);
    }
    if (night.fist.live()) for (0..night.fist.count()) |nth| {
        const fang = night.fist.fang(nth) orelse continue;
        put(sorted, fang.frame, .{ @round(fang.at[0]), @round(fang.at[1]) }, fang.flip, fang.at[1]);
    };
}

fn put(sorted: *Sorted, frame: *const wolf_pack.Frame, at: [2]f32, flip: bool, key: f32) void {
    for (wolf_pack.pieces(frame)) |piece| {
        sorted.add_keyed(cell.unlit(player_form_wolf.placed_piece(piece, at, flip)), key);
    }
}

// each blot sets the stars of the fields it is the first to reach
fn add_stars(sorted: *Sorted, blots: []const Night.Blot, level: u2, tick: u32) void {
    var left: usize = stars_most;
    for (blots, 0..) |*blot, i| {
        // its torn edge has none
        const inner = blot.now * 0.8;
        if (inner < field) continue;
        const low = inner / Night.flat;
        var row: i32 = @intFromFloat(@floor((blot.at[1] - low) / field));
        const last_row: i32 = @intFromFloat(@floor((blot.at[1] + low) / field));
        const first: i32 = @intFromFloat(@floor((blot.at[0] - inner) / field));
        const last: i32 = @intFromFloat(@floor((blot.at[0] + inner) / field));
        while (row <= last_row) : (row += 1) {
            var column = first;
            while (column <= last) : (column += 1) {
                const star = star_of(column, row, level, tick) orelse continue;
                if (!inside(blot, star)) continue;
                const had = for (blots[0..i]) |*before| {
                    if (inside(before, star)) break true;
                } else false;
                if (had) continue;
                sorted.add_ground(star_sprite(star));
                left -= 1;
                if (left == 0) return;
            }
        }
    }
}

fn inside(blot: *const Night.Blot, star: Star) bool {
    const inner = blot.now * 0.8;
    const across = @as(f32, @floatFromInt(star.x)) - blot.at[0];
    const down = (@as(f32, @floatFromInt(star.y)) - blot.at[1]) * Night.flat;
    return blot.live() and across * across + down * down < inner * inner;
}

test "a star stands still in the world while its hole moves over it, mirrored too" {
    const t = std.testing;
    const strip = wolf_pack.Of(.night).strip(.idle, 3, .right);
    const frame = &wolf_pack.frames[strip.first];
    const piece = for (wolf_pack.pieces(frame)) |piece| {
        if (piece.layer == hole) break piece;
    } else return error.NoHole;
    for ([_]bool{ false, true }) |flip| {
        // one hole has few of them: he walks a way
        var seen: usize = 0;
        for (0..12) |step| {
            const x: f32 = @floatFromInt(200 + 7 * step);
            var room: Sorted.Buffers(128, 4) = .{};
            var sorted = room.sorted();
            stars(&sorted, piece, .{ x, 300 }, flip, 3, 0, 0);
            for (sorted.items[0..sorted.n]) |one| {
                const at_x: i32 = @intFromFloat(one.s.x);
                const at_y: i32 = @as(i32, @intFromFloat(one.s.y)) + base_run.row;
                const star = star_of(@divFloor(at_x, field), @divFloor(at_y, field), 3, 0).?;
                try t.expectEqual([2]i32{ at_x, at_y }, .{ star.x, star.y });
            }
            seen += sorted.n;
        }
        try t.expect(seen > 6);
    }
}

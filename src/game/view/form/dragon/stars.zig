//! how he turns white at dusk: stars come out on his black, grow, and where they meet he is white

// the picked look (agent/workfiles/art/dragon/night/stars.py): one star after the other is born, a
// blinking point, then a cross, then a field round it that shows the white coat; at dawn the same
// way back. each sits on a part of him, frame by frame (art/form/dragon/pack.zig stars_of)
const std = @import("std");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const stored = @import("../../../art/base/stored.zig");
const base_run = @import("../../../art/base/run.zig");
const dragon_pack = @import("../../../art/form/dragon/pack.zig");

const Color = palette.Color;
const no_mark = dragon_pack.no_mark;

/// the most runs of px the other coat takes over him, and the px of the stars themselves
pub const max_sprites = runs_most + points_most;
const runs_most = 900;
const points_most = dragon_pack.stars * 9;

// px a field reaches once its star is grown; as the last ones close what lies far from any
const full = 9.5;
const closes = 9;
const closes_from = 0.9;
// a star's life, a share of the dusk each: half of it all are born in, grown half of it later
const born_in = 0.5;
const grows_in = 0.5;
// of its life: a point alone, a cross, the field begins, the star itself is gone in it
const crosses_at = 0.1;
const reaches_at = 0.25;
const field_at = 0.35;
const gone_at = 0.62;
const round_from = 0.3;

const rows = 128;
const columns = 128;

/// where he is white by now, px round his feet
pub const Fields = struct {
    // a bit a row: what `white` holds of it is told, else none of it is
    told: u128,
    white: [rows]u128,
    points: [points_most]Point,
    point_count: usize,

    const Point = struct { at: [2]i32, color: Color };
    const middle = columns / 2;
    const feet_row = 100;

    /// starts anew: `share` of the dusk is over; the stars blink by `tick`
    pub fn draw(
        fields: *Fields,
        frame: *const dragon_pack.Tables.Frame,
        share: f32,
        tick: u64,
    ) void {
        fields.told = 0;
        fields.point_count = 0;
        const at = dragon_pack.stars_of(frame);
        const parts = [2][2]usize{
            .{ 0, dragon_pack.shut_stars },
            .{ dragon_pack.shut_stars, dragon_pack.stars },
        };
        for (parts) |part| {
            const some = at[part[0]..part[1]];
            var count: usize = 0;
            for (some, 1..) |spot, n| if (!std.meta.eql(spot, no_mark)) {
                count = n;
            };
            if (count == 0) continue;
            const last: f32 = @floatFromInt(count);
            for (some[0..count], 0..) |spot, n| {
                if (std.meta.eql(spot, no_mark)) continue;
                const nth: f32 = @floatFromInt(n);
                const age = (share - nth / last * born_in) / grows_in;
                if (age <= 0) continue;
                fields.shine(.{ spot[0], spot[1] }, age, share, tick / 2 + n * 5);
            }
        }
    }

    fn shine(fields: *Fields, at: [2]i32, age: f32, share: f32, clock: u64) void {
        const grown = @max(0, age - field_at) / (1 - field_at);
        const shuts = @max(0, share - closes_from) / (1 - closes_from) * closes;
        fields.field(at, full * grown * @sqrt(grown) + shuts, grown < round_from);
        if (age >= gone_at) return;
        const flares = age >= reaches_at and clock % 22 >= 14;
        const arm = @as(i32, @intFromBool(age >= crosses_at)) + @intFromBool(flares);
        fields.point(at, .snow);
        for ([_][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |way| {
            for ([_]i32{ 1, 2 }) |out| {
                if (out > arm) break;
                const color: Color = if (arm == 2 and out == 1) .snow else .sky;
                fields.point(.{ at[0] + way[0] * out, at[1] + way[1] * out }, color);
            }
        }
    }

    fn point(fields: *Fields, at: [2]i32, color: Color) void {
        fields.points[fields.point_count] = .{ .at = at, .color = color };
        fields.point_count += 1;
    }

    fn field(fields: *Fields, at: [2]i32, reach: f32, diamond: bool) void {
        const tall: i32 = @intFromFloat(@floor(reach));
        var y = -tall;
        while (y <= tall) : (y += 1) {
            const off: f32 = @floatFromInt(y);
            const half = if (diamond)
                reach - @abs(off)
            else
                @sqrt(@max(0, reach * reach / (1.08 * 1.08) - off * off));
            if (half < 0 or !diamond and @abs(off) * 1.08 > reach) continue;
            const wide: i32 = @intFromFloat(@floor(half));
            const row = at[1] + y + feet_row;
            if (row < 0 or row >= rows) continue;
            const from: u7 = @intCast(@max(0, at[0] - wide + middle));
            const to: u7 = @intCast(@min(columns - 1, at[0] + wide + middle));
            const span = (@as(u128, std.math.maxInt(u128)) >> (columns - 1 - (to - from))) << from;
            const line: u7 = @intCast(row);
            const known = if (fields.told >> line & 1 == 1) fields.white[line] else 0;
            fields.white[line] = known | span;
            fields.told |= @as(u128, 1) << line;
        }
    }

    pub fn is_white(fields: *const Fields, x: i32, y: i32) bool {
        const row = y + feet_row;
        const column = x + middle;
        if (row < 0 or row >= rows or column < 0 or column >= columns) return false;
        const line: u7 = @intCast(row);
        if (fields.told >> line & 1 == 0) return false;
        return fields.white[line] >> @intCast(column) & 1 == 1;
    }
};

pub const Place = struct { feet: [2]f32, lift: u8, flip: bool, key: f32 };

/// what the coat drawn under it, `base`, does not show: the px of the other one, in runs of a
/// color, and the stars over them
pub fn add(
    sorted: *Sorted,
    pairs: []const dragon_pack.Pair,
    fields: *const Fields,
    base: dragon_pack.Coat,
    place: Place,
) void {
    var left: usize = runs_most;
    var day: stored.Px = undefined;
    var night: stored.Px = undefined;
    for (pairs) |pair| {
        day.read(@intCast(pair.day.body), pair.day.foot);
        night.read(@intCast(pair.night.body), pair.night.foot);
        const wide: i32 = @intCast(day.tiles_wide * layout.tile_px);
        const high: i32 = @intCast(day.rows);
        var y = day.top;
        while (y < day.top + high) : (y += 1) {
            var run: Run = .{ .y = y };
            var x = day.left;
            while (x < day.left + wide) : (x += 1) {
                const color = other(&day, &night, fields, base, x, y);
                if (color == run.color and run.long < base_run.lengths) {
                    run.long += 1;
                    continue;
                }
                run.put(sorted, place, &left);
                run = .{ .x = x, .y = y, .long = 1, .color = color };
            }
            run.put(sorted, place, &left);
        }
        for (fields.points[0..fields.point_count]) |point| {
            const under = day.at(point.at[0], point.at[1]);
            const in_field = fields.is_white(point.at[0], point.at[1]);
            if (under == .clear or !skin.contains(under) and !in_field) continue;
            var dot: Run = .{ .x = point.at[0], .y = point.at[1], .long = 1, .color = point.color };
            var one: usize = 1;
            dot.put(sorted, .{
                .feet = place.feet,
                .lift = place.lift,
                .flip = place.flip,
                .key = place.key + over_runs,
            }, &one);
        }
    }
}
const over_runs = 0.005;
// his own px a star shines on by day, not his mane or the lining of the cloak
const skin: std.EnumSet(Color) = .initMany(&.{ .ink, .navy, .purple, .snow });

// the px as it is where that is not what `base` shows there, else clear
fn other(
    day: *const stored.Px,
    night: *const stored.Px,
    fields: *const Fields,
    base: dragon_pack.Coat,
    x: i32,
    y: i32,
) Color {
    const by_day = day.at(x, y);
    const at_night = night.at(x, y);
    if (by_day == at_night) return .clear;
    const white = fields.is_white(x, y);
    return switch (base) {
        .day => if (white) at_night else .clear,
        .night => if (white) .clear else by_day,
    };
}

const Run = struct {
    x: i32 = 0,
    y: i32,
    long: u8 = 0,
    color: Color = .clear,

    fn put(run: Run, sorted: *Sorted, place: Place, left: *usize) void {
        if (run.color == .clear or run.long == 0 or left.* == 0) return;
        left.* -= 1;
        const from = if (place.flip) -run.x - run.long else run.x;
        const lift: i32 = place.lift;
        const x = place.feet[0] + @as(f32, @floatFromInt(from));
        const y = place.feet[1] + @as(f32, @floatFromInt(run.y - lift - base_run.row));
        const row = cell.at(base_run.tx + run.long - 1, base_run.ty);
        const colored = cell.tinted(cell.sprite(x, y, row, 1, 1), @backingInt(run.color));
        sorted.add_keyed(cell.unlit(cell.flat(colored)), place.key);
    }
};

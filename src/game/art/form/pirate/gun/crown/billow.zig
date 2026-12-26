//! dust a weight presses out of the grass: two round billows roll apart, eaten from behind

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");

pub const life = 20;

// px round the middle between the two, a bit each, half the columns to its left, rows from `top`
// down
const columns = 128;
const rows = 24;
const top = -20;

/// `size` 4 to 12, about how high they stand; `way`: 1 one of them rolls back to the left of it, -1
/// to the right, up to 9 as fast
pub fn draw(on: anytype, at: [2]f64, size: f64, way: f64, age: u32) void {
    if (age >= life or !cyborg_ink.has_earth(on, at)) return;
    const pen = cyborg_ink.in_light(on, &.{});
    const time: f64 = @floatFromInt(age);
    const share = time * (1.0 / 21.0);
    const grown = size * @min(1, 0.5 + time * 0.2) * (1 - share * share);
    var under: Mask = .{};
    var under_lit: Mask = .{};
    const back = -way * time * 0.4 - 5;
    const ahead = 5 + time * 0.4;
    const between = number.half_even((back + ahead) * 0.5);
    var index: f64 = 0;
    for ([2]Lump{
        .{ .x = back - between, .high = grown, .up = time * 0.15 },
        .{ .x = ahead - between, .high = grown * 0.8, .up = time * 0.1 },
    }) |lump| {
        if (lump.high < 4.2) continue;
        var body: Mask = .{};
        var lit: Mask = .{};
        lump.fill(&body, &lit, way, time, index);
        // a line of shade on the one behind it
        for (&under.lines, &under_lit.lines, 0..) |*mask, *own_lit, y| {
            own_lit.* = own_lit.* & ~(body.around(y) | body.lines[y]) | lit.lines[y];
            mask.* |= body.lines[y];
        }
        index += 1;
    }
    const x = number.half_even(at[0]) + between - columns / 2;
    const y = number.half_even(at[1]) + top;
    for (under.lines, under_lit.lines, 0..) |mask, lit, row| {
        var left = mask;
        while (left != 0) : (left &= left - 1) {
            const column = @ctz(left);
            const shines = lit >> @intCast(column) & 1 != 0;
            pen.put(
                x + cyborg_ink.float(column),
                y + cyborg_ink.float(row),
                if (shines) .sand else .rust,
            );
        }
    }
}

const Lump = struct {
    x: f64,
    high: f64,
    up: f64,

    fn fill(lump: Lump, body: *Mask, lit: *Mask, way: f64, age: f64, index: f64) void {
        const wide = lump.high * 0.6;
        const middle: [2]f64 = .{ lump.x, -wide * 0.75 - lump.up };
        var lobes: [6][3]f64 = undefined;
        for (lump.round(&lobes, way * age * 0.045 + index * 1.3)) |lobe| {
            const at: [2]f64 = .{ middle[0] + lobe[0] * wide, middle[1] + lobe[1] * wide };
            const r = @max(1.3, lobe[2] * wide);
            var own: Mask = undefined;
            var shines: Mask = undefined;
            own.disc(at, r);
            shines.disc(.{ at[0] - r * 0.28, at[1] - r * 0.34 }, r * 1.02);
            for (&body.lines, &lit.lines, &own.lines, &shines.lines) |*b, *l, o, s| {
                b.* |= o;
                l.* = l.* & ~o | if (r < 2) o else o & s;
            }
        }
        const eaten = std.math.clamp((age - 9) * (1.0 / 17.0), 0, 1);
        var gone: Mask = .{};
        if (eaten > 0) gone.disc(.{
            middle[0] - way * wide * (1.9 - 1.5 * eaten),
            middle[1] + wide * (0.9 - 0.7 * eaten),
        }, wide * (0.5 + 0.75 * eaten));
        for (&body.lines, &lit.lines, &gone.lines, 0..) |*b, *l, g, y| {
            // one light over the whole of it: no shade in its upper left
            const bright = middle[0] + middle[1] - wide * 0.35 - cyborg_ink.float(y) - top;
            l.* |= b.* & below(@intFromFloat(@ceil(bright) + columns / 2));
            b.* &= ~g;
        }
        // nothing that hangs on by one px, nothing in the ground
        var over: u128 = 0;
        for (&body.lines, &lit.lines, 0..) |*b, *l, y| {
            const own = b.*;
            b.* &= if (y < 2 - top) held(over, own, body.under(y)) else 0;
            l.* &= b.*;
            over = own;
        }
    }

    // where its lobes are and how big, in shares of its width: the high ones first, the middle last
    fn round(lump: Lump, lobes: *[6][3]f64, turn: f64) []const [3]f64 {
        const big = lump.high * 0.6 > 5;
        const count: usize = if (big) 5 else 3;
        const apart: f64 = if (big) std.math.tau / 5.0 else std.math.tau / 3.0;
        const sizes = [5]f64{ 0.46, 0.36, 0.42, 0.33, 0.4 };
        for (lobes[0..count], sizes[0..count], 0..) |*lobe, size, i| {
            const aim = turn + cyborg_ink.float(i) * apart;
            lobe.* = .{ 0.58 * trig.cos(aim), 0.5 * trig.sin(aim), size };
        }
        std.sort.insertion([3]f64, lobes[0..count], {}, struct {
            fn higher(_: void, a: [3]f64, b: [3]f64) bool {
                return a[1] < b[1];
            }
        }.higher);
        lobes[count] = .{ -0.08, -0.08, 0.55 };
        return lobes[0 .. count + 1];
    }
};

const Mask = struct {
    lines: [rows]u128 = @splat(0),

    fn disc(mask: *Mask, at: [2]f64, r: f64) void {
        const middle = at[0] - 0.5 + columns / 2;
        for (&mask.lines, 0..) |*line, y| {
            const down = cyborg_ink.float(y) + top + 0.5 - at[1];
            const left = r * r - down * down;
            line.* = 0;
            if (left < 0) continue;
            const half = @sqrt(left);
            const from: i32 = @intFromFloat(@ceil(middle - half));
            const to: i32 = @intFromFloat(@floor(middle + half));
            line.* = below(to + 1) & ~below(from);
        }
    }

    // the px beside it
    fn around(mask: *const Mask, y: usize) u128 {
        const own = mask.lines[y];
        return mask.over(y) | mask.under(y) | own << 1 | own >> 1;
    }

    fn over(mask: *const Mask, y: usize) u128 {
        return if (y > 0) mask.lines[y - 1] else 0;
    }

    fn under(mask: *const Mask, y: usize) u128 {
        return if (y + 1 < rows) mask.lines[y + 1] else 0;
    }
};

// the px of a row with two neighbors or more
fn held(over: u128, own: u128, under: u128) u128 {
    const left = own << 1;
    const right = own >> 1;
    return over & under | left & right | (over | under) & (left | right);
}

// the columns left of `count`
fn below(count: i32) u128 {
    if (count <= 0) return 0;
    if (count >= columns) return ~@as(u128, 0);
    return (@as(u128, 1) << @intCast(count)) - 1;
}

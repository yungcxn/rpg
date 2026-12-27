//! who comes out of the zombie's old screen is a picture still: lines roll down it, it slips, tears

// the pen's rule for px another drew: agent/workfiles/art/zombie/game/noise.py, its cases:
// test_static.txt; a frame is two ticks
const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const form_pack = @import("form_pack");
const number = @import("../../base/number.zig");
const ZombieShape = @import("Shape.zig");

/// who it is: the pale one, her with the hair, the black one on all fours
pub const Who = enum(u2) {
    pale = 1,
    hair,
    black,

    fn seed(who: Who, of: u32) u32 {
        return of * @backingInt(who);
    }
};

/// px of a face the lines leave alone: what looks, and the hole round it
pub const eye: palette.Color = .pink;
pub const hole: palette.Color = .peach;

/// a dark line rolls down it, a strip slips now and then; `tear` 0 to 1: it comes apart in strips
pub fn lines(out: *ZombieShape, from: *const ZombieShape, frame: u32, tear: f64, seed: u32) void {
    const torn = number.power(1.6, tear) * 30;
    var each = from.drawn();
    var row: Row = undefined;
    var at: ?i32 = null;
    while (each.next()) |px| {
        if (at != px.y) {
            at = px.y;
            row = .of(px.y, frame, tear, torn, seed);
        }
        if (row.gone) continue;
        const x = px.x + row.slips;
        const strip = @divFloor(x, 4);
        if (tear > 0 and number.noise(strip, px.y, frame / 2) < tear * 0.4) continue;
        out.put(x, px.y, switch (px.color) {
            eye => .snow,
            hole => .ink,
            else => |own| if (row.rolls) darker(own) else own,
        });
    }
}

const Row = struct {
    rolls: bool,
    slips: i32,
    gone: bool,

    fn of(y: i32, frame: u32, tear: f64, torn: f64, seed: u32) Row {
        const half: i32 = @intCast(frame / 2);
        const down = y - half + @as(i32, @intCast(seed));
        const third: i32 = @intCast(frame / 3);
        const band = number.noise(@divFloor(y, 3), third, 9 + seed);
        const pair = @divFloor(y, 2);
        const drifts = if (tear > 0) (number.noise(pair, half, 4 + seed) - 0.5) * torn else 0;
        const left: i32 = if (band < 0.04) -2 else 0;
        const slips = if (band > 0.94) 2 else left;
        return .{
            .rolls = @mod(down, 7) == 0,
            .slips = slips + @as(i32, @intFromFloat(number.half_even(drifts))),
            .gone = tear > 0 and number.noise(pair, third, 5 + seed) < tear * 0.85 - 0.1,
        };
    }
};

fn darker(color: palette.Color) palette.Color {
    if (color == .snow) return .green;
    return if (color == .green) .ink else color;
}

/// what it leaves in the air, `gone` px in 5 frames: nothing of a slow one. from the side its lines
/// pulled long, from the front and behind its lines left standing where it was
pub fn trail(
    out: *ZombieShape,
    from: *const ZombieShape,
    facing: form_pack.Facing,
    gone: f64,
    frame: u32,
    who: Who,
) void {
    if (gone <= 9 or from.from >= from.to) return;
    const seed = who.seed(7);
    const pale = who != .black;
    const bright: palette.Color = if (pale) .snow else .green;
    const dim: palette.Color = if (pale) .green else .ink;
    const top = from.top();
    const third: i32 = @intCast(frame / 3);
    const half: i32 = @intCast(frame / 2);
    switch (facing) {
        .right => {
            var y = top + 3;
            while (y < -2) : (y += 4) {
                const span = from.row_span(y) orelse continue;
                if (number.noise(y, third, seed) < 0.3) continue;
                const long = gone * (0.4 + 0.7 * number.noise(y, half, seed + 1));
                var i: i32 = 1;
                while (i < whole(long)) : (i += 1) {
                    const x = span[0] - i;
                    const along: f64 = @floatFromInt(i);
                    if (number.noise(@divFloor(x, 3), y, seed) < along / long * 0.9) continue;
                    out.put(x, y, if (along < long * 0.4) bright else dim);
                    out.put_under(x, y + 1, .ink);
                }
            }
        },
        .down, .up => {
            // what it leaves stands over it as it comes at us, else under it
            const side: f64 = if (facing == .down) 1 else -1;
            var y = top + 2;
            while (y < -1) : (y += 3) {
                const span = from.row_span(y) orelse continue;
                const back = gone * (0.35 + 0.65 * number.noise(y, third, seed));
                const middle = @as(f64, @floatFromInt(span[0] + span[1])) / 2;
                // each line stands twice, the older one shorter and broken
                for ([_]f64{ 0.5, 1 }) |old| {
                    const row = whole(@as(f64, @floatFromInt(y)) - side * back * old);
                    const long = @as(f64, @floatFromInt(span[1] - span[0])) / 2 *
                        (1.05 - 0.45 * old);
                    var x = whole(middle - long);
                    while (x <= whole(middle + long)) : (x += 1) {
                        const grain = number.noise(@divFloor(x, 3), row, seed + frame / 2);
                        if (grain < 0.25 + 0.5 * old) continue;
                        out.put(x, row, if (old < 1) bright else dim);
                        out.put_under(x, row + 1, .ink);
                    }
                }
            }
        },
    }
}

fn whole(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}

const Rest = struct { wide: f64, tall: f64, strips: i32 };
const rests = std.EnumArray(Who, Rest).init(.{
    .pale = .{ .wide = 13, .tall = 20, .strips = 15 },
    .hair = .{ .wide = 15, .tall = 25, .strips = 19 },
    .black = .{ .wide = 24, .tall = 24, .strips = 26 },
});

/// frames what is left of it takes home into the glass
pub const homeward_frames = 24;

/// what is left of it, round where it fell: strips low over the grass, the nearest first. `glass`:
/// the middle of the glass from there, `high` px high
pub fn homeward(
    out: *ZombieShape,
    who: Who,
    facing: form_pack.Facing,
    glass: [2]f64,
    high: f64,
    frame: u32,
) void {
    const seed = who.seed(11);
    const rest = rests.get(who);
    const side = facing == .right;
    const far = trig.hypot(glass[0], glass[1]) + rest.wide;
    const wide = rest.wide * @as(f64, if (side) 1 else 0.62);
    const now: f64 = @floatFromInt(frame);
    var nth: i32 = 0;
    while (nth < rest.strips) : (nth += 1) {
        const from_x = (number.noise(nth, 1, seed) * 2 - 1) * wide;
        const share = @as(f64, @floatFromInt(nth)) / @as(f64, @floatFromInt(rest.strips));
        const from_y = -1 - rest.tall * share;
        const own = 8 + 10 * number.noise(nth, 2, seed);
        const late = number.noise(nth, 3, seed);
        const off = if (side) @abs(
            from_x - glass[0],
        ) else trig.hypot(from_x - glass[0], from_y - glass[1]);
        const gone = (now - 4 * off / far - 7 * late) / (homeward_frames - 11);
        if (gone >= 1) continue;
        const eased = number.power(1.7, @max(0, gone));
        const x = number.mix(from_x, glass[0], eased);
        const to_y = glass[1] + (from_y + 14) * 0.02 * high;
        const down = if (side) @min(1, eased * 1.1) else eased;
        const y = number.mix(from_y, to_y, down) +
            1.6 * trig.sin(now * 0.8 + late * 9) * (1 - eased);
        const long = own * if (side)
            0.6 + 1.6 * trig.sin(@min(1, eased * 1.2) * std.math.pi)
        else
            1.1 - 0.55 * eased;
        const start = if (side) x else x - long / 2;
        var i: i32 = 0;
        while (i < whole(long)) : (i += 1) {
            const along: f64 = @floatFromInt(i);
            const at = start + along;
            if (side and at - glass[0] < -2) continue;
            const row = whole(y);
            if (number.noise(
                @divFloor(whole(at), 3),
                row,
                frame / 2,
            ) < along / long * 0.5) continue;
            out.put(whole(at), row, if (along < long * 0.45) .snow else .green);
            out.put_under(whole(at), row + 1, .ink);
            // it is pulled long the way it goes
            const pulled = !side and eased > 0.1 and eased < 0.9 and @mod(i, 3) == 0;
            if (pulled) out.put_under(
                whole(at),
                row + @as(i32, if (glass[1] < 0) 2 else -2),
                .green,
            );
        }
    }
}

test {
    _ = @import("test_static.zig");
}

//! the Shoal's loose scales at the last level: in three lanes from his hip round him into his hand

// the rule `swim` of agent/workfiles/art/alien/game/shardpen_moves.py; its cases: test_scales.txt
const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const palette = @import("palette");
const form_pack = @import("form_pack");
const AlienShape = @import("Shape.zig");
const shard_rows = @import("shard_rows.zig");

// a place of his way: px round his feet, the last of each above 0: it passes before him
const most_places = 12;
const most_steps = 1100;

const behind_right = [_][3]f64{
    .{ -3, -13, 0 },    .{ -11, -11, 0 },   .{ -20, -13, 0 },
    .{ -23.5, -20, 0 }, .{ -18, -24.5, 0 },
};
const behind_down = [_][3]f64{
    .{ -1, -14, 0 },    .{ -10, -10.5, 0 }, .{ -19, -11, 0 }, .{ -23.5, -17.5, 0 },
    .{ -19, -23.5, 0 }, .{ -1, -26, 0 },    .{ 4, -24, 0 },
};
// round his left arm, up across his back from hip to neck, over the shoulder into the hand
const across_back = [_][3]f64{
    .{ -18, -24, 0 },  .{ -23, -20, 0 },  .{ -23, -13.5, 0 }, .{ -17, -10, 1 },
    .{ -9, -12.5, 1 }, .{ -1.5, -18, 1 }, .{ 4.5, -23, 1 },   .{ 11, -24, 0 },
};

const Lane = struct { aside: f64, scales: usize, from: f64 };
const lanes_side = [_]Lane{
    .{ .aside = -2.4, .scales = 6, .from = 0.4 },
    .{ .aside = 0, .scales = 10, .from = 0 },
    .{ .aside = 2.4, .scales = 6, .from = 0.25 },
};
const lanes_up = [_]Lane{
    .{ .aside = -3, .scales = 4, .from = 0.52 },
    .{ .aside = 0, .scales = 10, .from = 0 },
    .{ .aside = 3, .scales = 4, .from = 0.06 },
};

/// how he stands as they swim, in px
pub const Pose = struct {
    lean: f64,
    sink: f64,
    drag: f64,
    away: f64,
    hand: [2]f64,
    head: [2]f64,

    pub fn of(row: *const shard_rows.Swim) Pose {
        return .{
            .lean = share(row.lean),
            .sink = share(row.sink),
            .drag = share(row.drag),
            .away = share(row.away),
            .hand = .{ share(row.hand[0]), share(row.hand[1]) },
            .head = .{ share(row.head[0]), share(row.head[1]) },
        };
    }

    fn share(hundredths: i16) f64 {
        return @as(f64, @floatFromInt(hundredths)) * 0.01;
    }
};

/// those that pass behind him and every outline into `under`, those before him into `over`, both
/// clean before it; `clock` in frames
pub fn swim(
    under: *AlienShape,
    over: *AlienShape,
    facing: form_pack.Facing,
    pose: *const Pose,
    clock: f64,
) void {
    var way: Way = undefined;
    way.lay(facing, pose);
    const beat = number.past(clock / 6, 8);
    const lit: usize = @intFromFloat(@floor(beat));
    const lanes = if (facing == .up) &lanes_up else &lanes_side;
    const last: f64 = @floatFromInt(way.count - 1);
    for (lanes, 0..) |lane, r| {
        const share_a_scale = 1 / @as(f64, @floatFromInt(lane.scales));
        for (0..lane.scales) |k| {
            const even = @min(1, (@as(f64, @floatFromInt(k)) + beat / 8) * share_a_scale);
            const q = @min(1, lane.from + (1 - lane.from) * (1 - number.power(1.7, 1 - even)));
            const at = number.count_of(q * last);
            const near = std.math.clamp(at, 2, way.count - 3);
            const own = way.steps[at];
            const a = way.steps[near - 2];
            const b = way.steps[near + 2];
            const far = trig.hypot(a[0] - b[0], a[1] - b[1]);
            const long = if (far == 0) 1 else far;
            const u = (b[0] - a[0]) / long;
            const v = (b[1] - a[1]) / long;
            var aside = @min(1, q * 4) * lane.aside * (0.55 + 0.5 * trig.sin(q * 3)) +
                0.5 * trig.sin(q * 9);
            if (facing == .up) aside *= 1 - 0.8 * @max(0, q - 0.5) / 0.5;
            const x = own[0] - v * aside;
            const y = own[1] + u * aside;
            const nth: f64 = @floor(q * 20 + @as(f64, @floatFromInt(r)) * 0.7);
            const light = waves[(lit + 8 - @as(usize, @intFromFloat(nth)) % 8) % 8];
            const before = own[2] > 0.5;
            const on_back = facing == .up and before and x > -13 and x < 13 and y < -11;
            const into = if (before) over else under;
            if (on_back) {
                plate(into, x, y, u, v, light, if (@abs(x) < 9) 1 else 0.75);
            } else dart(into, x, y, u, v, light, q < 0.62 and facing != .up);
        }
    }
    under.outline(.ink);
    rims(under, over);
    over.keep(HeadAt{ .rows = head_rows(facing), .at = .{
        @intFromFloat(number.half_even(pose.head[0])),
        @intFromFloat(number.half_even(pose.head[1])),
    } }, HeadAt.clear);
}
const waves = [8]palette.Color{ .sky, .sky, .snow, .snow, .snow, .sky, .sky, .green };

const Way = struct {
    steps: [most_steps][3]f64,
    count: usize,

    fn lay(way: *Way, facing: form_pack.Facing, pose: *const Pose) void {
        var points: [most_places][3]f64 = undefined;
        const hand = pose.hand;
        const behind: []const [3]f64, const ends: []const [3]f64 = switch (facing) {
            .right => .{ &behind_right, &.{
                .{ -1, -26, 0 },
                .{ hand[0] * 0.6, hand[1] - 8, 0 },
                .{ hand[0] - 1, hand[1] - 1, 1 },
            } },
            .down => .{ &behind_down, &.{} },
            .up => .{ &across_back, &.{
                .{ hand[0] + 1, hand[1] - 7, 0 }, .{ hand[0], hand[1], 0 },
            } },
        };
        const count = behind.len + ends.len;
        for (points[0..count], 0..) |*point, i| {
            point.* = if (i < behind.len) behind[i] else ends[i - behind.len];
            const nth: f64 = @floatFromInt(i);
            const ahead = struct {
                fn ahead(lean: f64, y: f64) f64 {
                    return if (y < -9) -(y + 9) * lean * 0.85 else 0;
                }
            }.ahead;
            const lean = if (facing == .right) pose.lean else 0;
            const round = trig.sin(std.math.pi * @min(1, nth / 6));
            const x = point[0] + ahead(lean, @min(-10, point[1])) * @as(f64, if (i > 2) 1 else 0.5);
            const y = point[1] + pose.sink * 0.7 -
                @abs(pose.drag) * 0.5 * trig.sin(std.math.pi * @min(1, nth / 7));
            const sways = facing == .up and i < 6;
            point[0] = x + if (i < 7) pose.drag * 1.5 * round else 0;
            point[1] = y + if (sways) pose.away * 1.6 * round else 0;
        }
        way.count = 0;
        way.goes(points[0..count]);
    }

    // a smooth way through them, each end standing twice
    fn goes(way: *Way, points: []const [3]f64) void {
        const last = points.len - 1;
        for (0..last) |i| {
            const a = points[i -| 1];
            const b = points[i];
            const c = points[i + 1];
            const d = points[@min(i + 2, last)];
            const steps = @max(2, number.half_even(trig.hypot(b[0] - c[0], b[1] - c[1]) * 4));
            var step: f64 = 0;
            while (step < steps and way.count + 1 < most_steps) : (step += 1) {
                const t = step / steps;
                for (&way.steps[way.count], a, b, c, d) |*out, p, q, r, s| {
                    out.* = 0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t +
                        (3 * q - p - 3 * r + s) * t * t * t);
                }
                way.count += 1;
            }
        }
        way.steps[way.count] = points[last];
        way.count += 1;
    }
};

// one of them, two or three px, its lit point along its way; L the point, by the eighth it goes
const pictures = [8][]const []const u8{
    &.{ "ggL", ".n." },
    &.{ "..L", "gg.", "ng." },
    &.{ ".L", "gg", ".n" },
    &.{ "L..", ".gg", ".gn" },
    &.{ "Lgg", ".n." },
    &.{ ".gn", ".gg", "L.." },
    &.{ ".n", "gg", ".L" },
    &.{ "ng.", "gg.", "..L" },
};

fn dart(
    shape: *AlienShape,
    x: f64,
    y: f64,
    u: f64,
    v: f64,
    light: palette.Color,
    cold: bool,
) void {
    const turn = number.half_even(trig.atan2(-v, u) * (8.0 / std.math.tau));
    const way: usize = @intFromFloat(number.past(turn, 8));
    const picture = pictures[way];
    const left = @as(i32, @intFromFloat(number.half_even(x))) -
        @as(i32, @intCast(picture[0].len / 2));
    const top = @as(i32, @intFromFloat(number.half_even(y))) - @as(i32, @intCast(picture.len / 2));
    const middle = if (picture.len > 2) picture.len / 2 else 0;
    for (picture, 0..) |letters, row| for (letters, 0..) |letter, column| {
        const color: palette.Color = switch (letter) {
            'L' => light,
            'n' => .navy,
            'g' => cold: {
                if (!cold or row != middle) break :cold .green;
                // of two beside each other the one by its point is in the light
                const first = column + 1 < letters.len and letters[column + 1] == 'g';
                const point_first = picture[0][0] == 'L';
                break :cold if (first == point_first) .sky else .green;
            },
            '.' => continue,
            else => unreachable,
        };
        shape.put(left + @as(i32, @intCast(column)), top + @as(i32, @intCast(row)), color);
    };
}

// between us and his back: nearer, so larger, and inked
fn plate(shape: *AlienShape, x: f64, y: f64, u: f64, v: f64, light: palette.Color, size: f64) void {
    const middle = [2]i32{
        @intFromFloat(number.half_even(x)), @intFromFloat(number.half_even(y)),
    };
    for (0..2) |pass| for (0..9) |row| for (0..9) |column| {
        const off = [2]f64{ @as(f64, @floatFromInt(column)) - 4, @as(f64, @floatFromInt(row)) - 4 };
        const along = off[0] * u + off[1] * v;
        var across = off[1] * u - off[0] * v;
        if (u < 0) across = -across;
        const bent = along / (3.1 * size);
        const inside = @abs(along) <= 2.7 * size and
            @abs(across) <= 1.7 * size * (1 - bent * bent);
        if (!inside) continue;
        const px = [2]i32{
            middle[0] + @as(i32, @intCast(column)) - 4, middle[1] + @as(i32, @intCast(row)) - 4,
        };
        if (pass == 0) {
            for ([_][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |beside| {
                shape.put(px[0] + beside[0], px[1] + beside[1], .ink);
            }
            continue;
        }
        const rim = across > 0.7 or along < -1.7 * size;
        const side: palette.Color = if (rim) .navy else .green;
        const color = if (along > 1.2 * size and across < 0.4) light else side;
        shape.put(px[0], px[1], color);
    };
}

// the line round those before him lies behind him
fn rims(under: *AlienShape, over: *const AlienShape) void {
    var each = over.drawn();
    while (each.next()) |own| if (own.color != .ink) {
        for ([_][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |beside| {
            const at = [2]i32{ own.x + beside[0], own.y + beside[1] };
            if (over.at(at[0], at[1]) == .clear) under.put(at[0], at[1], .ink);
        }
    };
}

// the px of his head, a bit each, round the corner the numbers say: nothing passes before it
const head_down = head(
    \\.....n.....
    \\...nnnn....
    \\...nnnnn...
    \\..nnnnnnn..
    \\.nnnnnnnnn.
    \\nnnnnnnnnnn
    \\nnnnnnnnnnn
    \\nnnnnnnnnnn
    \\nnnnnnnnnnn
    \\nnnnnnnnnnn
    \\nnnnnnnnnnn
    \\.nnnnnnnnn.
    \\.nnnnnnnnn.
    \\..nnnnnnn..
    \\.nnnnnnnnn.
    \\..nnnnnnn..
    \\...nnnnn...
);
const head_up = head(
    \\......n......
    \\.....nnn.....
    \\....nnnn.....
    \\...nnnnnn....
    \\..nnnnnnnn...
    \\.nnnnnnnnnn..
    \\nnnnnnnnnnnn.
    \\nnnnnnnnnnnnn
    \\nnnnnnnnnnnnn
    \\nnnnnnnnnnnnn
    \\.nnnnnnnnnnn.
    \\..nnnnnnnnn..
    \\....nnnn.....
    \\.....n.......
);
const head_right = head(
    \\nnn.............
    \\.nnnnnnn........
    \\..nnnnnnnnn.....
    \\...nnnnnnnnnn...
    \\....nnnnnnnnnnn.
    \\....nnnnnnnnnnnn
    \\....nnnnnnnnnnn.
    \\.....nnnnnnnnnn.
    \\.....nnnnnnnnnnn
    \\.....nnnnnnnnnnn
    \\......nnnnnnnnn.
    \\.......nnnnnn...
);

const head_most = 20;
const HeadRows = [head_most]u32;

fn head(comptime text: []const u8) HeadRows {
    @setEvalBranchQuota(10_000);
    var out: HeadRows = @splat(0);
    var lines = std.mem.splitScalar(u8, text, '\n');
    var row: usize = 0;
    while (lines.next()) |line| : (row += 1) for (line, 0..) |letter, column| {
        if (letter != '.') out[row] |= @as(u32, 1) << column;
    };
    return out;
}

fn head_rows(facing: form_pack.Facing) *const HeadRows {
    return switch (facing) {
        .down => &head_down,
        .up => &head_up,
        .right => &head_right,
    };
}

const HeadAt = struct {
    rows: *const HeadRows,
    at: [2]i32,

    fn clear(own: HeadAt, x: i32, y: i32) bool {
        const column = x - own.at[0];
        const row = y - own.at[1];
        if (column < 0 or column >= 32 or row < 0 or row >= head_most) return true;
        return own.rows[@intCast(row)] >> @intCast(column) & 1 == 0;
    }
};

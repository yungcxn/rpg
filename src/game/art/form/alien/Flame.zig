//! a tongue of fire along the nerve, torn at its end: a frame of it as rows of one color

level: u2 = 1,
/// px from its root to its point
long: f64 = 40,
size: f64 = 1,
/// one long, along the ground
way: [2]f64 = .{ 1, 0 },
/// frames
life: u8 = 11,
runs: [most]Run = @splat(.{ .x = 0, .y = 0, .len = 0, .color = .clear }),
n: u16 = 0,

const Flame = @This();

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");

/// px from its root; past the last run nothing is drawn: none of the sizes lit comes near (test)
pub const Run = struct { x: i8, y: i8, len: u8, color: palette.Color };
pub const most = 420;

const high = [_]f64{ 5, 6.5, 8 };
const grows = [_]f64{ 0.55, 0.85, 1, 1.06 };
const swells = [_]f64{ 0.7, 1, 1, 0.95 };
const hot = [3][4]palette.Color{
    .{ .snow, .peach, .pink, .purple },
    .{ .snow, .peach, .pink, .purple },
    .{ .snow, .snow, .peach, .pink },
};
/// one shape of tear for all of them
const seed = 7;

const columns = 256;
const middle = 128;
const Line = [columns]u8;
const Span = struct { from: usize = columns, to: usize = 0 };

/// its frame `age` laid as rows
pub fn draws(self: *Flame, age: u8) void {
    self.n = 0;
    if (age > self.life) return;
    const fire: Fire = .of(self, age);
    const reach: i32 = @intFromFloat(@min(120, @ceil(@max(fire.long * 1.2, fire.high + 6)) + 1));
    // a row, those over and under it: a px without fire beside one with is the line round it
    var rows: [3]Line = undefined;
    var spans: [3]Span = undefined;
    // two rows sooner than the first: each of the three is clean before it is read
    var y = -reach - 3;
    while (y <= reach + 1) : (y += 1) {
        const slot: usize = @intCast(@mod(y + 1, 3));
        rows[slot] = @splat(0);
        const burns = y + 1 >= -reach and y + 1 <= reach;
        spans[slot] = if (burns) fire.row(y + 1, reach, &rows[slot]) else .{};
        if (y >= -reach - 1) self.lays(y, &rows, &spans);
    }
}

fn lays(self: *Flame, y: i32, rows: *const [3]Line, spans: *const [3]Span) void {
    const own: usize = @intCast(@mod(y, 3));
    var from: usize = columns;
    var to: usize = 0;
    for (spans) |span| {
        from = @min(from, span.from);
        to = @max(to, span.to);
    }
    if (from > to) return;
    const over: usize = if (own == 0) 2 else own - 1;
    const under: usize = if (own == 2) 0 else own + 1;
    var last: u8 = 0;
    for (from - 1..to + 2) |x| {
        const fire = rows[own][x];
        const beside = rows[own][x - 1] | rows[own][x + 1] | rows[over][x] | rows[under][x];
        const line: u8 = if (beside != 0) @backingInt(palette.Color.ink) else 0;
        const now = if (fire != 0) fire else line;
        defer last = now;
        if (now == 0) continue;
        if (now == last) {
            self.runs[self.n - 1].len += 1;
            continue;
        }
        if (self.n == most) return;
        self.runs[self.n] = .{
            .x = @intCast(@as(i32, @intCast(x)) - middle),
            .y = @intCast(y),
            .len = 1,
            .color = @fromBackingInt(@intCast(now)),
        };
        self.n += 1;
    }
}

/// what 1.03 comes to, to the same power: the table ends at 1
const longer = std.math.pow(f64, 1.03, 0.6);

const Fire = struct {
    level: u2,
    way: [2]f64,
    long: f64,
    high: f64,
    /// its length and height now
    far: f64,
    tall: f64,
    k: f64,
    gone: f64,
    eaten: f64,

    fn of(flame: *const Flame, age: u8) Fire {
        const gone = @as(f64, @floatFromInt(age)) / @as(f64, @floatFromInt(flame.life));
        const tall = high[flame.level - 1] * flame.size;
        const first = @min(3, age);
        return .{
            .level = flame.level,
            .way = .{ flame.way[0], flame.way[1] },
            .long = flame.long,
            .high = tall,
            .far = flame.long * grows[first],
            .tall = tall * swells[first] * (1 - 0.62 * gone),
            .k = @floatFromInt(age),
            .gone = gone,
            .eaten = if (gone > 0.3) 1 else 0,
        };
    }

    // only where there can be fire: between its root and its point, no wider than it waves
    fn row(fire: *const Fire, y: i32, reach: i32, line: *Line) Span {
        const c = fire.way[0];
        const s = fire.way[1];
        const down: f64 = @floatFromInt(y);
        const waves: f64 = switch (fire.level) {
            1 => 3.8 * 1.35,
            2 => 3 * 1.2,
            else => fire.tall * 0.55,
        };
        const wide = fire.tall * 1.25 + waves + 1;
        var from: f64 = @floatFromInt(-reach);
        var to: f64 = @floatFromInt(reach);
        // u = x c + y s within its length, v = y c - x s within its width
        for ([2][4]f64{
            .{ c, down * s, -fire.far * 0.12, fire.far },
            .{ -s, down * c, -wide, wide },
        }) |bound| {
            if (@abs(bound[0]) < 1e-6) {
                if (bound[1] < bound[2] or bound[1] > bound[3]) return .{};
                continue;
            }
            const a = (bound[2] - bound[1]) / bound[0];
            const b = (bound[3] - bound[1]) / bound[0];
            from = @max(from, @ceil(@min(a, b) - 1e-6));
            to = @min(to, @floor(@max(a, b) + 1e-6));
        }
        if (from > to) return .{};
        var span: Span = .{};
        var x = from;
        while (x <= to) : (x += 1) {
            const color = fire.at(x * c + down * s, down * c - x * s) orelse continue;
            const column: usize = @intCast(@as(i32, @intFromFloat(x)) + middle);
            line[column] = @backingInt(color);
            span.from = @min(span.from, column);
            span.to = @max(span.to, column);
        }
        return span;
    }

    // `u` along it, `off` across
    inline fn at(fire: *const Fire, u: f64, off: f64) ?palette.Color {
        const q = (u + fire.far * 0.12) / (fire.far * 1.12);
        if (q < 0 or q > 1) return null;
        const body = @min(1, q * @as(f64, if (fire.level < 3) 4 else 1.8) + 0.1);
        const narrows = longer * number.power(0.6, (1.03 - q) / 1.03);
        const h = fire.tall * number.power(0.7, body) * narrows;
        // most of its box is beside it: known without its noise
        const edge = 1 + 0.5 * (0.3 + 0.9 * q);
        const v = fire.waved(u, off, q);
        if (@abs(v) > edge * @max(0.1, h)) return null;
        const tear = number.soft_noise_at(u * 0.4 - fire.k * 1.5 + seed, v * 1.3, seed) - 0.5;
        const j = @abs(v) / @max(0.1, h) + tear * (0.3 + 0.9 * q);
        if (j > 1 or q < (fire.gone - 0.3) * 1.25 + tear * 0.35 * fire.eaten) return null;
        const m = j * 0.7 + fire.gone * 0.75 + q * 0.15;
        for ([_]f64{ 0.52, 0.74, 1.05 }, 0..) |under, tone| {
            if (m < under) return hot[fire.level - 1][tone];
        }
        return hot[fire.level - 1][3];
    }

    inline fn waved(fire: *const Fire, u: f64, v: f64, q: f64) f64 {
        switch (fire.level) {
            0 => unreachable,
            1 => return v + 3.8 * trig.sin(u * 0.2 + seed + fire.k * 0.2) * (0.35 + q),
            2 => {
                const saw = u * 0.11 + 0.1 * @as(f64, seed) + fire.k * 0.06;
                const folded = saw - 2 * @floor(saw / 2);
                return v + 3 * (@abs(folded - 1) * 2 - 1) * (0.2 + q);
            },
            // three strands that part and meet
            3 => {
                const parts = fire.tall * 0.55 * @min(1, q * 2.5);
                const a = u * 0.13 + seed - fire.k * 0.3;
                var best = v + parts * trig.sin(a);
                for ([_]f64{ 2.1, 4.2 }) |turn| {
                    const own = v + parts * trig.sin(a + turn);
                    if (@abs(own) < @abs(best)) best = own;
                }
                return best * 2.1;
            },
        }
    }
};

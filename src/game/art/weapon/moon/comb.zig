//! what a tide combs into the ground: streaks of mist along its way, torn strokes in the grass

const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const grain = @import("../../base/grain.zig");
const Tide = @import("Tide.zig");
const Water = @import("Water.zig");

const apart = 3;

const Streak = struct {
    aside: f64,
    long: f64,
    /// its own turn, 0 to 6
    turn: f64,
    /// px it is broad
    broad: usize,

    fn of(tide: *const Tide, nth: i32) Streak {
        const at = @as(f64, @floatFromInt(nth * apart)) - tide.half;
        const long = 0.4 + 0.6 * chance(tide, nth, 1);
        const thirds: usize = @intFromFloat(chance(tide, nth, 3) * 3.99);
        return .{
            .aside = at + 2 * chance(tide, nth, 0) - 1,
            .long = long * tide.streaks * (1 - 0.45 * @abs(at) / (tide.half + 1)),
            .turn = 6 * chance(tide, nth, 2),
            .broad = ([4]usize{ 0, 1, 1, 2 })[thirds],
        };
    }
};

fn chance(tide: *const Tide, nth: i32, what: i32) f64 {
    return grain.at(nth, what, tide.seed + 31);
}

fn count(tide: *const Tide) usize {
    return @intFromFloat(@floor(2 * tide.half / apart) + 1);
}

/// the first of it that is seen and the last; `at`: his feet as it began
pub fn streaks(pen: anytype, at: [2]f64, tide: *const Tide, frame: f64) void {
    const fades = @max(0, frame - tide.frames) / (tide.life + Tide.streaks_after);
    if (fades >= 1) return;
    const way: f64 = if (tide.way == .out) 1 else -1;
    const middle = tide.reaches(frame);
    const seen: f64 = if (tide.side_way()) 1 else 0.7;
    for (0..count(tide)) |nth| {
        const streak: Streak = .of(tide, @intCast(nth));
        const head = middle - way * tide.bows(streak.aside);
        const run = @abs(middle - tide.from) + 4 + frame;
        const long = @min(streak.long * seen, run) * (1 - 0.6 * fades);
        const drifts = 26 * fades * streak.turn / 6;
        const starts: f64 = if (frame > 1) 1 else 0.4;
        for (0..@intFromFloat(@round(@max(0, long)))) |step| {
            const behind: f64 = @floatFromInt(step);
            const share = behind / @max(1, long);
            const ahead = head - (behind + 2 + drifts) * way * starts;
            if (ahead < 7) continue;
            const torn = grain.soft(ahead * 0.35 + streak.turn * 9, streak.aside, 9);
            if (torn < share * 0.7 + fades * 0.9 - 0.1) continue;
            const waves = trig.sin(ahead * 0.12 + streak.turn) * 1.5;
            const aside = streak.aside * (1 + 0.05 * share) + waves;
            const bright = share < 0.45 + @as(f64, if (streak.turn > 4) 0.2 else 0);
            for (0..streak.broad + @intFromBool(share < 0.3)) |line| {
                const light = share < 0.75 or tide.level == 0;
                const under: Color = if (light) .sky else .blue;
                const down: f64 = @floatFromInt(line);
                const point: Water.Point = .of(tide.dir, ahead, aside + down, 0);
                pen.put(at[0] + point.x, at[1] + point.y, if (line == 0 and bright)
                    .snow
                else
                    under);
            }
        }
    }
}

/// film frames the grass keeps its comb
pub const stays = 40;

/// short torn strokes in the grass's own dark, `frame` since it came to its end
pub fn strokes(pen: anytype, at: [2]f64, tide: *const Tide, frame: f64) void {
    const share = frame / stays;
    if (share >= 1) return;
    const closes = 1.25 - @max(0, share - 0.45) / 0.55 * 1.4;
    const way: f64 = if (tide.way == .out) 1 else -1;
    const farthest = trig.hypot(tide.to, tide.half);
    var nth: usize = 0;
    while (nth < count(tide)) : (nth += 2) {
        const streak: Streak = .of(tide, @intCast(nth));
        for (0..@intFromFloat(@round(streak.long * 0.3))) |step| {
            const behind: f64 = @floatFromInt(step);
            if (grain.soft(behind, streak.aside, 4) <= 0.35) continue;
            const ahead = tide.to - behind * way;
            const aside = streak.aside + trig.sin(behind * 0.2 + streak.turn);
            const near = grain.soft(ahead, aside, tide.seed) - 0.5;
            if (trig.hypot(ahead, aside * 2) / farthest + near * 0.5 >= closes) continue;
            const point: Water.Point = .of(tide.dir, ahead, aside, 0);
            pen.put(at[0] + point.x, at[1] + point.y, .green);
        }
    }
}

/// film frames the split ground stays open
const split_stays = 42;
const split_wide = [3]f64{ 18, 28, 42 };

/// where the cleave went in: a scrape of dust, a frosted split, a black one with a snow lip
pub fn split(pen: anytype, at: [2]f64, level: u2, frame: f64, seed: i32) void {
    const share = frame / split_stays;
    if (share >= 1) return;
    const closes = 1.25 - @max(0, share - 0.45) / 0.55 * 1.4;
    const half = split_wide[level] / 2;
    const strays = ([3]f64{ 3, 5, 7 })[level];
    const deep = ([3]f64{ 1.4, 2.2, 3.2 })[level];
    var x = -half;
    while (x <= half) : (x += 1) {
        const shuts = 1 - @abs(x) / (half + 1);
        const middle = @round((grain.soft(x * 1.3, 4, seed) - 0.5) * strays);
        const open = @round(shuts * deep + grain.soft(x * 2, 9, seed) * 0.8);
        const near = (grain.soft(x, middle, seed) - 0.5) * 0.5;
        if (@abs(x) / half + near >= closes) continue;
        var down = -open;
        while (down <= open) : (down += 1) {
            if (grain.soft(x * 2, down * 3, seed) <= 0.2) continue;
            const color: Color = switch (level) {
                0 => if (down > 0) .rust else .green,
                1 => if (down < 0) .blue else .navy,
                else => if (@abs(down) < open) .ink else .navy,
            };
            pen.put(at[0] + x, at[1] + middle + down, color);
        }
        const lip = level > 0 and x - 7 * @floor(x / 7) < 4;
        if (lip) pen.put(at[0] + x, at[1] + middle - open - 1, if (level == 1) .sky else .snow);
    }
}

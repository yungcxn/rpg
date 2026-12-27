//! what is seen in the glass of the zombie's old screen, by the pen: snow, who is in there, a line

// the set is a picture by its angle (sheet tube) with a hole where its glass is: this is laid
// before it; agent/workfiles/art/zombie/game/glass.py is the rule, its cases: test_tube_glass
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const zombie_pack = @import("pack.zig");
const ZombieShape = @import("Shape.zig");

/// snow: nobody; who: someone stands far off in it; near: a face at the glass, from within;
/// line: it dies to one
pub const Shows = enum { snow, who, near, dark, white, line };

/// the glass as it is seen, px round his feet
pub const Pane = struct {
    /// its middle
    at: [2]f64,
    /// a px up the glass, a px across it
    up: [2]f64,
    across: [2]f64,
};

const Size = struct { high: f64, wide: f64 };
pub const sizes = [zombie_pack.levels]Size{
    .{ .high = 10, .wide = 10 },
    .{ .high = 12, .wide = 16 },
    .{ .high = 17, .wide = 22 },
};

/// a px too wide does no harm, the set is laid over it; nothing of a glass seen on its edge
/// `frame`: of two ticks
pub fn draw(shape: *ZombieShape, level: u2, pane: Pane, shows: Shows, frame: u32) void {
    const turned = pane.across[0] * pane.up[1] - pane.up[0] * pane.across[1];
    const on_edge = 0.06;
    if (@abs(turned) < on_edge) return;
    const size = sizes[level - 1];
    const wide = (@abs(pane.up[0]) * size.high + @abs(pane.across[0]) * size.wide) / 2;
    const high = (@abs(pane.up[1]) * size.high + @abs(pane.across[1]) * size.wide) / 2;
    var y = @floor(pane.at[1] - high);
    while (y <= @ceil(pane.at[1] + high)) : (y += 1) {
        var x = @floor(pane.at[0] - wide);
        while (x <= @ceil(pane.at[0] + wide)) : (x += 1) {
            const a = x - pane.at[0];
            const b = y - pane.at[1];
            const across = (a * pane.up[1] - pane.up[0] * b) / turned;
            const up = (pane.across[0] * b - a * pane.across[1]) / turned;
            const color = seen(level, up, across, shows, frame) orelse continue;
            shape.put(@intFromFloat(x), @intFromFloat(y), color);
        }
    }
}

// a place on the glass, px from its middle; null: past it
fn seen(level: u2, up: f64, across: f64, shows: Shows, frame: u32) ?palette.Color {
    const size = sizes[level - 1];
    const from_foot = up + size.high / 2;
    switch (level) {
        1 => {
            if (up * up + across * across >= size.high * size.high / 4) return null;
            const jag: f64 = if (up > 1.5) 1.2 else 0;
            const cracked = @abs(across - 2.6 + 0.7 * up + jag) < 0.6 and up > -1.5;
            if (cracked and shows != .white) return .ink;
            const smaller = 0.8;
            return picture(across, from_foot, shows, frame, smaller);
        },
        else => {
            if (@abs(up) > size.high / 2 or @abs(across) > size.wide / 2) return null;
            if (level == 3) return behind(across, from_foot, shows, frame);
            return picture(across, from_foot, shows, frame, 1);
        },
    }
}

fn picture(x: f64, y: f64, shows: Shows, frame: u32, big: f64) palette.Color {
    switch (shows) {
        .dark => return .ink,
        .white => return .snow,
        .line => return if (@abs(y - 5) < 0.7) .snow else .ink,
        .near => if (face(x, y - 5.5)) |color| return color,
        .who => {
            if (figure(x, y, frame, big)) |color| return color;
            for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |off| {
                if (figure(x + off[0], y + off[1], frame, big) != null) return .ink;
            }
        },
        .snow => {},
    }
    // a bar rolls up it
    const rolls = number.past(y + float(frame) * 0.45, 15) < 1.2;
    const grain = number.noise(floor(x), floor(y), frame / 2);
    if (rolls and grain > 0.3) return .lime;
    if (grain > 0.95) return .snow;
    if (grain > 0.86) return .lime;
    return if (grain > 0.45) .green else .ink;
}

/// a face flat against the glass, px from its middle, up; null: past it
pub fn face(x: f64, y: f64) ?palette.Color {
    const wide = @abs(x);
    if (wide >= 4.6 or @abs(y) >= 5.4) return null;
    const eye = wide > 1 and wide < 3.2 and y > 0.4 and y < 2.8;
    const mouth = wide < 1.2 and y > -3.8 and y < -1.4;
    if (eye or mouth) return .ink;
    return if (wide + @abs(y) < 5.6) .snow else .lime;
}

// seen small and far: a long pale one, its face a hole
fn figure(from_x: f64, from_y: f64, frame: u32, big: f64) ?palette.Color {
    const y = from_y / big;
    const slips: f64 = if (number.noise(
        @intFromFloat(y),
        @intCast(frame / 3),
        2,
    ) > 0.86) 0.8 else 0;
    const x = @abs(from_x / big - (0.5 * trig.sin(float(frame) * 0.05) + slips));
    if (y >= 6 and y < 9.4 and x < 1.7) {
        return if (y < 8 and x > 0.3 and x < 1.4) .ink else .snow;
    }
    if (y >= 5 and y < 6 and x < 0.7) return .snow;
    const tapers: f64 = if (y < 2.5) 0.5 else 0;
    if (y >= 0 and y < 5 and x < 2.4 - tapers) return if (x < 1) .snow else .lime;
    if (y > 1.2 and y < 4.6 and x >= 2.4 and x < 3.2) return .lime;
    return null;
}

// the third one's glass is broken in: something moves in the dark behind it, long, slowly, and two
// eyes stop now and then
fn behind(x: f64, y: f64, shows: Shows, frame: u32) palette.Color {
    switch (shows) {
        .white => return .snow,
        .dark, .line => return .ink,
        .snow, .who, .near => {},
    }
    const t = float(frame);
    const column: i32 = @intFromFloat(x);
    const row: i32 = @intFromFloat(y);
    const noise = number.noise(column, row, frame / 3);
    if (shows == .snow) {
        if (noise > 0.55) return .green;
        return if (noise < 0.06) .snow else .ink;
    }
    const at_x = 5.5 * trig.sin(t * 0.045);
    const at_y = 9.5 + 1.2 * trig.sin(t * 0.08);
    const round = frame % 90;
    const stares = round > 34 and (round < 60 or round > 62);
    if (stares and @abs(@abs(x - at_x) - 2.4) < 0.9 and @abs(y - at_y) < 0.8) return .snow;
    const aside = (x - at_x) * 0.8;
    if (trig.hypot(aside, y - at_y) < 4.6) {
        if (trig.hypot(aside, y - at_y - 0.8) < 3.6) return .navy;
        return if (number.noise(column, row, frame / 4) > 0.4) .green else .ink;
    }
    const trails = @abs(x - at_x * 0.6 - 2.2 * trig.sin(y * 0.5 + t * 0.06));
    if (y < 7 and trails < 2.2 + y * 0.2) {
        return if (number.noise(column, row, 0) > 0.25) .navy else .ink;
    }
    return if (noise > 0.86) .green else .ink;
}

fn float(frame: u32) f64 {
    return @floatFromInt(frame);
}

fn floor(value: f64) i32 {
    return @intFromFloat(@floor(value));
}

test {
    _ = @import("test_tube_glass.zig");
}

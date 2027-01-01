//! the Lure's coat: skins of light round all of him, and how they run up him as he lets them go

const palette = @import("palette");
const number = @import("../../../base/number.zig");
const Mask = @import("../Mask.zig");
const AlienShape = @import("../Shape.zig");
const lamplight = @import("lamplight.zig");

const Coat = @This();
const Color = palette.Color;

/// px out of him a skin reaches at most, both ways
const most = 8;
const side = 2 * most;
/// how far each px round him lies from him, by `steps`; `none`: further off
far: [Mask.rows + side][wide]u16,

const wide = Mask.columns + 2 * lanes;
const lanes = 32;
const eight = 8;
const none = 0x7ffe;

// a hundred times the square of the way, up and down counts a tenth less
const steps = rows: {
    @setEvalBranchQuota(4000);
    var out: [side + 1]@Vector(lanes, u16) = undefined;
    for (&out, 0..) |*row, down| {
        var ways: [lanes]u16 = @splat(none);
        for (ways[0 .. side + 1], 0..) |*way, across| {
            const x = @as(i32, across) - most;
            const y = @as(i32, down) - most;
            way.* = 100 * x * x + 81 * y * y;
        }
        row.* = ways;
    }
    break :rows out;
};

// he glows from here up: under it he stands on the turf
const lowest = 2;

fn measure(coat: *Coat, mask: *const Mask) void {
    const from: usize = @intCast(mask.box[1]);
    const until: usize = @intCast(mask.box[3]);
    // only the columns asked for, a vector at a time
    const left_end = @as(usize, @intCast(mask.box[0])) / eight;
    const right_end = (@as(usize, @intCast(mask.box[2])) + 2 * lanes) / eight;
    for (coat.far[from .. until + side]) |*row| {
        const parts: *[wide / eight][eight]u16 = @ptrCast(row);
        for (parts[left_end..right_end]) |*part| part.* = @splat(none);
    }
    const ground: usize = @intCast(Mask.feet[1]);
    for (from..@min(until, ground)) |y| {
        var left = Mask.edge(&mask.his, y);
        while (left != 0) : (left &= left - 1) {
            const x = @as(usize, @ctz(left)) + lanes - most;
            for (&steps, coat.far[y..][0 .. side + 1]) |*way, *row| {
                const own: @Vector(lanes, u16) = row[x..][0..lanes].*;
                row[x..][0..lanes].* = @min(own, way.*);
            }
        }
    }
}

const Px = struct { x: i32, y: i32, out: f64 };

// the px round him a skin `reach` px thick may lie on
const Round = struct {
    coat: *const Coat,
    mask: *const Mask,
    limit: u16,
    x: i32,
    y: i32,

    fn next(each: *Round) ?Px {
        const mask = each.mask;
        const last = @min(mask.box[3] + most, Mask.feet[1] + lowest);
        while (each.y < last) {
            const row = &each.coat.far[@intCast(each.y + most)];
            while (each.x < mask.box[2] + most) {
                const x = each.x;
                each.x += 1;
                const way = row[@intCast(x + lanes)];
                if (way >= each.limit) continue;
                const inside = x >= 0 and x < Mask.columns and each.y >= 0 and
                    each.y < Mask.rows and mask.has(x, each.y);
                if (inside) continue;
                return .{
                    .x = x - Mask.feet[0],
                    .y = each.y - Mask.feet[1],
                    .out = @sqrt(@as(f64, @floatFromInt(way))) / 10,
                };
            }
            each.x = mask.box[0] - most;
            each.y += 1;
        }
        return null;
    }
};

fn round(coat: *const Coat, mask: *const Mask, reach: f64) Round {
    return .{
        .coat = coat,
        .mask = mask,
        .limit = @intFromFloat(@min(none - 1, 100 * reach * reach)),
        .x = mask.box[0] - most,
        .y = mask.box[1] - most,
    };
}

fn thickness(skins: f64) f64 {
    return @min(6.2, 1.9 + skins * 1.25);
}

// the dark skin is edged in its shade too, not in ink
const edge: Color = .navy;

pub const Skins = struct {
    level: u2,
    /// how many he wears, between two while one comes or goes
    worn: f64,
    /// frames of two ticks
    clock: i32,
    /// one has just come or gone
    hot: bool = false,
};

/// the coat round him into `shape`
pub fn draw(coat: *Coat, skins: Skins, mask: *const Mask, shape: *AlienShape) void {
    if (mask.box[2] == 0) return;
    coat.measure(mask);
    const thick = thickness(skins.worn);
    var each = coat.round(mask, thick * 1.2);
    while (each.next()) |px| {
        const waves = number.soft_noise_at(
            float(px.x) * 0.9,
            float(px.y) * 0.7 + float(skins.clock) * 0.7,
            4,
        );
        const reach = thick * (0.45 + 0.75 * waves);
        if (px.out >= reach) continue;
        shape.put(px.x, px.y, tone(skins, px, reach - px.out));
    }
    shape.edge(edge);
    shape.cut_below(lowest);
}

// `rest` px to its outer edge
fn tone(skins: Skins, px: Px, rest: f64) Color {
    const ink = lamplight.inks[skins.level - 1];
    switch (skins.level) {
        0 => unreachable,
        1 => {
            if (rest < 1.1 or skins.hot and px.out < 2) return ink[0];
            return if (band(px.out, 1.6)) ink[2] else ink[1];
        },
        2 => {
            if (px.out < 1.5 or skins.hot and px.out < 3) return ink[0];
            return if (rest > 1.2 or !band(px.out, 1.7)) ink[1] else ink[2];
        },
        3 => {
            if (rest < 1.3) {
                const glints = number.soft_noise(px.x, px.y + skins.clock, 2) > 0.62;
                return if (skins.hot or glints) ink[0] else ink[1];
            }
            if (skins.worn > 1.5 and px.out > 2.4 and px.out < 3.5) return ink[2];
            if (px.out >= 2) return .navy;
            return if (skins.hot) ink[0] else ink[3];
        },
    }
}

fn band(out: f64, each: f64) bool {
    return @as(u32, @intFromFloat(out / each)) % 2 == 1;
}

/// let go they run up him, torn from the feet, bright where they part; `gone` 0 to 1 of their way
pub fn climb(coat: *Coat, skins: Skins, gone: f64, mask: *const Mask, shape: *AlienShape) void {
    if (gone >= 1.15 or mask.box[2] == 0) return;
    coat.measure(mask);
    const thick = thickness(skins.worn) + 0.8;
    const top = float(mask.box[1] - Mask.feet[1]);
    const line = 3 + (top - 5) * gone;
    var each = coat.round(mask, thick * 1.2);
    while (each.next()) |px| {
        const x = float(px.x);
        const y = float(px.y);
        const torn = number.soft_noise_at(x * 0.8, float(skins.clock) * 0.6, 3);
        const under = y - line - 5 * (torn - 0.5);
        if (under > 0) continue;
        const waves = number.soft_noise_at(x * 0.9, y * 0.7 + float(skins.clock) * 1.6, 4);
        const swells: f64 = if (under > -6) 1.25 else 1;
        const reach = thick * (0.45 + 0.75 * waves) * swells;
        if (px.out >= reach) continue;
        const bright = under > -3 or reach - px.out < 1.2;
        shape.put(px.x, px.y, if (bright) lamplight.inks[0][0] else climbs(skins.level, px.out));
    }
    shape.edge(edge);
    shape.cut_below(lowest);
}

fn climbs(level: u2, out: f64) Color {
    const ink = lamplight.inks[level - 1];
    if (level < 3) return if (out > 1.5) ink[1] else ink[2];
    if (out < 2) return .ink;
    return if (out < 3.4) .blue else .navy;
}

fn float(value: i32) f64 {
    return @floatFromInt(value);
}

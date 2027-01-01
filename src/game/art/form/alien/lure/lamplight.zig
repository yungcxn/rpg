//! what the Lure's light is made of at each level, and the grass that stands lit in it

const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");

const Color = palette.Color;

/// core, body, edge, shade: clear water, gold, the dark of the deep with gold at its edge
pub const inks = [3][4]Color{
    .{ .snow, .sky, .blue, .navy },
    .{ .snow, .sand, .orange, .blue },
    .{ .snow, .sand, .blue, .ink },
};

const tuft_px = [2]i32{ 7, 4 };
const grows = 0.62;

const Blade = struct { across: i32, up: i32, color: Color };

/// the tufts of the land round `at` that catch the light: they stand on the land's own grid, so
/// none walks with it; `beat` 0 to 1 how far the bright ones go
pub fn grass(level: u2, at: [2]i32, reach: i32, beat: f64, pen: anytype) void {
    var column = @divFloor(at[0] - reach, tuft_px[0]);
    while (column <= @divFloor(at[0] + reach, tuft_px[0])) : (column += 1) {
        const deep = @divFloor(reach, 3);
        var row = @divFloor(at[1] - deep, tuft_px[1]);
        while (row <= @divFloor(at[1] + deep, tuft_px[1])) : (row += 1) {
            if (number.noise(column, row, 3) > grows) continue;
            const foot = [2]i32{
                column * tuft_px[0] + whole(number.noise(column, row, 1) * 4),
                row * tuft_px[1] + whole(number.noise(column, row, 2) * 2),
            };
            const across: f64 = @floatFromInt(foot[0] - at[0]);
            const down = @as(f64, @floatFromInt(foot[1] - at[1])) * 2.8;
            const far = @sqrt(across * across + down * down) / @as(f64, @floatFromInt(reach));
            if (far > 1) continue;
            const hot = far < 0.55 + 0.3 * beat;
            const leans: i32 = if (across > 3) -1 else @intFromBool(across < -3);
            if (level == 3) {
                stand(foot, &dark_tuft(leans, hot), pen);
            } else stand(foot, &lit_tuft(level, leans, hot), pen);
        }
    }
}

fn stand(foot: [2]i32, blades: []const Blade, pen: anytype) void {
    for (blades) |blade| pen.put(
        @as(f64, @floatFromInt(foot[0] + blade.across)),
        @as(f64, @floatFromInt(foot[1] - blade.up)),
        blade.color,
    );
}

fn whole(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}

// it lies toward the light
fn dark_tuft(leans: i32, hot: bool) [7]Blade {
    return .{
        .{ .across = 0, .up = 0, .color = .navy },
        .{ .across = leans, .up = 1, .color = .navy },
        .{ .across = 2 * leans, .up = 2, .color = if (hot) .blue else .navy },
        .{ .across = 3 * leans, .up = 2, .color = if (hot) .sand else .blue },
        .{ .across = 2, .up = 0, .color = .navy },
        .{ .across = 2 + leans, .up = 1, .color = .navy },
        .{ .across = 2 + 2 * leans, .up = 1, .color = .blue },
    };
}

fn lit_tuft(level: u2, leans: i32, hot: bool) [9]Blade {
    const ink = inks[level - 1];
    const foot = if (level == 2) ink[3] else ink[2];
    const tip = if (hot) ink[0] else ink[1];
    return .{
        .{ .across = 0, .up = 0, .color = foot },
        .{ .across = 0, .up = 1, .color = if (level == 2) ink[2] else ink[1] },
        .{ .across = 0, .up = 2, .color = ink[1] },
        .{ .across = 2, .up = 0, .color = foot },
        .{ .across = 2, .up = 1, .color = ink[1] },
        .{ .across = 2, .up = 2, .color = tip },
        .{ .across = 2 + leans, .up = 3, .color = tip },
        .{ .across = 4, .up = 0, .color = .green },
        .{ .across = 4, .up = 1, .color = ink[1] },
    };
}

/// a wave of turf that runs out over the land, torn, sinking
pub const Wave = struct {
    from: f64,
    to: f64,
    high: f64,
    seed: u32,

    /// `gone` 0 to 1 of its time, px round its middle
    pub fn draw(wave: *const Wave, gone: f64, pen: anytype) void {
        if (gone >= 1) return;
        const left = 1 - gone;
        const reach = number.mix(wave.from, wave.to, 1 - left * left * left);
        const high = wave.high * number.power(0.7, left);
        const count = number.count_of(reach * 5);
        for (0..count) |i| {
            const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(count));
            const way = [2]f64{ trig.cos(share * 6.28), trig.sin(share * 6.28) };
            const thick = number.soft_noise_at(way[0] * 14 + 30, way[1] * 14 + 30, wave.seed);
            if (thick < 0.3 + gone * 0.45) continue;
            const x = number.half_even(way[0] * reach);
            const y = number.half_even(way[1] * reach * 0.4);
            const tall = number.count_of(high * thick * 1.4);
            for (0..tall + 1) |up| {
                pen.put(x, y - @as(f64, @floatFromInt(up)), if (up > 0) .lime else .green);
            }
            const earth = thick > 0.62 and high > 1;
            pen.put(x, y + 1, .green);
            pen.put(x, y - @as(f64, @floatFromInt(tall + 1)), if (earth) .rust else .green);
        }
    }
};

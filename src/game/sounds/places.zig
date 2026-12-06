//! chip recipes of places: sparks, water, frogs, woodpecker, creaks, drips, thunder

const recipe = @import("recipe.zig");

const tremolo = recipe.tremolo;
const with = recipe.with;
const Seg = recipe.Seg;

pub const spark: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 12000, .vol = 0.16 },
    .{ .wave = .noise, .dur = 0.02, .freq = 9000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.04, .freq = 11000, .vol = 0.12 },
};
pub const water: []const Seg = &.{
    .{
        .wave = .noise,
        .dur = 0.18,
        .freq = 900,
        .freq_end = 500,
        .vol = 0.02,
        .vol_end = 0.07,
        .soft = 0.08,
        .attack = 0.05,
    },
    .{ .wave = .triangle, .dur = 0.08, .freq = 260, .freq_end = 180, .vol = 0.06, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.2, .freq = 500, .freq_end = 300, .vol = 0.05, .soft = 0.06 },
};

fn croak(comptime pitch: f32) [3]Seg {
    const rasp: Seg = .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.06,
        .freq = pitch,
        .freq_end = pitch * 0.7,
        .vol = 0.12,
        .vol_end = 0.08,
        .vibrato_hz = 60,
        .vibrato = 0.15,
        .soft = 0.6,
    };
    return .{
        rasp,
        .{ .wave = .pulse, .dur = 0.05, .freq = pitch, .vol = 0 },
        with(rasp, .{ .dur = 0.08, .freq = pitch * 0.9, .freq_end = pitch * 0.6 }),
    };
}
pub const frog: []const Seg = &croak(380);
pub const frog_b: []const Seg = &croak(300);
pub const woodpecker: []const Seg = &knocks();

fn knocks() [2 * knock_count]Seg {
    var out: [2 * knock_count]Seg = undefined;
    for (0..knock_count) |knock| {
        const knock_f: f32 = @floatFromInt(knock);
        const volume = 0.14 * (1 - knock_f / knock_count * 0.7);
        out[2 * knock] = .{
            .wave = .noise,
            .dur = 0.012,
            .freq = 3000,
            .vol = volume,
            .soft = 0.6,
        };
        out[2 * knock + 1] = .{ .wave = .noise, .dur = 0.043, .freq = 3000, .vol = 0 };
    }
    return out;
}
const knock_count = 12;
pub const creak: []const Seg = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.45,
        .freq = 190,
        .freq_end = 150,
        .vol = 0.05,
        .vol_end = 0.02,
        .vibrato_hz = 9,
        .vibrato = 0.05,
        .soft = 0.35,
        .attack = 0.06,
    },
};
pub const ping: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 9000, .vol = 0.06 },
    .{ .wave = .triangle, .dur = 0.12, .freq = 2350, .freq_end = 2300, .vol = 0.05 },
};

pub const drip: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.03, .freq = 2600, .freq_end = 1800, .vol = 0.06 },
    .{ .wave = .triangle, .dur = 0.02, .freq = 3000, .vol = 0.03 },
};
const rumble: Seg = .{
    .wave = .noise,
    .dur = 2.2,
    .freq = 400,
    .freq_end = 80,
    .vol = 0.22,
    .soft = 0.1,
    .attack = 0.15,
};
pub const thunder: []const Seg = &tremolo(with(rumble, .{ .vol = 0.16, .soft = 0.07 }), 4, 0.5);
pub const thunder_near: []const Seg = &([_]Seg{
    .{ .wave = .noise, .dur = 0.08, .freq = 3000, .freq_end = 1200, .vol = 0.3, .soft = 0.5 },
} ++ tremolo(rumble, 5, 0.5));

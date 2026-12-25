//! patches of the giant woods: petal steps, small wings and claws on bark, a toad that dives

const layered = @import("engine:audio/layered.zig");

const Patch = layered.Patch;
const Layer = layered.Layer;

// a sole pressing petals: a soft double brush, no knock
fn petal_step(comptime low: f32, comptime second: f32) Patch {
    return .{ .layers = &.{
        .{
            .dur = 0.13,
            .source = .{ .noise = .{} },
            .filters = &.{
                .{ .pass = .band, .hz = layered.slide(low * 1.5, low, 0.12), .q = 0.8 },
                .{ .pass = .low, .hz = layered.flat(3200) },
            },
            .vol = layered.swell(0.62, 0.03, 0.1),
        },
        .{
            .at = second,
            .dur = 0.16,
            .source = .{ .noise = .{} },
            .filters = &.{
                .{ .pass = .band, .hz = layered.slide(low * 1.2, low * 1.9, 0.14), .q = 0.8 },
                .{ .pass = .low, .hz = layered.flat(3000) },
            },
            .vol = layered.swell(0.38, 0.05, 0.11),
        },
    } };
}
pub const petal_step1 = petal_step(900, 0.09);
pub const petal_step2 = petal_step(1050, 0.075);
pub const petal_step3 = petal_step(800, 0.11);

// a very small bird takes off: soft beats running into each other, quicker and quieter
fn beat(comptime at: f32, comptime loud: f32) Layer {
    return .{
        .at = at,
        .dur = 0.045,
        .source = .{ .noise = .{} },
        .filters = &.{
            .{ .pass = .band, .hz = layered.slide(1500, 850, 0.04), .q = 0.9 },
            .{ .pass = .low, .hz = layered.flat(3600) },
        },
        .vol = layered.swell(loud, 0.012, 0.03),
    };
}
pub const small_wings: Patch = .{ .layers = &.{
    beat(0, 0.3),       beat(0.052, 0.42), beat(0.101, 0.4), beat(0.147, 0.34),
    beat(0.194, 0.27),  beat(0.243, 0.2),  beat(0.29, 0.14), beat(0.341, 0.1),
    beat(0.395, 0.065),
} };

// small claws running up dry bark: an uneven row of ticks, each on another scale of it
fn claw(comptime at: f32, comptime hz: f32, comptime loud: f32) Layer {
    return .{
        .at = at,
        .dur = 0.022,
        .source = .{ .noise = .{} },
        .filters = &.{
            .{ .pass = .band, .hz = layered.flat(hz), .q = 1.6 },
            .{ .pass = .low, .hz = layered.flat(4200) },
        },
        .vol = layered.fall(loud, 0.022),
    };
}
pub const bark_claws1: Patch = .{ .layers = &.{
    claw(0, 2100, 0.96),    claw(0.034, 2700, 0.64), claw(0.058, 1900, 0.88),
    claw(0.103, 2400, 0.8), claw(0.129, 3000, 0.48), claw(0.171, 2000, 0.72),
} };
pub const bark_claws2: Patch = .{ .layers = &.{
    claw(0, 2500, 0.8),     claw(0.041, 1800, 0.96), claw(0.077, 2900, 0.48),
    claw(0.098, 2200, 0.8), claw(0.156, 1950, 0.72),
} };

pub const bark_claws3: Patch = .{ .layers = &.{
    claw(0, 1850, 0.9),    claw(0.029, 2300, 0.7),  claw(0.071, 2600, 0.6),
    claw(0.12, 2050, 0.8), claw(0.143, 2800, 0.45),
} };

// a toad goes under: hardly a splash, the water closes over it
pub const toad_dives: Patch = .{ .layers = &.{
    .{
        .dur = 0.05,
        .source = .{ .noise = .{} },
        .filters = &.{.{ .pass = .low, .hz = layered.slide(2400, 900, 0.04) }},
        .vol = layered.swell(0.22, 0.008, 0.04),
    },
    .{
        .at = 0.03,
        .dur = 0.1,
        .source = .{ .tone = .{ .wave = .sine, .hz = layered.slide(210, 390, 0.09) } },
        .vol = layered.swell(0.45, 0.02, 0.08),
    },
    .{
        .at = 0.1,
        .dur = 0.22,
        .source = .{ .noise = .{ .clock = layered.flat(5200) } },
        .filters = &.{.{ .pass = .band, .hz = layered.slide(1500, 700, 0.2), .q = 0.9 }},
        .vol = layered.swell(0.07, 0.04, 0.17),
    },
} };

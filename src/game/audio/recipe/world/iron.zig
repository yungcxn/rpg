//! old iron of the wide land: the humming line's loose rope, the cable car's own rope

const layered = @import("engine:audio/layered.zig");
const flat = layered.flat;
const fall = layered.fall;
const slide = layered.slide;
const swell = layered.swell;
const Mode = layered.Mode;

// a free bar's own tones, the high ones first to die
fn bar(comptime ring: f32) []const Mode {
    return &.{
        .{ .ratio = 1, .gain = 1, .ring = ring },
        .{ .ratio = 2.765, .gain = 0.55, .ring = ring * 0.45 },
        .{ .ratio = 5.404, .gain = 0.3, .ring = ring * 0.2 },
    };
}

fn contact(comptime at: f32, comptime loud: f32, comptime hz: f32) layered.Layer {
    return .{
        .at = at,
        .dur = 0.014,
        .source = .{ .noise = .{} },
        .filters = &.{.{ .pass = .band, .hz = flat(hz), .q = 1.2 }},
        .vol = fall(loud, 0.014),
        .attack = 0.0015,
    };
}

// a rope's knotted end against the pole
pub const line_strand: layered.Patch = .{ .layers = &.{
    contact(0, 0.36, 1500),
    .{ .dur = 0.16, .source = .{ .struck = .{ .hz = 235, .modes = &.{
        .{ .ratio = 1, .gain = 1, .ring = 0.13 },
        .{ .ratio = 2.3, .gain = 0.5, .ring = 0.06 },
    } } }, .vol = flat(0.4) },
} };

fn mass(comptime at: f32, comptime loud: f32) layered.Layer {
    return .{
        .at = at,
        .dur = 0.42,
        .source = .{ .tone = .{ .wave = .sine, .hz = slide(128, 78, 0.16) } },
        .vol = fall(loud, 0.42),
        .attack = 0.005,
    };
}
// a roller over the arm of a pillar, felt through the rope
pub const rope_pillar: layered.Patch = .{ .layers = &.{
    contact(0, 0.24, 1700),
    .{ .dur = 0.36, .source = .{ .struck = .{
        .hz = 208,
        .modes = bar(0.34),
    } }, .vol = flat(0.2) },
    mass(0.004, 0.13),
} };
// the rope gives as the cabin stands: a slack low string, twice
pub const rope_settle: layered.Patch = .{ .layers = &.{
    .{ .dur = 1.3, .source = .{ .struck = .{ .hz = 118, .modes = &.{
        .{ .ratio = 1, .gain = 1, .ring = 1.2 },
        .{ .ratio = 2.03, .gain = 0.6, .ring = 0.8 },
        .{ .ratio = 3.11, .gain = 0.35, .ring = 0.5 },
        .{ .ratio = 4.27, .gain = 0.2, .ring = 0.3 },
    } } }, .vol = flat(0.24), .attack = 0.006 },
    .{ .at = 0.58, .dur = 0.8, .source = .{ .struck = .{ .hz = 118, .modes = &.{
        .{ .ratio = 1, .gain = 1, .ring = 0.7 },
        .{ .ratio = 2.03, .gain = 0.5, .ring = 0.5 },
    } } }, .vol = flat(0.11), .attack = 0.01 },
} };
// strands under load rub on each other
pub const rope_groan: layered.Patch = .{ .layers = &.{.{
    .dur = 0.8,
    .source = .{ .noise = .{ .clock = flat(1900) } },
    .filters = &.{.{ .pass = .band, .hz = slide(520, 610, 0.8), .q = 7 }},
    .ring = .{ .hz = slide(26, 15, 0.8), .share = 0.8 },
    .vol = swell(0.34, 0.45, 0.35),
    .attack = 0.05,
}} };

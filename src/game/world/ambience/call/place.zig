//! the calls that belong to one place of the wide land (place.zig): its birds, toads and buds

const maker_call = @import("engine:audio/maker/call.zig");

// the strands of a giant in a gust: dry buds and twigs knock along them, close together at first
pub const beads: maker_call.Spec = .{
    .phrases = &.{
        .{
            .notes = &.{.{
                .hz = 1250,
                .to = 1120,
                .ms = 26,
                .gap = 34,
                .spread = 70,
                .jitter = 150,
                .decay = 7,
                .attack = 1,
                .rasp = 40,
                .level = 200,
            }},
            .times = .{ 4, 8 },
        },
        .{
            .notes = &.{.{
                .hz = 1000,
                .to = 930,
                .ms = 28,
                .gap = 105,
                .spread = 80,
                .jitter = 190,
                .decay = 8,
                .attack = 1,
                .rasp = 40,
                .level = 140,
            }},
            .times = .{ 5, 9 },
        },
    },
    .pitch = 30,
    .tempo = 40,
    .level = 92,
};

// the treecreeper: one long thin note with a shiver in it, nearly too high to hear
pub const thin_call: maker_call.Spec = .{
    .phrases = &.{.{
        .notes = &.{.{
            .hz = 6100,
            .to = 5900,
            .ms = 260,
            .gap = 340,
            .attack = 40,
            .decay = 220,
            .lfo = 38,
            .fm = 6,
            .am = 90,
        }},
        .times = .{ 1, 3 },
    }},
    .pitch = 8,
    .tempo = 16,
    .level = 30,
};

// a fire-bellied toad: one soft hollow oonk, always the same one of its own; one note a call, so
// that nothing goes on once he moves
pub const bog_toad: maker_call.Spec = .{
    .phrases = &.{.{
        .notes = &.{.{
            .hz = 395,
            .to = 372,
            .ms = 210,
            .jitter = 26,
            .attack = 45,
            .decay = 130,
            .rasp = 8,
            .lfo = 26,
            .am = 30,
        }},
    }},
    .pitch = 34,
    .tempo = 24,
    .level = 28,
};

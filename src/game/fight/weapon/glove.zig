//! the hands scroll: a white glove's Backpfeifen, the flick, the stomp, the count (combat.txt)

const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");

// ticks from the cast (the glove sent) to its contact: the slap's flight, cock and swing, the
// flick's turn and load, the stomp's rise, growth and slam (agent/scratch/glove/mock10.py at
// two ticks a frame); the reader stands until the contact (the user 2026-12-16, q and a)
pub const slap_contact = 14;
pub const flick_contact = 12;
pub const stomp_contact = 20;

// the count's long hold: 0.6 s a count (the user 2026-12-17: the cut in earned by the wait, 1 s
// a count too much), two more seconds at full before it goes off by itself
pub const charge: combat.Charge = .{ .min = 36, .full = 108, .max = 228 };

/// the hold's ticks each count is reached at: one from `charge.min`, three at `charge.full`
pub const count_starts = [3]u32{ charge.min, (charge.min + charge.full) / 2, charge.full };

/// the count the hold has reached
pub fn count_of(held: u32) u2 {
    var reached: u2 = 0;
    for (count_starts) |start| {
        if (held >= start) reached += 1;
    }
    return reached;
}

// the stomp let go at count 0, 1, 2 (the full count is the charged): damage and px across
pub const stomp_scale = [3]f32{ 1, 1.5, 2 };
pub const stomp_radius = [4]f32{ 12, 16, 20, 28 };

// the double clap a full clap stack brings after `clap_wait` ticks
pub const clap_damage = 24;
pub const clap_poise = 6;

fn read(windup: u16, contact: u16, after: u16) combat.Spec {
    const at = windup + contact;
    return .{
        .windup = windup,
        .active = 2,
        .recover = at + after - windup - 2,
        .motion = .read_glove,
        .chain_from = at,
        .cancel_from = at,
    };
}

fn sent(spec: combat.Spec, cast: combat.Cast, damage: u16, poise: u8, mana: f32) combat.Spec {
    var out = spec;
    out.cast = cast;
    out.damage = damage;
    out.poise = poise;
    out.mana = mana;
    return out;
}

pub const class: combat.Class = .{ .kind = .scroll, .bag = true, .charge = charge };
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// shortcut: the thunder scroll's sounds stand in, until glove-sounds gives the glove its own
pub const sounds: Sounds = .{ .swing = .claw, .hit = .rake };
pub const hit_sprays = FxSpray.none;

// the slap from the near side, back from the far side, the flick; the held heavy counts
pub const moves = .{
    .light1 = sent(read(6, slap_contact, 4), .slap, 6, 1, 4),
    .light2 = sent(read(4, slap_contact, 4), .slap, 6, 1, 4),
    .light3 = sent(read(4, flick_contact, 10), .flick, 10, 3, 6),
    .heavy = blk: {
        var out = sent(read(8, stomp_contact, 6), .stomp, 14, 4, 8);
        out.charges = true;
        break :blk out;
    },
    .charge = combat.Spec{
        .windup = charge.max,
        .active = 0,
        .recover = 0,
        .motion = .read_glove_hold,
    },
    // the cut in freezes it at the cast; the hand forms and lands `stomp_contact` after
    .charged = sent(read(4, stomp_contact, 6), .stomp_full, 40, 8, 16),
};

test "the count by the hold: one from charge.min, three at charge.full" {
    const t = @import("std").testing;
    try t.expectEqual(0, count_of(charge.min - 1));
    try t.expectEqual(1, count_of(charge.min));
    try t.expectEqual(2, count_of(count_starts[1]));
    try t.expectEqual(3, count_of(charge.full));
    try t.expectEqual(3, count_of(charge.max));
}

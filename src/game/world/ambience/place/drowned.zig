//! the drowned wood's sounds: toads call over the bog, and fall silent as he moves

const std = @import("std");
const quick = @import("engine:quick.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Rng = @import("engine:Rng.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const Heard = @import("../Heard.zig");
const Where = @import("../Where.zig");
const call_place = @import("../call/place.zig");
const ambience_place = @import("../place.zig");

pub const box: ambience_place.Box = .{ .left = 150, .top = 455, .right = 312, .bottom = 531 };

/// tiles of open bog water, water on every side of them
pub const pools = [_][2]u16{
    .{ 253, 464 }, .{ 158, 465 }, .{ 181, 465 }, .{ 302, 465 }, .{ 206, 466 }, .{ 223, 466 },
    .{ 241, 466 }, .{ 270, 466 }, .{ 171, 467 }, .{ 258, 467 }, .{ 164, 468 }, .{ 177, 469 },
    .{ 219, 470 }, .{ 246, 470 }, .{ 300, 470 }, .{ 237, 471 }, .{ 266, 471 }, .{ 273, 471 },
    .{ 170, 472 }, .{ 225, 472 }, .{ 255, 472 }, .{ 220, 475 }, .{ 299, 475 }, .{ 235, 476 },
    .{ 252, 476 }, .{ 269, 476 }, .{ 164, 477 }, .{ 227, 477 }, .{ 258, 477 }, .{ 177, 478 },
    .{ 243, 478 }, .{ 264, 479 }, .{ 221, 480 }, .{ 294, 480 }, .{ 238, 481 }, .{ 248, 481 },
    .{ 300, 481 }, .{ 167, 482 }, .{ 226, 483 }, .{ 254, 484 }, .{ 232, 485 }, .{ 265, 485 },
    .{ 297, 485 }, .{ 162, 486 }, .{ 245, 486 }, .{ 304, 486 }, .{ 173, 487 }, .{ 239, 487 },
    .{ 259, 487 }, .{ 273, 489 }, .{ 281, 489 }, .{ 165, 490 }, .{ 278, 493 }, .{ 160, 494 },
    .{ 178, 494 }, .{ 166, 495 }, .{ 172, 495 }, .{ 230, 495 }, .{ 261, 495 }, .{ 187, 498 },
    .{ 240, 498 }, .{ 163, 499 }, .{ 169, 499 }, .{ 176, 500 }, .{ 257, 501 }, .{ 184, 502 },
    .{ 192, 502 }, .{ 234, 502 }, .{ 157, 503 }, .{ 243, 503 }, .{ 263, 504 }, .{ 179, 505 },
    .{ 164, 508 }, .{ 158, 509 }, .{ 182, 509 }, .{ 266, 509 }, .{ 272, 510 }, .{ 212, 511 },
    .{ 224, 511 }, .{ 279, 512 }, .{ 155, 513 }, .{ 180, 514 }, .{ 219, 514 }, .{ 252, 514 },
    .{ 226, 516 }, .{ 297, 517 }, .{ 157, 518 }, .{ 174, 518 }, .{ 183, 518 }, .{ 263, 518 },
    .{ 217, 519 }, .{ 254, 519 }, .{ 189, 520 }, .{ 272, 522 }, .{ 169, 523 }, .{ 175, 523 },
    .{ 183, 523 }, .{ 195, 523 }, .{ 241, 523 }, .{ 248, 525 },
};

/// dark standing water between trunks: late, long and hollow
const room: Mixer.Room = .{ .delay_ms = 165, .feedback = 0.46, .wet = 0.36, .damp = 0.62 };

const outside = 0.5;

const Salt = enum(u32) { toad = 462, toad_call };

pub fn pool_middle(pool: usize) [2]f32 {
    return .{
        @floatFromInt(@as(u32, pools[pool][0]) * 16 + 8),
        @floatFromInt(@as(u32, pools[pool][1]) * 16 + 8),
    };
}

/// from how far a toad on the water goes under, px; and when each one calls
pub const toad = struct {
    pub const wary = 74.0;
    /// this near his feet none comes up again
    pub const too_near = 26.0;
    const heard = 330.0;
    // ticks after his last step: the first toad tries it, the others wait on
    const first_again = 205;
    const rest_again = 420;
    const rest_spread = 540;
    // one calls for a while at a pace of its own, then is quiet for a while
    const bout = 1500;
    const bout_percent = 38;

    pub fn lives_in(pool: usize) bool {
        return Rng.hash(@intCast(pool), @backingInt(Salt.toad)) % 100 < 55;
    }

    /// ticks after his last step it comes up again within his reach
    pub fn returns(pool: usize) u32 {
        return 90 + Rng.hash(@intCast(pool), 591) % 90;
    }

    fn pace(own: u32) u32 {
        return 104 + own % 58;
    }

    fn sings(tick: u32, own: u32) bool {
        const local = tick +% (own >> 8) % bout;
        if (Rng.hash(local / bout, own) % 100 >= bout_percent) return false;
        // never quite even: each call may come up to a third of a second late
        const call = quick.split(local, pace(own));
        return call.rest == Rng.hash(call.times, own +% 1) % 20;
    }

    fn again(own: u32) u32 {
        return rest_again + (own >> 12) % rest_spread;
    }
};

pub fn sounds(out: *Heard, where: Where, _: f32) void {
    if (!box.holds(where.at)) return;
    // dead wood and black water swallow what sings outside
    out.muffle(outside);
    out.room = room;
    toads(out, where);
}

fn toads(out: *Heard, where: Where) void {
    if (!where.still) out.levels.set(.insects, .{});
    // the boldest of those that hear him is the first to try it again
    var bold: ?usize = null;
    var least: u32 = std.math.maxInt(u32);
    for (0..pools.len) |i| {
        const middle = pool_middle(i);
        const off = [2]f32{ middle[0] - where.at[0], middle[1] - where.at[1] };
        if (!toad.lives_in(i) or ambience_place.away(off, toad.heard) == null) continue;
        const flat = @sqrt(off[0] * off[0] + off[1] * off[1]);
        const was_up = where.sets_off and where.rested >= toad.returns(i) and
            flat < toad.wary and flat > toad.too_near;
        // he comes too near, or stirs: it goes under
        if (was_up or ambience_place.came_near(where, middle, toad.wary)) {
            out.add(.toad_dives, 230, audio_sfx.pan_of(off[0]));
        }
        const own = Rng.hash(@intCast(i), @backingInt(Salt.toad_call));
        if (flat >= toad.wary * 1.6 and own < least) {
            least = own;
            bold = i;
        }
    }
    if (!where.still or where.rested < toad.first_again) return;
    for (0..pools.len) |i| {
        const middle = pool_middle(i);
        const off = [2]f32{ middle[0] - where.at[0], middle[1] - where.at[1] };
        const flat = @sqrt(off[0] * off[0] + off[1] * off[1]);
        if (!toad.lives_in(i) or flat < toad.wary) continue;
        const far = ambience_place.away(off, toad.heard) orelse continue;
        const own = Rng.hash(@intCast(i), @backingInt(Salt.toad_call));
        const tries = bold == i and where.rested < toad.rest_again;
        const calls = if (tries)
            quick.split(where.rested - toad.first_again, toad.pace(own)).rest == 0
        else
            where.rested >= toad.again(own) and toad.sings(where.tick, own);
        if (!calls) continue;
        out.call_from(&call_place.bog_toad, own, audio_sfx.pan_of(off[0]), 30 + far / 2, 0);
    }
}

test "no toad calls while he moves; stood still, one tries it first, the rest come after it" {
    const t = std.testing;
    var where: Where = .{ .tick = 0, .hour = 17, .at = .{ 254 * 16, 491 * 16 }, .still = false };
    var first: ?u32 = null;
    var early: u32 = 0;
    var late: u32 = 0;
    for (0..3000) |i| {
        where.tick = 5000 + @as(u32, @intCast(i));
        where.still = i >= 600;
        where.rested = if (where.still) @intCast(i - 600) else 0;
        var out: Heard = .{};
        toads(&out, where);
        const n = out.calls.len;
        if (!where.still) try t.expectEqual(0, n);
        if (n == 0) continue;
        if (first == null) first = where.rested;
        if (where.rested < toad.rest_again) early += n else late += n;
    }
    try t.expectEqual(toad.first_again, first.?);
    try t.expect(early <= 3 and late > 3 * early);
}

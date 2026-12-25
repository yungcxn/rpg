//! the sakura wood's sounds: his steps in the petals, buds that knock as a gust takes the strands

const Mixer = @import("engine:audio/Mixer.zig");
const Rng = @import("engine:Rng.zig");
const wind = @import("engine:shader/wind.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const Heard = @import("../Heard.zig");
const Where = @import("../Where.zig");
const call_place = @import("../call/place.zig");
const ambience_place = @import("../place.zig");

pub const box: ambience_place.Box = .{ .left = 716, .top = 450, .right = 902, .bottom = 531 };

pub const trunks = [_][2]u16{
    .{ 780, 459 }, .{ 808, 459 }, .{ 826, 459 }, .{ 765, 460 }, .{ 866, 460 }, .{ 742, 462 },
    .{ 794, 463 }, .{ 842, 463 }, .{ 881, 465 }, .{ 895, 467 }, .{ 779, 468 }, .{ 826, 468 },
    .{ 868, 469 }, .{ 724, 470 }, .{ 738, 471 }, .{ 757, 476 }, .{ 892, 476 }, .{ 856, 479 },
    .{ 781, 480 }, .{ 840, 481 }, .{ 879, 482 }, .{ 725, 484 }, .{ 747, 485 }, .{ 761, 489 },
    .{ 802, 490 }, .{ 775, 491 }, .{ 815, 491 }, .{ 830, 491 }, .{ 888, 491 }, .{ 863, 492 },
    .{ 729, 493 }, .{ 845, 494 }, .{ 746, 495 }, .{ 789, 498 }, .{ 764, 501 }, .{ 858, 501 },
    .{ 872, 501 }, .{ 898, 501 }, .{ 730, 503 }, .{ 834, 504 }, .{ 885, 504 }, .{ 802, 506 },
    .{ 817, 507 }, .{ 743, 509 }, .{ 789, 509 }, .{ 728, 512 }, .{ 872, 512 }, .{ 811, 517 },
    .{ 831, 518 }, .{ 849, 518 }, .{ 789, 519 }, .{ 879, 521 }, .{ 736, 522 }, .{ 865, 524 },
    .{ 849, 527 },
};

/// petals swallow the echo: near, dull, soon over
const room: Mixer.Room = .{ .delay_ms = 38, .feedback = 0.15, .wet = 0.16, .damp = 0.9 };

/// a wind past this, of a calm day's, is a gust: it shakes petals off and buds knock
pub const gust_from = 0.45;
const beads_reach = 230.0;
const Salt = enum(u32) { beads = 400, step = 403 };

pub fn sounds(out: *Heard, where: Where, _: f32) void {
    if (!box.holds(where.at)) return;
    out.room = room;
    if (where.stepped) {
        const take = Rng.hash(where.tick, @backingInt(Salt.step)) % 3;
        out.add(switch (take) {
            0 => .petal_step1,
            1 => .petal_step2,
            else => .petal_step3,
        }, 235, 0);
    }
    strands(out, where);
}

// a gust takes hold of one giant's strands after the other: their buds knock
fn strands(out: *Heard, where: Where) void {
    if (where.tick < wind.wind_ticks or where.tick % wind.wind_ticks != 0) return;
    const strength = where.weather.gusts();
    const from = gust_from * strength;
    for (trunks, 0..) |trunk, i| {
        const foot = ambience_place.foot_of(trunk);
        const off = [2]f32{ foot[0] - where.at[0], foot[1] - where.at[1] };
        const far = ambience_place.away(off, beads_reach) orelse continue;
        const past = where.tick - wind.wind_ticks;
        const before = @abs(wind.sheltered_blow(past, foot[0], foot[1], strength));
        const now = @abs(wind.sheltered_blow(where.tick, foot[0], foot[1], strength));
        if (before >= from or now < from) continue;
        const seed = Rng.hash(where.tick, @backingInt(Salt.beads) +% @as(u32, @intCast(i)));
        out.call_from(&call_place.beads, seed, audio_sfx.pan_of(off[0]), 40 + far / 2, 0);
    }
}

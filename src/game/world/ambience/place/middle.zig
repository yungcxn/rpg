//! the middle giant wood's sounds: a treecreeper's wings, claws and call

const Mixer = @import("engine:audio/Mixer.zig");
const Rng = @import("engine:Rng.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const Heard = @import("../Heard.zig");
const Where = @import("../Where.zig");
const call_place = @import("../call/place.zig");
const ambience_place = @import("../place.zig");

pub const box: ambience_place.Box = .{ .left = 395, .top = 370, .right = 602, .bottom = 421 };

// the stumps are left out: no crown over them, no shaft past them
pub const trunks = [_][2]u16{
    .{ 585, 376 }, .{ 527, 378 }, .{ 469, 379 }, .{ 496, 380 }, .{ 570, 381 }, .{ 552, 384 },
    .{ 449, 386 }, .{ 483, 387 }, .{ 526, 387 }, .{ 567, 391 }, .{ 582, 391 }, .{ 402, 392 },
    .{ 552, 393 }, .{ 461, 395 }, .{ 539, 395 }, .{ 415, 400 }, .{ 432, 400 }, .{ 581, 401 },
    .{ 501, 403 }, .{ 424, 409 }, .{ 482, 410 },
};

/// a hall of trunks: later and longer than a small wood's, dull
const room: Mixer.Room = .{ .delay_ms = 105, .feedback = 0.36, .wet = 0.3, .damp = 0.72 };

/// a treecreeper comes on the wing, goes up the bark in little runs, through the light, lets go and
/// flies off past any view
pub const creeper = struct {
    const salt = 2905;
    const slot = 1700;
    const percent = 20;
    pub const lands = 96;
    pub const run = 34;
    const runs = 10;
    pub const moves = 11;
    pub const leaves = lands + run * runs;
    pub const flees = 110;
    /// px off its giant it comes from and goes to: more than a view is wide
    pub const off = 380.0;
    // its wings are heard as it brakes before the bark
    const flutters = lands - 26;

    pub fn of(tick: u32, trunk: usize) ?ambience_place.Event {
        const now = ambience_place.event(tick, salt, trunk, slot, percent) orelse return null;
        return if (now.age < leaves + flees) now else null;
    }

    /// it climbs by day, not in the rain
    pub fn is_out(hour: f32, rain: f32) bool {
        return hour > 7 and hour < 18.5 and rain < 0.1;
    }

    /// the tick after it landed a run begins at: no two gaps alike
    pub fn begins(bits: u32, number: u32) u32 {
        return number * run + Rng.hash(bits, number + 80) % 18;
    }

    /// does it stay a run longer where it is
    pub fn rests(bits: u32, number: u32) bool {
        return Rng.hash(bits, number) % 3 == 0;
    }
};

pub fn sounds(out: *Heard, where: Where, _: f32) void {
    if (!box.holds(where.at)) return;
    out.room = room;
    if (!creeper.is_out(where.hour, where.weather.rain())) return;
    for (trunks, 0..) |trunk, i| {
        const foot = ambience_place.foot_of(trunk);
        const off = [2]f32{ foot[0] - where.at[0], foot[1] - where.at[1] };
        const near = ambience_place.away(off, 300) orelse continue;
        const now = creeper.of(where.tick, i) orelse continue;
        const pan = audio_sfx.pan_of(off[0]);
        const gain = 255 - near / 2;
        const flutters = now.age == creeper.flutters or now.age == creeper.leaves;
        if (flutters) out.add(.small_wings, gain, pan);
        if (now.age < creeper.lands or now.age >= creeper.leaves) continue;
        const since = now.age - creeper.lands;
        const number = since / creeper.run;
        const starts = since == creeper.begins(now.bits, number);
        if (starts and !creeper.rests(now.bits, number)) {
            out.add(switch ((now.bits >> @intCast(number)) % 3) {
                0 => .bark_claws1,
                1 => .bark_claws2,
                else => .bark_claws3,
            }, gain, pan);
        }
        if (number == 4 and since % creeper.run == 20) {
            out.call_from(&call_place.thin_call, now.bits, pan, 40 + near / 2, 0);
        }
    }
}

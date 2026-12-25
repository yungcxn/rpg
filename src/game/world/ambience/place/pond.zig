//! the black pond's old one: where and when it comes up, and what is heard of it

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const vecmath = @import("engine:vecmath.zig");
const ease = @import("engine:ease.zig");
const Rng = @import("engine:Rng.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const recipe = @import("recipe");
const audio_sfx = @import("../../../audio/sfx.zig");
const Heard = @import("../Heard.zig");
const Where = @import("../Where.zig");

const second = layout.ticks_per_second;
/// px: heard no farther than this
const reach = 320.0;
/// the whole place, px: no work is done where it is out of earshot
const box = [4]f32{ 1900, 5200, 4200, 6300 };

pub fn is_near(at: [2]f32) bool {
    return at[0] > box[0] - reach and at[0] < box[2] + reach and
        at[1] > box[1] - reach and at[1] < box[3] + reach;
}

/// ticks since a thing began that takes `long`, one slot in `percent` of 100 has one
fn since(tick: u32, salt: u32, slot: u32, long: u32, percent: u32) ?u32 {
    const bits = Rng.hash(tick / slot, salt);
    if (bits % 100 >= percent) return null;
    const from = (bits >> 8) % (slot - long);
    const into = tick % slot;
    return if (into < from or into - from >= long) null else into - from;
}

/// the old one: where it comes up and how far it swims, px along x
pub const Track = struct { at: [2]f32, go: f32 };
pub const tracks = [_]Track{
    .{ .at = .{ 2318, 5950 }, .go = -76 },
    .{ .at = .{ 2050, 6046 }, .go = 72 },
    .{ .at = .{ 2560, 5846 }, .go = -90 },
    .{ .at = .{ 3040, 5868 }, .go = 90 },
    .{ .at = .{ 3420, 5880 }, .go = -90 },
};
pub const roll_ticks = 7 * second;
const roll_slot = 42 * second;
const roll_percent = 55;
const roll_salt = 0x22FB8;
/// ticks into a roll: the mud lets go, the back is through, the water shuts over it
pub const mud_at = [_]u32{ 0, 24, 41 };
const back_at = 118;
pub const sinks_at = 318;

pub fn roll(which: usize, tick: u32) ?u32 {
    const salt = roll_salt + @as(u32, @intCast(which));
    return since(tick, salt, roll_slot, roll_ticks, roll_percent);
}

/// how far along its way it is, 0 to 1: slow to start, slow to stop
pub fn swum(into: u32) f32 {
    return ease.smoothstep(@as(f32, @floatFromInt(into)) / roll_ticks);
}

/// after sunset every other dive ends in a blow: its tail comes up where the back went under
const tail_at = 398;
const slap_ticks = 118;
/// ticks into it the tail lies flat on the water
pub const strikes_at = 46;

pub fn slap(which: usize, tick: u32, hour: f32) ?u32 {
    if (!is_dark(hour)) return null;
    const bits = Rng.hash(tick / roll_slot, roll_salt + @as(u32, @intCast(which)));
    if (bits % 100 >= roll_percent or bits >> 23 & 1 == 0) return null;
    const from = (bits >> 8) % (roll_slot - roll_ticks) + tail_at;
    const into = tick % roll_slot;
    if (from + slap_ticks > roll_slot or into < from or into - from >= slap_ticks) return null;
    return into - from;
}

/// where the tail stands: on the way the back swam, a little on
pub fn tail_of(track: Track) [2]f32 {
    return .{ track.at[0] + track.go * swum(tail_at), track.at[1] - 1 };
}

fn is_dark(hour: f32) bool {
    return hour >= 19 or hour < 5;
}

pub fn sounds(out: *Heard, where: Where, _: f32) void {
    if (!is_near(where.at)) return;
    for (tracks, 0..) |track, i| {
        const into = roll(i, where.tick) orelse continue;
        const at = [2]f32{ track.at[0] + track.go * swum(into), track.at[1] };
        for (mud_at, [_]recipe.Id{ .pond_mud_1, .pond_mud_2, .pond_mud_3 }) |when, blub| {
            if (into == when) hear(out, where, blub, at);
        }
        if (into == back_at) {
            hear(out, where, one_of(where.tick, 1, &.{ .pond_back_1, .pond_back_2 }), at);
        }
        if (into == sinks_at) {
            hear(out, where, one_of(where.tick, 2, &.{ .pond_sinks_1, .pond_sinks_2 }), at);
        }
    }
    for (tracks, 0..) |track, i| {
        if (slap(i, where.tick, where.hour) != strikes_at) continue;
        hear(out, where, .pond_slap, tail_of(track));
    }
}

fn hear(out: *Heard, where: Where, sound: recipe.Id, at: [2]f32) void {
    const offset: @Vector(2, f32) = .{ at[0] - where.at[0], at[1] - where.at[1] };
    const near = Mixer.falloff(vecmath.len(offset), reach);
    if (near == 0) return;
    const gain = Mixer.gain_of(@as(f32, @floatFromInt(near)) / Mixer.full);
    out.add(sound, gain, audio_sfx.pan_of(offset[0]));
}

fn one_of(tick: u32, salt: u32, comptime takes: []const recipe.Id) recipe.Id {
    return takes[Rng.hash(tick, salt) % takes.len];
}

test "air: a tail stands where its own back went under, whole, and only after sunset" {
    const t = std.testing;
    var blows: u32 = 0;
    var ends: u32 = 0;
    for (0..60 * roll_slot) |k| {
        const tick: u32 = @intCast(k);
        try t.expectEqual(null, slap(1, tick, 12));
        const into = slap(1, tick, 21) orelse continue;
        if (into == 0) try t.expectEqual(tail_at, roll(1, tick).?);
        blows += @intFromBool(into == strikes_at);
        ends += @intFromBool(into == slap_ticks - 1);
    }
    try t.expect(blows > 5 and blows == ends);
}

test "air: a roll begins and ends inside its slot, and some slots have none" {
    var begun: u32 = 0;
    var ended: u32 = 0;
    for (0..40 * roll_slot) |tick| {
        const into = roll(0, @intCast(tick)) orelse continue;
        begun += @intFromBool(into == 0);
        ended += @intFromBool(into == roll_ticks - 1);
    }
    try std.testing.expectEqual(begun, ended);
    try std.testing.expect(begun > 10 and begun < 32);
}

//! the harbour's sounds: what the flood lifted and the ebb laid down; and its clock for the look

const std = @import("std");
const quick = @import("engine:quick.zig");
const Rng = @import("engine:Rng.zig");
const layout = @import("engine:shader/layout.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const recipe = @import("recipe");
const Heard = @import("../Heard.zig");
const Where = @import("../Where.zig");

const tile: f32 = layout.tile_px;
/// the quay's lip, its foot on the flat, its left and right end, px
pub const lip = 831 * tile;
pub const foot = 833 * tile;
pub const left = 372 * tile;
pub const right = 386 * tile;

const heard = 22 * tile;

const Salt = enum(u32) { take = 742, plank = 745 };

/// px off the quay's middle, null: too far
fn offset(at: [2]f32) ?[2]f32 {
    const off = [2]f32{ std.math.clamp(at[0], left, right) - at[0], lip - at[1] };
    return if (Heard.within(off, heard) != null) off else null;
}

/// how far a floating or a lying thing is from its place, px: toward the wall is up
pub const Float = enum(u8) { barrel = 1, plank = 4 };
pub fn nod(thing: Float, tick: u32) [2]f32 {
    const now: f32 = @floatFromInt(tick + @as(u32, @backingInt(thing)) * 97);
    const long = quick.sin(now * 0.027) + 0.6 * quick.sin(now * 0.0437 + 1);
    return .{ 2.2 * quick.sin(now * 0.0143), std.math.clamp(-1.9 * long, touch, 3) };
}
/// in front of the wall, between the crane's legs and the kerb, px
pub const place = std.enums.EnumArray(Float, [2]f32).init(.{
    .barrel = .{ 6088, foot + 1 },
    .plank = .{ 6124, foot + 5 },
});
/// how high the ground is under each, in steps of layout.Floor
pub const ground = std.enums.EnumArray(Float, f32).init(.{
    .barrel = 157.978515625,
    .plank = 167.75,
});
pub fn is_afloat(sea: f32, thing: Float) bool {
    return sea > ground.get(thing);
}
/// nearer than this it lies against the stone
const touch = -2.2;

/// the barrel on the sand: a push of wind rolls it down from the wall, it rocks back and settles:
/// ticks since the push, and how far it is from its bed, px
const rock_ticks = 300;
const rock_late = 90;
fn pushed(tick: u32) u32 {
    const slot = tick / rock_ticks;
    const late = Rng.hash(slot, @backingInt(Salt.plank)) % rock_late;
    if (tick % rock_ticks >= late) return tick % rock_ticks - late;
    return tick % rock_ticks + rock_ticks - Rng.hash(
        slot -| 1,
        @backingInt(Salt.plank),
    ) % rock_late;
}
const rock_back = 58;
pub fn rolled(tick: u32) f32 {
    const age: f32 = @floatFromInt(pushed(tick));
    const eased = std.math.clamp(age / 16, 0, 1);
    return 5.4 * eased * quick.sin(age * std.math.pi / rock_back) * quick.exp(-age / 90);
}

pub fn sounds(out: *Heard, where: Where, _: f32) void {
    const off = offset(where.at) orelse return;
    const tick = where.tick;
    const bits = Rng.hash(tick, @backingInt(Salt.take));
    if (is_afloat(where.sea, .barrel)) {
        for ([_]Float{ .barrel, .plank }) |thing| {
            if (!is_afloat(where.sea, thing)) continue;
            const strikes = nod(thing, tick)[1] <= touch and nod(thing, tick -| 1)[1] > touch;
            if (!strikes) continue;
            if (thing == .plank) {
                put(out, .air_harbour_plank, off, 1);
            } else {
                const knock: recipe.Id =
                    if (bits & 1 == 0) .air_harbour_knock else .air_harbour_knock_b;
                put(out, knock, off, 0.66);
            }
        }
        return;
    }
    const age = pushed(tick);
    if (age == 4) put(out, .air_harbour_roll, off, 0.42);
    if (age == rock_back) put(out, .air_harbour_roll_b, off, 0.26);
}

fn put(out: *Heard, sound: recipe.Id, off: [2]f32, share: f32) void {
    const near = Mixer.falloff(@sqrt(off[0] * off[0] + off[1] * off[1]), heard);
    const gain = Mixer.gain_of(share * @as(f32, @floatFromInt(near)) / Mixer.full);
    out.add(sound, gain, audio_sfx.pan_of(off[0]));
}

test "air water: the barrel lies still before each push and never jumps" {
    var last = rolled(rock_ticks * 2);
    for (rock_ticks * 2..rock_ticks * 9) |tick| {
        const now = rolled(@intCast(tick));
        try std.testing.expect(@abs(now - last) < 0.5);
        last = now;
    }
}

test "air water: what floats touches the wall now and then and never enters it" {
    const t = std.testing;
    var touches: u32 = 0;
    for (1..60 * 60) |i| {
        const tick: u32 = @intCast(i);
        const now = nod(.barrel, tick)[1];
        try t.expect(now >= touch);
        if (now <= touch and nod(.barrel, tick - 1)[1] > touch) touches += 1;
    }
    try t.expect(touches > 3 and touches < 30);
}

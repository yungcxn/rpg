//! what is heard this tick: sounds with gain, pan and pitch from their distance

const std = @import("std");
const sfx = @import("../sfx.zig");
const recipes = @import("recipes");
const engine = @import("engine");
const ambience_beds = @import("beds.zig");
const call_ids = @import("call_ids.zig");

const Heard = @This();

shots: engine.Sounds(recipes.Id) = .empty,
beds: ambience_beds.Levels = .initFill(.{}),
room: engine.Mixer.Room = .{},
calls: Calls = .{},
tick: u32 = 0,

pub fn add(self: *Heard, sound: recipes.Id, gain: u8, pan: i8) void {
    self.add_pitched(sound, gain, pan, 0);
}

pub fn add_pitched(self: *Heard, sound: recipes.Id, gain: u8, pan: i8, pitch: i32) void {
    const bits = engine.Rng.mix(self.tick, @as(u32, @backingInt(sound)) + 100);
    const pitch_off: i32 = @as(i32, @intCast(bits % (2 * pitch_jitter + 1))) - pitch_jitter;
    const down = @as(f32, @floatFromInt(bits >> 8 & 255)) / 255 * gain_jitter;
    const jittered = gain_of(@as(f32, @floatFromInt(gain)) / engine.Mixer.full * (1 - down));
    self.shots.put(sound, jittered, pan, @intCast(std.math.clamp(pitch + pitch_off, -127, 127)));
}

pub fn add_at(self: *Heard, sound: recipes.Id, offset: [2]f32, reach: f32) void {
    const distance = engine.vecmath.len(offset);
    self.add(sound, falloff(distance, reach), sfx.pan_of(offset[0]));
}

pub fn bed(self: *Heard, which: ambience_beds.Bed, share: f32, pan: i8) void {
    self.beds.set(which, .{ .gain = gain_of(share), .pan = pan });
}

pub fn call_from(
    self: *Heard,
    c: *const engine.call.Call,
    seed: u32,
    pan: i8,
    away: u8,
    answers: u8,
) void {
    if (self.calls.len == calls_per_tick_most) return;
    const gain: u8 = @intCast(near_loud - @as(u32, away) * far_quiet / 255);
    self.calls.items[self.calls.len] = .{
        .call = call_ids.id(c),
        .seed = seed,
        .gain = gain,
        .pan = pan,
        .far = away,
        .answers = answers,
    };
    self.calls.len += 1;
}

pub const near_loud = 150;
pub const far_quiet = 65;
pub const pitch_jitter = 6;
pub const gain_jitter = 0.25;
pub const calls_per_tick_most = 4;

pub fn gain_of(share: f32) u8 {
    return @intFromFloat(@round(std.math.clamp(share, 0, 1) * engine.Mixer.full));
}

pub const Calls = struct {
    items: [calls_per_tick_most]engine.call.Event = undefined,
    len: u8 = 0,

    pub fn slice(self: *const Calls) []const engine.call.Event {
        return self.items[0..self.len];
    }
};

pub fn scatter(bits: u32) i8 {
    const spread: i32 = @intFromFloat(sfx.widest * engine.pan.side);
    const width: u32 = @intCast(2 * spread + 1);
    const offset: i32 = @intCast(bits % width);
    return @intCast(offset - spread);
}

pub fn within(offset: ?@Vector(2, f32), reach: f32) ?@Vector(2, f32) {
    const near_offset = offset orelse return null;
    return if (@reduce(.Add, near_offset * near_offset) < reach * reach) near_offset else null;
}

pub fn falloff(distance: f32, reach: f32) u8 {
    const near = std.math.clamp(1 - distance / reach, 0, 1);
    return @intFromFloat(@round(near * near * engine.Mixer.full));
}

pub fn closeness(tiles: u8, reach: f32) f32 {
    return @as(f32, @floatFromInt(falloff(@floatFromInt(tiles), reach))) / engine.Mixer.full;
}

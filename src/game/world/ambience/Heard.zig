//! what is heard this tick: sounds with gain, pan and pitch from their distance

const std = @import("std");
const audio_sfx = @import("../../audio/sfx.zig");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const Rng = @import("engine:Rng.zig");
const maker_call = @import("engine:audio/maker/call.zig");
const panning = @import("engine:audio/panning.zig");
const vecmath = @import("engine:vecmath.zig");
const ambience_bed = @import("bed.zig");
const call_id = @import("call_id.zig");

const Heard = @This();

shots: @import("engine:audio/sounds.zig").Of(recipe.Id) = .empty,
levels: ambience_bed.Levels = .initFill(.{}),
room: Mixer.Room = .{},
calls: Calls = .{},
tick: u32 = 0,

pub fn add(self: *Heard, sound: recipe.Id, gain: u8, pan: i8) void {
    self.add_pitched(sound, gain, pan, 0);
}

fn add_pitched(self: *Heard, sound: recipe.Id, gain: u8, pan: i8, pitch: i32) void {
    const bits = Rng.mix(self.tick, @as(u32, @backingInt(sound)) + 100);
    const pitch_off: i32 = @as(i32, @intCast(bits % (2 * pitch_jitter + 1))) - pitch_jitter;
    const down = @as(f32, @floatFromInt(bits >> 8 & 255)) / 255 * gain_jitter;
    const share = @as(f32, @floatFromInt(gain)) / Mixer.full;
    const jittered = Mixer.gain_of(share * (1 - down));
    self.shots.put(sound, jittered, pan, @intCast(std.math.clamp(pitch + pitch_off, -127, 127)));
}

pub fn add_at(self: *Heard, sound: recipe.Id, offset: [2]f32, reach: f32) void {
    const distance = vecmath.len(offset);
    self.add(sound, Mixer.falloff(distance, reach), audio_sfx.pan_of(offset[0]));
}

pub fn set_bed(self: *Heard, which: ambience_bed.Id, share: f32, pan: i8) void {
    self.levels.set(which, .{ .gain = Mixer.gain_of(share), .pan = pan });
}

pub fn call_from(
    self: *Heard,
    c: *const maker_call.Spec,
    seed: u32,
    pan: i8,
    away: u8,
    answers: u8,
) void {
    if (self.calls.len == calls_per_tick_most) return;
    const gain: u8 = @intCast(near_loud - @as(u32, away) * far_quiet / 255);
    self.calls.items[self.calls.len] = .{
        .call = call_id.id(c),
        .seed = seed,
        .gain = gain,
        .pan = pan,
        .far = away,
        .answers = answers,
    };
    self.calls.len += 1;
}

/// all that is heard so far, `keep` as loud
pub fn muffle(self: *Heard, keep: f32) void {
    for (self.shots.entries[0..self.shots.len]) |*shot| shot.gain = share_of(shot.gain, keep);
    for (&self.levels.values) |*level| level.gain = share_of(level.gain, keep);
    for (self.calls.items[0..self.calls.len]) |*call| call.gain = share_of(call.gain, keep);
}

fn share_of(gain: u8, by: f32) u8 {
    return @intFromFloat(@as(f32, @floatFromInt(gain)) * by);
}

pub const near_loud = 150;
pub const far_quiet = 65;
pub const pitch_jitter = 6;
const gain_jitter = 0.25;
const calls_per_tick_most = 4;

pub const Calls = struct {
    items: [calls_per_tick_most]maker_call.Event = undefined,
    len: u8 = 0,

    pub fn slice(self: *const Calls) []const maker_call.Event {
        return self.items[0..self.len];
    }
};

pub fn scatter(bits: u32) i8 {
    const spread: i32 = @intFromFloat(audio_sfx.widest * panning.side);
    const width: u32 = @intCast(2 * spread + 1);
    const offset: i32 = @intCast(bits % width);
    return @intCast(offset - spread);
}

pub fn within(offset: ?@Vector(2, f32), reach: f32) ?@Vector(2, f32) {
    const near_offset = offset orelse return null;
    return if (@reduce(.Add, near_offset * near_offset) < reach * reach) near_offset else null;
}

pub fn closeness(tiles: u8, reach: f32) f32 {
    const gain = Mixer.falloff(@floatFromInt(tiles), reach);
    return @as(f32, @floatFromInt(gain)) / Mixer.full;
}

//! what is heard this tick: sounds with gain, pan and pitch from their distance

const std = @import("std");
const vecmath = @import("engine").vecmath;
const call = @import("engine").call;
const sfx = @import("../sfx.zig");
const Rng = @import("engine").Rng;
const ambience = @import("../ambience.zig");
const recipes = @import("recipes");

const Heard = @This();

const Levels = ambience.Levels;
const Room = ambience.Room;
const Bed = ambience.Bed;
const mix = Rng.mix;

shots: Shots = .{},
beds: Levels = .initFill(.{}),
room: Room = .{},
calls: Calls = .{},
tick: u32 = 0,

pub fn add(self: *Heard, s: recipes.Id, gain: u8, pan: i8) void {
    self.add_pitched(s, gain, pan, 0);
}

pub fn add_pitched(self: *Heard, s: recipes.Id, gain: u8, pan: i8, pitch: i32) void {
    const bits = mix(self.tick, @as(u32, @backingInt(s)) + 100);
    const off: i32 = @as(i32, @intCast(bits % (2 * pitch_jitter + 1))) - pitch_jitter;
    const down = @as(f32, @floatFromInt(bits >> 8 & 255)) / 255 * gain_jitter;
    const g = gain_of(@as(f32, @floatFromInt(gain)) / sfx.full * (1 - down));
    self.put(s, g, pan, @intCast(std.math.clamp(pitch + off, -127, 127)));
}

pub fn put(self: *Heard, s: recipes.Id, gain: u8, pan: i8, pitch: i8) void {
    const shot: Shot = .{ .sound = s, .gain = gain, .pan = pan, .pitch = pitch };
    for (self.shots.items[0..self.shots.len]) |*held| if (held.sound == s) {
        held.* = shot;
        return;
    };
    std.debug.assert(self.shots.len < shots_most);
    self.shots.items[self.shots.len] = shot;
    self.shots.len += 1;
}

pub fn add_at(self: *Heard, s: recipes.Id, offset: [2]f32, reach: f32) void {
    const distance = vecmath.len(offset);
    self.add(s, falloff(distance, reach), sfx.pan_of(offset[0]));
}

pub fn bed(self: *Heard, b: Bed, share: f32, pan: i8) void {
    self.beds.set(b, .{ .gain = gain_of(share), .pan = pan });
}

pub fn call_from(
    self: *Heard,
    c: *const call.Call,
    seed: u32,
    pan: i8,
    away: u8,
    answers: u8,
) void {
    if (self.calls.len == calls_per_tick_most) return;
    const gain: u8 = @intCast(near_loud - @as(u32, away) * far_quiet / 255);
    self.calls.items[self.calls.len] =
        .{ .call = c, .seed = seed, .gain = gain, .pan = pan, .far = away, .answers = answers };
    self.calls.len += 1;
}

pub const near_loud = 150;
pub const far_quiet = 65;
pub const pitch_jitter = 6;
pub const gain_jitter = 0.25;
pub const calls_per_tick_most = 4;

pub fn gain_of(share: f32) u8 {
    return @intFromFloat(@round(std.math.clamp(share, 0, 1) * sfx.full));
}

pub const Calls = struct {
    items: [calls_per_tick_most]call.Event = undefined,
    len: u8 = 0,

    pub fn slice(self: *const Calls) []const call.Event {
        return self.items[0..self.len];
    }
};

pub fn scatter(bits: u32) i8 {
    const spread: i32 = @intFromFloat(sfx.widest * sfx.side);
    return @intCast(@as(i32, @intCast(bits % @as(u32, @intCast(2 * spread + 1)))) - spread);
}

pub fn within(offset: ?@Vector(2, f32), reach: f32) ?@Vector(2, f32) {
    const v = offset orelse return null;
    return if (@reduce(.Add, v * v) < reach * reach) v else null;
}

pub fn falloff(d: f32, reach: f32) u8 {
    const near = std.math.clamp(1 - d / reach, 0, 1);
    return @intFromFloat(@round(near * near * sfx.full));
}

pub fn closeness(tiles: u8, reach: f32) f32 {
    return @as(f32, @floatFromInt(falloff(@floatFromInt(tiles), reach))) / sfx.full;
}

pub const shots_most = 16;

pub const Shot = struct { sound: recipes.Id, gain: u8, pan: i8, pitch: i8 };

pub const Shots = struct {
    items: [shots_most]Shot = undefined,
    len: u8 = 0,

    pub fn slice(self: *const Shots) []const Shot {
        return self.items[0..self.len];
    }

    pub fn of(self: *const Shots, s: recipes.Id) ?Shot {
        for (self.slice()) |shot| if (shot.sound == s) return shot;
        return null;
    }
};

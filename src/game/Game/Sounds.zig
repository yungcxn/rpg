//! the sounds the sim fires in one tick, each once with its gain, pan and pitch

const std = @import("std");
const sfx = @import("../audio/sfx.zig");

const Sounds = @This();

pub const max = 32;
pub const empty: Sounds = .{};

// FIXME: audio/ambience/Heard.zig keeps its own list of the same (sound, gain, pan, pitch)
// shots, copied in here entry by entry each tick: one type, Heard fills a Sounds
const Entry = struct { sound: sfx.Sfx, gain: u8 = sfx.full, pan: i8 = 0, pitch: i8 = 0 };

entries: [max]Entry = undefined,
len: u8 = 0,

// FIXME: the iterator sorts the sounds into enum order and yields only the sound, so hear() finds
// each again for gain_of, pan_of and pitch_of: sort the entries and yield the Entry, the three
// lookups go (tests keep contains)
pub const Iterator = struct {
    order: [max]sfx.Sfx = undefined,
    n: u8 = 0,
    at: u8 = 0,

    pub fn next(it: *Iterator) ?sfx.Sfx {
        if (it.at == it.n) return null;
        it.at += 1;
        return it.order[it.at - 1];
    }
};

fn find(self: *const Sounds, s: sfx.Sfx) ?usize {
    for (self.entries[0..self.len], 0..) |e, i| if (e.sound == s) return i;
    return null;
}

fn entry(self: *Sounds, s: sfx.Sfx) *Entry {
    if (self.find(s)) |i| return &self.entries[i];
    std.debug.assert(self.len < max);
    self.entries[self.len] = .{ .sound = s };
    self.len += 1;
    return &self.entries[self.len - 1];
}

pub fn insert(self: *Sounds, s: sfx.Sfx) void {
    _ = self.entry(s);
}

pub fn put(self: *Sounds, s: sfx.Sfx, gain: u8, pan: i8, pitch: i8) void {
    self.entry(s).* = .{ .sound = s, .gain = gain, .pan = pan, .pitch = pitch };
}

// FIXME: set_gain, set_pan and set_pitch have one caller each (Game's speech blip, play_at),
// both of which could put(): five writers where insert and put do
pub fn set_gain(self: *Sounds, s: sfx.Sfx, gain: u8) void {
    self.entry(s).gain = gain;
}

pub fn set_pan(self: *Sounds, s: sfx.Sfx, pan: i8) void {
    self.entry(s).pan = pan;
}

pub fn set_pitch(self: *Sounds, s: sfx.Sfx, pitch: i8) void {
    self.entry(s).pitch = pitch;
}

pub fn contains(self: *const Sounds, s: sfx.Sfx) bool {
    return self.find(s) != null;
}

pub fn count(self: *const Sounds) usize {
    return self.len;
}

pub fn gain_of(self: *const Sounds, s: sfx.Sfx) u8 {
    return if (self.find(s)) |i| self.entries[i].gain else sfx.full;
}

pub fn pan_of(self: *const Sounds, s: sfx.Sfx) i8 {
    return if (self.find(s)) |i| self.entries[i].pan else 0;
}

pub fn pitch_of(self: *const Sounds, s: sfx.Sfx) i8 {
    return if (self.find(s)) |i| self.entries[i].pitch else 0;
}

pub fn iterator(self: *const Sounds) Iterator {
    var it: Iterator = .{ .n = self.len };
    for (self.entries[0..self.len], 0..) |e, i| {
        var j = i;
        while (j > 0 and @backingInt(it.order[j - 1]) > @backingInt(e.sound)) : (j -= 1) {
            it.order[j] = it.order[j - 1];
        }
        it.order[j] = e.sound;
    }
    return it;
}

pub fn as_set(self: *const Sounds) sfx.Set {
    var set: sfx.Set = .empty;
    for (self.entries[0..self.len]) |e| set.insert(e.sound);
    return set;
}

pub fn without(self: *const Sounds, set: sfx.Set) Sounds {
    var out: Sounds = .{};
    for (self.entries[0..self.len]) |e| if (!set.contains(e.sound)) {
        out.entries[out.len] = e;
        out.len += 1;
    };
    return out;
}

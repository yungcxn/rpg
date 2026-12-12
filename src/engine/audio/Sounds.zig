//! the sounds a sim fires in one tick, each once with gain, pan and pitch, over a sound enum

const std = @import("std");
const Audio = @import("../Audio.zig");
const Mixer = @import("Mixer.zig");

pub fn Sounds(comptime Sound: type) type {
    return struct {
        const Self = @This();
        pub const Set = std.EnumSet(Sound);

        pub const max = 32;
        pub const empty: Self = .{};

        // FIXME: audio/ambience/Heard.zig keeps its own list of the same (sound, gain, pan, pitch)
        // shots, copied in here entry by entry each tick: one type, Heard fills a Sounds
        const Entry = struct {
            sound: Sound,
            gain: u8 = Mixer.full,
            pan: i8 = 0,
            pitch: i8 = 0,
        };

        entries: [max]Entry = undefined,
        len: u8 = 0,

        // FIXME: the iterator sorts the sounds into enum order and yields only the sound, so
        // hear() finds each again for gain_of, pan_of and pitch_of: sort the entries and yield
        // the Entry, the three lookups go (tests keep contains)
        pub const Iterator = struct {
            order: [max]Sound = undefined,
            n: u8 = 0,
            at: u8 = 0,

            pub fn next(it: *Iterator) ?Sound {
                if (it.at == it.n) return null;
                it.at += 1;
                return it.order[it.at - 1];
            }
        };

        fn find(self: *const Self, s: Sound) ?usize {
            for (self.entries[0..self.len], 0..) |e, i| if (e.sound == s) return i;
            return null;
        }

        fn entry(self: *Self, s: Sound) *Entry {
            if (self.find(s)) |i| return &self.entries[i];
            std.debug.assert(self.len < max);
            self.entries[self.len] = .{ .sound = s };
            self.len += 1;
            return &self.entries[self.len - 1];
        }

        pub fn insert(self: *Self, s: Sound) void {
            _ = self.entry(s);
        }

        pub fn put(self: *Self, s: Sound, gain: u8, pan: i8, pitch: i8) void {
            self.entry(s).* = .{ .sound = s, .gain = gain, .pan = pan, .pitch = pitch };
        }

        // FIXME: set_gain, set_pan and set_pitch have one caller each (Game's speech blip,
        // play_at), both of which could put(): five writers where insert and put do
        pub fn set_gain(self: *Self, s: Sound, gain: u8) void {
            self.entry(s).gain = gain;
        }

        pub fn set_pan(self: *Self, s: Sound, pan: i8) void {
            self.entry(s).pan = pan;
        }

        pub fn set_pitch(self: *Self, s: Sound, pitch: i8) void {
            self.entry(s).pitch = pitch;
        }

        pub fn contains(self: *const Self, s: Sound) bool {
            return self.find(s) != null;
        }

        pub fn count(self: *const Self) usize {
            return self.len;
        }

        pub fn gain_of(self: *const Self, s: Sound) u8 {
            return if (self.find(s)) |i| self.entries[i].gain else Mixer.full;
        }

        pub fn pan_of(self: *const Self, s: Sound) i8 {
            return if (self.find(s)) |i| self.entries[i].pan else 0;
        }

        pub fn pitch_of(self: *const Self, s: Sound) i8 {
            return if (self.find(s)) |i| self.entries[i].pitch else 0;
        }

        pub fn iterator(self: *const Self) Iterator {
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

        pub fn as_set(self: *const Self) Set {
            var set: Set = .empty;
            for (self.entries[0..self.len]) |e| set.insert(e.sound);
            return set;
        }

        pub fn without(self: *const Self, set: Set) Self {
            var out: Self = .{};
            for (self.entries[0..self.len]) |e| if (!set.contains(e.sound)) {
                out.entries[out.len] = e;
                out.len += 1;
            };
            return out;
        }
    };
}

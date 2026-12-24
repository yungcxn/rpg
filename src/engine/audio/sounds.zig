//! the sounds a sim fires (each once: gain, pan, pitch) and holds in one tick, over a sound enum

const std = @import("std");
const Mixer = @import("engine:audio/Mixer.zig");
const Held = @import("engine:audio/Held.zig");

pub fn Of(comptime Sound: type) type {
    return struct {
        const Self = @This();
        pub const Set = std.EnumSet(Sound);

        pub const max = 32;
        pub const empty: Self = .{};

        pub const Entry = struct {
            sound: Sound,
            gain: u8 = Mixer.full,
            pan: i8 = 0,
            pitch: i8 = 0,
        };

        entries: [max]Entry = undefined,
        len: u8 = 0,
        // silent as a tick starts: who holds a sound states it every tick
        held: [Held.max]Held.Want = Held.silent,

        /// the entries in sound enum order, so a tick plays the same whatever order fired them
        const Iterator = struct {
            order: [max]Entry = undefined,
            n: u8 = 0,
            at: u8 = 0,

            pub fn next(it: *Iterator) ?Entry {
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

        pub fn contains(self: *const Self, s: Sound) bool {
            return self.find(s) != null;
        }

        pub fn count(self: *const Self) usize {
            return self.len;
        }

        pub fn of(self: *const Self, s: Sound) ?Entry {
            return if (self.find(s)) |i| self.entries[i] else null;
        }

        pub fn slice(self: *const Self) []const Entry {
            return self.entries[0..self.len];
        }

        pub fn iterator(self: *const Self) Iterator {
            var it: Iterator = undefined;
            it.n = self.len;
            it.at = 0;
            for (self.entries[0..self.len], 0..) |placed, i| {
                const sound = @backingInt(placed.sound);
                var j = i;
                while (j > 0 and @backingInt(it.order[j - 1].sound) > sound) : (j -= 1) {
                    it.order[j] = it.order[j - 1];
                }
                it.order[j] = placed;
            }
            return it;
        }

        pub fn as_set(self: *const Self) Set {
            var set: Set = .empty;
            for (self.entries[0..self.len]) |e| set.insert(e.sound);
            return set;
        }

        pub fn without(self: *const Self, set: Set) Self {
            var out: Self = undefined;
            out.len = 0;
            for (&out.held, self.held) |*kept, want| {
                const silenced = for ([_]u16{ want.head, want.loop }) |clip| {
                    const sound = std.enums.fromInt(Sound, clip) orelse continue;
                    if (set.contains(sound)) break true;
                } else false;
                kept.* = if (silenced) .{} else want;
            }
            for (self.entries[0..self.len]) |e| if (!set.contains(e.sound)) {
                out.entries[out.len] = e;
                out.len += 1;
            };
            return out;
        }
    };
}

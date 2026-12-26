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

        // where one of `gain` goes: over the quietest if the tick is full, nowhere if that is it
        fn room(self: *Self, gain: u8) ?*Entry {
            if (self.len < max) {
                self.len += 1;
                return &self.entries[self.len - 1];
            }
            var quietest = &self.entries[0];
            for (self.entries[1..]) |*one| if (one.gain < quietest.gain) {
                quietest = one;
            };
            return if (quietest.gain < gain) quietest else null;
        }

        pub fn insert(self: *Self, s: Sound) void {
            if (!self.contains(s)) self.put(s, Mixer.full, 0, 0);
        }

        pub fn put(self: *Self, s: Sound, gain: u8, pan: i8, pitch: i8) void {
            const at = if (self.find(s)) |i| &self.entries[i] else self.room(gain) orelse return;
            at.* = .{ .sound = s, .gain = gain, .pan = pan, .pitch = pitch };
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

test "a tick too full of sounds keeps the loudest" {
    const t = std.testing;
    const Many = @Enum(u8, .nonexhaustive, &.{}, &.{});
    const Tick = Of(Many);
    var tick: Tick = .empty;
    for (0..Tick.max) |i| tick.put(@fromBackingInt(@intCast(i)), @intCast(10 + i), 0, 0);
    tick.put(@fromBackingInt(200), 5, 0, 0);
    try t.expect(!tick.contains(@fromBackingInt(200)));
    tick.put(@fromBackingInt(201), 90, 0, 0);
    try t.expect(tick.contains(@fromBackingInt(201)) and !tick.contains(@fromBackingInt(0)));
    try t.expectEqual(Tick.max, tick.count());
}

//! the staff heard: its set's words by level, a blow through many foes once, the turning held

const Voice = @This();

// blows heard so far: they take turns
blows: u8 = 0,
// wheels begun: each starts the held turning anew
wheels: u8 = 0,
// the tick the wheel took a shot, and one of the flung shots was heard in a foe
took: ?u32 = null,
flung: ?u32 = null,
// the foes he threw that have not come down yet
aloft: Mobs.Set = .empty,

const recipe = @import("recipe");
const Mobs = @import("../../../entity/Mobs.zig");
const Knocks = @import("../Knocks.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

/// ticks a swing starts before its blow, so that it is at its loudest just before it
pub const swing_ahead = 5;
/// what shoots out of the staff, and the fire that leaves it, a film's frame before its blow
pub const shot_ahead = 2;
// the wheel's turning makes room for the catch
const catch_ticks = 10;
// the flung shots reach a foe a tick apart: one blow
const flung_apart = 4;
const turning_slot = 0;
const set = "cyborg_staff_";

/// what is met with no word of its own (a leaf under the slam's burst): the faintest there is
const faint = "step";

pub const Hit = enum { hit1, hit2, last_great, rake };

/// each leap a step higher: at the plant, bent, and as its leaf stands up
pub const Row = enum { plant, bend, leaf };

pub fn say(scene: Scene, comptime word: []const u8, level: usize, nth: usize) void {
    arm_sound.play(scene.sounds, set ++ word, level, nth);
}

/// `step` from 1, past the row's end its last
pub fn climb(scene: Scene, comptime row: Row, step: usize, level: usize) void {
    switch (@min(step, 5)) {
        inline 1...5 => |n| {
            const first = row == .plant and n == 1;
            const word = @tagName(row) ++ if (first) "" else .{'0' + @as(u8, n)};
            arm_sound.play_tuned(scene.sounds, set ++ word, level);
        },
        else => unreachable,
    }
}

/// the sound a struck mob is told: the same `blow` plays in full for all it met
pub fn told(self: *const Voice, hit: ?Hit, level: usize) recipe.Id {
    const heard = hit orelse return arm_sound.id(set ++ faint, level, 0);
    return switch (heard) {
        inline else => |one| arm_sound.id(set ++ @tagName(one), level, self.blows),
    };
}

pub fn blow(self: *Voice, scene: Scene, hit: Hit, level: usize) void {
    switch (hit) {
        inline else => |one| say(scene, @tagName(one), level, self.blows),
    }
    self.blows +%= 1;
}

/// the first of the flung shots in a foe is heard, those right behind it are the same blow
pub fn flung_hit(self: *Voice, tick: u32) ?Hit {
    if (self.flung) |last| if (tick - last < flung_apart) return null;
    return .hit2;
}

/// stated every tick the staff turns before him, but where it just took a shot
pub fn turning(self: *const Voice, scene: Scene) void {
    if (self.took) |tick| if (scene.tick - tick < catch_ticks) return;
    scene.sounds.held[turning_slot] = .{
        .loop = @backingInt(arm_sound.id(set ++ "spin_hold", 0, 0)),
        .gain = arm_sound.set_gain,
        .take = self.wheels,
    };
}

/// the foes he threw come down in the grass
pub fn come_down(self: *Voice, scene: Scene, knocks: *const Knocks) void {
    var left = self.aloft.iterator(.{});
    while (left.next()) |i| {
        if (knocks.flying.isSet(i)) continue;
        self.aloft.unset(i);
        if (scene.mobs.alive(i)) say(scene, "land", scene.player.gain, i);
    }
}

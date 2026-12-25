//! his change in and back on the world: what flies, falls and stays where he changed, cues, jolts

const Change = @This();

/// the last change into him and the last one back: each goes on where it was when he walks off
into: Run = .{},
back: Run = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const player_pack = @import("../../../art/player/pack.zig");
const stored = @import("../../../art/base/stored.zig");
const player_look = @import("../../../player/look.zig");
const player_form_wolf = @import("../../../player/form/wolf.zig");
const Scene = @import("../../Scene.zig");
const system_form_wolf = @import("../wolf.zig");
const game_overworld = @import("../../../overworld.zig");
const fight_hit = @import("../../fight/hit.zig");

const Fx = wolf_pack.Of(.morphfx);
const over = std.math.maxInt(u16);

pub const Run = struct {
    /// ticks since it began
    age: u16 = over,
    /// px his feet stood on
    at: [2]i16 = .{ 0, 0 },
    flip: bool = false,
    level: u2 = 1,
    /// the player's level: his coat
    coat: u3 = 1,
    /// what grows there is torn up too
    grass: bool = false,
    /// the ground he tears lies about; not on wood, and water closes over it
    earth: bool = true,
    water: bool = false,
    /// he went on before its end
    left: bool = false,

    /// null: it is over, or his level has none of it
    pub fn frame(self: *const Run, strip: Fx.Move) ?*const wolf_pack.Frame {
        if (self.age >= Fx.ticks(strip, self.level, .right)) return null;
        const all = Fx.strip(strip, self.level, .right);
        return &wolf_pack.frames[all.first + wolf_pack.frame_at(all, self.age)];
    }

    pub fn live(self: *const Run) bool {
        return self.age < longest;
    }
};

// ticks after which nothing of any change is left
const longest = blk: {
    @setEvalBranchQuota(100_000);
    var most: u16 = 0;
    for (std.enums.values(Fx.Move)) |strip| for (1..wolf_pack.levels + 1) |level| {
        most = @max(most, Fx.ticks(strip, level, .right));
    };
    for (throws) |throw| if (throw) |one| {
        most = @max(most, one.tick + 2 * (one.lands + Throw.rests));
    };
    break :blk most;
};

/// the man's empty skin thrown off, as in the clip (body.py fling): a picture is two ticks
pub const Throw = struct {
    tick: u16,
    /// px from his feet, y down, and off the ground
    x: f32,
    up: f32,
    along: f32,
    rise: f32,
    /// pictures it flies
    lands: u16,

    const rests = 22;
    const fades = 14;
    const weight = 0.13;
    const away = -0.2;
    const turn = 0.14;

    pub const Shown = struct { x: f32, y: f32, up: f32, quarter: u2, lies: bool };

    pub fn at(self: *const Throw, age: u16) ?Shown {
        if (age < self.tick) return null;
        const passed = @as(f32, @floatFromInt(age - self.tick)) / 2 + 1;
        const flight: f32 = @floatFromInt(self.lands);
        const lies = passed >= flight;
        const lain: u16 = (age - self.tick) / 2 + 1 -| self.lands;
        // it blinks out
        if (lain > rests or (lain > rests - fades and lain % 4 < 2)) return null;
        const flown = @min(passed, flight);
        return .{
            .x = self.x + self.along * flown,
            .y = away * flown,
            .up = if (lies) 0 else self.height(flown),
            .quarter = @truncate(@as(u32, @intFromFloat(flown * turn))),
            .lies = lies,
        };
    }

    fn height(self: *const Throw, flown: f32) f32 {
        return @max(0, self.up + self.rise * flown - weight * flown * (flown - 1) / 2);
    }

    // the picture it comes down in
    fn thrown(tick: u16, x: f32, up: f32, along: f32, rise: f32) Throw {
        var out: Throw = .{
            .tick = tick,
            .x = x,
            .up = up,
            .along = along,
            .rise = rise,
            .lands = 1,
        };
        while (out.height(@floatFromInt(out.lands)) > 0) out.lands += 1;
        return out;
    }
};

/// by his level: 1 leaves it to go to dust, 2 kicks it off behind him, 3 throws it out of his
/// teeth over his back
pub const throws = [wolf_pack.levels]?Throw{
    null,
    .thrown(164, -4, 3, -2.6, 1.6),
    .thrown(190, 1, 27.9, -3.6, 2),
};

const Word = enum {
    bends,
    cramps1,
    cramps2,
    cramps3,
    tears1,
    tears2,
    bursts,
    lands,
    roars,
    sheds,
    lies,
    opens,
    leaves,

    // null: no change of that level says it
    fn id(comptime word: Word, level: usize) ?recipe.Id {
        const by_level = comptime blk: {
            var out: [wolf_pack.levels]?recipe.Id = undefined;
            for (&out, 1..) |*sound, nth| {
                const name = std.fmt.comptimePrint("wolf_change_{t}_{d}", .{ word, nth });
                sound.* = if (@hasField(recipe.Id, name)) @field(recipe.Id, name) else null;
            }
            break :blk out;
        };
        return by_level[level - 1];
    }
};

const Cue = struct { tick: u16, word: Word, jolt: u8 = 0 };

// on the clip's ticks (scratch/wolf/sound/cues/change.txt), the jolts its own, a frame two ticks:
// three blows from inside, each harder, the back tears, the forepaws come down
pub const in_cues = [wolf_pack.levels][]const Cue{
    &.{
        .{ .tick = 0, .word = .bends },
        .{ .tick = 20, .word = .cramps1, .jolt = 2 },
        .{ .tick = 36, .word = .cramps2, .jolt = 2 },
        .{ .tick = 54, .word = .cramps3, .jolt = 4 },
        .{ .tick = 66, .word = .bursts, .jolt = 6 },
        .{ .tick = 92, .word = .lands, .jolt = 4 },
        .{ .tick = 124, .word = .roars },
    },
    &.{
        .{ .tick = 0, .word = .bends },
        .{ .tick = 20, .word = .cramps1, .jolt = 2 },
        .{ .tick = 36, .word = .cramps2, .jolt = 2 },
        .{ .tick = 54, .word = .cramps3, .jolt = 4 },
        .{ .tick = 66, .word = .tears1, .jolt = 6 },
        .{ .tick = 88, .word = .bursts, .jolt = 8 },
        .{ .tick = 114, .word = .lands, .jolt = 6 },
        .{ .tick = 146, .word = .roars },
    },
    &.{
        .{ .tick = 0, .word = .bends },
        .{ .tick = 20, .word = .cramps1, .jolt = 2 },
        .{ .tick = 36, .word = .cramps2, .jolt = 2 },
        .{ .tick = 54, .word = .cramps3, .jolt = 4 },
        .{ .tick = 70, .word = .tears1, .jolt = 6 },
        .{ .tick = 82, .word = .tears2, .jolt = 6 },
        .{ .tick = 90, .word = .bursts, .jolt = 10 },
        .{ .tick = 116, .word = .lands, .jolt = 8 },
        .{ .tick = 148, .word = .roars },
        .{ .tick = 190, .word = .sheds, .jolt = 6 },
    },
};
pub const out_cues = [_]Cue{
    .{ .tick = 8, .word = .lies },
    .{ .tick = 30, .word = .opens },
    .{ .tick = 62, .word = .leaves },
};

// px before him the forepaws come down
const paws_ahead = 17;
const splash = 9;

/// the tick of the way back he stands on his spot again and breathes out
const stands_at = 84;

pub fn reset(self: *Change) void {
    self.* = .{};
}

/// after the player's update, every tick
pub fn step(self: *Change, scene: Scene) void {
    const player = scene.player;
    const his = system_form_wolf.own_change(player);
    const into = player.morph_to == .wolf;
    const running = if (into) &self.into else &self.back;
    for ([_]*Run{ &self.into, &self.back }) |run| {
        if (!(his and run == running)) run.age +|= 1;
    }
    if (!his) {
        self.back.left = self.back.left or self.back.age < stands_at;
        return;
    }
    const now: u16 = @intCast(player.mode_ticks -| 1);
    if (now == 0) running.* = begun(scene);
    running.age = now;
    if (now == 0 and !into and scene.vitals.form_time == 0) {
        // his time ran out: it is torn off him
        if (scene.kit().torn) |torn| scene.put(torn, Mixer.full, 0, 0);
    }
    for (if (into) in_cues[running.level - 1] else &out_cues) |cue| {
        if (cue.tick == now) say(scene, running, cue);
    }
}

fn begun(scene: Scene) Run {
    const player = scene.player;
    const stands = stored.stand(player_look.sprite(player));
    const at = [2]i16{ @intFromFloat(stands[0]), @intFromFloat(stands[1]) };
    const spot = fixed.px(player.feet_middle());
    const surface = game_overworld.grids.surface[game_overworld.tile_index(spot)];
    const water = scene.wetness.is_water(spot);
    return .{
        .at = at,
        .flip = player_form_wolf.mirrored(player),
        .level = player_form_wolf.body_level(player),
        .coat = std.math.clamp(player.level, 1, player_pack.levels),
        .grass = surface == .grass and !water,
        .earth = surface != .wood and !water,
        .water = water,
    };
}

fn say(scene: Scene, run: *const Run, cue: Cue) void {
    const sound = switch (cue.word) {
        inline else => |word| word.id(run.level),
    };
    scene.put(sound.?, Mixer.full, 0, 0);
    scene.juice.shake = @max(scene.juice.shake, cue.jolt);
    // the whole of him at once: a frame of ink and snow, once he is a legend
    if (cue.word == .bursts and run.level == wolf_pack.levels) {
        scene.juice.impact = @max(scene.juice.impact, fight_hit.impact_ticks);
    }
    // in water no earth flies: it splashes under his paws
    if (cue.word == .lands and run.water) {
        const ahead: i32 = if (run.flip) -paws_ahead else paws_ahead;
        const paws = scene.player.feet_middle() + fixed.from_px(@Vector(2, i32){ ahead, 0 });
        const drops = splash + splash * @as(usize, run.level);
        scene.parts.burst(.drop, paws, 1, drops, 1.5, 2.2);
    }
}

// each cue sits inside its change and has a sound at its level
comptime {
    @setEvalBranchQuota(1_000_000);
    for (in_cues, 1..) |cues, level| for (cues) |cue| {
        const said = switch (cue.word) {
            inline else => |word| word.id(level),
        };
        if (said == null) @compileError(@tagName(cue.word) ++ ": no such sound");
        const ticks = wolf_pack.Of(.morph).ticks(.in, level, .right);
        if (cue.tick >= ticks) @compileError(@tagName(cue.word) ++ ": past the change");
    };
    for (out_cues) |cue| {
        const ticks = wolf_pack.Of(.morph).ticks(.back, 1, .right);
        if (cue.tick >= ticks) @compileError(@tagName(cue.word) ++ ": past the change");
    }
}

test {
    _ = @import("test_change.zig");
    _ = @import("test_levels.zig");
}

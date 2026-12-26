//! his change in and back on the world: where he stood, what still flies there, cues, jolts

/// the last change into him and the last one back: each goes on where it was when he walks off
into: Run = .{},
back: Run = .{},

const Change = @This();

const std = @import("std");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cyborg_change_called = @import("../../../art/form/cyborg/change/called.zig");
const player_form_cyborg_change = @import("../../../player/form/cyborg/change.zig");
const Scene = @import("../../Scene.zig");
const system_form_cyborg = @import("../cyborg.zig");
const FormStood = @import("../Stood.zig");

const frame_ticks = player_form_cyborg_change.frame_ticks;

pub const Run = struct {
    /// ticks since it began
    age: u16 = std.math.maxInt(u16),
    stood: FormStood = .{},
    dir: SheetStrip.Dir = .down,

    /// the frame of the picked strip
    pub fn frame(run: *const Run) usize {
        return run.age / frame_ticks;
    }
};

/// a cue on the strip's frames, from the start of its own way
const Cue = struct { frame: u16, sound: recipe.Id, jolt: u8 = 0, splash: u8 = 0 };

pub const into_cues = [_]Cue{
    .{ .frame = 1, .sound = .cyborg_change_far },
    .{
        .frame = cyborg_change_called.Into.lands,
        .sound = .cyborg_change_land_great,
        .jolt = 8,
        .splash = 36,
    },
    .{ .frame = cyborg_change_called.Into.bites[0], .sound = .cyborg_change_bite1, .jolt = 2 },
    .{ .frame = cyborg_change_called.Into.bites[1], .sound = .cyborg_change_bite2, .jolt = 3 },
    .{ .frame = cyborg_change_called.Into.lifts, .sound = .cyborg_change_lift },
    .{ .frame = cyborg_change_called.Into.swings, .sound = .cyborg_change_swing },
    .{ .frame = cyborg_change_called.Into.boots, .sound = .cyborg_change_lens },
};
pub const back_cues = [_]Cue{
    .{ .frame = 0, .sound = .cyborg_change_lensoff },
    .{ .frame = cyborg_change_called.Back.lets_go[0], .sound = .cyborg_change_unlock1 },
    .{ .frame = cyborg_change_called.Back.lets_go[1], .sound = .cyborg_change_unlock2 },
    .{
        .frame = cyborg_change_called.Back.leaves,
        .sound = .cyborg_change_jet,
        .jolt = 4,
        .splash = 18,
    },
    .{ .frame = 15, .sound = .cyborg_change_gone },
    .{ .frame = 19, .sound = .cyborg_change_ash },
};

/// a sound held between two frames: louder and bent on the way, shares of the set's gain and
/// semitones, as on its page
const Hold = struct { from: u16, to: u16, sound: recipe.Id, share: [2]f32, bend: [2]f32 };

pub const falls: Hold = .{
    .from = 3,
    .to = cyborg_change_called.Into.lands,
    .sound = .cyborg_change_falls_hold,
    .share = .{ 0.15, 1.7 },
    .bend = .{ -5, 3 },
};
pub const flies: Hold = .{
    .from = cyborg_change_called.Back.leaves,
    .to = 15,
    .sound = .cyborg_change_jet_hold,
    .share = .{ 1.5, 0.3 },
    .bend = .{ 1, -3 },
};

// its great blow beside the arms' great ones (zig build listen), the shares within as picked
const set_gain = Mixer.gain_of(0.5);

// his load's voice: no arm sounds while he changes
const voice = 0;

pub fn reset(self: *Change) void {
    self.* = .{};
}

/// after the player's update, every tick
pub fn step(self: *Change, scene: Scene) void {
    const player = scene.player;
    const his = system_form_cyborg.own_change(player);
    const back = player_form_cyborg_change.is_back(player);
    const running = if (back) &self.back else &self.into;
    for ([_]*Run{ &self.into, &self.back }) |run| {
        if (!(his and run == running)) run.age +|= 1;
    }
    if (!his) return;
    const now: u16 = @intCast(player.mode_ticks -| 1);
    if (now == 0) running.* = .{ .stood = .here(scene), .dir = player.dir };
    running.age = now;
    for (if (back) &back_cues else @as([]const Cue, &into_cues)) |cue| {
        if (cue.frame * frame_ticks == now) say(scene, running, cue);
    }
    hold(scene, if (back) flies else falls, now);
}

fn say(scene: Scene, run: *const Run, cue: Cue) void {
    scene.put(cue.sound, set_gain, 0, 0);
    scene.juice.shake = @max(scene.juice.shake, cue.jolt);
    // in water no earth flies
    if (!run.stood.water or cue.splash == 0) return;
    scene.parts.burst(.drop, scene.player.feet_middle(), 1, cue.splash, 1.5, 2.2);
}

fn hold(scene: Scene, how: Hold, now: u16) void {
    const from = how.from * frame_ticks;
    const to = how.to * frame_ticks;
    if (now < from or now >= to) return;
    const run = @as(f32, @floatFromInt(now - from)) / @as(f32, @floatFromInt(to - from));
    const share = std.math.lerp(how.share[0], how.share[1], run);
    const whole = share * @as(f32, @floatFromInt(set_gain));
    scene.sounds.held[voice] = .{
        .loop = @backingInt(how.sound),
        .gain = @intFromFloat(@min(whole, Mixer.full)),
        .pitch = Mixer.pitch_of(std.math.lerp(how.bend[0], how.bend[1], run)),
    };
}

comptime {
    for (into_cues) |cue| std.debug.assert(cue.frame < cyborg_change_called.into_frames);
    for (back_cues) |cue| std.debug.assert(cue.frame < cyborg_change_called.back_frames);
}

test {
    _ = @import("test_change.zig");
}

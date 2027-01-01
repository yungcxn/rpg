//! his change in and back on the world: where the man stood, cues, jolts, the turf torn there

/// the last change into him and the last one back: each goes on where it was when he walks off
into: Run = .{},
back: Run = .{},

const Change = @This();

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const reached = @import("../../../art/form/alien/change/reached.zig");
const player_form_alien = @import("../../../player/form/alien.zig");
const player_form_alien_change = @import("../../../player/form/alien/change.zig");
const Scene = @import("../../Scene.zig");
const system_form_alien = @import("../alien.zig");
const system_fx_particle = @import("../../fx/particle.zig");
const arm_sound = @import("../../weapon/arm_sound.zig");
const FormStood = @import("../Stood.zig");

const frame_ticks = player_form_alien_change.frame_ticks;

pub const Run = struct {
    /// ticks since it began
    age: u16 = std.math.maxInt(u16),
    stood: FormStood = .{},
    dir: SheetStrip.Dir = .down,
    level: u2 = 1,

    /// the frame of the picked strip
    pub fn frame(run: *const Run) usize {
        return run.age / frame_ticks;
    }
};

const Word = enum {
    seam,
    part,
    limbs,
    grip,
    strain,
    fetch_great,
    shut,
    spin,
    step,
    land,
    gulp,
    spit,
    drop,
};

/// what flies up there: turf the way he is dragged, all round him, all round and dust
const Torn = enum { none, dragged, round, thud };

/// a cue on the strip's frames, from the start of its own way; a jolt is one more a level
pub const Cue = struct { frame: u16, word: ?Word = null, jolt: u8 = 0, torn: Torn = .none };

pub const into_cues = [_]Cue{
    .{ .frame = reached.Into.falls, .word = .seam },
    .{ .frame = reached.Into.opens, .word = .part },
    .{ .frame = reached.Into.reaches, .word = .limbs },
    // the hands close as they are out the farthest
    .{ .frame = reached.Into.takes - 1, .word = .grip },
    .{ .frame = reached.Into.takes, .word = .strain, .jolt = 2 },
    .{ .frame = reached.Into.fetched, .word = .fetch_great, .torn = .dragged },
    .{ .frame = reached.Into.alone, .word = .shut },
    .{ .frame = reached.Into.alone + 1, .word = .spin },
    .{ .frame = reached.Into.again, .word = .part },
    .{ .frame = reached.Into.steps - 1, .word = .step },
    .{ .frame = reached.Into.steps, .jolt = 2, .torn = .round },
    .{ .frame = reached.Into.shuts, .word = .land, .jolt = 3, .torn = .thud },
    .{ .frame = reached.Into.shuts + 1, .word = .shut },
};
pub const back_cues = [_]Cue{
    .{ .frame = reached.Back.opens, .word = .seam },
    .{ .frame = reached.Back.opens + 2, .word = .part },
    .{ .frame = reached.Back.drawn, .word = .gulp },
    .{ .frame = reached.Back.gone, .word = .shut },
    .{ .frame = reached.Back.set_down, .word = .spit },
    .{ .frame = reached.Back.kneels, .word = .drop, .jolt = 3, .torn = .thud },
};

/// beside Red Arms' own (weapon/RedArms/Pipes.zig); the shares within are as picked
const set_gain = Mixer.gain_of(0.55);

pub fn reset(self: *Change) void {
    self.* = .{};
}

/// after the player's update, every tick
pub fn step(self: *Change, scene: Scene) void {
    const player = scene.player;
    const his = system_form_alien.own_change(player);
    const back = player_form_alien_change.is_back(player);
    const running = if (back) &self.back else &self.into;
    for ([_]*Run{ &self.into, &self.back }) |run| {
        if (!(his and run == running)) run.age +|= 1;
    }
    if (!his) return;
    const now: u16 = @intCast(player.mode_ticks -| 1);
    if (now == 0) running.* = .{
        .stood = .here(scene),
        .dir = player.dir,
        .level = player_form_alien.level(player),
    };
    running.age = now;
    for (if (back) &back_cues else @as([]const Cue, &into_cues)) |cue| {
        if (cue.frame * frame_ticks == now) play(scene, running, cue);
    }
    if (!back) sheds(scene, running);
}

fn play(scene: Scene, run: *const Run, cue: Cue) void {
    if (cue.word) |word| scene.put(sound_of(word, run.level), set_gain, 0, 0);
    if (cue.jolt > 0) scene.juice.shake = @max(scene.juice.shake, cue.jolt + run.level - 1);
    const feet = scene.player.feet_middle();
    const from_seam: f32 = if (run.dir == .left) std.math.pi else 0;
    const turf = 12 + 3 * @as(usize, run.level);
    switch (cue.torn) {
        .none => {},
        .dragged => system_fx_particle.kick_up_ground(
            scene.parts,
            scene.wetness,
            feet,
            from_seam,
            1,
            turf,
        ),
        .round, .thud => system_fx_particle.kick_up_ground(
            scene.parts,
            scene.wetness,
            feet,
            0,
            std.math.pi,
            turf,
        ),
    }
    if (cue.torn != .thud) return;
    if (run.stood.earth) for ([_]f32{ 0, std.math.pi }) |way| {
        const heel = feet + fixed.from_floats(.{ 7 * @cos(way), 0 });
        scene.parts.spray(.dust, heel, 0.5, 4 + @as(usize, run.level), way, 0.5, 1, 0.35);
    };
    if (run.stood.earth) scene.parts.burst(.clod, feet, 1, 5, 1.1, 1.3);
}

// px nearer than he stands: seen before the seam on every side
const in_front = 6;

// light goes up along the seam as it opens
fn sheds(scene: Scene, run: *const Run) void {
    const at = run.frame();
    if (run.age % frame_ticks != 0 or at < reached.Into.opens or at >= reached.Into.reaches) return;
    const side = reached.side_of(player_form_alien_change.facing(run.dir));
    const across: f32 = @floatCast(if (run.dir == .left) -side[0] else side[0]);
    const spot = [2]f32{
        @as(f32, @floatFromInt(run.stood.at[0])) + across,
        @as(f32, @floatFromInt(run.stood.at[1])) + in_front,
    };
    const over: f32 = @floatFromInt(14 + 6 * (at - reached.Into.opens));
    const up = over + in_front - @as(f32, @floatCast(side[1]));
    scene.parts.burst(.light_mote, fixed.from_floats(spot), up, 1, 0.3, 0.5);
}

pub fn sound_of(word: Word, level: u2) recipe.Id {
    return switch (word) {
        inline else => |own| arm_sound.id("alien_change_" ++ @tagName(own), level - 1, 0),
    };
}

comptime {
    for (into_cues) |cue| std.debug.assert(cue.frame < reached.into_frames);
    for (back_cues) |cue| std.debug.assert(cue.frame < reached.back_frames);
}

test {
    _ = @import("test_change.zig");
}

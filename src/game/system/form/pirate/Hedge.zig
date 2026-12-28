//! the hedge of dead arms on the isle: it throws a man back, and parts for the pirate

arms: DeadArms = .{},
phase: Phase = .rests,
/// ticks in it
age: u16 = 0,
/// frames of the picked strip since the game began: their fingers never rest
clock: u32 = 0,
/// where he was as they took him, subpixels, and his soles, px off the hedge's foot
taken: @Vector(2, i32) = .{ 0, 0 },
stood: [2]f64 = .{ 0, 0 },
/// somebody has been in the gap since they parted
entered: bool = false,
/// the one of his crew who climbs out and hails him
hail: Hail = .{},

const Hedge = @This();

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const trig = @import("engine:trig.zig");
const isle = @import("../../../overworld/things/isle.zig");
const Arm = @import("../../../art/form/pirate/hedge/Arm.zig");
const DeadArms = @import("../../../art/form/pirate/hedge/DeadArms.zig");
const player_form_pirate_under = @import("../../../player/form/pirate/under.zig");
const mob_voice = @import("../../fight/mob/voice.zig");
const system_fx_particle = @import("../../fx/particle.zig");
const Scene = @import("../../Scene.zig");
const FormStood = @import("../Stood.zig");
const Under = @import("Under.zig");
const Hail = @import("Hedge/Hail.zig");

const frame_ticks = player_form_pirate_under.frame_ticks;

pub const Phase = enum {
    /// they bar the way
    rests,
    /// somebody is near: every hand is up
    wakes,
    /// a man touched it: they go for him, have him, fling him, he lies on his knees
    lunges,
    holds,
    throws,
    lies,
    /// the pirate touched it: two feel his boots, all bow, they lie down
    feels,
    bows,
    parts,
    open,
    closes,

    /// frames of the picked strip until the next begins by itself
    fn frames(phase: Phase) ?u16 {
        return switch (phase) {
            .rests, .wakes, .open => null,
            .lunges => 2,
            .holds => 5,
            .throws => 9,
            .lies => kneel_frames + 2,
            .feels => reach_frames + DeadArms.feel_frames,
            .bows => 16,
            .parts => part_frames * DeadArms.goes,
            .closes => 24,
        };
    }
};

// frames
const wake_frames = 4;
const kneel_frames = 6;
const reach_frames = 3;
const part_frames = 2;
const mate_climbs = 7;
const mate_stays = 10;

/// px: the middle of the hedge, its nearest arms stand there
pub const foot: [2]i32 = .{ isle.way.middle[0], isle.way.box[1] + isle.way.box[3] };

// px between his feet and the hedge: it wakes, he touches it, they still reach him
const wake_px = 12;
const touch_px = 3;
const reach_px = 8;
// the pirate walked off, it need not stay open
const gone_px = 40;
// farther off nothing of it is seen or heard
const asleep_px = 420;
/// px he is thrown
pub const throw_px = 20;

const Cue = struct { phase: Phase, frame: u16 = 0, sound: recipe.Id };
pub const cues = [_]Cue{
    .{ .phase = .wakes, .sound = .hedge_wakes },
    .{ .phase = .lunges, .sound = .hedge_lunges },
    .{ .phase = .holds, .sound = .hedge_snatch_great },
    .{ .phase = .holds, .frame = 2, .sound = .hedge_holds },
    .{ .phase = .throws, .sound = .hedge_throws },
    .{ .phase = .lies, .sound = .hedge_lands },
    .{ .phase = .lies, .frame = 4, .sound = .hedge_shuts },
    .{ .phase = .feels, .frame = 2, .sound = .hedge_feels1 },
    .{ .phase = .feels, .frame = 7, .sound = .hedge_feels2 },
    .{ .phase = .bows, .frame = 1, .sound = .hedge_stiff },
    .{ .phase = .parts, .sound = .hedge_folds },
    .{ .phase = .open, .sound = .hedge_lies },
    .{ .phase = .closes, .sound = .hedge_closes },
    .{ .phase = .closes, .frame = 15, .sound = .hedge_pulls },
};

/// he, as the hedge has him before it
const Him = struct {
    /// px off its foot, his soles
    at: [2]f64,
    /// px of ground between them, asleep_px: not before the way
    gap: i32,
    inside: bool,
    south: bool,
    /// a man, or any beast that is not its captain's
    is_pirate: bool,
    changing: bool,
    looks: bool,

    fn of(scene: Scene) Him {
        const player = scene.player;
        const feet = player.feet();
        const box = isle.way.box;
        const over = feet[0] < box[0] + box[2] and feet[0] + feet[2] > box[0];
        const south = 2 * feet[1] + feet[3] > 2 * box[1] + box[3];
        const between = if (south) feet[1] - box[1] - box[3] else box[1] - feet[1] - feet[3];
        const at = FormStood.here(scene).at;
        return .{
            .at = .{
                @floatFromInt(at[0] - foot[0]),
                @floatFromInt(at[1] - foot[1]),
            },
            .gap = if (over) between else asleep_px,
            .inside = over and between < 0,
            .south = south,
            .is_pirate = player.form == .pirate,
            .changing = player.mode == .morph,
            .looks = if (south) player.dir == .up else player.dir == .down,
        };
    }

    // whom it stirs for: a man from below, the pirate as he comes to it, not as he leaves
    fn stirs(him: Him) bool {
        if (him.gap > wake_px or him.changing) return false;
        return if (him.is_pirate) him.looks else him.south;
    }

    fn is_welcome(him: Him) bool {
        return him.is_pirate and !him.changing and him.gap <= wake_px;
    }
};

/// shut, as at the start
pub fn reset(hedge: *Hedge, scene: Scene) void {
    hedge.phase = .rests;
    hedge.age = 0;
    hedge.hail = .{};
    isle.way.close(scene.solid, true);
}

/// after the player and the mobs, every tick
pub fn step(hedge: *Hedge, scene: Scene) void {
    const off = fixed.px(scene.player.feet_middle()) - @as(@Vector(2, i32), foot);
    if (hedge.phase == .rests and @reduce(.Max, @abs(off)) > asleep_px) return;
    const him: Him = .of(scene);
    // a card's way back put him there: it can not shut on him
    if (him.inside and hedge.is_shut()) hedge.enter(scene, .open);

    if (hedge.age % frame_ticks == 0) {
        if (hedge.next(scene, him)) |phase| hedge.enter(scene, phase);
        const frame = hedge.age / frame_ticks;
        hedge.act(scene, him, frame);
        for (cues) |cue| if (cue.phase == hedge.phase and cue.frame == frame) {
            say(scene, cue.sound);
        };
        hedge.arms.step();
        hedge.hail.step(scene);
        hedge.clock = (hedge.clock + 1) % Arm.round;
    }
    if (hedge.phase == .rests) murmur(scene);
    hedge.carry(scene);
    hedge.age +|= 1;
    // at rest it counts frames, no more
    if (hedge.phase == .rests and hedge.age >= 2 * frame_ticks) hedge.age = frame_ticks;
}

fn is_shut(hedge: *const Hedge) bool {
    return switch (hedge.phase) {
        .open => false,
        .rests, .wakes, .lunges, .holds, .throws, .lies => true,
        .feels, .bows, .parts, .closes => true,
    };
}

fn enter(hedge: *Hedge, scene: Scene, phase: Phase) void {
    isle.way.close(scene.solid, phase != .open);
    if (phase == .open) hedge.entered = false;
    const greeted = hedge.phase == .feels or hedge.phase == .bows;
    if (greeted and phase == .rests) say(scene, .hedge_shuts);
    hedge.phase = phase;
    hedge.age = 0;
}

// null: it goes on as it is
fn next(hedge: *Hedge, scene: Scene, him: Him) ?Phase {
    const frame = hedge.age / frame_ticks;
    const over = if (hedge.phase.frames()) |frames| frame >= frames else false;
    return switch (hedge.phase) {
        .rests => if (him.stirs()) .wakes else null,
        .wakes => {
            if (him.gap > wake_px or (!him.is_pirate and !him.south)) return .rests;
            if (frame < wake_frames or him.gap > touch_px or him.changing) return null;
            return if (him.is_pirate) .feels else .lunges;
        },
        // he leapt back in time: they shut on air
        .lunges => if (over) (if (caught(scene, him)) .holds else .rests) else null,
        .holds => if (over) .throws else null,
        .throws => if (over) .lies else null,
        .lies => if (over) .rests else null,
        .feels, .bows => {
            if (!him.is_welcome()) return .rests;
            if (!over) return null;
            return if (hedge.phase == .feels) .bows else .parts;
        },
        .parts => {
            if (!him.is_welcome()) return .closes;
            return if (over) .open else null;
        },
        .open => {
            if (him.inside) hedge.entered = true;
            if (him.inside or crowded(scene)) return null;
            const stays = him.is_pirate and him.gap <= gone_px and !hedge.entered;
            return if (stays) null else .closes;
        },
        .closes => if (over) .rests else null,
    };
}

fn caught(scene: Scene, him: Him) bool {
    const free = scene.grip.* == null and scene.player.grip == null and !him.changing;
    return free and him.south and him.gap <= reach_px and !him.is_pirate;
}

// it never shuts on a mob
fn crowded(scene: Scene) bool {
    const half = layout.tile_px / 2;
    const box = isle.way.box;
    for (0..scene.mobs.n) |i| if (scene.mobs.alive(i)) {
        const at = fixed.px(scene.mobs.feet(i));
        const x = at[0] - box[0];
        const y = at[1] - box[1];
        if (x > -half and x < box[2] + half and y > -half and y < box[3] + half) return true;
    };
    return false;
}

fn act(hedge: *Hedge, scene: Scene, him: Him, frame: u16) void {
    const arms = &hedge.arms;
    const begins = frame == 0;
    switch (hedge.phase) {
        .rests => if (begins) {
            arms.bar();
            hedge.hail.leave(0);
        },
        .wakes => if (begins) arms.stir(),
        .lunges => if (begins) arms.lunge(him.at),
        .holds => {
            if (begins) hedge.take(scene, him);
            const shaken = held_at(frame);
            const feet = [2]f64{ hedge.stood[0] + shaken[0], hedge.stood[1] - shaken[1] };
            if (begins) arms.snatch();
            arms.shake(feet);
        },
        .throws => if (begins) arms.fling(),
        .lies => if (begins) {
            arms.bar();
            land(scene);
        },
        .feels => {
            if (begins) arms.reach(him.at);
            if (frame >= reach_frames) arms.feel(him.at, frame - reach_frames);
        },
        .bows => switch (frame) {
            0 => arms.bow(),
            3 => arms.let_go(),
            5 => arms.be_still(),
            mate_climbs => hedge.hail.climb(),
            else => {},
        },
        .parts => if (frame % part_frames == 0) arms.part(frame / part_frames),
        .open => if (begins) for (0..DeadArms.goes) |go| arms.part(go),
        .closes => {
            if (begins) hedge.hail.leave(mate_stays);
            closing(arms, frame);
        },
    }
}

fn closing(arms: *DeadArms, frame: u16) void {
    switch (frame) {
        0, 3, 6 => arms.close(frame / 3),
        9 => arms.salute_late(),
        13 => arms.catch_late(0.1),
        16 => arms.catch_late(1),
        18 => arms.pull_down(0.3),
        20 => arms.pull_down(0.8),
        22 => arms.pull_down(1),
        else => {},
    }
}

// px to the side and up, a frame each
fn held_at(frame: u16) [2]f64 {
    const side: f64 = if (frame % 2 == 0) 1.4 else -1.4;
    return .{ side, @min(5, @as(f64, @floatFromInt(frame)) * 1.6) };
}

fn take(hedge: *Hedge, scene: Scene, him: Him) void {
    const player = scene.player;
    hedge.taken = player.pos;
    hedge.stood = him.at;
    player.set_mode(.idle);
    player.dir = .up;
    player.knock = .{ 0, 0 };
    player.ledge_hop = null;
}

// he is theirs from the grab until he is off his knees
fn carry(hedge: *const Hedge, scene: Scene) void {
    const player = scene.player;
    const frame = hedge.age / frame_ticks;
    switch (hedge.phase) {
        .holds => {
            const at = held_at(frame);
            const aside = fixed.from_floats(.{ @floatCast(at[0]), 0 });
            player.move_to(hedge.taken + aside, scene.solid);
            player.grip = .{ .high = up(at[1]), .flash = false, .kept = true };
        },
        .throws => {
            const whole: f64 = @floatFromInt(hedge.phase.frames().? * frame_ticks);
            const share = @as(f64, @floatFromInt(hedge.age + 1)) / whole;
            const down: @Vector(2, f32) = .{ 0, @floatCast(throw_px * share) };
            player.move_to(hedge.taken + fixed.from_floats(down), scene.solid);
            const high = 5 + 12 * trig.sin(share * std.math.pi * 0.9) - 5 * share;
            player.grip = .{ .high = up(@max(0, high)), .flash = false, .kept = true };
        },
        .lies => player.grip = .{
            .flash = false,
            .kneels = frame < kneel_frames,
            .kept = true,
        },
        .rests => if (hedge.age == 0) let_go(scene),
        .wakes, .lunges, .feels, .bows, .parts, .open, .closes => {},
    }
}

fn up(px: f64) i32 {
    return fixed.from_floats(.{ 0, @floatCast(px) })[1];
}

fn let_go(scene: Scene) void {
    const held = scene.player.grip orelse return;
    if (held.kept) scene.player.grip = null;
}

fn land(scene: Scene) void {
    const at = scene.player.feet_middle();
    scene.juice.shake = @max(scene.juice.shake, 3);
    system_fx_particle.kick_up_ground(scene.parts, scene.wetness, at, 0, std.math.pi, 6);
    scene.parts.burst(.clod, at, 1, 5, 1.0, 1.4);
}

fn murmur(scene: Scene) void {
    const at = fixed.from_px(foot);
    mob_voice.hold_at(scene, 0, at, .{
        .head = .hedge_idle_hold,
        .loop = .hedge_idle_hold,
        .share = Under.set_gain,
    });
}

/// through once where the hedge stands
pub fn say(scene: Scene, sound: recipe.Id) void {
    scene.play_pitched(sound, foot[0] * fixed.one, Under.set_gain, 0);
}

test {
    _ = @import("test_hedge.zig");
}

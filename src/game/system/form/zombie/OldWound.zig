//! the zombie's change on the world: what flies off and lies where he changed, sounds, jolts

/// the last change into him and the last one back: each goes on where it was when he walks off
into: Run = .{},
back: Run = .{},

const OldWound = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const recipe = @import("recipe");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const player_form_zombie_old_wound = @import("../../../player/form/zombie/old_wound.zig");
const Scene = @import("../../Scene.zig");
const FormStood = @import("../Stood.zig");
const arm_sound = @import("../../weapon/arm_sound.zig");
const system_fx_particle = @import("../../fx/particle.zig");

pub const Fx = zombie_pack.Tables.Of(.changefx);
const Way = player_form_zombie_old_wound.Way;
const frame_ticks = player_form_zombie_old_wound.frame_ticks;

pub const Run = struct {
    /// ticks since it began
    age: u16 = over,
    stood: FormStood = .{},
    facing: @import("form_pack").Facing = .down,
    flip: bool = false,
    /// the sword's level
    level: u2 = 1,

    const over = std.math.maxInt(u16);

    /// what of it is in the air and on the ground now; null: nothing any more
    pub fn frame(run: *const Run, way: Way) ?*const zombie_pack.Tables.Frame {
        const move: Fx.Move = switch (way) {
            inline else => |own| @field(Fx.Move, @tagName(own)),
        };
        if (run.age >= Fx.ticks(move, run.level, run.facing)) return null;
        const strip = Fx.strip(move, run.level, run.facing);
        const at = zombie_pack.Tables.frame_at(strip, run.age);
        return &zombie_pack.Tables.frames[strip.first + at];
    }
};

/// whose level a sound goes by: the blade's own or the body's it goes through
const Whose = enum { sword, body };
pub const Cue = struct {
    /// of the picked clip, from the start of its own way
    frame: u16,
    sounds: [zombie_pack.levels]recipe.Id,
    whose: Whose = .sword,
    jolt: u8 = 0,
    /// px ahead of him where the turf is torn
    tears: ?i32 = null,
    clods: u8 = 0,
    petals: bool = false,
};

fn by_level(comptime name: []const u8) [zombie_pack.levels]recipe.Id {
    var out: [zombie_pack.levels]recipe.Id = undefined;
    for (&out, 0..) |*sound, level| sound.* = arm_sound.id("old_wound_" ++ name, level, 0);
    return out;
}

pub const into_cues = [_]Cue{
    .{ .frame = 0, .sounds = by_level("wrong") },
    .{ .frame = 4, .sounds = by_level("through_great"), .jolt = 3 },
    .{ .frame = 11, .sounds = by_level("hilt"), .jolt = 2 },
    .{ .frame = 14, .sounds = by_level("drain"), .whose = .body },
    .{
        .frame = player_form_zombie_old_wound.fettered_at,
        .sounds = by_level("knees"),
        .whose = .body,
        .jolt = 3,
        .tears = 0,
        .clods = 4,
    },
    .{ .frame = 34, .sounds = by_level("drip") },
    .{ .frame = 39, .sounds = by_level("head"), .whose = .body },
    .{ .frame = 45, .sounds = by_level("rise"), .whose = .body, .petals = true },
};
pub const back_cues = [_]Cue{
    .{ .frame = 0, .sounds = by_level("grip") },
    .{
        .frame = player_form_zombie_old_wound.let_go_at,
        .sounds = by_level("draw_great"),
        .jolt = 2,
    },
    .{ .frame = 13, .sounds = by_level("over"), .jolt = 2 },
    .{ .frame = 18, .sounds = by_level("turf"), .jolt = 3, .tears = 14, .clods = 6 },
    .{ .frame = 21, .sounds = by_level("lives") },
    .{ .frame = 25, .sounds = by_level("rust") },
};

pub fn reset(self: *OldWound) void {
    self.* = .{};
}

/// after the player's update, every tick
pub fn step(self: *OldWound, scene: Scene) void {
    const player = scene.player;
    const his = player_form_zombie_old_wound.changes(player);
    const way = player_form_zombie_old_wound.way(player);
    for ([_]Way{ .into, .back }) |each| {
        const run = switch (each) {
            .into => &self.into,
            .back => &self.back,
        };
        // what bleeds and rusts goes on where he stood as he walks off
        if (!his or each != way) {
            run.age +|= 1;
            continue;
        }
        const now: u16 = @intCast(player.mode_ticks -| 1);
        if (now == 0) run.* = .{
            .stood = .here(scene),
            .facing = player_form_zombie.facing(player),
            .flip = player.dir == .left,
            .level = player_form_zombie.sword_level(player),
        };
        run.age = now;
    }
    if (!his) return;
    const now = player.mode_ticks -| 1;
    const cues: []const Cue = if (way == .into) &into_cues else &back_cues;
    for (cues) |*cue| if (player.mode_ticks > 0 and cue.frame * frame_ticks == now) {
        tell(scene, cue);
    };
}

fn tell(scene: Scene, cue: *const Cue) void {
    const player = scene.player;
    const body = player_form_zombie.body_level(player);
    const level = switch (cue.whose) {
        .sword => player_form_zombie.sword_level(player),
        .body => body,
    };
    scene.put(cue.sounds[level - 1], arm_sound.set_gain, 0, 0);
    scene.juice.shake = @max(scene.juice.shake, cue.jolt);
    const feet = player.feet_middle();
    if (cue.tears) |ahead| {
        const at = feet + player.dir.way() * @as(@Vector(2, i32), @splat(ahead * fixed.one));
        const round = std.math.pi;
        system_fx_particle.kick_up_ground(scene.parts, scene.wetness, at, 0, round, cue.clods);
    }
    // what bloomed out of him shakes off its first petals
    if (cue.petals and body > 1) scene.parts.burst(.petal, feet, 20, 3 * @as(u8, body), 0.5, 0.8);
}

comptime {
    for (into_cues) |cue| std.debug.assert(cue.frame * frame_ticks < Fx.ticks(.into, 1, .right));
    for (back_cues) |cue| std.debug.assert(cue.frame * frame_ticks < Fx.ticks(.back, 1, .right));
}

test {
    _ = @import("test_old_wound.zig");
}

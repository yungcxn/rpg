//! the collie's rules: the nip, the drive and the herd it sheds; its trot, whistle and snaps

const Mobs = @import("../Mobs.zig");
const recipes = @import("recipes");
const fight_status = @import("../../fight/status.zig");
const cues = @import("cues.zig");
const kinds = @import("kinds.zig");
const types = @import("types.zig");

pub const run_ticks = 4;

pub const Move = enum(u8) { nip, drive };

pub const row = kinds.kind_row(.{
    // a lean runner: its lines run hot and carry the poison fast
    .resist = fight_status.resist(.{ .poison = .weak }),
    .sound_falls_off = true,
    .hp = 60,
    .poise = 3,
    .senses = .{ .spot = 88, .give_up = 160, .nose = true },
    .size = 32,
    .body = .{ 6, 12, 20, 14 },
    .base = .{ 8, 20, 16, 6 },
    .attacks = &[_]kinds.Attack{ nip, drive },
    .death = 30,
    .run = 1.2,
    .back = 2,
    .herd = .leader,
    .shed = kinds.Shed{
        .speed = 1.9,
        .reach = 18,
        .ticks = 240,
        .stray_harm = 10,
        .self_harm = 10,
        .recover = 30,
    },
});

const nip: kinds.Attack = .{
    .reach = 46,
    .windup = 18,
    .lock = 10,
    .active = 6,
    .recover = 20,
    .speed = 4,
    .harm = 10,
    .claw = 4,
};

const drive: kinds.Attack = .{
    .reach = 66,
    .windup = 24,
    .lock = 16,
    .active = 20,
    .recover = 30,
    .speed = 2.6,
    .harm = 20,
    .claw = 4,
    .parry = false,
    .curve = 0.7,
};

pub fn sound(mobs: *const Mobs, i: usize, happened: ?types.Event, tick: u32) ?cues.Heard {
    return cues.heard(cue(mobs, i, happened, tick));
}

fn cue(mobs: *const Mobs, i: usize, happened: ?types.Event, tick: u32) ?recipes.Id {
    const move: Move = @fromBackingInt(@intCast(mobs.pick[i]));
    const foot_ticks = 2 * run_ticks;
    const event = happened orelse {
        if (mobs.state[i] != .chase or tick % foot_ticks != 0) return null;
        return if (tick / foot_ticks % 2 == 0) .collie_trot else .collie_trot_b;
    };

    return switch (event) {
        .alert => .collie_whistle,
        .windup => if (move == .nip) .collie_tell else .collie_gather,
        .lunge => if (move == .nip) .collie_snap else .collie_gallop,
        .fetch => .collie_gallop,
        .bump => .collie_bump,
        .hiss, .bang, .vent, .ring, .plant, .burst, .lost, .cool, .fold, .wake => unreachable,
        .brake, .blind, .slam, .caught, .jammed, .scent => unreachable,
    };
}

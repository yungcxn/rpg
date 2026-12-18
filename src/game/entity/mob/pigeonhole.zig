//! the pigeonhole's rules: the post's grab and the V that catches and files; the filing shuffle

const engine_fixed = @import("engine:fixed.zig");
const Mobs = @import("../Mobs.zig");
const cue = @import("cue.zig");
const kind = @import("kind.zig");
const mob = @import("../mob.zig");

pub const row = kind.kind_row(.{
    .heft = .big,
    .shies_light = false,
    .sound_falls_off = true,
    .hp = 90,
    .poise = 4,
    .back = 2,
    .senses = .{ .spot = engine_fixed.sub(80), .give_up = engine_fixed.sub(160) },
    .size = 32,
    .body = .{ 5, 2, 22, 26 },
    .base = .{ 7, 22, 18, 8 },
    .attacks = &[_]kind.Attack{post},
    .death = 30,
    .run = engine_fixed.sub(0.5),
    .decoy = kind.Decoy{
        .mouth = engine_fixed.sub(18),
        .mouth_out = engine_fixed.sub(14),
        .file = 40,
        .weak = 2,
        .jam = 40,
        .knocked = engine_fixed.sub(0.8),
    },
});

const post: kind.Attack = .{
    .reach = engine_fixed.sub(32),
    .windup = 28,
    .lock = 18,
    .active = 8,
    .recover = 30,
    .speed = engine_fixed.sub(0.5),
    .harm = 20,
    // body 11 + lunge 4 fall 12 short of a player's feet at reach; 6 spare (test_pigeonhole)
    .claw = engine_fixed.sub(18),
    .parry = false,
};

// the filing shuffle sounds halfway through the filing, when the thing goes into its slot
pub fn sound(mobs: *const Mobs, i: usize, event: ?mob.Event, _: u32) ?cue.Heard {
    if (event) |happened| return .{ .sound = cue.mob_sounds.get(happened) };
    const filed_at = row.decoy.?.file / 2;
    const filing = mobs.state[i] == .file and mobs.timer[i] == filed_at;
    return if (filing) .{ .sound = .pigeon_file } else null;
}

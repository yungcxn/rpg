//! the pigeonhole's rules: the post's grab and the V that catches and files; the filing shuffle

const Mobs = @import("../Mobs.zig");
const cues = @import("cues.zig");
const kinds = @import("kinds.zig");
const types = @import("types.zig");

pub const row = kinds.kind_row(.{
    .heft = .big,
    .shies_light = false,
    .sound_falls_off = true,
    .hp = 90,
    .poise = 4,
    .back = 2,
    .senses = .{ .spot = 80, .give_up = 160 },
    .size = 32,
    .body = .{ 5, 2, 22, 26 },
    .base = .{ 7, 22, 18, 8 },
    .attacks = &[_]kinds.Attack{post},
    .death = 30,
    .run = 0.5,
    .decoy = kinds.Decoy{
        .mouth_px = 18,
        .mouth_out = 14,
        .file = 40,
        .weak = 2,
        .jam = 40,
        .knocked = 0.8,
    },
});

const post: kinds.Attack = .{
    .reach = 32,
    .windup = 28,
    .lock = 18,
    .active = 8,
    .recover = 30,
    .speed = 0.5,
    .harm = 20,
    // body 11 + lunge 4 fall 12 short of a player's feet at reach; 6 spare (test_pigeonhole)
    .claw = 18,
    .parry = false,
};

// the filing shuffle sounds halfway through the filing, when the thing goes into its slot
pub fn sound(mobs: *const Mobs, i: usize, event: ?types.Event, _: u32) ?cues.Heard {
    if (event) |happened| return .{ .sound = cues.mob_sounds.get(happened) };
    const filed_at = row.decoy.?.file / 2;
    const filing = mobs.state[i] == .file and mobs.timer[i] == filed_at;
    return if (filing) .{ .sound = .pigeon_file } else null;
}

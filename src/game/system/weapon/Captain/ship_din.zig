//! his ship heard: she comes out of the fog, knocks her ports open, her crew at the guns, she goes

const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Ship = @import("../../../art/form/pirate/captain/Ship.zig");
const fight_form_pirate_captain = @import("../../../fight/form/pirate/captain.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");
const Captain = @import("../Captain.zig");
const CaptainDin = @import("Din.zig");

const Held = fight_form_pirate_captain.Held;

const set = "ship_";
pub const hold_slot = 0;

// ticks from his call: her bow breaks out of the cloud, her first ports are seen to open, her
// canvas fills, she lies there
const breaks_out = 18;
const shows_ports = 24;
const fills = 30;
const lies = 36;

fn say(scene: Scene, sound: recipe.Id, x: f64) void {
    scene.play_pitched(sound, fixed.from_float(@floatCast(x)), CaptainDin.set_gain, 0);
}

fn say_there(captain: *const Captain, scene: Scene, comptime word: []const u8) void {
    say(scene, arm_sound.id(set ++ word, scene.player.gain, 0), middle_of(&captain.ship));
}

fn middle_of(ship: *const Ship) f64 {
    const half = @as(f64, @floatFromInt(Ship.lengths[ship.level - 1])) / 2;
    return ship.at[0] + if (ship.left) -half else half;
}

pub fn calls(captain: *const Captain, scene: Scene) void {
    say_there(captain, scene, "cloud");
}

/// every tick he steers, `ticks` into it
pub fn steers(captain: *const Captain, scene: Scene, ticks: u32) void {
    switch (ticks) {
        breaks_out => say_there(captain, scene, "timber"),
        shows_ports => say_there(captain, scene, "lids1"),
        fills => say_there(captain, scene, "sails"),
        else => {},
    }
    const gain = scene.player.gain;
    if (gain > 0 and ticks == Held.readies[1]) say_there(captain, scene, "lids2");
    if (gain > 1 and ticks == Held.readies[2]) say_there(captain, scene, "lids3");
    // under way to a salvo her men are heard, past her last one only she is (the user 2026-12-27)
    const waits = ticks >= lies and ticks < Held.orders[0];
    const done = captain.stage > gain and captain.salvo == null;
    if (!waits and !done) return;
    scene.sounds.held[hold_slot] = .{
        .loop = @backingInt(arm_sound.id(set ++ "hold_hold", gain, 0)),
        .gain = CaptainDin.set_gain,
        .pan = scene.pan_at(fixed.from_float(@floatCast(middle_of(&captain.ship)))),
    };
}

/// the men make ready for salvo `stage`
pub fn orders(captain: *const Captain, scene: Scene, stage: u2) void {
    switch (stage) {
        0 => {},
        1 => say_there(captain, scene, "stage1"),
        2 => say_there(captain, scene, "stage2"),
        3 => say_there(captain, scene, "stage3"),
    }
}

/// her first gun of salvo `stage` goes off: the sound has all the others in it
pub fn fires(captain: *const Captain, scene: Scene, stage: u2) void {
    switch (stage) {
        0 => {},
        1 => say_there(captain, scene, "fire1"),
        2 => say_there(captain, scene, "fire2"),
        3 => say_there(captain, scene, "fire3"),
    }
}

/// the first ball of a salvo is down. the crew jeers at her last one, before another it is short
pub fn strikes(captain: *const Captain, scene: Scene) void {
    const salvo = &captain.salvo.?;
    // water has no earth to throw up
    if (scene.wetness.is_over_water(.{
        @intFromFloat(@floor(salvo.at[0])),
        @intFromFloat(@floor(salvo.at[1])),
    })) return;
    const gain = scene.player.gain;
    const follows = captain.steering and salvo.stage <= gain;
    // the page wrote the last hit of a salvo at the level it is the last of
    const sound = switch (salvo.stage) {
        0 => return,
        1 => arm_sound.id(set ++ "hit1", if (follows) gain else 0, 0),
        2 => arm_sound.id(set ++ "hit2", if (follows) gain else 1, 0),
        3 => arm_sound.id(set ++ "hit3", gain, 0),
    };
    say(scene, sound, salvo.at[0]);
}

/// she goes back into the fog, as many of her men as her last salvo had. her bow alone, called by
/// a tap, goes in silence
pub fn leaves(captain: *const Captain, scene: Scene) void {
    const whole = switch (captain.ship.way) {
        .gathers => |how| !how.nose,
        .comes, .lies => true,
        .gone, .noses, .fires, .dips, .leaves, .scatters => false,
    };
    if (!whole) return;
    switch (captain.stage) {
        0, 1 => say_there(captain, scene, "leave1"),
        2 => say_there(captain, scene, "leave2"),
        3 => say_there(captain, scene, "leave3"),
    }
}

//! the gun heard: the beast on its muzzle breathes, swallows its loads, growls under him and roars

const Din = @This();

// blows that met somebody so far: their takes go in turn
blows: u8 = 0,
// the tick each load last struck somebody
struck_at: std.EnumArray(Load, ?u32) = .initFill(null),
// shards are in the air, none of them has come down yet
shards_fly: bool = false,

const std = @import("std");
const Mixer = @import("engine:audio/Mixer.zig");
const fight_form_pirate_gun = @import("../../../fight/form/pirate/gun.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const Leap = fight_form_pirate_gun.Leap;
const Load = fight_form_pirate_gun.Load;
const Ride = fight_form_pirate_gun.Ride;
const Stamp = fight_form_pirate_gun.Stamp;
const Turn = fight_form_pirate_gun.Turn;

const set = "gun_";
/// the gun lies furthest back, from here on it comes round
const whirls_at = 10;
/// ticks after which the same load is heard striking anew: a fan is one blow, not seven
const anew_after = std.EnumArray(Load, u32).init(.{ .ball = 2, .chain = 2, .grape = 4 });
const growl_slot = 0;
/// the growl of the last stage swells for so many ticks, by so much each
const swells_ticks = 120;
const swell = 0.4 / 120.0;

fn say(scene: Scene, comptime word: []const u8) void {
    arm_sound.play(scene.sounds, set ++ word, scene.player.gain, 0);
}

/// a new tick of his move: what starts on it
pub fn moves(scene: Scene) void {
    const player = scene.player;
    const ticks = player.mode_ticks;
    switch (fight_form_pirate_gun.deeds.get(player.move)) {
        .none => {},
        .shove => switch (ticks) {
            0 => say(scene, "wind"),
            fight_form_pirate_gun.shoves_at => say(scene, "thrust"),
            else => {},
        },
        .turn => switch (ticks) {
            0 => say(scene, "turnwind"),
            whirls_at => say(scene, "whirl"),
            Turn.to => say(scene, "catch"),
            else => {},
        },
        .stamp => switch (ticks) {
            0 => say(scene, "up"),
            Stamp.lands => say(scene, "stamp"),
            else => {},
        },
        .volley, .braced => if (ticks == slides_from(player)) say(scene, "skid"),
        .digs => if (ticks == 0) say(scene, "bring"),
        .leap => {
            if (ticks == Leap.swings) say(scene, "swing");
            if (ticks == player.spec().chain_from) say(scene, "bring");
        },
        .ride => switch (ticks) {
            0 => say(scene, "climb"),
            Ride.bites => say(scene, "mount"),
            else => {},
        },
        .burst => if (ticks == player.spec().cancel_from) say(scene, "drop"),
    }
}

// the first level slides too, it tears no turf
fn slides_from(player: *const Player) u32 {
    const span = fight_form_pirate_gun.skids(player.move, player.gain);
    return if (span) |torn| torn[0] else player.spec().cancel_from;
}

/// a load slides home
pub fn loads(scene: Scene, load: Load) void {
    switch (load) {
        .ball => say(scene, "load1"),
        .chain => say(scene, "load2"),
        .grape => say(scene, "load3"),
    }
}

/// a load leaves the mouth
pub fn fires(self: *Din, scene: Scene, load: Load) void {
    switch (load) {
        .ball => {
            say(scene, "ball");
            say(scene, "flyball");
        },
        .chain => {
            say(scene, "chain");
            say(scene, "flychain");
        },
        .grape => {
            self.shards_fly = true;
            say(scene, "grape");
            say(scene, "flygrape");
        },
    }
}

/// a load struck somebody at `at`
pub fn strikes(self: *Din, scene: Scene, load: Load, level: usize, at: [2]f32) void {
    const last = self.struck_at.getPtr(load);
    if (last.*) |tick| if (scene.tick -% tick < anew_after.get(load)) return;
    last.* = scene.tick;
    switch (load) {
        .ball => self.met(scene, "ballhit", level, at),
        .chain => self.met(scene, "chainhit", level, at),
        .grape => self.met(scene, "grapehit", level, at),
    }
}

/// a load at the end of its way or at a wall; of a fan only its first shard
pub fn ends(self: *Din, scene: Scene, load: Load, level: usize, at: [2]f32) void {
    switch (load) {
        .ball => from(scene, "ballend", level, 0, at),
        .chain => from(scene, "chainend", level, 0, at),
        .grape => {
            if (self.shards_fly) from(scene, "grapeend", level, 0, at);
            self.shards_fly = false;
        },
    }
}

/// a blow of his that met somebody, however many, or a foe that came down out of the air
pub fn met(
    self: *Din,
    scene: Scene,
    comptime word: []const u8,
    level: usize,
    at: [2]f32,
) void {
    from(scene, word, level, self.blows, at);
    self.blows +%= 1;
}

fn from(scene: Scene, comptime word: []const u8, level: usize, nth: usize, at: [2]f32) void {
    const sound = arm_sound.id(set ++ word, level, nth);
    arm_sound.heard(scene, sound, at, arm_sound.pitch(nth));
}

pub fn shoots_back(scene: Scene) void {
    say(scene, "shot");
}

pub fn lands(scene: Scene) void {
    say(scene, "slide");
}

/// a stage of the ride opens
pub fn opens(scene: Scene, stage: u2) void {
    switch (stage) {
        0 => {},
        1 => say(scene, "stage1"),
        2 => say(scene, "stage2"),
        3 => say(scene, "stage3"),
    }
}

pub fn goes_off(scene: Scene, stage: u2) void {
    switch (stage) {
        0 => {},
        1 => say(scene, "burst1"),
        2 => say(scene, "burst2"),
        3 => say(scene, "burst3"),
    }
}

/// stated every tick he stands on it: the stage's growl, `since` ticks old
pub fn growls(scene: Scene, stage: u2, since: u32) void {
    const loop = switch (stage) {
        0 => return,
        1 => arm_sound.id(set ++ "stage1_hold", 0, 0),
        2 => arm_sound.id(set ++ "stage2_hold", 0, 0),
        3 => arm_sound.id(set ++ "stage3_hold", 0, 0),
    };
    const swollen = @as(f32, @floatFromInt(@min(since, swells_ticks))) * swell;
    const louder = if (stage == 3) 1 + swollen else 1;
    const gain = @as(f32, @floatFromInt(arm_sound.set_gain)) * louder;
    scene.sounds.held[growl_slot] = .{
        .loop = @backingInt(loop),
        .gain = @intFromFloat(@min(Mixer.full, gain)),
    };
}

//! a form's sounds as data: every event re-pitched through the form's cue

// every event plays the human's sound through the form's cue, with at most one layer of the
// form's own on the same tick; `own` stands in where the human has no sound that fits
// (plans/forms.txt)
const std = @import("std");
const fight_combat = @import("../fight/combat.zig");
const recipes = @import("recipes");
const world_ground = @import("../world/ground.zig");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");

pub const Cue = struct {
    // speed in 1/`sfx.pitch_unit` (the layer keeps its own pitch)
    pitch: i8 = 0,
    // 0 leaves the sound out (the layer still plays)
    gain: u8 = EngineAudioMixer.full,
    // toward the body's right side; the game turns it to the screen by the facing
    pan: i8 = 0,
    own: ?recipes.Id = null,
    layer: ?recipes.Id = null,
};

// what is under the feet: the surface, or wet ground after rain, or shallow water
pub const Ground = enum { grass, path, sand, wood, wet, shallow };
// what a strike meets
pub const Target = enum { mob, rock, dummy, bush };

pub const Kit = struct {
    // a footfall on each ground (the human's pair below)
    step: std.enums.EnumArray(Ground, Cue) = .initFill(.{}),
    // a footfall where a dash, a hop or a leap comes down
    lands: bool = false,
    roll: Cue = .{},
    hop: Cue = .{},
    // the swing a move starts with (the fighter's own sound)
    strike: std.enums.EnumArray(fight_combat.Move, Cue) = .initFill(.{}),
    // a pounce: the leap as the blade comes out, the landing as it goes in
    leap: ?Cue = null,
    landing: ?Cue = null,
    // where a dash comes down (the human's has none)
    dash_land: ?Cue = null,
    hit: std.enums.EnumArray(Target, Cue) = .initFill(.{}),
    hurt: Cue = .{},
    // the layer of a hit that leaves the last heart
    hurt_last: ?recipes.Id = null,
    tired: Cue = .{},
    // the charge held (rising each time), the idle's rare growl
    growl: ?recipes.Id = null,
    // at rest, on the idle's frame swaps: in, out
    breath: [2]?recipes.Id = .{ null, null },
    // after a long run it stands panting its tired sound
    pants: bool = false,
    // the change back when the gauge ran dry, in place of the form's change sound
    torn: ?recipes.Id = null,
    // over the turn's footfall: the claws digging in
    pivot: ?recipes.Id = null,
    // on the charged leap
    roar: ?recipes.Id = null,
};

// the human's footfalls by ground, the two feet
pub const steps = std.enums.EnumArray(Ground, [2]recipes.Id).init(.{
    .grass = .{ .step, .step_b },
    .path = .{ .step_path, .step_path_b },
    .sand = .{ .step_sand, .step_sand_b },
    .wood = .{ .step_wood, .step_wood_b },
    .wet = .{ .step_wet, .step_wet_b },
    .shallow = .{ .splash, .splash },
});

pub fn ground_of(surface: world_ground.Surface, wet: bool, shallow: bool) Ground {
    if (shallow) return .shallow;
    if (wet and surface != .wood) return .wet;
    return switch (surface) {
        inline else => |tag| @field(Ground, @tagName(tag)),
    };
}

pub const human: Kit = .{};

// semitones as speed in 1/256 (rounded)
fn semis(comptime n: f32) i8 {
    return @intFromFloat(@round((std.math.pow(f32, 2, n / 12) - 1) * EngineAudioMixer.pitch_unit));
}

// the werewolf, heavy: the human's steps 5 semitones down at full under its paws (shallows
// 6), claws digging in on a turn; the swipes from alternate paws, the maul (the combo's last
// hit) low with a roar, quick moves a step up; the crouch growls, the leap a low rush, the
// charged one roars; claws scrape stone and rip straw; it yelps, pants, breathes
pub const wolf: Kit = .{
    .step = .init(.{
        .grass = paws(.wolf_paw_grass),
        .path = paws(.wolf_paw_path),
        .sand = paws(.wolf_paw_sand),
        .wood = paws(.wolf_paw_wood),
        .wet = paws(.wolf_paw_wet),
        .shallow = .{ .pitch = semis(-6), .gain = paw_step, .layer = .wolf_paw_wet },
    }),
    .lands = true,
    .roll = .{ .pitch = semis(-3), .gain = under_layer, .layer = .wolf_scrabble },
    .hop = .{ .pitch = semis(-5) },
    .strike = blk: {
        var s: std.enums.EnumArray(fight_combat.Move, Cue) = .initFill(.{});
        const crouch: Cue = .{ .own = .wolf_growl, .gain = 160 };
        const maul: Cue = .{ .pitch = semis(-3), .gain = under_layer, .layer = .wolf_roar };
        s.set(.light1, .{ .pan = paw_side });
        s.set(.light2, .{ .pitch = semis(1.5), .pan = -paw_side });
        s.set(.light3, maul);
        s.set(.riposte, maul);
        s.set(.sprint_attack, .{ .pitch = semis(1) });
        s.set(.roll_attack, .{ .pitch = semis(1), .pan = -paw_side });
        s.set(.heavy, crouch);
        s.set(.heavy2, crouch);
        // the charge already crouched growling: the leap speaks for itself
        s.set(.charged, .{ .gain = 0 });
        break :blk s;
    },
    .leap = .{ .own = .roll, .pitch = semis(-7), .gain = 70 },
    .landing = .{ .own = .thud, .gain = 70 },
    .hit = .init(.{
        .mob = .{},
        .rock = .{ .own = .wolf_scrape },
        .dummy = .{ .gain = under_layer, .layer = .wolf_rip },
        .bush = .{ .gain = under_layer, .layer = .wolf_rip },
    }),
    .hurt = .{ .own = .wolf_yelp },
    .hurt_last = .wolf_whine,
    .tired = .{ .own = .wolf_pant },
    .growl = .wolf_growl,
    .breath = .{ .wolf_breath_in, .wolf_breath_out },
    .pants = true,
    .torn = .wolf_torn,
    .pivot = .wolf_scrabble,
    .roar = .wolf_roar,
};
const paw_side = 20;

// the cyborg (plans/forms.txt sound signature): the dash a relay clack and a thruster jet
// with the servo spinning up on it, the boots coming down small; the rest the human's for now
pub const cyborg: Kit = .{
    .roll = .{ .own = .cyborg_dash, .gain = under_layer, .layer = .cyborg_servo },
    .dash_land = .{ .own = .cyborg_land },
};
// the human step 5 db down (0.56) a semitone lower, with the soft pad under it: the quietest
// steps of the forms; no claw clicks (plans/forms.txt palette)
pub const leopard: Kit = blk: {
    const step_gain = 143;
    const semitone_down = -14;
    const pad: Cue = .{ .pitch = semitone_down, .gain = step_gain, .layer = .leo_pad };
    const jab: Cue = .{ .gain = 0, .layer = .leo_jab };
    const kick: Cue = .{ .gain = 0, .layer = .leo_kick };

    break :blk .{
        .step = .init(.{
            .grass = pad,
            .path = pad,
            .sand = pad,
            .wood = .{ .gain = 0, .layer = .leo_pad },
            .wet = pad,
            .shallow = .{ .pitch = semitone_down, .gain = step_gain },
        }),
        .lands = true,
        .roll = .{ .gain = 0, .layer = .leo_bound },
        .hop = .{ .pitch = semitone_down, .gain = step_gain },
        .strike = strikes: {
            var s: std.enums.EnumArray(fight_combat.Move, Cue) = .initFill(kick);
            s.set(.light1, jab);
            s.set(.light2, jab);
            s.set(.sprint_attack, jab);
            s.set(.charge, .{ .gain = 0 });
            break :strikes s;
        },
        .hurt = .{ .own = .leo_hiss },
        .tired = .{ .own = .leo_chuff },
        .growl = .leo_rasp,
    };
};

// a sound with a layer on it plays 3 db down, so the two together stay at or under the
// human's alone (the user 2026-12-04: the foreground must not grow over the ambience)
const under_layer = 180;
// heavy: the step under the paws at full (the user 2026-12-04 wants it hard)
const paw_step = EngineAudioMixer.full;

fn paws(layer: recipes.Id) Cue {
    return .{ .pitch = semis(-5), .gain = paw_step, .layer = layer };
}

test "the leopard's steps stay under the human's and every strike has its own sound" {
    for (leopard.step.values) |cue| try std.testing.expect(cue.gain < EngineAudioMixer.full);
    for (fight_combat.lights) |move| try std.testing.expect(leopard.strike.get(move).layer != null);
    try std.testing.expect(leopard.strike.get(.light3).layer.? == .leo_kick);
    try std.testing.expect(leopard.strike.get(.light2).layer.? == .leo_jab);
}

test "the human's kit changes nothing" {
    const kit = human;
    for (kit.step.values) |cue| try std.testing.expectEqual(Cue{}, cue);
    for (kit.strike.values) |cue| try std.testing.expectEqual(Cue{}, cue);
    for (kit.hit.values) |cue| try std.testing.expectEqual(Cue{}, cue);
    try std.testing.expect(!kit.lands);
    try std.testing.expect(!kit.pants);
    try std.testing.expect(kit.growl == null);
    try std.testing.expect(kit.torn == null);
}

test "semitones: an octave down halves the speed, 3 down is 0.84" {
    try std.testing.expectEqual(@as(i8, -128), semis(-12));
    try std.testing.expectEqual(@as(i8, -41), semis(-3));
    try std.testing.expectEqual(@as(i8, 0), semis(0));
}

test "ground: water first, then wet ground (boards stay dry), else the surface" {
    try std.testing.expectEqual(Ground.shallow, ground_of(.path, true, true));
    try std.testing.expectEqual(Ground.wet, ground_of(.grass, true, false));
    try std.testing.expectEqual(Ground.wood, ground_of(.wood, true, false));
    try std.testing.expectEqual(Ground.sand, ground_of(.sand, false, false));
}

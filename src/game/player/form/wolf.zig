//! the wolf: its cells per scariness level, speeds and gauge, and its sounds

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Form = @import("../Form.zig");
const health = @import("../health.zig");
const combat = @import("../../fight/combat.zig");
const Kit = @import("../../audio/Kit.zig");
const art_form_wolf = @import("../../art/form/wolf.zig");
const Mixer = @import("engine:audio/Mixer.zig");

pub const row: Form = .{
    .weapon = .claws,
    .look = art_form_wolf.levels[0].look,
    .levels = &levels,
    .tiles_wide = 2,
    .walk = fixed.sub(1.4),
    .run = fixed.sub(2.4),
    .dash = fixed.sub(3.2),
    .dash_cost = 3,
    .idle_ticks = 60,
    .drain = health.part,
    .can_parry = false,
    .lantern = false,
    .digs = true,
    .kit = &kit,
};

const levels = wolf_levels();

fn wolf_levels() [art_form_wolf.level_count]Form.Cells {
    var out: [art_form_wolf.level_count]Form.Cells = undefined;
    for (&out, art_form_wolf.levels) |*level, wolf| {
        level.* = .{ .look = wolf.look, .morph = wolf.morph };
        level.bodies.set(.claw, wolf.look.swing);
        level.bodies.set(.pounce, wolf.pounce);
        level.bodies.set(.howl, wolf.howl);
    }
    return out;
}

// the werewolf, heavy: the human's steps 5 semitones down at full under its paws (shallows
// 6), claws digging in on a turn; the swipes from alternate paws, the maul (the combo's last
// hit) low with a roar, quick moves a step up; the crouch growls, the leap a low rush, the
// charged one roars; claws scrape stone and rip straw; it yelps, pants, breathes
pub const kit: Kit = .{
    .step = .init(.{
        .grass = paws(.wolf_paw_grass),
        .path = paws(.wolf_paw_path),
        .sand = paws(.wolf_paw_sand),
        .wood = paws(.wolf_paw_wood),
        .wet = paws(.wolf_paw_wet),
        .shallow = .{
            .pitch = Mixer.pitch_of(-6),
            .gain = paw_step,
            .layer = .wolf_paw_wet,
        },
    }),
    .step_on_land = true,
    .roll = .{
        .pitch = Mixer.pitch_of(-3),
        .gain = Kit.under_layer,
        .layer = .wolf_scrabble,
    },
    .hop = .{ .pitch = Mixer.pitch_of(-5) },
    .strike = blk: {
        var s: std.enums.EnumArray(combat.Move, Kit.Cue) = .initFill(.{});
        const crouch: Kit.Cue = .{ .own = .wolf_growl, .gain = 160 };
        const maul: Kit.Cue = .{
            .pitch = Mixer.pitch_of(-3),
            .gain = Kit.under_layer,
            .layer = .wolf_roar,
        };
        s.set(.light1, .{ .pan = paw_side });
        s.set(.light2, .{ .pitch = Mixer.pitch_of(1.5), .pan = -paw_side });
        s.set(.light3, maul);
        s.set(.riposte, maul);
        s.set(.sprint_attack, .{ .pitch = Mixer.pitch_of(1) });
        s.set(.roll_attack, .{ .pitch = Mixer.pitch_of(1), .pan = -paw_side });
        s.set(.heavy, crouch);
        s.set(.heavy2, crouch);
        // the charge already crouched growling: the leap speaks for itself
        s.set(.charged, .{ .gain = 0 });
        break :blk s;
    },
    .leap = .{ .own = .roll, .pitch = Mixer.pitch_of(-7), .gain = 70 },
    .landing = .{ .own = .thud, .gain = 70 },
    .hit = .init(.{
        .mob = .{},
        .rock = .{ .own = .wolf_scrape },
        .dummy = .{ .gain = Kit.under_layer, .layer = .wolf_rip },
        .bush = .{ .gain = Kit.under_layer, .layer = .wolf_rip },
    }),
    .hurt = .{ .own = .wolf_yelp },
    .hurt_last = .wolf_whine,
    .tired = .{ .own = .wolf_pant },
    .growl = .wolf_growl,
    .breath = .{ .wolf_breath_in, .wolf_breath_out },
    .pants_after_run = true,
    .torn = .wolf_torn,
    .pivot = .wolf_scrabble,
    .roar = .wolf_roar,
};
const paw_side = 20;
// heavy: the step under the paws at full (the user 2026-12-04 wants it hard)
const paw_step = Mixer.full;

fn paws(layer: recipe.Id) Kit.Cue {
    return .{ .pitch = Mixer.pitch_of(-5), .gain = paw_step, .layer = layer };
}

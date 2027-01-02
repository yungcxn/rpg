//! tests: the mix by family: each sound's loudness beside the sounds it stands in for, its tone

const std = @import("std");
const recipe = @import("recipe");
const Meter = @import("engine:dev/Meter.zig");
const audio_synth = @import("engine:audio/synth.zig");
const audio_sfx = @import("sfx.zig");

// alone: lufs over its 400 ms blocks, a shorter one padded to one block (momentary loudness)
fn lufs_of(sound: recipe.Id) f32 {
    const block = audio_synth.rate * 2 / 5;
    const x = audio_sfx.bank.decoded(sound);
    const silence: [block]i16 = @splat(0);
    var l: Meter.Loudness = .init(audio_synth.rate, 1);
    l.add(x);
    l.add(silence[0..block -| x.len]);
    return l.integrated().?;
}

// a sound pinned `over` lu above the sound it sits beside, within 1 lu
const Pin = struct { sound: recipe.Id, like: recipe.Id, over: f32 = 0 };
fn pinned(pins: []const Pin) !void {
    var bad = false;
    for (pins) |pin| {
        const gap = lufs_of(pin.sound) - lufs_of(pin.like) - pin.over;
        if (@abs(gap) >= 1) {
            std.debug.print("{t}: {d:.1} lu off\n", .{ pin.sound, gap });
            bad = true;
        }
    }
    try std.testing.expect(!bad);
}

// lu over the sound they stand in for: a skitter plays every chase step (6 ticks), four in a
// step's 400 ms; the clamp's second clack and the hubcap's ring a little over
test "the crab's sounds sit as loud as the mob sounds they stand in for" {
    try pinned(&.{
        .{ .sound = .crab_skitter, .like = .step, .over = -6 },
        .{ .sound = .crab_skitter_b, .like = .step, .over = -6 },
        .{ .sound = .crab_clack, .like = .mob_lunge },
        .{ .sound = .crab_clack_b, .like = .mob_lunge, .over = 1 },
        .{ .sound = .crab_whirr, .like = .mob_whine },
        .{ .sound = .crab_clink, .like = .clink },
        .{ .sound = .crab_ring, .like = .scrap, .over = 1 },
    });
}

// lu by the sounds they echo: two mobs clashing as a heavy player blow on one, the swat at
// the bait under its drop
test "the annoying sounds sit by the hits and the drop they echo" {
    try pinned(&.{
        .{ .sound = .mob_clash, .like = .bridge_hits1_1, .over = -4 },
        .{ .sound = .bait_swat, .like = .bait_drop, .over = -3 },
    });
}

// the bite's chews follow its crunch at 8 ticks each: heard, never over it
test "the vampire's chews sit just under the crunch they follow" {
    try pinned(&.{
        .{ .sound = .vamp_bite_chew_a, .like = .vamp_bite_crunch, .over = -1.5 },
        .{ .sound = .vamp_bite_chew_b, .like = .vamp_bite_crunch, .over = -1.5 },
        .{ .sound = .vamp_bite_chew_c, .like = .vamp_bite_crunch, .over = -1.5 },
    });
}

test "the vampire's mist step is a breath under the human's roll" {
    try pinned(&.{.{ .sound = .vamp_mist, .like = .roll, .over = -5 }});
}

// the levels the user picked by ear: the creak under the crunch, the fist over it
test "the vampire's drain and grip sit by his bite's crunch" {
    try pinned(&.{
        .{ .sound = .vamp_pull, .like = .vamp_bite_crunch },
        .{ .sound = .vamp_grip_taut, .like = .vamp_bite_crunch, .over = -4 },
        .{ .sound = .vamp_grip_snap, .like = .vamp_bite_crunch, .over = 2 },
        .{ .sound = .vamp_grip_burst, .like = .vamp_bite_crunch, .over = -1 },
    });
}

// lu against what they ride on or stand in for (plans/forms.txt loudness): a paw layer
// about as loud as the step it rides on (heavy: the user 2026-12-04), the roar over a swipe,
// what stands in for the human's a lu under it, the breath far under a step, the growl under
// the swipe
test "the wolf's sounds sit by the sounds they ride on or stand in for" {
    try pinned(&.{
        .{ .sound = .wolf_paw_grass, .like = .step, .over = 0 },
        .{ .sound = .wolf_paw_path, .like = .step_path, .over = -1.5 },
        .{ .sound = .wolf_paw_sand, .like = .step_sand, .over = 2.5 },
        .{ .sound = .wolf_paw_wood, .like = .step_wood, .over = -3.5 },
        .{ .sound = .wolf_paw_wet, .like = .step_wet, .over = -1 },
        .{ .sound = .wolf_scrabble, .like = .roll, .over = -8 },
        .{ .sound = .wolf_roar, .like = .claw, .over = 5 },
        .{ .sound = .wolf_growl, .like = .claw, .over = -4 },
        .{ .sound = .wolf_scrape, .like = .clink, .over = -1 },
        .{ .sound = .wolf_rip, .like = .thwack, .over = -5 },
        .{ .sound = .wolf_yelp, .like = .hurt, .over = -2 },
        .{ .sound = .wolf_whine, .like = .hurt, .over = -6 },
        .{ .sound = .wolf_pant, .like = .tired, .over = -1 },
        .{ .sound = .wolf_breath_in, .like = .step, .over = -12 },
        .{ .sound = .wolf_breath_out, .like = .step, .over = -12 },
        .{ .sound = .wolf_torn, .like = .morph_out, .over = -1 },
    });
}

// lu against the human's: the dash's jet a little over the roll it stands in for (3 db down
// under his pipes' layer), the pipes under it, a landing a step's size, a step's iron under the
// ground
test "the cyborg's sounds sit by the human's they stand in for" {
    try pinned(&.{
        .{ .sound = .cyborg_dash, .like = .roll, .over = 1 },
        .{ .sound = .cyborg_body_dash_1, .like = .roll, .over = -5 },
        .{ .sound = .cyborg_body_dash_2, .like = .roll, .over = -4 },
        .{ .sound = .cyborg_body_dash_3, .like = .roll, .over = -2.5 },
        .{ .sound = .cyborg_body_land_1, .like = .step, .over = -2.5 },
        .{ .sound = .cyborg_body_land_2, .like = .step, .over = -0.5 },
        .{ .sound = .cyborg_body_land_3, .like = .step, .over = 2 },
        .{ .sound = .cyborg_body_step_1, .like = .step, .over = -4.5 },
        .{ .sound = .cyborg_body_step_2, .like = .step, .over = -2.5 },
        .{ .sound = .cyborg_body_step_3, .like = .step, .over = -1 },
    });
}

fn low_share(sound: recipe.Id, hz: f32) f32 {
    return Meter.low_share(audio_sfx.bank.decoded(sound), hz, audio_synth.rate);
}

// the user 2026-12-07: the dash "quiking" (squeaky); round 3 had too little body under 400 hz
// (dash 0.28, servo 0.01)
test "the cyborg's dash, jet and pipes, carries its weight under 400 hz" {
    const floors = [_]struct { sound: recipe.Id, least: f32 }{
        .{ .sound = .cyborg_dash, .least = 0.34 },
        .{ .sound = .cyborg_body_dash_3, .least = 0.5 },
    };
    for (floors) |floor| {
        const low = low_share(floor.sound, 400);
        if (low >= floor.least) continue;
        std.debug.print("{t}: {d:.2} under 400 hz\n", .{ floor.sound, low });
        return error.TestUnexpectedResult;
    }
}

// what the user heard as a squeak: round 3's charge ping measured 0.51
test "the cyborg's dash and breath hold no narrow high tone" {
    for ([_]recipe.Id{ .cyborg_dash, .cyborg_body_dash_3, .cyborg_body_out_3 }) |sound| {
        const samples = audio_sfx.bank.decoded(sound);
        const tone = Meter.narrow_tone(samples, audio_synth.rate, 700, 5000);
        if (tone < 0.2) continue;
        std.debug.print("{t}: {d:.2} in a narrow high tone\n", .{ sound, tone });
        return error.TestUnexpectedResult;
    }
}

// lu over the mob sound each stands beside: the spot and the stab as loud as the beep and the
// lunge, the count's beeps (every 15 ticks, then 8) and the kick's ratchet a little under, the
// feet under the player's steps, the burst well over a lunge, the death over the scrap
test "the tripod's sounds sit where they should beside the mob sounds" {
    try pinned(&.{
        .{ .sound = .tripod_step, .like = .step, .over = -4.5 },
        .{ .sound = .tripod_step_b, .like = .step, .over = -4.5 },
        .{ .sound = .tripod_spot, .like = .mob_beep, .over = -1 },
        .{ .sound = .tripod_plant, .like = .mob_lunge, .over = -7 },
        .{ .sound = .tripod_tick, .like = .mob_beep, .over = -5 },
        .{ .sound = .tripod_whine, .like = .mob_whine, .over = 0 },
        .{ .sound = .tripod_crack, .like = .mob_lunge, .over = 6 },
        .{ .sound = .tripod_lost, .like = .mob_beep, .over = -6.5 },
        .{ .sound = .tripod_cool, .like = .mob_whine, .over = -6 },
        .{ .sound = .tripod_cock, .like = .mob_whine, .over = -4 },
        .{ .sound = .tripod_stab, .like = .mob_lunge, .over = 0 },
        .{ .sound = .tripod_fold, .like = .clink, .over = -4 },
        .{ .sound = .tripod_unfold, .like = .clink, .over = -5 },
        .{ .sound = .tripod_wake, .like = .mob_whine, .over = 2 },
        .{ .sound = .tripod_death, .like = .scrap, .over = 4 },
    });
}

// lu over the mob sound each stands beside: the herd's whistle carries over the beep, the
// nip's snap a parry cue as loud as a lunge, the trot under the player's steps; the bang the
// loudest mob sound, over the tripod's burst, the hiss a clear tell over a wind up
test "the collie's and the banger's sounds sit where they should beside the mob sounds" {
    try pinned(&.{
        .{ .sound = .collie_whistle, .like = .mob_beep, .over = 1 },
        .{ .sound = .collie_tell, .like = .mob_whine, .over = -4 },
        .{ .sound = .collie_snap, .like = .mob_lunge },
        .{ .sound = .collie_gather, .like = .mob_whine },
        .{ .sound = .collie_gallop, .like = .mob_lunge, .over = -2 },
        .{ .sound = .collie_trot, .like = .step, .over = -5 },
        .{ .sound = .collie_trot_b, .like = .step, .over = -5 },
        .{ .sound = .banger_hiss, .like = .mob_whine, .over = 1 },
        .{ .sound = .banger_bang, .like = .tripod_crack, .over = 1 },
        .{ .sound = .banger_vent, .like = .mob_whine, .over = -3 },
        .{ .sound = .banger_kick, .like = .mob_whine, .over = -3 },
        .{ .sound = .banger_stomp, .like = .mob_lunge, .over = -1 },
        .{ .sound = .banger_ring, .like = .nova, .over = -1 },
    });
}

// a throat (roar, growl) under this; the roar read as a brush at 0.73 (the user 2026-12-04)
const voice_brightness = 0.05;

fn brightness(sound: recipe.Id) f32 {
    return Meter.brightness(audio_sfx.bank.decoded(sound));
}

test "a voice carries no hiss: the roar and the growl stay dark" {
    for ([_]recipe.Id{ .wolf_roar, .wolf_growl }) |sound| {
        if (brightness(sound) < voice_brightness) continue;
        std.debug.print("{t}: brightness {d:.3}\n", .{ sound, brightness(sound) });
        return error.TestUnexpectedResult;
    }
}

test "level up: a second long, nearly as loud as a pickup, no clipping, the knock softer" {
    const x = audio_sfx.bank.decoded(.level_up);
    try std.testing.expect(
        x.len > audio_synth.rate * 8 / 10 and x.len < audio_synth.rate * 12 / 10,
    );
    var peak: u16 = 0;
    for (x) |v| peak = @max(peak, @abs(v));
    try std.testing.expect(peak < 30000);
    try pinned(&.{.{ .sound = .level_up, .like = .pickup, .over = -1.5 }});
    try std.testing.expect(lufs_of(.skilltree_knock) < lufs_of(.level_up) - 6);
}

// each Glowy move's hum and its fire at levels 2 and 3, the hit and its gleams
// (recipe/weapon/glowy.zig)
const glowy_fires = [_][3]recipe.Id{
    .{ .swing_glowy, .glowy_fire_swing_2, .glowy_fire_swing_3 },
    .{ .glowy_flick, .glowy_fire_flick_2, .glowy_fire_flick_3 },
    .{ .glowy_whirl, .glowy_fire_whirl_2, .glowy_fire_whirl_3 },
    .{ .glowy_late, .glowy_fire_late_2, .glowy_fire_late_3 },
    .{ .glowy_throw, .glowy_fire_throw_2, .glowy_fire_throw_3 },
    .{ .glowy_spin, .glowy_fire_spin_2, .glowy_fire_spin_3 },
    .{ .sizzle_hit, .glowy_gleam_2, .glowy_gleam_3 },
};

// the user 2026-12-14 ("you miss the sounds still"): the flare under each swing was 9 lu under
// its hum, lost in play; level 2 about as loud as the hum, level 3 well over it (2026-12-15:
// "exaggerate level 3 more")
test "Glowy's fire is heard: level 2 by its hum, level 3 well over level 2" {
    var bad = false;
    for (glowy_fires) |row| {
        const by_hum = lufs_of(row[1]) - lufs_of(row[0]);
        const hotter = lufs_of(row[2]) - lufs_of(row[1]);
        if (by_hum > -2 and hotter > 3) continue;
        std.debug.print("{t}: {d:.1} lu by its hum, {d:.1} hotter\n", .{ row[1], by_hum, hotter });
        bad = true;
    }
    try std.testing.expect(!bad);
}

// the user 2026-12-15: Glowy's fire "cannon like": its level 3 swing was 8 lu over its hum with
// 0.22 of its energy under 200 hz (a crack over a falling thump); a layer of the light blade
// stays near its swing or hit and carries no boom
test "Glowy's level layers hold no boom: near their swing or hit, little under 200 hz" {
    var bad = false;
    for (glowy_fires) |row| for (row[1..]) |layer| {
        const over = lufs_of(layer) - lufs_of(row[0]);
        const low = low_share(layer, 200);
        if (over < glowy_most_over and low < glowy_boom) continue;
        std.debug.print("{t}: {d:.1} lu over {t}, {d:.3} under 200 hz\n", .{
            layer, over, row[0], low,
        });
        bad = true;
    };
    try std.testing.expect(!bad);
}

const glowy_most_over = 7;
const glowy_boom = 0.15;

// the user 2026-12-14: the heavies' bell under every Reach blow, smaller: the tap well under
// the bell, the thrusts' ring between them, each level louder than the one before
test "Reach's smaller bells: a tap under the ring under the heavies' bell, by level" {
    const t = std.testing;
    const levels = [_][3]recipe.Id{
        .{ .reach_tap_1, .reach_ring_1, .reach_bell_1 },
        .{ .reach_tap_2, .reach_ring_2, .reach_bell_2 },
        .{ .reach_tap_3, .reach_ring_3, .reach_bell_3 },
    };
    for (levels) |row| {
        const tap_under = lufs_of(row[2]) - lufs_of(row[0]);
        const ring_under = lufs_of(row[2]) - lufs_of(row[1]);
        if (tap_under > 5 and ring_under > 2 and ring_under < tap_under) continue;
        std.debug.print("{t}: {d:.1} lu under, {t}: {d:.1} lu under\n", .{
            row[0], tap_under, row[1], ring_under,
        });
        return error.TestUnexpectedResult;
    }
    for (levels[0..2], levels[1..]) |a, b| for (a, b) |lower, louder| {
        try t.expect(lufs_of(louder) > lufs_of(lower));
    };
}

// the blade levels' layers under the class's own swing and hit (fight/weapon/<class>.zig
// sounds.levels; Glowy's fire and gleams above)
// most: lu level 3 may ring over its base (Reach's dong: the user 2026-12-15, "a huge DONG")
const LevelRow = struct { base: recipe.Id, layers: [3]?recipe.Id, most: f32 = 2 };
const level_rows = [_]LevelRow{
    .{ .base = .fallow_reap, .layers = .{ null, .fallow_sap_fling, .fallow_glass_sing } },
    .{ .base = .fallow_hit, .layers = .{ null, .fallow_squirt, .fallow_glass_crack } },
    .{ .base = .dreck_shiv, .layers = .{ null, .dreck_hole_whistle, .dreck_rot_whistle } },
    .{ .base = .dreck_hit, .layers = .{ null, .dreck_rust_crumble, .dreck_rot_tear } },
    .{ .base = .shears_snip, .layers = .{ null, .shears_needle_zing, .shears_spring_sproing } },
    .{ .base = .shears_hit, .layers = .{ null, .shears_needle_prick, .shears_spring_snap } },
    .{ .base = .boulderhead_swing, .layers = .{ null, .boulder_hoop_rattle, .boulder_mill_grind } },
    .{ .base = .boulderhead_hit, .layers = .{ null, .boulder_hoop_clang, .boulder_mill_crunch } },
    .{ .base = .wellchain_lash, .layers = .{ null, .chain_tines_jingle, .chain_magnet_hum } },
    .{ .base = .wellchain_hit, .layers = .{ null, .chain_tines_bite, .chain_magnet_clunk } },
    .{ .base = .reach_jab, .layers = .{ .reach_ding, .reach_dang, .reach_dong }, .most = 6 },
};

// the user 2026-12-14 (Glowy's fire lost in play): a layer is heard, level 2 at most 5 lu under its
// swing or hit (a run of short drops sits that far down, kb/sound.txt touchdowns), each level over
// the one before, level 3 at most its row's most over it
test "the blade levels' layers are heard under their swing and hit, each level louder" {
    var bad = false;
    for (level_rows) |row| {
        var last: f32 = -100;
        for (row.layers, 1..) |layer, level| {
            const id = layer orelse continue;
            const by_base = lufs_of(id) - lufs_of(row.base);
            const heard = level != 2 or by_base > -5;
            const capped = level != 3 or by_base < row.most;
            if (heard and capped and by_base > last + 1) {
                last = by_base;
                continue;
            }
            std.debug.print("{t}: {d:.1} lu by {t}\n", .{ id, by_base, row.base });
            bad = true;
        }
    }
    try std.testing.expect(!bad);
}

// Kittygun's cat a level: the black tom, the ginger, the snow kitten (recipe/weapon/kittygun.zig)
const cat_calls = [_][3]recipe.Id{
    .{ .kitty_hiss_1, .kitty_hiss_2, .kitty_hiss_3 },
    .{ .kitty_growl_1, .kitty_growl_2, .kitty_growl_3 },
    .{ .kitty_yowl_1, .kitty_yowl_2, .kitty_yowl_3 },
    .{ .kitty_chirp_1, .kitty_chirp_2, .kitty_chirp_3 },
    .{ .kitty_purr_1, .kitty_purr_2, .kitty_purr_3 },
};

// the levels change the cat, not the gun: each call as loud as the tom's, its spit heard under
// the blast it rides on (a layer under 5 lu is lost in play, kb/sound.txt), never over it
test "Kittygun's cats call alike loud, the spit just under the blast, growl and purr dark" {
    var bad = false;
    for (cat_calls) |row| for (row[1..]) |call| {
        const by_tom = lufs_of(call) - lufs_of(row[0]);
        if (@abs(by_tom) < 2) continue;
        std.debug.print("{t}: {d:.1} lu by the tom's\n", .{ call, by_tom });
        bad = true;
    };
    for (cat_calls[0]) |spit| {
        const by_blast = lufs_of(spit) - lufs_of(.kitty_blast);
        if (by_blast > -5 and by_blast < -1) continue;
        std.debug.print("{t}: {d:.1} lu by the blast\n", .{ spit, by_blast });
        bad = true;
    }
    for (cat_calls[1] ++ cat_calls[4]) |dark| {
        if (brightness(dark) < cat_dark) continue;
        std.debug.print("{t}: brightness {d:.3}\n", .{ dark, brightness(dark) });
        bad = true;
    }
    try std.testing.expect(!bad);
}

const cat_dark = 0.1;

// Ebur's kit: a real bow drawn with air and whip (kb/design/weapons.txt Ebur sounds); the levels
// add a part each, never loudness: each as loud as the ivory bow's
const bow_levels = [_][3]recipe.Id{
    .{ .ebur_breath_1, .ebur_breath_2, .ebur_breath_3 },
    .{ .ebur_ready_1, .ebur_ready_2, .ebur_ready_3 },
    .{ .ebur_string_1, .ebur_string_2, .ebur_string_3 },
    .{ .ebur_heavy_1, .ebur_heavy_2, .ebur_heavy_3 },
    .{ .ebur_perfect_1, .ebur_perfect_2, .ebur_perfect_3 },
};

// the ring at full over the creak (the cue to let go), the perfect just under the heavy loose
// it rides on, the hit under the loose
test "Ebur's bow: each level by the ivory's, the ring over the creak, the perfect on the loose" {
    const levels = comptime blk: {
        var out: []const Pin = &.{};
        for (bow_levels) |row| out = out ++ [_]Pin{
            .{ .sound = row[1], .like = row[0] },
            .{ .sound = row[2], .like = row[0] },
        };
        break :blk out;
    };
    try pinned(levels ++ &[_]Pin{
        .{ .sound = .ebur_ready_1, .like = .ebur_breath_1, .over = 2 },
        .{ .sound = .ebur_perfect_1, .like = .ebur_heavy_1, .over = -2 },
        .{ .sound = .ebur_hit, .like = .ebur_string_1, .over = -1.5 },
    });
}

test "the glove's sounds: the blows by the plain hit, a ladder up the stomps, the air under" {
    try pinned(&.{
        .{ .sound = .glove_slap, .like = .thwack, .over = 0.5 },
        .{ .sound = .glove_slap_back, .like = .thwack, .over = 0 },
        .{ .sound = .glove_flick, .like = .thwack, .over = 3.3 },
        .{ .sound = .glove_clap, .like = .thwack, .over = 6.7 },
        .{ .sound = .glove_stomp_0, .like = .thwack, .over = 1.8 },
        .{ .sound = .glove_stomp_1, .like = .thwack, .over = 3.8 },
        .{ .sound = .glove_stomp_2, .like = .thwack, .over = 5.6 },
        .{ .sound = .glove_stomp_full, .like = .thwack, .over = 7.4 },
        .{ .sound = .glove_cut_in, .like = .thwack, .over = 4.9 },
        .{ .sound = .glove_rubble, .like = .thwack, .over = -3.4 },
        .{ .sound = .glove_glint, .like = .thwack, .over = -5.8 },
        .{ .sound = .glove_stack, .like = .thwack, .over = -6.5 },
        .{ .sound = .glove_armed, .like = .thwack, .over = -4.4 },
        .{ .sound = .glove_count_1, .like = .thwack, .over = -2.3 },
        .{ .sound = .glove_count_2, .like = .thwack, .over = -1.5 },
        .{ .sound = .glove_count_3, .like = .thwack, .over = 0 },
        .{ .sound = .glove_dart, .like = .swing, .over = -3.3 },
        .{ .sound = .glove_load, .like = .swing, .over = -11 },
        .{ .sound = .glove_lift, .like = .swing, .over = -1 },
        .{ .sound = .glove_form, .like = .swing, .over = -1.8 },
        .{ .sound = .glove_up, .like = .swing, .over = -6.9 },
        .{ .sound = .glove_clap_in, .like = .swing, .over = -5.3 },
        .{ .sound = .glove_no, .like = .swing, .over = -7.9 },
    });
}

// Dreck's round 2: the new swings by the shiv, the blows on the mob by the stab landing, the
// full gunk over a take
test "Dreck's plunge, screech, clinch, hamstring, rise, run, shove sit by the shiv and hit" {
    try pinned(&.{
        .{ .sound = .dreck_plunge, .like = .dreck_shiv, .over = 2.4 },
        .{ .sound = .dreck_screech, .like = .dreck_hit, .over = 2 },
        .{ .sound = .dreck_clinch, .like = .dreck_shiv, .over = 2.2 },
        .{ .sound = .dreck_hamstring, .like = .dreck_shiv, .over = 1 },
        .{ .sound = .dreck_rise, .like = .dreck_shiv, .over = 2.2 },
        .{ .sound = .dreck_run, .like = .dreck_shiv, .over = 2.2 },
        .{ .sound = .dreck_shove, .like = .dreck_shiv, .over = 1.8 },
        .{ .sound = .dreck_grab, .like = .dreck_hit, .over = -3 },
        .{ .sound = .dreck_snap, .like = .dreck_hit, .over = -2 },
        .{ .sound = .gunk_full, .like = .gunk_take, .over = 4 },
    });
}

// the step rides on every blow's hit, under it at its top note; the cadence plays alone after
test "the combo's step sits under the hit it rides on, its cadence near it" {
    try pinned(&.{
        .{ .sound = .combo_step, .like = .thwack, .over = -5 },
        .{ .sound = .combo_end, .like = .thwack, .over = -1.4 },
    });
}

// lu by the bite's crunch: a nip and a drop under it, what fills the screen over it; each main
// sound's two other ideas as loud as the one that plays
test "the vampire's bats sit by his bite's crunch, the cloud and the rush over it" {
    try pinned(&.{
        .{ .sound = .vamp_flick, .like = .vamp_bite_crunch },
        .{ .sound = .vamp_nip, .like = .vamp_bite_crunch, .over = -3 },
        .{ .sound = .vamp_sip, .like = .vamp_bite_crunch, .over = -6 },
        .{ .sound = .vamp_bats_in, .like = .vamp_bite_crunch, .over = -6 },
        .{ .sound = .vamp_bats_off, .like = .vamp_bite_crunch, .over = -2 },
        .{ .sound = .vamp_gather, .like = .vamp_bite_crunch, .over = -2 },
        .{ .sound = .vamp_gather_ready, .like = .vamp_bite_crunch, .over = -3 },
        .{ .sound = .vamp_cloud, .like = .vamp_bite_crunch, .over = 4 },
        .{ .sound = .vamp_cloud_bite, .like = .vamp_bite_crunch, .over = -1 },
        .{ .sound = .vamp_cloud_home, .like = .vamp_bite_crunch, .over = -1 },
        .{ .sound = .vamp_ward_wing, .like = .vamp_bite_crunch, .over = -5 },
        .{ .sound = .vamp_ward_dart, .like = .vamp_bite_crunch, .over = -5 },
        .{ .sound = .vamp_ward_fling, .like = .vamp_bite_crunch },
        .{ .sound = .vamp_ward_catch, .like = .vamp_bite_crunch },
        .{ .sound = .vamp_ward_full, .like = .vamp_bite_crunch, .over = 2 },
        .{ .sound = .vamp_rush, .like = .vamp_bite_crunch, .over = 6 },
        .{ .sound = .vamp_rush_tear, .like = .vamp_bite_crunch, .over = 3 },
        .{ .sound = .vamp_rush_whole, .like = .vamp_bite_crunch },
    });
}

// the shares of the page's mix (the user 2026-12-24): lu, the first over the second at least
const Over = struct { recipe.Id, recipe.Id, f32 };

test "the pirate's flag: the axe on top by the human's slam, his blows over the crew's, no bell" {
    const t = std.testing;
    try pinned(&.{.{ .sound = .flag_axe_small_3, .like = .slam, .over = 1 }});
    for ([_]Over{
        .{ .flag_axe_small_3, .flag_light_point_hit_3, 2 },
        .{ .flag_light_point_hit_1, .clank, 3 },
        .{ .flag_light_across_hit_1, .flag_crew_cut_1, 7 },
        .{ .flag_light_across_hit_2, .flag_crew_cut_2, 7 },
        .{ .flag_light_across_hit_3, .flag_crew_cut_3, 7 },
        .{ .flag_skull_off1_1, .flag_skull_swing_1, 6 },
        .{ .flag_skull_off2_2, .flag_skull_swing_2, 6 },
        .{ .flag_skull_off3_3, .flag_skull_swing_3, 6 },
        .{ .flag_charge_stage2_hold_3, .flag_charge_stage1_hold_3, 1 },
        .{ .flag_charge_stage3_hold_3, .flag_charge_stage2_hold_3, 1 },
    }) |pair| {
        const over = lufs_of(pair[0]) - lufs_of(pair[1]);
        if (over < pair[2]) std.debug.print("{t} {d:.1} over {t}\n", .{ pair[0], over, pair[1] });
        try t.expect(over >= pair[2]);
    }
    // black iron rings only until he pulls the axe out
    try t.expect(audio_sfx.bank.decoded(.flag_axe_small_3).len < audio_synth.rate * 6 / 10);
}

// the strike comes with every roll, just over it; his new level is the loudest of its family
test "the coat's sounds: the fire by the roll and the old ignite, a new level over the pickup" {
    try pinned(&.{
        .{ .sound = .boot_strike, .like = .roll, .over = 1.5 },
        .{ .sound = .boot_catch, .like = .ignite, .over = -1.5 },
        .{ .sound = .boot_through, .like = .ignite },
        .{ .sound = .level_up_2, .like = .level_up, .over = 3 },
        .{ .sound = .level_up_3, .like = .level_up, .over = 3 },
        .{ .sound = .level_up_4, .like = .level_up, .over = 3 },
        .{ .sound = .level_up_5, .like = .level_up, .over = 3 },
    });
}

// Swing, Swing, Fall: iron on a body over the air it came through, the fall no less, a heavy's no
// less than that, and what he carried upright the greatest of all
test "the bridge: its air, its blow, its fall, each greater, the carried one far over them" {
    var bad = false;
    for ([3][5]recipe.Id{
        .{
            .bridge_gives1_1, .bridge_hits1_1, .bridge_lands_1, .bridge_fells_1, .bridge_crashes_1,
        },
        .{
            .bridge_gives1_2, .bridge_hits1_2, .bridge_lands_2, .bridge_fells_2, .bridge_crashes_2,
        },
        .{
            .bridge_gives1_3, .bridge_hits1_3, .bridge_lands_3, .bridge_fells_3, .bridge_crashes_3,
        },
    }) |row| for (row[0..4], row[1..], [4]f32{ 2, -1.5, 0, 3 }) |less, more, by| {
        const over = lufs_of(more) - lufs_of(less);
        if (over > by) continue;
        std.debug.print("{t}: {d:.1} lu over {t}\n", .{ more, over, less });
        bad = true;
    };
    try std.testing.expect(!bad);
}

// a blow is as loud as it comes in: what rolls out after it would only thin it
fn front_of(sound: recipe.Id) f32 {
    const block = audio_synth.rate * 2 / 5;
    const samples = audio_sfx.bank.decoded(sound);
    const silence: [block]i16 = @splat(0);
    var loudness: Meter.Loudness = .init(audio_synth.rate, 1);
    loudness.add(samples[0..@min(samples.len, block)]);
    loudness.add(silence[0..block -| samples.len]);
    return loudness.integrated().?;
}

// Fallow: three reaps, the last the longest, then the row: nothing of the blow is as great; the
// spin climbs turn by turn and its round is a little less than the row, its breath by far
test "fallow: the blade is the least, the long reap more, the row most, the heads under it" {
    var bad = false;
    for ([_][3]recipe.Id{
        .{ .fallow_again_1, .fallow_reaps_1, .fallow_falls_1 },
        .{ .fallow_again_2, .fallow_reaps_2, .fallow_falls_2 },
        .{ .fallow_low_3, .fallow_reaps_3, .fallow_falls_3 },
        .{ .fallow_turn1_1, .fallow_turn2_1, .fallow_round_1 },
        .{ .fallow_turn1_2, .fallow_turn3_2, .fallow_round_2 },
        .{ .fallow_turn1_3, .fallow_turn4_3, .fallow_round_3 },
        .{ .fallow_clings1_3, .fallow_pops4_3, .fallow_pods_3 },
        .{ .fallow_sheds_3, .fallow_runs_3, .fallow_falls_3 },
    }) |row| for (row[0..2], row[1..]) |less, more| {
        const over = front_of(more) - front_of(less);
        if (over > 1) continue;
        std.debug.print("{t}: {d:.1} lu over {t}\n", .{ more, over, less });
        bad = true;
    };
    try std.testing.expect(!bad);
}

// Ebb and Flood: the air is the least, the stones it sends out carry the blow that meets nobody,
// the wave's fall is the greatest; which stones a take got makes it no louder
test "the moon: its air, its flood, its wave's fall, each greater, two takes alike" {
    var bad = false;
    for ([3][4]recipe.Id{
        .{ .moon_turns_1, .moon_flood_1, .moon_breaks1_1, .moon_breaks4_1 },
        .{ .moon_turns_2, .moon_flood_2, .moon_breaks1_2, .moon_breaks4_2 },
        .{ .moon_turns_3, .moon_flood_3, .moon_breaks1_3, .moon_breaks4_3 },
    }) |row| for (row[0..3], row[1..]) |less, more| {
        const over = front_of(more) - front_of(less);
        if (over > 1.5) continue;
        std.debug.print("{t}: {d:.1} lu over {t}\n", .{ more, over, less });
        bad = true;
    };
    for ([_][2]recipe.Id{
        .{ .moon_struck_1, .moon_struck_1_b }, .{ .moon_struck_2, .moon_struck_2_b },
        .{ .moon_struck_3, .moon_struck_3_b }, .{ .moon_flood_3, .moon_flood_3_b },
    }) |takes| {
        const apart = @abs(front_of(takes[0]) - front_of(takes[1]));
        if (apart < 1) continue;
        std.debug.print("{t}: {d:.1} lu off its other take\n", .{ takes[0], apart });
        bad = true;
    }
    try std.testing.expect(!bad);
}

// The Flock: the loved bells stay over what they call, who answers is the least, each level more
test "the flock: under its bell at every level, the greater call the greater run" {
    var bad = false;
    for ([3][5]recipe.Id{
        .{ .reach_bell_1, .reach_answers1_1, .reach_comes_1, .reach_flock_1, .reach_thunder_1 },
        .{ .reach_bell_2, .reach_answers1_2, .reach_comes_2, .reach_flock_2, .reach_thunder_2 },
        .{ .reach_bell_3, .reach_answers1_3, .reach_comes_3, .reach_flock_3, .reach_thunder_3 },
    }) |row| {
        for (row[1..4], row[2..]) |less, more| {
            const over = moment_of(more) - moment_of(less);
            if (over > 0) continue;
            std.debug.print("{t}: {d:.1} lu over {t}\n", .{ more, over, less });
            bad = true;
        }
        const over = moment_of(row[3]) + set_lu - moment_of(row[0]);
        if (over < 0) continue;
        std.debug.print("{t}: {d:.1} lu over its bell\n", .{ row[3], over });
        bad = true;
    }
    try std.testing.expect(!bad);
}
// a run swells: its loudest 0.4 s, looked for every 0.1 s
fn moment_of(sound: recipe.Id) f32 {
    const block = audio_synth.rate * 2 / 5;
    const samples = audio_sfx.bank.decoded(sound);
    const silence: [block]i16 = @splat(0);
    var most: f32 = -100;
    var from: usize = 0;
    while (from < samples.len) : (from += block / 4) {
        const part = samples[from..@min(samples.len, from + block)];
        var loudness: Meter.Loudness = .init(audio_synth.rate, 1);
        loudness.add(part);
        loudness.add(silence[0 .. block - part.len]);
        most = @max(most, loudness.integrated() orelse continue);
    }
    return most;
}

// what a set of words stands at (system/weapon/arm_sound.zig set_gain)
const set_lu = -3.7;

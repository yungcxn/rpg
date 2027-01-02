//! the sound effects: chip voices rendered at build time into one embedded file

const std = @import("std");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const panning = @import("engine:audio/panning.zig");
const audio_synth = @import("engine:audio/synth.zig");

pub const Set = std.EnumSet(recipe.Id);
// a world px offset this far to the side pans as far as sounds go (`widest`)
const pan_px = 140.0;
pub const widest = 0.8;
// about 3 db down (the user 2026-12-12: "the game overall is really loud")
pub const volume = 0.7;

// `dx` world px right of the listener; -`side` hard left to `side` hard right
pub fn pan_of(dx: f32) i8 {
    return panning.of_offset(dx, pan_px, widest);
}

// a source this near sounds full, past `hear_px` it is gone (a squared fall between)
const near_px = 96.0;
pub const hear_px = 288.0;

pub fn gain_of(distance: f32) u8 {
    const nearness = std.math.clamp((hear_px - distance) / (hear_px - near_px), 0, 1);
    return Mixer.gain_of(nearness * nearness);
}

test "gain: full up close, falling with the distance, gone past hear_px" {
    try std.testing.expectEqual(@as(u8, Mixer.full), gain_of(0));
    try std.testing.expectEqual(@as(u8, Mixer.full), gain_of(near_px));
    try std.testing.expect(gain_of(150) > gain_of(200) and gain_of(200) > 0);
    try std.testing.expectEqual(@as(u8, 0), gain_of(hear_px));
}

test "pan: middle at the listener, sides grow with the offset, capped" {
    try std.testing.expectEqual(@as(i8, 0), pan_of(0));
    try std.testing.expect(pan_of(-40) < 0 and pan_of(40) > 0);
    try std.testing.expectEqual(pan_of(1000), -pan_of(-1000));
    try std.testing.expectEqual(
        @as(i8, @intFromFloat(@round(widest * panning.side))),
        pan_of(1000),
    );
}

/// clips for the mixer, decoded samples for the tests and tools
pub const bank = @import("engine:audio/bank.zig").Of(recipe.Id, Encoded);

const Encoded = struct {
    pub const offsets: []const usize = &recipe.offsets;
    pub const widths: []const u8 = &recipe.widths;
    pub const data: []const u8 = @embedFile("sfx_adpcm");
};

test "every sound has samples, all short but thunder and what is named here" {
    for (std.enums.values(recipe.Id)) |sound| {
        const count = bank.decoded(sound).len;
        const long = switch (sound) {
            .thunder, .thunder_near, .tripod_wake, .lightning_strike, .glove_cut_in => true,
            .ogre_blow_3, .ogre_blow_4, .cobra_death, .demon_cold => true,
            .suit_choke_1, .suit_choke_2, .suit_choke_3 => true,
            // his last scream; the chain runs as long as he does, and on in the ground
            .berserker_death => true,
            // a last breath, a blade that has time, a neck pressed empty
            .skeleton_death, .cursed_death, .headless_death => true,
            .cursed_drinks_1, .cursed_drinks_2, .cursed_drinks_3 => true,
            // they bark as long as he waits; a pack over the hill, soot that falls to ash
            .hellhound_inside_1, .hellhound_inside_1_b, .hellhound_inside_2 => true,
            .hellhound_inside_2_b, .hellhound_inside_3, .hellhound_inside_3_b => true,
            .hellhound_outside_1, .hellhound_outside_1_b, .hellhound_outside_2 => true,
            .hellhound_outside_2_b, .hellhound_outside_3, .hellhound_outside_3_b => true,
            .hellhound_death, .imp_death => true,
            // all the steam he had left, and his iron comes down in it
            .gunslinger_bursts => true,
            // his swarm hums as long as it sits on him or flies, and leaves him one by one
            .beekeeper_sits_1, .beekeeper_sits_2, .beekeeper_sits_3, .beekeeper_sits_4 => true,
            .beekeeper_hunts, .beekeeper_searches, .beekeeper_returns => true,
            .beekeeper_death => true,
            // his rope swings as he rides, whirls before he throws, creaks over him at the end
            .cowboy_rides, .cowboy_rides_b, .cowboy_whirls, .cowboy_comes => true,
            .cowboy_waits, .cowboy_death => true,
            .lumberjack_runs_1, .lumberjack_runs_2, .lumberjack_runs_3 => true,
            .lumberjack_runs_4, .lumberjack_digs, .lumberjack_digs_torn => true,
            // his fire burns as long as it is seen, the wind blows as long as his coat changes
            .boot_strike, .boot_catch, .boot_through => true,
            .level_up_2, .level_up_3, .level_up_4, .level_up_5 => true,
            .cyborg_iron_burst_great_1, .cyborg_iron_burst_great_2 => true,
            .cyborg_iron_burst_great_3 => true,
            .cyborg_punch_load3_hold, .cyborg_punch_load4_hold, .cyborg_punch_load5_hold => true,
            .cyborg_umbrella_open_hold => true,
            .cyborg_saber_load2_hold, .cyborg_saber_load3_hold => true,
            // a bridge let fall from upright rings out
            .bridge_fells_2, .bridge_crashes_1, .bridge_crashes_2, .bridge_crashes_3 => true,
            // hooves are heard as long as the flock runs
            .reach_comes_3, .reach_flock_1, .reach_flock_2, .reach_flock_3 => true,
            .reach_thunder_2, .reach_thunder_3 => true,
            // all the stones a high wave took up roll out
            .moon_breaks2_3, .moon_breaks3_3, .moon_breaks4_3 => true,
            // a whole tower strikes the grass and rings out
            .cyborg_thrower_fell_great_2, .cyborg_thrower_fell_great_3 => true,
            .cyborg_buster_load3_hold, .cyborg_buster_load4_hold => true,
            .cyborg_buster_load5_hold => true,
            // the shock wave rolls away
            .cyborg_buster_burst_great_2, .cyborg_buster_burst_great_3 => true,
            .cyborg_rockets_full_hold, .cyborg_rockets_bang_great_3 => true,
            .flag_run_hold_1, .flag_run_hold_2, .flag_run_hold_3 => true,
            .flag_charge_stage1_hold_1, .flag_charge_stage1_hold_2 => true,
            .flag_charge_stage1_hold_3, .flag_charge_stage2_hold_2 => true,
            .flag_charge_stage2_hold_3, .flag_charge_stage3_hold_3 => true,
            // the beast draws breath once a loop
            .gun_stage1_hold, .gun_stage2_hold, .gun_stage3_hold => true,
            // iron groans under the grass as long as he holds it; its greatest blows ring out
            .anchor_run_hold, .anchor_stage1_hold, .anchor_stage2_hold => true,
            .anchor_stage3_hold, .anchor_deed3, .anchor_burst3 => true,
            // the great coin rings on, buried silver answers it out of the ground
            .cutlass_cutfull_great_3, .cutlass_head_2, .cutlass_head_3 => true,
            .cutlass_shot_3, .cutlass_shot_3_b, .cutlass_burns_great_3 => true,
            .cutlass_grave, .cutlass_lost_2, .cutlass_lost_3 => true,
            // fog closes over all of her, her broadside rolls back off the hills, a mob jeers
            .ship_hold_hold, .ship_leave3, .ship_fire3, .ship_hit2_2, .ship_hit3 => true,
            // an arm slammed down at full length, the comet, his bells, the bow's ball far off
            .captain_slam_3, .captain_land3, .captain_comet => true,
            .captain_loose_3, .captain_struck_3, .captain_bite_3, .captain_bite_3_b => true,
            // small feet run in the door as long as he pushes; who is in it knocks on
            .rotten_door_push_hold_1, .rotten_door_push_hold_2 => true,
            .rotten_door_push_hold_3, .rotten_door_crush_great_3_b => true,
            // a long blade drawn free rings on; it is leaned on as long as they hang there
            .sunk_sword_drive3_2, .sunk_sword_drive3_3, .sunk_sword_haul_great_1 => true,
            .sunk_sword_haul_great_2, .sunk_sword_haul_great_3 => true,
            .sunk_sword_bury_great_2, .sunk_sword_bury_great_3 => true,
            .sunk_sword_drive3_2_b, .sunk_sword_drive3_3_b, .sunk_sword_haul_great_1_b => true,
            .sunk_sword_haul_great_2_b, .sunk_sword_haul_great_3_b => true,
            .sunk_sword_bury_great_2_b, .sunk_sword_bury_great_3_b => true,
            .sunk_sword_lean_hold_1, .sunk_sword_lean_hold_2, .sunk_sword_lean_hold_3 => true,
            // who lies below goes on ringing
            .grave_shovel_hit3_3, .grave_shovel_fling_great_1, .grave_shovel_fling_great_2 => true,
            .grave_shovel_fling_great_3, .grave_shovel_skulls_great => true,
            .grave_shovel_hill_great_1, .grave_shovel_hill_great_2 => true,
            .grave_shovel_hill_great_3, .grave_shovel_sink_1, .grave_shovel_sink_2 => true,
            .grave_shovel_sink_3, .grave_shovel_hit3_3_b, .grave_shovel_fling_great_1_b => true,
            .grave_shovel_fling_great_2_b, .grave_shovel_fling_great_3_b => true,
            .grave_shovel_hill_great_1_b, .grave_shovel_hill_great_2_b => true,
            .grave_shovel_hill_great_3_b, .grave_shovel_sink_1_b, .grave_shovel_sink_2_b => true,
            .grave_shovel_sink_3_b => true,
            // stations go by as long as it is swung; who is let out calls on
            .old_screen_whirl_hold, .old_screen_slam_great_3, .old_screen_slam_great_3_b => true,
            // it is dragged, its fingers walk home; after a great blow it sets its joints again
            .own_arm_drag_hold_1, .own_arm_drag_hold_2, .own_arm_drag_hold_3 => true,
            .own_arm_smash_great_1, .own_arm_smash_great_2, .own_arm_smash_great_3 => true,
            .own_arm_smash_great_1_b, .own_arm_smash_great_2_b, .own_arm_smash_great_3_b => true,
            .own_arm_hurl_great_1, .own_arm_hurl_great_2, .own_arm_hurl_great_3 => true,
            .own_arm_hurl_great_1_b, .own_arm_hurl_great_2_b, .own_arm_hurl_great_3_b => true,
            .own_arm_crawl_hold_1, .own_arm_crawl_hold_2, .own_arm_crawl_hold_3 => true,
            // the warder walks behind him, doors fall shut down the corridor
            .wall_irons_hit3_3, .wall_irons_run_hold_1, .wall_irons_run_hold_2 => true,
            .wall_irons_run_hold_3, .wall_irons_slam_great_1, .wall_irons_slam_great_2 => true,
            .wall_irons_slam_great_3, .wall_irons_slam_great_1_b => true,
            .wall_irons_slam_great_2_b, .wall_irons_slam_great_3_b => true,
            .wall_irons_whirl_hold_1, .wall_irons_whirl_hold_2 => true,
            .wall_irons_whirl_hold_3, .wall_irons_land_great_1, .wall_irons_land_great_2 => true,
            .wall_irons_land_great_3, .wall_irons_land_great_1_b => true,
            .wall_irons_land_great_2_b, .wall_irons_land_great_3_b => true,
            // the rope is long, a leaf of the trap swings on; the drum rolls as long as they swing
            .drum_gallows_sway_hold_1, .drum_gallows_sway_hold_2 => true,
            .drum_gallows_sway_hold_3, .drum_gallows_land1_great_3 => true,
            .drum_gallows_land1_great_3_b, .drum_gallows_home_1, .drum_gallows_home_2 => true,
            .drum_gallows_home_1_b, .drum_gallows_home_2_b => true,
            // nails fall and roll after each great blow; it ticks as long as he pushes it
            .nail_candelabra_fell_great_2, .nail_candelabra_fell_great_3 => true,
            .nail_candelabra_fell_great_2_b, .nail_candelabra_fell_great_3_b => true,
            .nail_candelabra_blaze_great_1, .nail_candelabra_blaze_great_2 => true,
            .nail_candelabra_blaze_great_3, .nail_candelabra_blaze_great_1_b => true,
            .nail_candelabra_blaze_great_2_b, .nail_candelabra_blaze_great_3_b => true,
            .nail_candelabra_push_hold_1, .nail_candelabra_push_hold_2 => true,
            .nail_candelabra_push_hold_3, .nail_candelabra_ram_great_1 => true,
            .nail_candelabra_ram_great_2, .nail_candelabra_ram_great_3 => true,
            .nail_candelabra_ram_great_1_b, .nail_candelabra_ram_great_2_b => true,
            .nail_candelabra_ram_great_3_b, .nail_candelabra_lit_3 => true,
            .nail_candelabra_lit_3_b => true,
            // the wheat stands there and rattles; roots tear as long as he goes
            .root_plough_pull_hold_1, .root_plough_pull_hold_2, .root_plough_pull_hold_3 => true,
            .root_plough_wheat_great_1, .root_plough_wheat_great_2 => true,
            .root_plough_wheat_great_3, .root_plough_wheat_great_1_b => true,
            .root_plough_wheat_great_2_b, .root_plough_wheat_great_3_b => true,
            .root_plough_burst_great_1, .root_plough_burst_great_2 => true,
            .root_plough_burst_great_3, .root_plough_burst_great_1_b => true,
            .root_plough_burst_great_2_b, .root_plough_burst_great_3_b => true,
            // its teeth shut twice more, on nothing; its belly speaks as long as it slides
            .hungry_box_drag_hold_1, .hungry_box_drag_hold_2, .hungry_box_drag_hold_3 => true,
            .hungry_box_spit_great_2, .hungry_box_spit_great_3, .hungry_box_spit_great_2_b => true,
            .hungry_box_spit_great_3_b => true,
            // the bank goes on sliding after he lies under it
            .zombie_slam_great_3, .zombie_slam_great_3_b => true,
            // heard as long as he drags the night
            .wolf_night_drags_1, .wolf_night_drags_2, .wolf_night_drags_3 => true,
            // the ears ring on after his howl
            .wolf_howl_howls1_1, .wolf_howl_howls1_2, .wolf_howl_howls1_3 => true,
            .wolf_howl_howls2_1, .wolf_howl_howls2_2, .wolf_howl_howls2_3 => true,
            .wolf_howl_howls3_1, .wolf_howl_howls3_2, .wolf_howl_howls3_3 => true,
            // the old one of the black pond comes up, goes down and strikes, all slow
            .pond_back_1, .pond_back_2, .pond_sinks_1, .pond_sinks_2, .pond_slap => true,
            // a slack cable rings on as the car stands
            .rope_settle => true,
            // the great fires come down and roll away, the ring burns as long as he stands in it
            .alien_redarms_land_great_3, .alien_redarms_burst_great_3 => true,
            .alien_redarms_ring_hold_1, .alien_redarms_ring_hold_2 => true,
            .alien_redarms_ring_hold_3 => true,
            // the buried murmur as long as the hedge is near
            .hedge_idle_hold => true,
            // the wall of light hums as long as he is near
            .cyborg_holo_hum_hold => true,
            // what the wind does at the shore comes and goes with it
            .air_coast_sand, .air_coast_sand_b, .air_coast_chop, .air_coast_chop_b => true,
            .air_coast_tower, .air_harbour_roll, .air_harbour_roll_b, .air_falls_boom => true,
            else => false,
        };
        const most: usize =
            if (long) audio_synth.rate * 9 / 2 else audio_synth.rate * 11 / 10;
        try std.testing.expect(count > 0 and count < most);
    }
}

test "held notes play at their pitch: goertzel power beats a semitone either side" {
    const Meter = @import("engine:dev/Meter.zig");
    const Note = struct { sound: recipe.Id, from: f32, to: f32, hz: f32 };
    const notes = [_]Note{
        .{ .sound = .pickup, .from = 0.06, .to = 0.3, .hz = recipe.c6 * 1.335 },
        .{ .sound = .bag_open, .from = 0, .to = 0.04, .hz = recipe.a5 },
        .{ .sound = .bag_open, .from = 0.04, .to = 0.11, .hz = recipe.e6 },
        .{ .sound = .bag_close, .from = 0, .to = 0.04, .hz = recipe.e6 },
        .{ .sound = .bag_close, .from = 0.04, .to = 0.11, .hz = recipe.a5 },
        .{ .sound = .respawn, .from = 0, .to = 0.08, .hz = 660 },
        .{ .sound = .respawn, .from = 0.08, .to = 0.16, .hz = 440 },
        .{ .sound = .respawn, .from = 0.24, .to = 0.44, .hz = 880 },
        .{ .sound = .drip, .from = 0.03, .to = 0.05, .hz = 3000 },
        .{ .sound = .crab_clink, .from = 0.02, .to = 0.2, .hz = 1175 },
    };
    // the shortest note (drip, 20 ms) still clears it
    const least_margin = 8;
    for (notes) |note| {
        const from: usize = @intFromFloat(note.from * audio_synth.rate);
        const to: usize = @intFromFloat(note.to * audio_synth.rate);
        const part = bank.decoded(note.sound)[from..to];
        const margin = Meter.pitch_margin(part, note.hz, audio_synth.rate);
        try std.testing.expect(margin > least_margin);
    }
}

// the ms into a sound each click is counted at (fed in 1 ms blocks; the meter judges a block
// once the blocks after it are in, so a count lands a few ms late)
fn print_clicks_at(samples: []const i16, silence: []const i16) void {
    const Meter = @import("engine:dev/Meter.zig");
    const block = audio_synth.rate / 1000;
    var meter: Meter = .init(audio_synth.rate, 1);
    meter.add(silence);
    var counted: u64 = 0;
    var at: usize = 0;
    while (at < samples.len + silence.len) : (at += block) {
        const end = @min(at + block, samples.len);
        if (at < samples.len) meter.add(samples[at..end]) else meter.add(silence[0..block]);
        const now = meter.result().clicks;
        if (now > counted) std.debug.print(" {d}", .{at / block});
        counted = now;
    }
    std.debug.print("\n", .{});
}

test "every sound is click free by the meter, its tail into silence too, the crackle capped" {
    const Meter = @import("engine:dev/Meter.zig");
    const silence: [audio_synth.rate / 50]i16 = @splat(0);
    var clicking: usize = 0;
    for (std.enums.values(recipe.Id)) |sound| {
        // low clocked noise steps (the change, rumble) read as lone clicks to the meter; the user
        // wants the crackle (2026-12-03), capped at its decoded count (2026-12-18)
        const crackle: u64 = switch (sound) {
            .morph_in => 5,
            .thunder => 4,
            .thunder_near => 19,
            // folds of a big throat slam shut one by one, bones knock: the voices he picked by
            // ear (2026-12-24), each at its count
            .ogre_notice => 22,
            .ogre_belly, .ogre_belly_b, .ogre_blow_3 => 5,
            .ogre_blow_4 => 6,
            .ogre_throw, .ogre_blow_2, .ogre_sinks => 1,
            .cobra_coil_4, .cobra_bare_b => 2,
            .cobra_glide_4, .cobra_bare, .cobra_death => 1,
            // his folds tear, teeth meet the trunk: picked by ear (2026-12-25)
            .berserker_roar_3_b, .berserker_hacks_1, .berserker_hacks_2 => 1,
            .lumberjack_bites, .lumberjack_crawls_torn => 1,
            // her bodice creaks and tears thread by thread, picked by ear (2026-12-26)
            .hag_breath_3, .hag_caught => 1,
            // hoarse throats slam shut bark by bark, dry, no hide before them: picked by ear, and
            // teeth in meat (2026-12-26)
            .hellhound_outside_1 => 5,
            .hellhound_outside_1_b, .hellhound_outside_2_b => 3,
            .hellhound_outside_2, .hellhound_outside_3 => 2,
            .hellhound_coils_ajar_b, .hellhound_bites => 1,
            // teeth and wet throats, the old one bites to the bone; the rope's coils fall on each
            // other: picked by ear (2026-12-26)
            .wolves_bites_old => 3,
            .wolves_calls_1_b, .wolves_calls_3, .wolves_leaps_young, .wolves_death => 1,
            .wolves_crash_1_young, .wolves_crash_2_young, .wolves_crash_3_young => 1,
            .wolves_crash_1_old, .cowboy_coils => 1,
            .demon_bursts => 7,
            .demon_lit_5 => 4,
            .demon_lit_4, .demon_hurl_c => 3,
            .demon_lit_3, .demon_gather, .demon_hurl_b => 1,
            // a bomb's front bursts out of the grass, a seal's nose claps shut, brass seats on
            // brass: picked by ear (2026-12-27)
            .captain_lash_3 => 4,
            .captain_slam_3, .captain_land2_3 => 2,
            .captain_stab_3, .captain_arm_2, .captain_arm_3, .captain_raise_3 => 1,
            .captain_land_2, .captain_land_3, .captain_land2_1, .captain_land2_2 => 1,
            .captain_land3, .captain_comet => 1,
            // the click that runs along the staff as it leaps, picked by ear (2026-12-24)
            .cyborg_staff_jump_3 => 1,
            // the coil's arcs snap, picked by ear (2026-12-24)
            .cyborg_iron_forged_3 => 25,
            .cyborg_iron_set_3 => 2,
            .cyborg_iron_line_3, .cyborg_iron_load1_3 => 1,
            // the field driven hard as a blow bursts on it, picked by ear (2026-12-24)
            .cyborg_umbrella_last_great_2 => 5,
            .cyborg_umbrella_last_great_3 => 4,
            .cyborg_umbrella_hit3_3 => 2,
            .cyborg_umbrella_hit3_3_b => 1,
            .cyborg_umbrella_blocked_2, .cyborg_umbrella_blocked_3 => 1,
            // the teeth of the crusher's ratchet, picked by ear (2026-12-24)
            .cyborg_thrower_swing_1, .cyborg_thrower_stop_2 => 1,
            .cyborg_thrower_rim_2, .cyborg_thrower_rim_3 => 2,
            // hard fronts of the cut and of a rocket's blast, picked by ear (2026-12-24)
            .cyborg_rockets_bang_3 => 3,
            .cyborg_rockets_cut_3 => 2,
            .cyborg_rockets_bang_3_b => 1,
            .cyborg_thrower_fall_2 => 4,
            .cyborg_thrower_fall_3 => 5,
            // the crank's ratchet and glowing crumbs that patter down, picked by ear (2026-12-24)
            .cyborg_buster_load1 => 3,
            .cyborg_buster_grit_1, .cyborg_buster_grit_3 => 1,
            // the rumble of the ridge he digs, picked by ear (2026-12-24)
            .cyborg_drill_below_hold => 2,
            // a foe heaved up on the live blade, picked by ear (2026-12-24)
            .cyborg_saber_heave_2, .cyborg_saber_heave_3 => 1,
            // hard fronts of the flag's dry things, picked by ear (2026-12-24)
            .flag_charge_stage2_3, .flag_skull_off1_2, .flag_rise_pike_2 => 1,
            .flag_crew_cut_2, .flag_go_rags_2 => 1,
            // his hide creaks slip by slip, roots and cords snap, picked by ear (2026-12-25)
            .wolf_claws_rears_3 => 10,
            .wolf_claws_rears_2 => 9,
            .wolf_claws_rears_1 => 7,
            .wolf_claws_sinks_2 => 6,
            .wolf_claws_rises2_3, .wolf_claws_sinks_3 => 5,
            .wolf_claws_sinks_1 => 4,
            .wolf_claws_rises2_2 => 3,
            .wolf_claws_fall1_3, .wolf_claws_loose_3 => 2,
            .wolf_claws_fall1_2,
            .wolf_claws_fall2_2,
            .wolf_claws_fall2_3,
            .wolf_claws_fall3_3,
            .wolf_claws_light1_3_b,
            .wolf_claws_rises1_3,
            .wolf_claws_rises2_1,
            .wolf_claws_stays4_3,
            => 1,
            // the old ones of his pack growl pulse by pulse: the picked set stands just under the
            // meter's line, dry, without its room, just over it (2026-12-25)
            .wolf_ring_strikes2_3 => 15,
            .wolf_ring_strikes3_3 => 9,
            .wolf_ring_closes3_3 => 8,
            .wolf_ring_closes1_3 => 7,
            .wolf_ring_strikes1_3 => 4,
            .wolf_ring_springs_3, .wolf_ring_shoves_3 => 2,
            .wolf_ring_calls_3, .wolf_ring_breaks_3 => 1,
            // his night tears shut, iron teeth meet, picked by ear (2026-12-24)
            .wolf_jaw_digs_3 => 5,
            .wolf_night_rakes3_3 => 4,
            .wolf_night_rakes1_3,
            .wolf_night_rakes2_3,
            .wolf_night_rakes3_2,
            .wolf_night_drags_3,
            .wolf_night_calls_3,
            .wolf_night_closes_3,
            .wolf_night_gathers3_2,
            .wolf_night_gathers3_3,
            .wolf_night_throws_3,
            .wolf_jaw_digs_2,
            .wolf_jaw_snaps1_2,
            => 2,
            .wolf_night_closes_1,
            .wolf_night_closes_2,
            .wolf_night_gathers1_3,
            .wolf_night_gathers2_2,
            .wolf_night_gathers2_3,
            .wolf_night_throws_1,
            .wolf_night_throws_2,
            .wolf_jaw_winds1_3,
            .wolf_jaw_winds3_2,
            .wolf_jaw_snaps1_1,
            .wolf_jaw_snaps1_3,
            .wolf_jaw_snaps2_1,
            .wolf_jaw_snaps3_3,
            => 1,
            // the tree's wood cracks, picked by ear (2026-12-24)
            .wolf_tree_plants_3 => 3,
            .wolf_tree_takes_3 => 2,
            .wolf_tree_pounds2_2,
            .wolf_tree_pounds2_3,
            .wolf_tree_loads3_1,
            .wolf_tree_loads3_2,
            .wolf_tree_loads3_3,
            .wolf_tree_shoves_3,
            .wolf_tree_falls_3,
            .wolf_tree_lands_2,
            => 1,
            // the change of weapon: cords, roots and rust give way, picked by ear (2026-12-25)
            .wolf_swap_ring_there_3,
            => 10,
            .wolf_swap_tree_pull2_2,
            => 4,
            .wolf_swap_tree_pull3_3,
            .wolf_swap_ring_call_3,
            => 3,
            .wolf_swap_night_run_3,
            .wolf_swap_tree_drop_3,
            .wolf_swap_bone_out_1,
            => 2,
            .wolf_swap_claws_drop1_3,
            .wolf_swap_claws_drop2_1,
            .wolf_swap_claws_drop2_2,
            .wolf_swap_claws_drop2_3,
            .wolf_swap_night_coat_2,
            .wolf_swap_night_coat_3,
            .wolf_swap_jaw_shut_3,
            .wolf_swap_jaw_open_1,
            .wolf_swap_jaw_open_2,
            .wolf_swap_jaw_open_3,
            .wolf_swap_tree_pull1_1,
            .wolf_swap_tree_pull1_3,
            .wolf_swap_tree_pull2_3,
            .wolf_swap_bone_out_2,
            .wolf_swap_claws_spark_2,
            .wolf_swap_claws_spark_3,
            => 1,
            // joints crack and his back tears, picked by ear (2026-12-25)
            .wolf_change_tears2_3 => 3,
            .wolf_change_bends_2, .wolf_change_bends_3 => 2,
            .wolf_change_cramps3_3,
            .wolf_change_bursts_3,
            .wolf_change_lands_1,
            .wolf_change_lands_3,
            .wolf_change_roars_2,
            .wolf_change_opens_3,
            .wolf_change_tears1_2,
            .wolf_change_tears1_3,
            => 1,
            // the lens ticks awake, picked by ear (2026-12-26)
            .cyborg_change_lens => 3,
            // two pipes out of tune beat, hands strain on cloth, picked by ear (2026-12-26)
            .alien_change_strain_3 => 6,
            .alien_redarms_burst_great_3 => 3,
            .alien_redarms_feed_hold_1, .alien_redarms_feed_hold_2 => 2,
            .alien_redarms_hit3_3_b, .alien_redarms_grow2_2, .alien_redarms_leap_3 => 1,
            // teeth on dry bone, knuckles crack: the picked set stands just under the meter's line,
            // dry, without its room, just over it (2026-12-25)
            .wolf_bone_gnaws_3 => 8,
            .wolf_bone_tugs3_3, .wolf_bone_heaves_1, .wolf_bone_arm_1 => 2,
            .wolf_bone_chips1_3,
            .wolf_bone_chips2_3,
            .wolf_bone_gnaws_2,
            .wolf_bone_sinks_2,
            .wolf_bone_tugs2_1,
            .wolf_bone_heaves_2,
            .wolf_bone_arm_2,
            .wolf_bone_arm_3,
            => 1,
            // rust lets go in jerks under the bow, as picked on the page; a hum begins in the midst
            // of its wave (2026-12-27)
            .anchor_stage2_3 => 6,
            .anchor_bite_2, .anchor_bite_3, .anchor_land_3 => 2,
            .anchor_run_hold, .anchor_stage2_hold => 2,
            .anchor_lift_3, .anchor_stage3 => 1,
            // iron rings backwards into its strike, a pistol tumbles, plates fall: picked by ear
            // (2026-12-27)
            .cutlass_plates_3 => 3,
            .cutlass_plates_2, .cutlass_burns_3, .cutlass_thrown_3_b => 2,
            .cutlass_plates_1, .cutlass_burns_2, .cutlass_part2_3, .cutlass_knee_3 => 1,
            .cutlass_out_1, .cutlass_out_3, .cutlass_thrown_3, .cutlass_thrown_2_b => 1,
            // sticks on a dry skin, steel on her rail, a raw throat, as picked (2026-12-27)
            .ship_leave2, .ship_leave3 => 2,
            .ship_stage3, .ship_hit2_2 => 1,
            // he coughs the sea up, silver tips over onto its rim: as picked (2026-12-27)
            .pirate_cough3 => 2,
            .pirate_cough1, .pirate_walk_tip => 1,
            // one of the droplets round the great drop strikes hard (2026-12-28)
            .pirate_hole_drop3 => 1,
            // the board lets go, as picked (2026-12-31)
            .rotten_door_blow_great_1, .rotten_door_blow_great_3 => 1,
            .rotten_door_blow_great_1_b, .rotten_door_blow_great_3_b => 1,
            // single clods strike late in the slide, as picked (2026-12-31)
            .zombie_slam_great_2_b => 2,
            .zombie_slam_great_3_b => 1,
            // a word tears its cone, a key is still sending: as picked (2026-12-31)
            .old_screen_go_great_3_b => 9,
            .old_screen_out3_1 => 7,
            .old_screen_out3_1_b, .old_screen_ran_1_b => 4,
            .old_screen_picture_1_b, .old_screen_out3_3, .old_screen_out3_3_b => 3,
            .old_screen_claw_1_b, .old_screen_go_great_3, .old_screen_apart_3_b => 3,
            .old_screen_whirl_hold, .old_screen_out2_1, .old_screen_out2_1_b => 2,
            .old_screen_go_great_2_b, .old_screen_step_1_b, .old_screen_in_3 => 2,
            .old_screen_hit1_3, .old_screen_hit2_3, .old_screen_hit2_3_b => 1,
            .old_screen_slow_3, .old_screen_slam_great_3, .old_screen_slam_great_3_b => 1,
            .old_screen_picture_1, .old_screen_out1_3, .old_screen_out3_2_b => 1,
            .old_screen_claw_1, .old_screen_claw_3, .old_screen_claw_3_b => 1,
            .old_screen_take_1_b, .old_screen_go_great_1, .old_screen_go_great_1_b => 1,
            .old_screen_step_1, .old_screen_step_3, .old_screen_step_2_b => 1,
            .old_screen_step_3_b, .old_screen_ran_1, .old_screen_ran_3 => 1,
            .old_screen_ran_2_b, .old_screen_apart_1_b => 1,
            // joints crack one by one, as picked (2026-12-31)
            .own_arm_reach_2, .own_arm_ram_2_b, .own_arm_ram_3_b => 1,
            .own_arm_climb1_3_b, .own_arm_let_3, .own_arm_sling_3_b => 1,
            .own_arm_flung_2, .own_arm_lift_1_b, .own_arm_hurl_great_1 => 1,
            .own_arm_hurl_great_2, .own_arm_hurl_great_2_b => 1,
            // dry ears and roots crackle, two loops begin loud: as picked (2026-12-31)
            .root_plough_wheat_great_1_b, .root_plough_straw_2 => 4,
            .root_plough_pull_hold_2, .root_plough_wheat_great_3, .root_plough_straw_1 => 3,
            .root_plough_straw_2_b, .root_plough_burst_great_1, .root_plough_burst_great_1_b => 3,
            .hungry_box_drag_hold_2, .hungry_box_drag_hold_3, .drum_gallows_sway_hold_1 => 2,
            .drum_gallows_sway_hold_2, .drum_gallows_sway_hold_3, .root_plough_pull_hold_1 => 2,
            .root_plough_wheat_great_2_b, .root_plough_wheat_great_3_b, .root_plough_straw_3 => 2,
            .root_plough_straw_1_b => 2,
            .root_plough_tear_1_b, .root_plough_heel_b, .root_plough_wheat_great_2 => 1,
            .root_plough_in_1, .root_plough_in_2, .root_plough_in_3, .root_plough_in_2_b => 1,
            .root_plough_in_3_b, .root_plough_straw_3_b, .root_plough_burst_great_2 => 1,
            .root_plough_burst_great_3, .root_plough_burst_great_3_b => 1,
            // wood in him gives once as he rises, as he pulls: as picked (2026-12-31)
            .old_wound_rise_2, .old_wound_rise_3, .old_wound_grip_1 => 1,
            // his throat slaps shut, picked by ear (2026-12-25)
            .wolf_howl_growls1_3,
            .wolf_howl_growls2_2,
            .wolf_howl_growls2_3,
            .wolf_howl_growls3_3,
            .wolf_howl_barks_3,
            => 1,
            else => 0,
        };
        var meter: Meter = .init(audio_synth.rate, 1);
        meter.add(&silence);
        meter.add(bank.decoded(sound));
        meter.add(&silence);
        const clicks = meter.result().clicks;
        if (clicks <= crackle) continue;
        std.debug.print("{t}: {d} clicks, ms:", .{ sound, clicks });
        print_clicks_at(bank.decoded(sound), &silence);
        clicking += 1;
    }
    try std.testing.expectEqual(0, clicking);
}

const snr_floor_db = 21.0;
const noise_floor_db = 20.0;

// every fourth sound from the `first` on: in four tests, over four cores
fn survives(first: usize) !void {
    const gpa = std.testing.allocator;
    var worst: f64 = std.math.inf(f64);
    @setEvalBranchQuota(10_000);
    const sounds = std.enums.values(recipe.Id);
    var at = first;
    while (at < sounds.len) : (at += 4) {
        const sound = sounds[at];
        const made = recipe.sounds.getPtrConst(sound);
        const pcm = try gpa.alloc(i16, made.samples());
        defer gpa.free(pcm);
        const mix = try gpa.alloc(f32, pcm.len);
        defer gpa.free(mix);
        try made.render(gpa, mix, pcm);
        var signal: f64 = 0;
        var noise: f64 = 0;
        for (pcm, bank.decoded(sound)) |rendered, coded| {
            const sample: f64 = @floatFromInt(rendered);
            const err = sample - @as(f64, @floatFromInt(coded));
            signal += sample * sample;
            noise += err * err;
        }
        const snr = 10 * std.math.log10(signal / @max(noise, 1));
        // nothing but arcs, nothing but breath: noise to the codec, its error under it
        const arcs = sound == .cyborg_iron_spark_1 or sound == .cyborg_iron_spark_2 or
            sound == .cyborg_iron_spark_3;
        const noise_alone = arcs or sound == .pirate_falls;
        if (noise_alone and snr > noise_floor_db) continue;
        if (snr <= snr_floor_db) std.debug.print("{t}: snr {d:.1} db\n", .{ sound, snr });
        worst = @min(worst, snr);
    }
    try std.testing.expect(worst > snr_floor_db);
}

test "every sound survives the codec: snr against its render above the floor, 1 of 4" {
    try survives(0);
}
test "every sound survives the codec: snr against its render above the floor, 2 of 4" {
    try survives(1);
}
test "every sound survives the codec: snr against its render above the floor, 3 of 4" {
    try survives(2);
}
test "every sound survives the codec: snr against its render above the floor, 4 of 4" {
    try survives(3);
}

test {
    _ = @import("test_mix.zig");
}

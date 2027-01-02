//! the game's sounds as chip segment recipes, collected into the build's sfx set

const std = @import("std");
const audio_synth = @import("engine:audio/synth.zig");
const layered = @import("engine:audio/layered.zig");
const recipe_mob_special = @import("recipe/mob/special.zig");
const recipe_mob_banger = @import("recipe/mob/banger.zig");
const recipe_mob_pigeonhole = @import("recipe/mob/pigeonhole.zig");
const recipe_mob_collie = @import("recipe/mob/collie.zig");
const recipe_mob_tripod = @import("recipe/mob/tripod.zig");
const world_place = @import("recipe/world/place.zig");
const recipe_mob_crab = @import("recipe/mob/crab.zig");
const recipe_form_wolf = @import("recipe/form/wolf.zig");
const recipe_form_cyborg = @import("recipe/form/cyborg.zig");
const recipe_form_vampire = @import("recipe/form/vampire.zig");
const recipe_form_vampire_bats = @import("recipe/form/vampire/bats.zig");
const recipe_form_vampire_vein = @import("recipe/form/vampire/vein.zig");
const recipe_form_vampire_shadow = @import("recipe/form/vampire/shadow.zig");
const recipe_form_vampire_bloodslash = @import("recipe/form/vampire/bloodslash.zig");
const recipe_weapon_moon = @import("recipe/weapon/moon.zig");
const recipe_weapon_fallow = @import("recipe/weapon/fallow.zig");
const recipe_weapon_dreck = @import("recipe/weapon/dreck.zig");
const recipe_weapon_shears = @import("recipe/weapon/shears.zig");
const recipe_weapon_boulderhead = @import("recipe/weapon/boulderhead.zig");
const recipe_weapon_reach = @import("recipe/weapon/reach.zig");
const recipe_weapon_glowy = @import("recipe/weapon/glowy.zig");
const recipe_weapon_wellchain = @import("recipe/weapon/wellchain.zig");
const recipe_weapon_kittygun = @import("recipe/weapon/kittygun.zig");
const recipe_weapon_ebur = @import("recipe/weapon/ebur.zig");
const recipe_mob = @import("recipe/mob.zig");
const mob_shield = @import("recipe/mob/shield.zig");
const recipe_weapon_hedgecutter = @import("recipe/weapon/hedgecutter.zig");
const scroll_status = @import("recipe/scroll/status.zig");
const scroll_fire = @import("recipe/scroll/fire.zig");
const scroll_thunder = @import("recipe/scroll/thunder.zig");
const scroll_glove = @import("recipe/scroll/glove.zig");
const recipe_world_cloud = @import("recipe/world/cloud.zig");
const recipe_weapon = @import("recipe/weapon.zig");
const ui = @import("recipe/ui.zig");
const recipe_item = @import("recipe/item.zig");
const recipe_card = @import("recipe/card.zig");
const world_object = @import("recipe/world/object.zig");
const people = @import("recipe/world/people.zig");
const world_touch = @import("recipe/world/touch.zig");
const speech = @import("recipe/speech.zig");
const recipe_player = @import("recipe/player.zig");
const part = @import("recipe/part.zig");
const recipe_combo = @import("recipe/combo.zig");

const Seg = audio_synth.Segment;
pub const a5 = part.a5;
pub const c6 = part.c6;
pub const e6 = part.e6;
pub const voice_hz = speech.voice_hz;
pub const tripod_whine_rise = recipe_mob_tripod.tripod_whine_rise;
pub const tripod_blink = recipe_mob_tripod.tripod_blink;
pub const tripod_whine_last = recipe_mob_tripod.tripod_whine_last;
pub const crab_spin_windup = recipe_mob_crab.crab_spin_windup;
pub const crab_spin_active = recipe_mob_crab.crab_spin_active;
pub const crab_cap_lands = recipe_mob_crab.crab_cap_lands;

// a file of `self_named` names its ids itself: they follow these, in its order (`Id`)
// its recipe is a decl of that name in one family file (segments checks both ways); kept by
// hand: the ambience's jitter seeds by an Id's index (kb sound)
const Kept = enum {
    step,
    step_b,
    step_path,
    step_path_b,
    step_sand,
    step_sand_b,
    step_wood,
    step_wood_b,
    roll,
    swing,
    thwack,
    clink,
    tired,
    mob_beep,
    mob_whine,
    mob_lunge,
    clank,
    sizzle_hit,
    swing_glowy,
    swing_flick,
    swing_whirl,
    swing_late,
    glowy_flick,
    glowy_whirl,
    glowy_late,
    bolt,
    bolt_hit,
    nova,
    parry_ting,
    parry_ting_body,
    parry_blend,
    parry_blend_body,
    parry_shwing,
    parry_shwing_body,
    scrap,
    claw,
    rake,
    howl,
    morph_in,
    morph_out,
    vamp_in_heart,
    vamp_in_breath,
    vamp_in_creak,
    vamp_in_flash,
    vamp_in_flare,
    vamp_in_swell,
    vamp_in_eyes,
    vamp_in_hiss,
    vamp_out_fold,
    vamp_out_flash,
    vamp_out_sigh,
    vamp_out_heart,
    mob_down,
    plate_crack,
    plate_snap,
    pickup,
    page,
    voice_a,
    voice_e,
    voice_i,
    voice_o,
    voice_u,
    voice_stop,
    voice_hiss,
    voice_hum,
    chirp,
    chirp_static,
    dish_tone,
    dish_hiss,
    read,
    bag_open,
    bag_close,
    switch_item,
    hurt,
    eat,
    respawn,
    clunk,
    buzz,
    splash,
    lift,
    throw,
    thud,
    shatter,
    rustle,
    hop,
    bucket,
    flare_strike,
    slowheal,
    bait_drop,
    bait_swat,
    spark,
    water,
    creak,
    ping,
    drip,
    thunder,
    thunder_near,
    step_wet,
    step_wet_b,
    crab_skitter,
    crab_skitter_b,
    crab_clack,
    crab_clack_b,
    crab_whirr,
    crab_clink,
    mob_clash,
    crab_ring,
    wolf_paw_grass,
    wolf_paw_path,
    wolf_paw_sand,
    wolf_paw_wood,
    wolf_paw_wet,
    wolf_scrabble,
    wolf_growl,
    wolf_scrape,
    wolf_rip,
    wolf_yelp,
    wolf_whine,
    wolf_pant,
    wolf_breath_in,
    wolf_breath_out,
    wolf_torn,
    wolf_roar,
    tripod_step,
    tripod_step_b,
    tripod_spot,
    tripod_plant,
    tripod_tick,
    tripod_whine,
    tripod_crack,
    tripod_lost,
    tripod_cool,
    tripod_cock,
    tripod_stab,
    tripod_fold,
    tripod_unfold,
    tripod_wake,
    tripod_death,
    collie_whistle,
    collie_tell,
    collie_snap,
    collie_gather,
    collie_gallop,
    collie_trot,
    collie_trot_b,
    banger_hiss,
    banger_bang,
    banger_vent,
    banger_kick,
    banger_stomp,
    banger_ring,
    level_up,
    heart_piece,
    skilltree_knock,
    skilltree_rise,
    skilltree_breath,
    sleeve_crinkle,
    card_snap,
    soul_break,
    home_freeze,
    home_rewind,
    home_snap,
    grazer_skid,
    grazer_lost,
    wheel_roll,
    slam,
    banger_turn,
    tripod_slip,
    collie_bump,
    pigeon_catch,
    pigeon_file,
    pigeon_jam,
    cyborg_dash,
    moon_clink,
    mist_hiss,
    fallow_reap,
    fallow_back,
    fallow_hook,
    fallow_dash,
    fallow_hit,
    fallow_clink,
    poison_hiss,
    sap_drip,
    dreck_shiv,
    dreck_shiv_low,
    dreck_rip,
    dreck_twist,
    dreck_drag,
    dreck_hit,
    dreck_clink,
    gunk_take,
    gunk_misfire,
    shears_snip,
    shears_snip_off,
    shears_snap,
    shears_shear,
    shears_run,
    shears_hit,
    shears_back,
    shears_grip,
    shears_clink,
    shears_stun,
    boulderhead_swing,
    boulderhead_back,
    boulderhead_crush,
    boulderhead_crush_land,
    boulderhead_spin,
    boulderhead_drop,
    boulderhead_quake,
    boulderhead_spike,
    boulderhead_crack_wall,
    boulderhead_grind,
    boulderhead_reel,
    boulderhead_hit,
    boulderhead_clink,
    wall_slam,
    reach_jab,
    reach_thrust,
    reach_level,
    reach_hook,
    reach_rake,
    reach_hop,
    reach_land,
    reach_stab,
    reach_pierce,
    reach_shove,
    reach_bell_1,
    reach_bell_2,
    reach_bell_3,
    reach_catch,
    reach_clink,
    wellchain_lash,
    wellchain_back,
    wellchain_whirl,
    wellchain_cast,
    wellchain_reel,
    wellchain_slam,
    wellchain_slam_land,
    wellchain_hook,
    wellchain_leap,
    wellchain_hit,
    wellchain_clink,
    chaff_whisk,
    sniff,
    lock_scatter,
    long_collapse,
    hedge_rise,
    thorn_snag,
    hedge_wither,
    burn_crackle,
    charge_zap,
    fire_ball_throw,
    ignite,
    inferno_throw,
    inferno_blast,
    inferno_ready,
    strike_call,
    thunder_ready,
    lightning_strike,
    fire_ball_hit,
    circle_on,
    circle_off,
    circle_burn,
    fork_crackle,
    princess_gasp,
    princess_swish,
    princess_step,
    leaf_land,
    drop_land,
    spark_land,
    blade_ready,
    glowy_throw,
    glowy_spin,
    glowy_stick,
    glowy_wall,
    glowy_recall,
    glowy_catch,
    glowy_catch_cut,
    glowy_fire_swing_2,
    glowy_fire_swing_3,
    glowy_fire_flick_2,
    glowy_fire_flick_3,
    glowy_fire_whirl_2,
    glowy_fire_whirl_3,
    glowy_fire_late_2,
    glowy_fire_late_3,
    glowy_fire_throw_2,
    glowy_fire_throw_3,
    glowy_fire_spin_2,
    glowy_fire_spin_3,
    reach_tap_1,
    reach_tap_2,
    reach_tap_3,
    reach_ring_1,
    reach_ring_2,
    reach_ring_3,
    fallow_sap_fling,
    fallow_squirt,
    fallow_glass_sing,
    fallow_glass_crack,
    dreck_hole_whistle,
    dreck_rust_crumble,
    dreck_rot_whistle,
    dreck_rot_tear,
    shears_needle_zing,
    shears_needle_prick,
    shears_spring_sproing,
    shears_spring_snap,
    boulder_hoop_rattle,
    boulder_hoop_clang,
    boulder_mill_grind,
    boulder_mill_crunch,
    chain_tines_jingle,
    chain_tines_bite,
    chain_magnet_hum,
    chain_magnet_clunk,
    glowy_gleam_2,
    glowy_gleam_3,
    reach_ding,
    reach_dang,
    reach_dong,
    kitty_raise,
    kitty_bullet,
    kitty_blast,
    kitty_slug,
    kitty_round_hit,
    kitty_pellet_hit,
    kitty_slug_hit,
    kitty_rake,
    kitty_hiss_1,
    kitty_hiss_2,
    kitty_hiss_3,
    kitty_growl_1,
    kitty_growl_2,
    kitty_growl_3,
    kitty_yowl_1,
    kitty_yowl_2,
    kitty_yowl_3,
    kitty_chirp_1,
    kitty_chirp_2,
    kitty_chirp_3,
    kitty_purr_1,
    kitty_purr_2,
    kitty_purr_3,
    glove_dart,
    glove_load,
    glove_slap,
    glove_slap_back,
    glove_flick,
    glove_glint,
    glove_stack,
    glove_armed,
    glove_clap_in,
    glove_clap,
    glove_up,
    glove_count_1,
    glove_count_2,
    glove_count_3,
    glove_lift,
    glove_stomp_0,
    glove_stomp_1,
    glove_stomp_2,
    glove_stomp_full,
    glove_rubble,
    glove_cut_in,
    glove_form,
    glove_no,
    dreck_plunge,
    dreck_screech,
    dreck_clinch,
    dreck_grab,
    dreck_hamstring,
    dreck_snap,
    dreck_rise,
    dreck_run,
    dreck_shove,
    gunk_full,
    combo_step,
    combo_end,
    ebur_nock,
    ebur_tense,
    ebur_glint_2,
    ebur_glint_3,
    ebur_breath_1,
    ebur_breath_2,
    ebur_breath_3,
    ebur_ready_1,
    ebur_ready_2,
    ebur_ready_3,
    ebur_string_1,
    ebur_string_2,
    ebur_string_3,
    ebur_heavy_1,
    ebur_heavy_2,
    ebur_heavy_3,
    ebur_perfect_1,
    ebur_perfect_2,
    ebur_perfect_3,
    ebur_fly,
    ebur_fly_light,
    ebur_rush,
    ebur_rush_ember,
    ebur_rush_light,
    ebur_bolt,
    ebur_bolt_ember,
    ebur_bolt_light,
    ebur_hit,
    ebur_hit_ember,
    ebur_hit_light,
    ebur_pierce_hit,
    ebur_pierce_hit_ember,
    ebur_pierce_hit_light,
    ebur_wall,
    ebur_wall_light,
    lantern_set,
    lantern_lift,
    vamp_rake,
    vamp_rake_hit,
    vamp_bite_coil,
    vamp_bite_leap,
    vamp_bite_crunch,
    vamp_bite_chew_a,
    vamp_bite_chew_b,
    vamp_bite_chew_c,
    vamp_bite_gulp,
    vamp_bite_shove,
    vamp_pull,
    vamp_grip_taut,
    vamp_grip_snap,
    vamp_grip_burst,
    vamp_mist,
    vamp_lash,
    vamp_lash_crack,
    vamp_vein_root,
    vamp_vein_pump,
    vamp_vein_wake,
    vamp_vein_snap,
    vamp_vein_dry,
    vamp_haul_yank,
    vamp_haul_slam,
    vamp_tear_strain,
    vamp_tear_rip,
    vamp_reel_spin,
    vamp_reel_stage,
    vamp_reel_full,
    vamp_reel_sweep,
    vamp_reel_slack,
    vamp_bats_in,
    vamp_bats_off,
    vamp_flick,
    vamp_nip,
    vamp_sip,
    vamp_gather,
    vamp_gather_ready,
    vamp_cloud,
    vamp_cloud_bite,
    vamp_cloud_home,
    vamp_ward_wing,
    vamp_ward_dart,
    vamp_ward_fling,
    vamp_ward_catch,
    vamp_ward_full,
    vamp_rush,
    vamp_rush_tear,
    vamp_rush_whole,
    vamp_blood_paid,
    vamp_blade_over,
    vamp_blade_thrust,
    vamp_blade_cut,
    vamp_forge_open,
    vamp_forge_grow,
    vamp_forge_full,
    vamp_forge_shot,
    vamp_forge_hit,
    vamp_forge_apart,
    vamp_whirl_open,
    vamp_whirl_turn,
    vamp_whirl_cut,
    vamp_whirl_gone,
    vamp_whirl_full,
    vamp_whirl_shot,
    vamp_whirl_stick,
    vamp_shadow_run,
    vamp_shadow_jaw,
    vamp_shadow_bite,
    vamp_shadow_sink,
    vamp_shadow_free,
    vamp_shadow_unfurl,
    vamp_shadow_stage,
    vamp_shadow_full,
    vamp_shadow_murmur,
    vamp_shadow_crescent,
    vamp_shadow_cut,
    vamp_shadow_apart,
    vamp_shadow_toss,
    vamp_shadow_dive,
    vamp_shadow_leap,
    vamp_shadow_clap,
    vamp_shadow_slap,
    vamp_shadow_rise,
};

const self_named = .{
    @import("recipe/form/cyborg/fork.zig"),
    @import("recipe/mob/ogre.zig"),
    @import("recipe/mob/cobra.zig"),
    @import("recipe/mob/suit.zig"),
    @import("recipe/mob/demon.zig"),
    @import("recipe/mob/butcher.zig"),
    @import("recipe/mob/berserker.zig"),
    @import("recipe/mob/sackman.zig"),
    @import("recipe/mob/lumberjack.zig"),
    @import("recipe/mob/skeleton.zig"),
    @import("recipe/mob/hag.zig"),
    @import("recipe/mob/cursed.zig"),
    @import("recipe/mob/headless.zig"),
    @import("recipe/mob/gunslinger.zig"),
    @import("recipe/mob/hellhound.zig"),
    @import("recipe/mob/imp.zig"),
    @import("recipe/mob/vultures.zig"),
    @import("recipe/mob/wolves.zig"),
    @import("recipe/mob/beekeeper.zig"),
    @import("recipe/mob/cowboy.zig"),
    @import("recipe/mob/mecha.zig"),
    @import("recipe/mob/gargoyle.zig"),
    @import("recipe/player/open_coat.zig"),
    @import("recipe/world/giant_wood.zig"),
    @import("recipe/world/pond.zig"),
    @import("recipe/world/air_water.zig"),
    @import("recipe/world/iron.zig"),
};

// an arm whose sounds are lines of words: its file's `sounds`, an id a level and take
const worded = .{
    @import("recipe/form/cyborg/staff.zig"),
    @import("recipe/form/cyborg/fangs.zig"),
    @import("recipe/form/cyborg/punch.zig"),
    @import("recipe/form/cyborg/pipe.zig"),
    @import("recipe/form/cyborg/iron.zig"),
    @import("recipe/form/pirate/flag.zig"),
    @import("recipe/form/cyborg/wheel.zig"),
    @import("recipe/weapon/hedgecutter/whet.zig"),
    @import("recipe/weapon/bridgebreaker/swipe.zig"),
    @import("recipe/weapon/bridgebreaker/fall.zig"),
    @import("recipe/weapon/bridgebreaker/heave.zig"),
    @import("recipe/weapon/ebur/spire.zig"),
    @import("recipe/weapon/reach/flock.zig"),
    @import("recipe/weapon/moon/swash.zig"),
    @import("recipe/weapon/moon/comber.zig"),
    @import("recipe/weapon/fallow/strips.zig"),
    @import("recipe/weapon/fallow/heads.zig"),
    @import("recipe/weapon/fallow/swath.zig"),
    @import("recipe/weapon/dreck/shoulder.zig"),
    @import("recipe/weapon/dreck/remains.zig"),
    @import("recipe/form/wolf/claws.zig"),
    @import("recipe/form/wolf/night.zig"),
    @import("recipe/form/wolf/jaw.zig"),
    @import("recipe/form/wolf/tree.zig"),
    @import("recipe/form/wolf/swap.zig"),
    @import("recipe/form/wolf/change.zig"),
    @import("recipe/form/wolf/bone.zig"),
    @import("recipe/form/wolf/howl.zig"),
    @import("recipe/form/wolf/ring.zig"),
    @import("recipe/form/cyborg/umbrella.zig"),
    @import("recipe/form/cyborg/thrower.zig"),
    @import("recipe/form/cyborg/buster.zig"),
    @import("recipe/form/cyborg/rockets.zig"),
    @import("recipe/form/cyborg/drill.zig"),
    @import("recipe/form/cyborg/saber.zig"),
    @import("recipe/form/cyborg/change.zig"),
    @import("recipe/form/alien/red_arms.zig"),
    @import("recipe/form/alien/change.zig"),
    @import("recipe/form/cyborg/flue.zig"),
    @import("recipe/form/cyborg/holo.zig"),
    @import("recipe/form/pirate/gun.zig"),
    @import("recipe/form/pirate/anchor.zig"),
    @import("recipe/form/pirate/cutlass.zig"),
    @import("recipe/form/pirate/ship.zig"),
    @import("recipe/form/pirate/captain.zig"),
    @import("recipe/form/pirate/hedge.zig"),
    @import("recipe/form/pirate/himself.zig"),
    @import("recipe/form/pirate/sea_hole.zig"),
    @import("recipe/form/zombie/arm.zig"),
    @import("recipe/form/zombie/bearers.zig"),
    @import("recipe/form/zombie/candelabra.zig"),
    @import("recipe/form/zombie/casket.zig"),
    @import("recipe/form/zombie/crow_field.zig"),
    @import("recipe/form/zombie/door.zig"),
    @import("recipe/form/zombie/gallows.zig"),
    @import("recipe/form/zombie/himself.zig"),
    @import("recipe/form/zombie/irons.zig"),
    @import("recipe/form/zombie/old_wound.zig"),
    @import("recipe/form/zombie/plough.zig"),
    @import("recipe/form/zombie/shovel.zig"),
    @import("recipe/form/zombie/sword.zig"),
    @import("recipe/form/zombie/telly.zig"),
};

/// every sound: the kept ones, then each arm's and each flesh mob's own, the worded ones last
pub const Id = blk: {
    @setEvalBranchQuota(100_000);
    var names: []const []const u8 = std.meta.fieldNames(Kept);
    for (self_named) |family| for (std.meta.declarations(family)) |name| {
        if (is_recipe(@TypeOf(@field(family, name)))) names = names ++ .{name};
    };
    for (worded) |family| for (family.sounds) |sound| {
        names = names ++ .{sound.name};
    };
    var values: [names.len]u16 = undefined;
    for (&values, 0..) |*value, i| value.* = i;
    const kept = values;
    break :blk @Enum(u16, .exhaustive, names, &kept);
};

const families = .{
    recipe_combo,
    recipe_player,
    speech,
    ui,
    recipe_item,
    recipe_card,
    world_object,
    people,
    world_touch,
    recipe_weapon,
    recipe_mob,
    mob_shield,
    recipe_weapon_hedgecutter,
    scroll_status,
    scroll_fire,
    scroll_thunder,
    scroll_glove,
    recipe_world_cloud,
    recipe_form_wolf,
    recipe_form_cyborg,
    recipe_form_vampire,
    recipe_form_vampire_bats,
    recipe_form_vampire_vein,
    recipe_form_vampire_shadow,
    recipe_form_vampire_bloodslash,
    recipe_weapon_moon,
    recipe_weapon_fallow,
    recipe_weapon_dreck,
    recipe_weapon_shears,
    recipe_weapon_boulderhead,
    recipe_weapon_reach,
    recipe_weapon_glowy,
    recipe_weapon_wellchain,
    recipe_weapon_kittygun,
    recipe_weapon_ebur,
    recipe_mob_crab,
    world_place,
    recipe_mob_tripod,
    recipe_mob_collie,
    recipe_mob_banger,
    recipe_mob_special,
    recipe_mob_pigeonhole,
} ++ self_named;

// a recipe is a line of segments, a patch of layers or code
fn is_recipe(comptime T: type) bool {
    return T == []const Seg or T == layered.Patch or T == layered.Made;
}

pub const sounds = blk: {
    @setEvalBranchQuota(100_000);
    var table = std.enums.EnumArray(Id, layered.Sound).initUndefined();
    var recipes: [std.enums.values(Id).len]u8 = @splat(0);
    for (worded) |family| for (family.sounds) |sound| {
        const id = @field(Id, sound.name);
        table.set(id, .{ .made = sound.made });
        recipes[@backingInt(id)] += 1;
    };
    for (families) |family| for (std.meta.declarations(family)) |name| {
        const recipe = @field(family, name);
        if (!is_recipe(@TypeOf(recipe))) continue;
        if (!@hasField(Id, name)) @compileError(name ++ ": a recipe no Id names");
        const id = @field(Id, name);
        table.set(id, switch (@TypeOf(recipe)) {
            layered.Patch => .{ .patch = recipe },
            layered.Made => .{ .made = recipe },
            else => .{ .line = recipe },
        });
        recipes[@backingInt(id)] += 1;
    };
    for (std.enums.values(Id), recipes) |id, count| {
        if (count != 1) @compileError("sfx " ++ @tagName(id) ++ " needs exactly one recipe");
    }
    break :blk table;
};

pub const offsets = blk: {
    @setEvalBranchQuota(100_000);
    var o: [std.enums.values(Id).len + 1]usize = undefined;
    o[0] = 0;
    for (std.enums.values(Id), 0..) |s, i| o[i + 1] =
        o[i] + sounds.getPtrConst(s).samples();
    break :blk o;
};
pub const total = offsets[offsets.len - 1];

/// how wide each sound stands between the ears, by its id's index
pub const widths = blk: {
    @setEvalBranchQuota(100_000);
    var out: [std.enums.values(Id).len]u8 = undefined;
    for (std.enums.values(Id), &out) |sound, *width| width.* = sounds.getPtrConst(sound).width();
    break :blk out;
};

test {
    _ = @import("recipe/form/pirate/captain.zig");
    _ = @import("recipe/form/pirate/cutlass.zig");
    _ = @import("recipe/form/pirate/hedge.zig");
    _ = @import("recipe/form/pirate/himself.zig");
    _ = @import("recipe/form/pirate/sea_hole.zig");
    _ = @import("recipe/form/pirate/ship.zig");
    _ = @import("recipe/form/zombie/arm.zig");
    _ = @import("recipe/form/zombie/bearers.zig");
    _ = @import("recipe/form/zombie/candelabra.zig");
    _ = @import("recipe/form/zombie/casket.zig");
    _ = @import("recipe/form/zombie/crow_field.zig");
    _ = @import("recipe/form/zombie/door.zig");
    _ = @import("recipe/form/zombie/gallows.zig");
    _ = @import("recipe/form/zombie/himself.zig");
    _ = @import("recipe/form/zombie/irons.zig");
    _ = @import("recipe/form/zombie/old_wound.zig");
    _ = @import("recipe/form/zombie/plough.zig");
    _ = @import("recipe/form/zombie/shovel.zig");
    _ = @import("recipe/form/zombie/sword.zig");
    _ = @import("recipe/form/zombie/telly.zig");
}

test "every recipe file's tests are compiled" {
    const dev_test_reach = @import("engine:dev/test_reach.zig");
    // what stands beside it is the game's
    try dev_test_reach.check(@import("builtin").test_functions, "src/game/audio", &.{
        "Kit.zig", "sfx.zig", "test_mix.zig",
    });
}

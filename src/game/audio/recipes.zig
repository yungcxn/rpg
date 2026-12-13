//! the game's sounds as chip segment recipes, collected into the build's sfx set

const std = @import("std");
const synth = @import("synth");
const mob_specials = @import("recipes/mobs/specials.zig");
const banger = @import("recipes/mobs/banger.zig");
const pigeonhole = @import("recipes/mobs/pigeonhole.zig");
const collie = @import("recipes/mobs/collie.zig");
const tripod = @import("recipes/mobs/tripod.zig");
const places = @import("recipes/world/places.zig");
const crab = @import("recipes/mobs/crab.zig");
const wolf = @import("recipes/forms/wolf.zig");
const cyborg = @import("recipes/forms/cyborg.zig");
const vampire = @import("recipes/forms/vampire.zig");
const leopard = @import("recipes/forms/leopard.zig");
const moon = @import("recipes/weapons/moon.zig");
const fallow = @import("recipes/weapons/fallow.zig");
const dreck = @import("recipes/weapons/dreck.zig");
const shears = @import("recipes/weapons/shears.zig");
const boulderhead = @import("recipes/weapons/boulderhead.zig");
const reach = @import("recipes/weapons/reach.zig");
const glowy = @import("recipes/weapons/glowy.zig");
const wellchain = @import("recipes/weapons/wellchain.zig");
const mobs = @import("recipes/mobs.zig");
const fatigue = @import("recipes/mobs/fatigue.zig");
const hedgecutter = @import("recipes/weapons/hedgecutter.zig");
const statuses = @import("recipes/scrolls/statuses.zig");
const fire = @import("recipes/scrolls/fire.zig");
const thunder = @import("recipes/scrolls/thunder.zig");
const clouds = @import("recipes/world/clouds.zig");
const weapons = @import("recipes/weapons.zig");
const ui = @import("recipes/ui.zig");
const items = @import("recipes/items.zig");
const cards = @import("recipes/cards.zig");
const objects = @import("recipes/world/objects.zig");
const people = @import("recipes/world/people.zig");
const touches = @import("recipes/world/touches.zig");
const speech = @import("recipes/speech.zig");
const player = @import("recipes/player.zig");
const parts = @import("recipes/parts.zig");

pub const Seg = synth.Segment;
pub const a5 = parts.a5;
pub const c6 = parts.c6;
pub const e6 = parts.e6;
pub const tremolo = parts.tremolo;
pub const voice_hz = speech.voice_hz;
pub const tripod_whine_rise = tripod.tripod_whine_rise;
pub const tripod_blink = tripod.tripod_blink;
pub const tripod_whine_last = tripod.tripod_whine_last;
pub const crab_spin_windup = crab.crab_spin_windup;
pub const crab_spin_active = crab.crab_spin_active;
pub const crab_cap_lands = crab.crab_cap_lands;
pub const WeaponSounds = weapons.Pick;
pub const weapon_sounds = weapons.picks;

// every sound by name; its recipe is a decl of that name in one family file (segments checks
// both ways); kept by hand: the ambience's jitter seeds by an Id's index (kb sound)
pub const Id = enum {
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
    clank_heavy,
    sizzle_hit,
    swing_bridgebreaker,
    swing_glowy,
    swing_flick,
    swing_whirl,
    swing_late,
    lunge_bridgebreaker,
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
    leo_pad,
    leo_bound,
    leo_thump,
    leo_jab,
    leo_kick,
    leo_hiss,
    leo_chuff,
    leo_rasp,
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
    cyborg_servo,
    cyborg_land,
    cyborg_charge,
    cyborg_cannon_1,
    cyborg_cannon_2,
    cyborg_cannon_3,
    cyborg_cannon_4,
    cyborg_cannon_5,
    cyborg_punch_1,
    cyborg_punch_2,
    cyborg_punch_3,
    cyborg_punch_4,
    cyborg_punch_5,
    cyborg_saber_1,
    cyborg_saber_2,
    cyborg_saber_3,
    moon_swing,
    moon_lunge,
    moon_hit,
    moon_clink,
    mist_hiss,
    moon_shot,
    moon_shot_hit,
    fallow_reap,
    fallow_back,
    fallow_hook,
    fallow_dash,
    fallow_hit,
    fallow_clink,
    sap_hiss,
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
    glowy_fire_a_swing_2,
    glowy_fire_a_swing_3,
    glowy_fire_a_flick_2,
    glowy_fire_a_flick_3,
    glowy_fire_a_whirl_2,
    glowy_fire_a_whirl_3,
    glowy_fire_a_late_2,
    glowy_fire_a_late_3,
    glowy_fire_a_throw_2,
    glowy_fire_a_throw_3,
    glowy_fire_a_spin_2,
    glowy_fire_a_spin_3,
    glowy_fire_b_swing_2,
    glowy_fire_b_swing_3,
    glowy_fire_b_flick_2,
    glowy_fire_b_flick_3,
    glowy_fire_b_whirl_2,
    glowy_fire_b_whirl_3,
    glowy_fire_b_late_2,
    glowy_fire_b_late_3,
    glowy_fire_b_throw_2,
    glowy_fire_b_throw_3,
    glowy_fire_b_spin_2,
    glowy_fire_b_spin_3,
    glowy_fire_c_swing_2,
    glowy_fire_c_swing_3,
    glowy_fire_c_flick_2,
    glowy_fire_c_flick_3,
    glowy_fire_c_whirl_2,
    glowy_fire_c_whirl_3,
    glowy_fire_c_late_2,
    glowy_fire_c_late_3,
    glowy_fire_c_throw_2,
    glowy_fire_c_throw_3,
    glowy_fire_c_spin_2,
    glowy_fire_c_spin_3,
};

const families = .{
    player,
    speech,
    ui,
    items,
    cards,
    objects,
    people,
    touches,
    weapons,
    mobs,
    fatigue,
    hedgecutter,
    statuses,
    fire,
    thunder,
    clouds,
    wolf,
    cyborg,
    vampire,
    leopard,
    moon,
    fallow,
    dreck,
    shears,
    boulderhead,
    reach,
    glowy,
    wellchain,
    crab,
    places,
    tripod,
    collie,
    banger,
    mob_specials,
    pigeonhole,
};

pub const segments = blk: {
    @setEvalBranchQuota(100_000);
    var table = std.enums.EnumArray(Id, []const Seg).initUndefined();
    for (std.enums.values(Id)) |sfx| {
        var found = 0;
        for (families) |family| {
            if (@hasDecl(family, @tagName(sfx))) {
                table.set(sfx, @field(family, @tagName(sfx)));
                found += 1;
            }
        }
        if (found != 1) @compileError("sfx " ++ @tagName(sfx) ++ " needs exactly one recipe");
    }
    break :blk table;
};

// a recipe no Id names would never be built
comptime {
    @setEvalBranchQuota(100_000);
    for (families) |family| for (std.meta.declarations(family)) |name| {
        if (@TypeOf(@field(family, name)) != []const Seg) continue;
        if (!@hasField(Id, name)) @compileError(name ++ ": a recipe no Id names");
    };
}

pub const offsets = blk: {
    @setEvalBranchQuota(100_000);
    var o: [std.enums.values(Id).len + 1]usize = undefined;
    o[0] = 0;
    for (std.enums.values(Id), 0..) |s, i| o[i + 1] = o[i] + synth.samples_of(segments.get(s));
    break :blk o;
};
pub const total = offsets[offsets.len - 1];

//! Dreck, the never washed knife: shivs, flurry, twist and rip, slip and shank, clinch, hamstring

const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");

// kb/design/weapons.txt Dreck; the gunk: system/weapon/Dreck.zig; light held after the rip
// stabs on until the bar runs dry; the heavy stab sticks in a struck mob up to `rip_window` ticks
pub const flurry_stamina = 1;
pub const rip_window = 40;
// the slip and shank (the charged heavy, its blade held back through the slide): as it starts
// the body steps out over `slip_out` ticks to clear the side of the nearest mob within
// `slip_reach` px ahead by `slip_clear` px, slides on over `slip_pass` ticks to `slip_past` px
// beyond its far edge (at most `slip_most`), steps in behind it over `slip_in` ticks and turns
// round; the shank stabs its back over `shank_ticks`; with none in reach a plain slide of
// `slip_px`; a sideways slip passes below a mob level with it (in front of it on the screen,
// never hidden behind it), over its top only from more than `slip_above` px higher
pub const slip_out = 4;
pub const slip_pass = 8;
pub const slip_in = 3;
pub const slide_ticks = slip_out + slip_pass + slip_in;
pub const shank_ticks = 5;
pub const slip_reach = 20.0;
pub const slip_past = 2.0;
pub const slip_most = 64.0;
pub const slip_clear = 1.0;
pub const slip_px = 24.0;
pub const slip_above = 4.0;
// the clinch holds the mob it grabs this many ticks
pub const clinch_ticks = 30;
pub const class: combat.Class = .{ .lights = 4, .bag = true };
pub const finish = combat.Class.heavy_charges;
// the clinch (forward and heavy after a stab) and the hamstring (back and light)
pub const branches: []const BranchRow = &.{
    .{ .from = .lights, .press = .light, .want = .back, .to = .back_cut },
    .{ .from = .lights, .press = .heavy, .want = .forward, .to = .lunge },
};
pub const sounds: Sounds = .{
    .swing = .dreck_shiv,
    .hit = .dreck_hit,
    .clink = .dreck_clink,
    .motions = .{
        .shiv_low = .dreck_shiv_low,
        .rip_back = .dreck_rip,
        .twist = .dreck_twist,
        .drag = .dreck_drag,
        .slip = .dreck_slip,
        .clinch = .dreck_clinch,
        .hamstring = .dreck_hamstring,
        .shiv_rise = .dreck_rise,
        .shiv_run = .dreck_run,
        .shove_stab = .dreck_shove,
    },
    .levels = .{
        .{},
        .{ .swing = .dreck_hole_whistle, .hit = .dreck_rust_crumble },
        .{ .swing = .dreck_rot_whistle, .hit = .dreck_rot_tear },
    },
};
pub const hit_sprays = FxSpray.none;

pub const moves = .{
    .light1 = .{
        .windup = 3,
        .active = 4,
        .recover = 9,
        .motion = .shiv,
        .reach = 14,
        .sweep = 18,
        .step = 0.8,
        .stamina = 3,
        .chain_from = 8,
        .cancel_from = 10,
        .charges = false,
        .niche = .{ .held = .flurry },
    },
    .light2 = .{
        .windup = 3,
        .active = 4,
        .recover = 9,
        .motion = .shiv_low,
        .reach = 14,
        .sweep = 18,
        .step = 0.8,
        .stamina = 3,
        .chain_from = 8,
        .cancel_from = 10,
        .charges = false,
        .niche = .{ .held = .flurry },
    },
    .light3 = .{
        .windup = 3,
        .active = 4,
        .recover = 9,
        .motion = .shiv,
        .damage = 10,
        .reach = 14,
        .sweep = 18,
        .step = 0.8,
        .stamina = 3,
        .chain_from = 8,
        .cancel_from = 10,
        .charges = false,
        .niche = .{ .held = .flurry },
    },
    .light4 = .{
        .windup = 6,
        .active = 5,
        .recover = 16,
        .motion = .rip_back,
        .damage = 20,
        .poise = 2,
        .reach = 14,
        .sweep = 30,
        .step = 0.4,
        .stamina = 5,
        .chain_from = 13,
        .cancel_from = 18,
        .charges = false,
        .niche = .{ .held = .flurry },
    },
    .heavy = .{
        .windup = 8,
        .active = 4,
        .recover = 18,
        .motion = .twist,
        .damage = 20,
        .poise = 3,
        .reach = 14,
        .sweep = 18,
        .step = 1.0,
        .stamina = 6,
        .chain_from = 12,
        .cancel_from = 22,
        .niche = .{ .stick = rip_window },
    },
    .heavy2 = .{
        .windup = 10,
        .active = 8,
        .recover = 18,
        .motion = .drag,
        .damage = 20,
        .poise = 3,
        .reach = 15,
        .sweep = 40,
        .step = 0.4,
        .stamina = 8,
        .chain_from = 20,
        .cancel_from = 24,
    },
    .charge = .{ .motion = .slip },
    // the slip and shank: untouchable through the slide, the shank fills the gunk
    .charged = .{
        .windup = 6,
        .active = slide_ticks + shank_ticks,
        .recover = 16,
        .motion = .slip,
        .damage = 30,
        .poise = 5,
        .reach = 14,
        .sweep = 18,
        .step = 0,
        .stamina = 10,
        .invulnerable = true,
        .cancel_from = 30,
        .niche = .{ .slide = slide_ticks },
    },
    // the clinch: a dart in, the off hand grabs, the mob held `clinch_ticks`
    .lunge = .{
        .windup = 8,
        .active = 5,
        .recover = 18,
        .motion = .clinch,
        .smear = .baked,
        .damage = 10,
        .poise = 2,
        .reach = 14,
        .sweep = 18,
        .step = 1.6,
        .stamina = 6,
        .chain = .light1,
        .chain_from = 14,
        .cancel_from = 20,
    },
    // the hamstring: a low cut behind the knee stepping away, the mob slowed
    .back_cut = .{
        .windup = 4,
        .active = 5,
        .recover = 12,
        .motion = .hamstring,
        .damage = 10,
        .poise = 1,
        .reach = 14,
        .sweep = 22,
        .step = -0.8,
        .stamina = 4,
        .chain = .light1,
        .chain_from = 10,
        .cancel_from = 14,
    },
    .roll_attack = .{ .motion = .shiv_rise, .reach = 14, .sweep = 18 },
    .sprint_attack = .{ .motion = .shiv_run, .reach = 16, .sweep = 16 },
    .riposte = .{ .motion = .shove_stab, .reach = 14 },
};

//! the particle kinds: how each looks (its steps of color and shape) and moves (its Spec)

const std = @import("std");
const palette = @import("palette");
const dummy = @import("../../art/dummy.zig");
const art_fx = @import("../../art/fx.zig");
const prop = @import("../../art/prop.zig");
const cell = @import("engine:sheet/cell.zig");
// ticks a poison spurt's drop may fly: more than its arc, it bursts as it lands
const spurt_life = 60;

pub const Id = enum(u8) {
    dust,
    grain,
    clod,
    blade,
    drop,
    fleck,
    drip,
    glint,
    rust_flake,
    spark,
    arc,
    zap,
    ember,
    fluff,
    speck,
    trail,
    chaff,
    tuft,
    leaf,
    leaf_lime,
    leaf_sand,
    leaf_orange,
    leaf_rust,
    shard,
    straw,
    oil,
    scrap,
    mist,
    slow_mist,
    blood,
    grime,
    balm,
    scent,
    huff,
    blade_hit,
    paint,
    poison,
    poison_spurt,
    poison_droplet,
    poison_fleck,
    poison_bubble,
    flame,
    crack,
    crack_up,
    round_hit,
    ray,
    chalk,
    ember_mote,
    light_mote,
    feather,
    // off a vulture's coat
    plume,
    // out of the beekeeper's comb
    honey,
    // off a skeleton
    bone_chip,
    // off the hag as the stone climbs her or falls
    stone,
    ember_flake,
    light_line,
    light_star,
    arrow_puff,
    petal,
    // off the sword in the zombie's back: the wine in its groove, the black of him smoking off it
    groove_drip,
    gloom,
};

/// what a struck body bleeds (the mob row's `bleeds`): a machine oil, flesh blood, the same in
/// all but colour (kb/design/forms.txt oil; view/fight/DotPen.zig its colours)
pub const Bleed = enum { oil, blood, bone };
const mist_steps: []const Step = &.{
    look(.snow, .blob), look(.sky, .blob),  look(.sky, .blob),  look(.sky, .wide),
    look(.blue, .wide), look(.blue, .wide), look(.navy, .wide), look(.navy, .dot),
};

// leaf, tilt, edge: a leaf face on, turned, edge on, its stem the ramp step down
// the star sits in slot 12: slot 11's cells hold other art
pub const Shape = enum(u4) {
    dot,
    wide,
    tall,
    blob,
    slash,
    lash,
    plus,
    seed,
    leaf,
    tilt,
    edge,
    star = 12,
};

pub const Step = packed struct(u8) { color: palette.Color, shape: Shape };

pub fn look(color: palette.Color, shape: Shape) Step {
    return .{ .color = color, .shape = shape };
}

// steps share its life evenly; a cell kind shows `cell` instead. streak: fast, it shows the
// 2 px shape along its motion; tumble: a cell flips every few ticks; sway: px it wobbles
// sideways; glow: lit at night. the rest move it (engine:particle.zig Pool says how)
pub const Spec = struct {
    steps: []const Step = &.{},
    cell: u32 = cell.empty,
    life: [2]u8,
    gravity: f32 = 0.16,
    drag: f32 = 1,
    bounce: f32 = 0,
    grip: f32 = 0.5,
    glow: bool = false,
    streak: bool = false,
    // a line: a run of dots back along its motion, `trail` ticks of it long (never more than
    // it has flown), at most `line` px; 0 a single shape
    line: u8 = 0,
    trail: u8 = 0,
    // the line's shade beside it, null: its color's ramp down
    line_shade: ?palette.Color = null,
    tumble: bool = false,
    sway: f32 = 0,
    splash: ?Id = null,
    wind: f32 = 0,
    flutter: f32 = 0,
    fall: f32 = 0,
};

// a leaf off a crown: it lies a while where it lands, then shrinks away, a darker speck
// last (its life outlasts a fall from the crown)
fn leaf(comptime color: palette.Color) Spec {
    const darker = palette.ramps[@backingInt(color)].down;
    const lying: [12]Step = @splat(look(color, .leaf));
    const steps = lying ++ [_]Step{
        look(color, .tilt),
        look(color, .edge),
        look(color, .edge),
        look(darker, .dot),
    };
    return .{
        .steps = &steps,
        .life = .{ 205, 245 },
        .gravity = 0,
        .grip = 0,
        .wind = 0.03,
        .flutter = 3.5,
        .fall = 0.3,
    };
}

pub const specs = std.enums.EnumArray(Id, Spec).init(.{
    // rising as it thins (snow: shade turns it the gray blue of the sky; peach turned pink there)
    .dust = .{
        .steps = &.{
            look(.snow, .blob), look(.snow, .blob), look(.snow, .blob),
            look(.snow, .blob), look(.snow, .dot),  look(.sand, .dot),
        },
        .life = .{ 14, 22 },
        .gravity = -0.01,
        .drag = 0.9,
    },
    // sand flicked by a boot
    .grain = .{
        .steps = &.{ look(.peach, .dot), look(.peach, .dot), look(.orange, .dot) },
        .life = .{ 16, 24 },
        .grip = 0,
    },
    // earth torn up by claws
    .clod = .{
        .steps = &.{ look(.rust, .blob), look(.rust, .dot), look(.wine, .dot) },
        .life = .{ 18, 26 },
        .bounce = 0.3,
        .grip = 0.3,
    },
    // a grass blade flicked or cut
    .blade = .{
        .steps = &.{
            look(.green, .slash), look(.green, .tall),  look(.green, .lash),
            look(.green, .wide),  look(.green, .slash), look(.green, .dot),
        },
        .life = .{ 24, 34 },
        .gravity = 0.05,
        .drag = 0.92,
        .grip = 0,
    },
    // water thrown up by a foot in the shallows or on a wet road
    .drop = .{
        .steps = &.{ look(.snow, .dot), look(.sky, .dot), look(.blue, .dot) },
        .life = .{ 12, 18 },
        .gravity = 0.18,
        .grip = 0,
        .splash = .fleck,
    },
    // a droplet bursting from a landing drop
    .fleck = .{ .steps = &.{ look(.snow, .dot), look(.sky, .dot) }, .life = .{ 5, 8 }, .grip = 0 },
    // a drop falling off a wet crown
    .drip = .{
        .steps = &.{ look(.sky, .tall), look(.sky, .tall), look(.snow, .dot) },
        .life = .{ 40, 40 },
        .gravity = 0.1,
        .splash = .fleck,
    },
    // where a blade meets metal or stone
    .glint = .{
        .steps = &.{ look(.snow, .plus), look(.sand, .plus), look(.sand, .dot) },
        .life = .{ 6, 6 },
        .gravity = 0,
        .glow = true,
    },
    // a flake of rust off old iron
    .rust_flake = .{
        .steps = &.{
            look(.orange, .dot),
            look(.orange, .wide),
            look(.rust, .dot),
            look(.wine, .dot),
        },
        .life = .{ 26, 40 },
        .gravity = 0.1,
        .drag = 0.95,
        .grip = 0.8,
        .sway = 1,
    },
    // hot metal off a blade
    .spark = .{
        .steps = &.{ look(.snow, .dot), look(.sand, .dot), look(.orange, .dot), look(.rust, .dot) },
        .life = .{ 14, 22 },
        .gravity = 0.12,
        .drag = 0.96,
        .bounce = 0.45,
        .grip = 0.6,
        .glow = true,
        .streak = true,
    },
    // the snapped cable's crackle
    .arc = .{
        .steps = &.{
            look(.snow, .plus), look(.snow, .blob), look(.snow, .blob),  look(.sand, .blob),
            look(.sand, .blob), look(.sand, .dot),  look(.orange, .dot),
        },
        .life = .{ 12, 14 },
        .gravity = 0,
        .glow = true,
    },
    // the crackle's sparks
    .zap = .{
        .steps = &.{
            look(.snow, .dot),   look(.snow, .dot),   look(.sand, .dot), look(.sand, .dot),
            look(.orange, .dot), look(.orange, .dot), look(.red, .dot),  look(.wine, .dot),
        },
        .life = .{ 28, 38 },
        .gravity = 0.15,
        .drag = 0.97,
        .bounce = 0.3,
        .grip = 0.5,
        .glow = true,
        .streak = true,
    },
    // a lantern's ember, flickering hot and red (red reads on the lit ground)
    .ember = .{
        .steps = &.{
            look(.snow, .tall), look(.sand, .tall),   look(.snow, .tall),   look(.red, .tall),
            look(.sand, .tall), look(.orange, .tall), look(.red, .tall),    look(.sand, .tall),
            look(.red, .tall),  look(.orange, .tall), look(.red, .tall),    look(.sand, .tall),
            look(.red, .tall),  look(.red, .tall),    look(.orange, .tall), look(.red, .tall),
            look(.red, .dot),   look(.wine, .dot),    look(.red, .dot),     look(.wine, .dot),
        },
        .life = .{ 80, 110 },
        .gravity = -0.012,
        .drag = 0.96,
        .glow = true,
        .sway = 2,
        .wind = 0.015,
    },
    // the ground split by Boulderhead's drop: a zig-zag of `\` and `/` pieces with crack_up
    .crack = .{
        .steps = &.{
            look(.ink, .slash), look(.ink, .slash), look(.wine, .slash), look(.rust, .dot),
        },
        .life = .{ 70, 90 },
        .gravity = 0,
        .grip = 0,
    },
    .crack_up = .{
        .steps = &.{
            look(.ink, .lash), look(.ink, .lash), look(.wine, .lash), look(.rust, .dot),
        },
        .life = .{ 70, 90 },
        .gravity = 0,
        .grip = 0,
    },
    // a lick of flame off a burning body (many of them read as fire, not as embers)
    .flame = .{
        .steps = &.{
            look(.snow, .tall),   look(.sand, .tall), look(.sand, .tall), look(.orange, .tall),
            look(.orange, .tall), look(.red, .tall),  look(.red, .dot),   look(.wine, .dot),
        },
        .life = .{ 14, 22 },
        .gravity = -0.06,
        .drag = 0.9,
        .glow = true,
        .sway = 1,
    },
    // seed fluff drifting over a meadow by day, catching the sun now and then
    .fluff = .{
        .steps = &.{
            look(.peach, .dot), look(.snow, .seed), look(.snow, .seed),  look(.snow, .seed),
            look(.snow, .seed), look(.snow, .plus), look(.snow, .seed),  look(.snow, .seed),
            look(.snow, .seed), look(.snow, .seed), look(.snow, .seed),  look(.snow, .seed),
            look(.snow, .seed), look(.snow, .seed), look(.snow, .seed),  look(.snow, .plus),
            look(.snow, .seed), look(.snow, .seed), look(.snow, .seed),  look(.snow, .seed),
            look(.snow, .seed), look(.snow, .seed), look(.peach, .seed), look(.peach, .dot),
        },
        .life = .{ 160, 230 },
        .gravity = 0,
        .sway = 3,
        .wind = 0.04,
    },
    // dust or pollen hanging in the sun, glinting as it turns
    .speck = .{
        .steps = &.{
            look(.peach, .dot), look(.snow, .dot), look(.snow, .dot),  look(.sand, .dot),
            look(.snow, .dot),  look(.snow, .dot), look(.peach, .dot), look(.snow, .dot),
            look(.sand, .dot),  look(.snow, .dot), look(.snow, .dot),  look(.peach, .dot),
            look(.snow, .dot),  look(.sand, .dot), look(.snow, .dot),  look(.peach, .dot),
        },
        .life = .{ 150, 230 },
        .gravity = 0,
        .sway = 1,
        .wind = 0.06,
    },
    // the glow a bolt leaves behind
    .trail = .{
        .steps = &.{ look(.snow, .dot), look(.sky, .dot), look(.blue, .dot) },
        .life = .{ 8, 12 },
        .gravity = 0,
        .drag = 0.85,
        .glow = true,
    },
    // straw dust from the dummy
    .chaff = .{
        .steps = &.{ look(.sand, .dot), look(.orange, .dot) },
        .life = .{ 24, 34 },
        .gravity = 0.02,
        .drag = 0.9,
        .sway = 1,
    },
    // fur shed in a change
    .tuft = .{
        .steps = &.{ look(.pink, .wide), look(.purple, .dot), look(.wine, .dot) },
        .life = .{ 20, 30 },
        .gravity = 0.03,
        .drag = 0.9,
        .sway = 1,
    },
    .leaf = .{
        .cell = prop.objects.leaf,
        .life = .{ 26, 34 },
        .gravity = 0.08,
        .drag = 0.92,
        .tumble = true,
    },
    .leaf_lime = leaf(.lime),
    .leaf_sand = leaf(.sand),
    .leaf_orange = leaf(.orange),
    .leaf_rust = leaf(.rust),
    .shard = .{ .cell = prop.objects.shard, .life = .{ 26, 34 }, .bounce = 0.3, .grip = 0.4 },
    .straw = .{
        .cell = dummy.straw,
        .life = .{ 26, 34 },
        .gravity = 0.1,
        .drag = 0.94,
        .tumble = true,
    },
    .oil = .{ .cell = art_fx.oil, .life = .{ 26, 34 }, .grip = 0.2 },
    .scrap = .{
        .cell = art_fx.scrap,
        .life = .{ 30, 40 },
        .bounce = 0.35,
        .grip = 0.4,
        .tumble = true,
    },
    // the vampire's change: cold mist pooling low at the feet
    .mist = .{
        .steps = mist_steps,
        .life = .{ 34, 50 },
        .gravity = 0,
        .drag = 0.93,
        .sway = 1,
        .wind = 0.01,
    },
    // the moon's slowing mist (its swings, its crescent, a slowed body): lingers twice as long
    // (the user 2026-12-13: it vanished too quickly)
    .slow_mist = .{
        .steps = mist_steps,
        .life = .{ 70, 100 },
        .gravity = 0,
        .drag = 0.93,
        .sway = 1,
        .wind = 0.01,
    },
    // Fallow's poison dripping off a poisoned body
    .poison = .{
        .steps = &.{ look(.lime, .tall), look(.lime, .tall), look(.green, .tall) },
        .life = .{ 24, 32 },
        .gravity = 0.07,
        .grip = 0,
        .splash = .poison_fleck,
    },
    // Fallow's poison out of a cut body (system/fx/particle.zig poison_spurts), drawn by its motion
    // (fx/particle.zig drop_cell)
    .poison_spurt = .{
        .life = .{ spurt_life, spurt_life },
        .gravity = 0.14,
        .drag = 0.985,
        .grip = 0,
        .splash = .poison_droplet,
    },
    .poison_droplet = .{
        .life = .{ 7, 10 },
        .gravity = 0.12,
        .grip = 0,
    },
    .poison_fleck = .{
        .steps = &.{ look(.pink, .blob), look(.purple, .dot), look(.wine, .dot) },
        .life = .{ 10, 16 },
        .grip = 0,
    },
    .poison_bubble = .{
        .steps = &.{
            look(.lime, .blob),  look(.lime, .blob), look(.green, .blob), look(.lime, .dot),
            look(.purple, .dot),
        },
        .life = .{ 20, 28 },
        .gravity = 0,
        .grip = 0,
    },
    // red flung off the coat's lining as it flares
    .blood = .{
        .steps = &.{ look(.red, .dot), look(.red, .dot), look(.wine, .dot) },
        .life = .{ 18, 26 },
        .gravity = 0.06,
        .grip = 0,
    },
    // Dreck's gunk thrown off a mob a fill gunked full: wet clots, the sheen first, that land
    // and lie a moment going dark
    .grime = .{
        .steps = &.{
            look(.orange, .blob), look(.rust, .blob), look(.rust, .blob),
            look(.wine, .blob),   look(.wine, .blob), look(.wine, .dot),
        },
        .life = .{ 26, 36 },
        .grip = 0.8,
    },
    // the slow heal's shimmer rising around the body
    .balm = .{
        .steps = &.{
            look(.snow, .dot),  look(.lime, .plus), look(.lime, .dot),  look(.lime, .dot),
            look(.snow, .dot),  look(.lime, .dot),  look(.lime, .dot),  look(.green, .dot),
            look(.green, .dot), look(.lime, .dot),  look(.green, .dot), look(.green, .dot),
        },
        .life = .{ 36, 48 },
        .gravity = -0.01,
        .drag = 0.95,
        .glow = true,
        .sway = 1,
    },
    // the bait's scent, drifting on the wind
    .scent = .{
        .steps = &.{
            look(.peach, .dot), look(.orange, .wide), look(.rust, .wide), look(.rust, .wide),
            look(.rust, .tall), look(.wine, .wide),   look(.wine, .dot),  look(.wine, .dot),
        },
        .life = .{ 40, 60 },
        .gravity = -0.008,
        .drag = 0.95,
        .sway = 2,
        .wind = 0.03,
    },
    // an annoying mob fuming: a quick huff of steam out of its top
    .huff = .{
        .steps = &.{
            look(.snow, .blob), look(.snow, .blob), look(.snow, .wide), look(.snow, .wide),
            look(.sky, .wide),  look(.sky, .dot),
        },
        .life = .{ 18, 26 },
        .gravity = -0.02,
        .drag = 0.86,
        .wind = 0.02,
    },
    // a blade look's hit at the contact (kb/design/weapons.txt blade levels), its look and facing
    // in its pick (fx/particle.zig blade_hit)
    .blade_hit = .{ .life = .{ 9, 9 }, .gravity = 0, .glow = true },
    // a Kittygun round's pop where it strikes: a white star, a sand one, a plus, a speck
    .round_hit = .{
        .steps = &.{
            look(.snow, .star), look(.sand, .star), look(.sand, .plus), look(.orange, .dot),
        },
        .life = .{ 8, 8 },
        .gravity = 0,
        .glow = true,
    },
    // a big blow's gold ray shot out of its contact (fx_particle.rays): sand shaded orange,
    // orange at the end, shortening as it slows
    .ray = .{
        .steps = &.{
            look(.sand, .dot),   look(.sand, .dot), look(.sand, .dot), look(.orange, .dot),
            look(.orange, .dot),
        },
        .life = .{ 10, 10 },
        .gravity = 0,
        .drag = 0.8,
        .grip = 1,
        .glow = true,
        .line = 16,
        .trail = 3,
    },
    // red lead paint knocked off the painted span
    .paint = .{
        .steps = &.{
            look(.red, .wide),  look(.red, .tall), look(.wine, .wide), look(.red, .dot),
            look(.wine, .tall), look(.wine, .dot),
        },
        .life = .{ 22, 30 },
        .gravity = 0.1,
        .drag = 0.95,
        .bounce = 0.2,
        .grip = 0.3,
    },
    // Ebur's arrows (kb/design/weapons.txt arrow fx): motes hang behind the ivory and ember
    // arrows and drift (chalk, rising embers), a machine struck sheds the red vanes fluttering
    // down or ember flakes swirling up, a puff of dust where they strike; the arrow of light
    // draws a line of light and its star pops at the strike in a puff of light motes
    .chalk = .{
        .steps = &.{
            look(.snow, .blob), look(.snow, .wide), look(.sand, .wide), look(.sand, .dot),
        },
        .life = .{ 20, 28 },
        .gravity = -0.01,
        .drag = 0.9,
        .sway = 1,
    },
    .ember_mote = .{
        .steps = &.{
            look(.sand, .tall), look(.orange, .tall), look(.red, .tall), look(.orange, .dot),
            look(.red, .dot),   look(.wine, .dot),
        },
        .life = .{ 22, 30 },
        .gravity = -0.02,
        .drag = 0.9,
        .glow = true,
        .sway = 1.5,
    },
    .light_mote = .{
        .steps = &.{
            look(.snow, .plus), look(.snow, .blob), look(.sand, .dot), look(.snow, .plus),
            look(.sand, .blob), look(.peach, .dot),
        },
        .life = .{ 22, 30 },
        .gravity = -0.01,
        .drag = 0.9,
        .glow = true,
        .sway = 1,
    },
    .feather = .{
        .steps = &.{ look(.red, .leaf), look(.red, .leaf), look(.red, .tilt), look(.wine, .dot) },
        .life = .{ 60, 80 },
        .gravity = 0,
        .grip = 0,
        .wind = 0.03,
        .flutter = 3.5,
        .fall = 0.25,
    },
    // off the zombie's blackthorn
    .groove_drip = .{
        .steps = &.{ look(.pink, .tall), look(.purple, .tall), look(.purple, .dot) },
        .life = .{ 40, 56 },
        .gravity = 0.07,
        .grip = 0,
    },
    .gloom = .{
        .steps = &.{
            look(.blue, .dot), look(.navy, .wide), look(.navy, .blob), look(.ink, .blob),
            look(.ink, .wide), look(.ink, .dot),
        },
        .life = .{ 30, 44 },
        .gravity = -0.012,
        .drag = 0.95,
        .sway = 1,
        .wind = 0.01,
    },
    .petal = .{
        .steps = &.{
            look(.snow, .tilt), look(.snow, .wide), look(.snow, .edge), look(.snow, .wide),
            look(.snow, .tilt), look(.sand, .wide), look(.sand, .dot),
        },
        .life = .{ 100, 140 },
        .gravity = 0,
        .grip = 0,
        .wind = 0.02,
        .flutter = 2.5,
        .fall = 0.24,
    },
    .plume = .{
        .steps = &.{
            look(.navy, .leaf), look(.ink, .tilt), look(.navy, .leaf), look(.ink, .edge),
            look(.navy, .tilt), look(.ink, .leaf), look(.navy, .leaf), look(.ink, .edge),
        },
        .life = .{ 70, 110 },
        .gravity = 0,
        .grip = 0,
        .wind = 0.03,
        .flutter = 3.5,
        .fall = 0.3,
    },
    .honey = .{
        .steps = &.{
            look(.sand, .dot),   look(.orange, .dot), look(.orange, .dot), look(.orange, .dot),
            look(.orange, .dot), look(.rust, .dot),
        },
        .life = .{ 50, 80 },
        .gravity = 0.1,
        .drag = 0.98,
        .grip = 1,
    },
    .bone_chip = .{
        .steps = &.{
            look(.snow, .wide), look(.snow, .tall), look(.snow, .wide), look(.sand, .tall),
            look(.sand, .dot),  look(.sand, .dot),  look(.rust, .dot),
        },
        .life = .{ 34, 56 },
        .gravity = 0.14,
        .drag = 0.96,
        .grip = 1,
    },
    .stone = .{
        .steps = &.{
            look(.sky, .dot),  look(.blue, .wide), look(.blue, .tall), look(.navy, .wide),
            look(.navy, .dot), look(.navy, .dot),
        },
        .life = .{ 36, 60 },
        .gravity = 0.14,
        .drag = 0.97,
        .grip = 1,
    },
    .ember_flake = .{
        .steps = &.{
            look(.orange, .wide), look(.orange, .tall), look(.red, .wide), look(.red, .tall),
            look(.wine, .dot),
        },
        .life = .{ 30, 40 },
        .gravity = -0.03,
        .drag = 0.93,
        .glow = true,
        .sway = 2,
        .wind = 0.02,
    },
    .light_line = .{
        .steps = &.{ look(.snow, .dot), look(.snow, .dot), look(.sand, .dot), look(.peach, .dot) },
        .life = .{ 12, 14 },
        .gravity = 0,
        .drag = 0.93,
        .grip = 1,
        .glow = true,
        .line = 14,
        .trail = 5,
    },
    .light_star = .{
        .steps = &.{
            look(.snow, .star), look(.snow, .star), look(.snow, .plus), look(.sand, .star),
            look(.sand, .plus), look(.peach, .dot),
        },
        .life = .{ 16, 16 },
        .gravity = 0,
        .glow = true,
    },
    .arrow_puff = .{
        .steps = &.{
            look(.snow, .blob), look(.snow, .blob), look(.snow, .blob), look(.sand, .blob),
            look(.sand, .wide), look(.sand, .dot),
        },
        .life = .{ 18, 22 },
        .gravity = -0.02,
        .drag = 0.88,
    },
});

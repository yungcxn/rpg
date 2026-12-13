//! the particle kinds: how each looks (its steps of color and shape) and moves (its Spec)

const std = @import("std");
const palette = @import("palette");
const particles = @import("../particles.zig");
const art_dummy = @import("../../art/dummy.zig");
const art_fx = @import("../../art/fx.zig");
const art_props = @import("../../art/props.zig");
const engine = @import("engine");

pub const Id = enum(u8) {
    dust,
    grain,
    clod,
    blade,
    drop,
    fleck,
    drip,
    glint,
    spark,
    arc,
    zap,
    ember,
    mote,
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
    balm,
    scent,
    huff,
    blade_hit,
    paint,
    poison,
    poison_jet,
    poison_under,
    poison_glob,
    poison_fleck,
    poison_bubble,
    flame,
    crack,
    crack_up,
};

const mist_steps: []const Step = &.{
    look(.snow, .blob), look(.sky, .blob),  look(.sky, .blob),  look(.sky, .wide),
    look(.blue, .wide), look(.blue, .wide), look(.navy, .wide), look(.navy, .dot),
};

// a palette color and a shape in one byte
pub const Step = packed struct(u8) { color: palette.Color, shape: particles.Shape };

pub fn look(color: palette.Color, shape: particles.Shape) Step {
    return .{ .color = color, .shape = shape };
}

// how a kind looks and moves. steps share its life evenly; a cell kind shows `cell` instead
// streak: fast, it shows the 2 px shape along its motion; tumble: a cell flips every few
// ticks; sway: px it wobbles sideways; glow: lit at night. life, gravity, drag, bounce, grip,
// splash, wind, flutter and fall move it (engine.particles.Pool says how)
pub const Spec = struct {
    steps: []const Step = &.{},
    cell: u32 = engine.cell.empty,
    life: [2]u8,
    gravity: f32 = 0.16,
    drag: f32 = 1,
    bounce: f32 = 0,
    grip: f32 = 0.5,
    glow: bool = false,
    streak: bool = false,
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
    // a puff of dust, pale against the ground, rising a little as it thins into its color
    // (snow: shade turns it the gray blue of the sky; peach turned pink there)
    .dust = .{
        .steps = &.{
            look(.snow, .blob), look(.snow, .blob), look(.snow, .blob),
            look(.snow, .blob), look(.snow, .dot),  look(.sand, .dot),
        },
        .life = .{ 14, 22 },
        .gravity = -0.01,
        .drag = 0.9,
    },
    // sand flicked by a boot: a short arc of pale grains settling darker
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
    // a grass blade flicked or cut, turning over as it flutters down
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
    // where a blade meets metal or stone: a white star, then a dot
    .glint = .{
        .steps = &.{ look(.snow, .plus), look(.sand, .plus), look(.sand, .dot) },
        .life = .{ 6, 6 },
        .gravity = 0,
        .glow = true,
    },
    // hot metal off a blade: white, cooling through sand and orange to rust, bouncing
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
    // the snapped cable's crackle: a white hot star, then a 2 px core cooling in place
    .arc = .{
        .steps = &.{
            look(.snow, .plus), look(.snow, .blob), look(.snow, .blob),  look(.sand, .blob),
            look(.sand, .blob), look(.sand, .dot),  look(.orange, .dot),
        },
        .life = .{ 12, 14 },
        .gravity = 0,
        .glow = true,
    },
    // the crackle's sparks: high arcs that bounce once and cool through the warm ramp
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
    // a lantern's ember: rises, flickers between hot and red (red reads on the lit ground),
    // drifts and dims over a long life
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
    // the ground split by Boulderhead's drop: a dark zig-zag on the ground, `\` and `/` pieces in
    // turn, lying there a while and fading out through the earth's colours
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
    // a lick of flame off a burning body: shoots up fast, hot white to sand to red, gone in a
    // blink (many of them read as fire, not as embers)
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
    // seed fluff drifting over a meadow by day: a light core with a sunlit side, catching
    // the sun now and then (a star for a few ticks), faint as it comes and goes
    .mote = .{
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
    // a mote of dust or pollen hanging in the sun, a pixel, glinting as it turns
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
    // straw dust from the dummy, slow to settle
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
        .cell = art_props.objects.leaf,
        .life = .{ 26, 34 },
        .gravity = 0.08,
        .drag = 0.92,
        .tumble = true,
    },
    .leaf_lime = leaf(.lime),
    .leaf_sand = leaf(.sand),
    .leaf_orange = leaf(.orange),
    .leaf_rust = leaf(.rust),
    .shard = .{ .cell = art_props.objects.shard, .life = .{ 26, 34 }, .bounce = 0.3, .grip = 0.4 },
    .straw = .{
        .cell = art_dummy.straw,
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
    // the vampire's change: cold mist pooling low at the feet, thinning from sky into navy
    .mist = .{
        .steps = mist_steps,
        .life = .{ 34, 50 },
        .gravity = 0,
        .drag = 0.93,
        .sway = 1,
        .wind = 0.01,
    },
    // the moon's slowing mist (its swings, its crescent, a slowed body): the same mist, lingering
    // twice as long (the user 2026-12-13: it vanished too quickly)
    .slow_mist = .{
        .steps = mist_steps,
        .life = .{ 70, 100 },
        .gravity = 0,
        .drag = 0.93,
        .sway = 1,
        .wind = 0.01,
    },
    // Fallow's poison dripping off a poisoned body, bursting purple where it lands
    .poison = .{
        .steps = &.{ look(.lime, .tall), look(.lime, .tall), look(.green, .tall) },
        .life = .{ 24, 32 },
        .gravity = 0.07,
        .grip = 0,
        .splash = .poison_fleck,
    },
    // Fallow's poison flung out of a cut along the swing (Pool.fling): a line of drops white
    // as they leave the cut (they show on the tinted body), lime, green as they fall, over a
    // line pink then purple (poison_under): one shows on either grass; bursting pink and purple
    .poison_jet = .{
        .steps = &.{
            look(.snow, .dot), look(.lime, .dot), look(.lime, .dot),  look(.lime, .dot),
            look(.lime, .dot), look(.lime, .dot), look(.green, .dot), look(.green, .dot),
        },
        .life = .{ 60, 60 },
        .gravity = 0.14,
        .drag = 0.985,
        .grip = 0,
        .splash = .poison_fleck,
    },
    .poison_under = .{
        .steps = &.{
            look(.pink, .dot),   look(.pink, .dot),   look(.purple, .dot), look(.purple, .dot),
            look(.purple, .dot), look(.purple, .dot), look(.purple, .dot), look(.purple, .dot),
        },
        .life = .{ 60, 60 },
        .gravity = 0.14,
        .drag = 0.985,
        .grip = 0,
        .splash = .poison_fleck,
    },
    // the jet's lead: a 2 px glob, the thickest of it
    .poison_glob = .{
        .steps = &.{
            look(.snow, .blob), look(.lime, .blob), look(.lime, .blob),  look(.lime, .blob),
            look(.lime, .blob), look(.lime, .blob), look(.green, .blob), look(.green, .blob),
        },
        .life = .{ 60, 60 },
        .gravity = 0.14,
        .drag = 0.985,
        .grip = 0,
        .splash = .poison_fleck,
    },
    // purple flecks bursting off a landed drop
    .poison_fleck = .{
        .steps = &.{ look(.pink, .blob), look(.purple, .dot), look(.wine, .dot) },
        .life = .{ 10, 16 },
        .grip = 0,
    },
    // a bubble rising off a poisoned body, popping purple
    .poison_bubble = .{
        .steps = &.{
            look(.lime, .blob),  look(.lime, .blob), look(.green, .blob), look(.lime, .dot),
            look(.purple, .dot),
        },
        .life = .{ 20, 28 },
        .gravity = 0,
        .grip = 0,
    },
    // red flung off the coat's lining as it flares: a short arc, darkening as it lands
    .blood = .{
        .steps = &.{ look(.red, .dot), look(.red, .dot), look(.wine, .dot) },
        .life = .{ 18, 26 },
        .gravity = 0.06,
        .grip = 0,
    },
    // the slow heal's shimmer: green glints rising slowly around the body, a star now and
    // then, fading into green as they go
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
    // the bait's scent: warm wisps curling up off it, rust into wine, drifting on the wind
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
    // an annoying mob fuming: a puff of steam blown up and out of its top, white thinning to
    // sky, quick and short like a huff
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
    // a blade look's hit at the contact (kb/design/weapons.txt blade levels): its drawn frames in
    // turn, still, the look and facing in its pick (Pool.blade_hit)
    .blade_hit = .{ .life = .{ 9, 9 }, .gravity = 0, .glow = true },
    // red lead paint knocked off the painted span: flakes turning over as they fall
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
});

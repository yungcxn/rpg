//! short lived bits of the world in a fixed pool: dust, droplets, sparks, leaves, chips
// FIXME: 1050 lines, two parts: the kinds' table (looks, motions, leaf specs: ~500 lines of data)
// and the pool that steps and draws them: particles.zig keeps the pool, particles/kinds.zig the
// table (the x/ rule); the fight's sparks and chips live here too, so the file is the game's
// fx pool, not the land's (land/FIXME.txt)

const std = @import("std");
const wind = @import("engine").wind;
const art = @import("../art/art.zig");
const palette = @import("palette");

const Color = palette.Color;

pub const max = 160;

// leaf, tilt, edge: a leaf face on, turned, edge on, its stem the ramp step down
pub const Shape = enum(u4) { dot, wide, tall, blob, slash, lash, plus, seed, leaf, tilt, edge };
const first_row = 6;
// the origin pixel of every shape in its cell (2 px margins: the sheet bevels nothing there)
pub const origin = [2]f32{ 2, 13 };

// shapes 8.. sit right of the first eight, in the same four rows
pub fn shape_cell(shape: Shape, color: Color, glow: bool) u32 {
    const index: u8 = @backingInt(shape);
    const column = index / 8 * 32 + index % 2 * 16 + @backingInt(color);
    const cell = art.cell(@intCast(column), @intCast(first_row + index % 8 / 2));
    return if (glow) art.glowing(cell) else cell;
}

// the one wind at a world spot (`engine.wind.blow`: what the grass and crowns sway in and
// the air sounds by) at the weather's strength (`weather.gusts`); + right, mostly west
pub fn wind_at(tick: u32, at: [2]f32, strength: f32) f32 {
    return wind.blow(tick, at[0], at[1], strength);
}

// the speed the wind blows light things at there, px a tick (+ right)
pub fn blown(tick: u32, at: [2]f32, strength: f32) f32 {
    return wind_at(tick, at, strength) * wind_px;
}

pub const Kind = enum(u8) {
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
    blood,
    balm,
    scent,
    huff,
    blade_hit,
    paint,
    sap,
    flame,
    crack,
    crack_up,
};

// a palette color and a shape in one byte
const Step = packed struct(u8) { color: Color, shape: Shape };

fn look(color: Color, shape: Shape) Step {
    return .{ .color = color, .shape = shape };
}

// how a kind looks and moves. steps share its life evenly; a cell kind shows `cell` instead.
// per tick: speed times `drag`, z speed minus `gravity`; landing it bounces back up with
// `bounce` of its fall (only falls faster than `min_bounce`) and keeps `grip` of its ground
// speed; `splash`: it dies landing into two of those. streak: fast, it shows the 2 px shape
// along its motion; tumble: a cell flips every few ticks; sway: px it wobbles sideways;
// wind: the share of the gap to the wind's speed it takes up a tick while in the air;
// flutter: a falling leaf, swinging that many px side to side as it sinks `fall` px a tick
// (fastest through the swing's middle, rising a little at its ends), turning with the swing
const Spec = struct {
    steps: []const Step = &.{},
    cell: u32 = art.empty,
    life: [2]u8,
    gravity: f32 = 0.16,
    drag: f32 = 1,
    bounce: f32 = 0,
    grip: f32 = 0.5,
    glow: bool = false,
    streak: bool = false,
    tumble: bool = false,
    sway: f32 = 0,
    splash: ?Kind = null,
    wind: f32 = 0,
    flutter: f32 = 0,
    fall: f32 = 0,
};

const min_bounce = 0.4;
const streak_speed = 1.1;
const tumble_ticks = 4;
const sway_rate = 0.09;
// what the wind blows light things at, px a tick per unit of the wind: a calm day's breeze
// drifts them slowly west, a gust sweeps them along
const wind_px = 0.5;
// a leaf's swing: 1/256 turn a tick (a swing in 64 ticks), and how far its sinking speeds
// up through the middle and turns to a rise at the ends (a share of `fall`)
const swing_step = 4;
const swing_lift = 1.2;
// a turn is 256 steps; a quarter of it offsets sine to cosine
const turn_steps = 256;
// the sine table's amplitude
const sine_scale = 256;
const quarter_turn = 64;
// shares (drag, bounce, grip, wind, lift) are fixed point with 8 fractional bits
const share_bits = 8;
const share_one = 1 << share_bits;
// each leaf sinks at 7/8 to 9/8 of its kind's pace: a base plus the pick's top six bits / 4
const pace_base = 224;
const pace_pick_shift = 2;
// a pose is an eighth of a swing: 32 steps, rounded from 16 in
const pose_round = 16;
const pose_bits = 5;
// pick bits: the low one makes a leaf a tumbler, the next one mirrors it lying
const tumbler_bit = 1;
const flip_bit = 2;
// ground motion is squashed in y like the view
const view_squash = 0.6;
// a spray's picks are a third either side of what was asked
const spray_low = 0.67;
const spray_high = 1.33;
const range_steps = 1024;
// a landed drop's flecks: sideways and up, px a tick
const fleck_speed = 0.3;
const fleck_up = 0.6;
// a shape runs along its motion when one axis beats the other by this factor
const streak_ratio = 2;
const seed_salt = 0x5eed;
const rand_salt = 0x2545;

// a leaf off a crown: it lies a while where it lands, then shrinks away, a darker speck
// last (its life outlasts a fall from the crown)
fn leaf(comptime color: Color) Spec {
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

// how a leaf in the air shows through its swing, an eighth of it a pose: a rocking one
// tilts with the swing, edge on at the turns and mirrored on the way back; a tumbling one
// turns over twice a swing, its paler back catching the sun half the time
const Pose = struct { shape: Shape, flip: bool = false, back: bool = false };
const rocking = [8]Pose{
    .{ .shape = .leaf },               .{ .shape = .tilt },
    .{ .shape = .edge },               .{ .shape = .tilt, .flip = true },
    .{ .shape = .leaf, .flip = true }, .{ .shape = .tilt, .flip = true },
    .{ .shape = .edge, .flip = true }, .{ .shape = .tilt },
};
const tumbling = [8]Pose{
    .{ .shape = .leaf },
    .{ .shape = .tilt },
    .{ .shape = .edge },
    .{ .shape = .tilt, .flip = true, .back = true },
    .{ .shape = .leaf, .flip = true, .back = true },
    .{ .shape = .tilt, .flip = true, .back = true },
    .{ .shape = .edge, .flip = true },
    .{ .shape = .tilt },
};

// sin of a 1/256 turn, times `sine_scale`
const sine = blk: {
    var table: [turn_steps]i32 = undefined;
    for (&table, 0..) |*entry, i| {
        const a = @as(f64, @floatFromInt(i)) * std.math.tau / turn_steps;
        entry.* = @intFromFloat(@round(@sin(a) * sine_scale));
    }
    break :blk table;
};

// where a leaf is in its swing, a 1/256 turn: 0 the middle going right, 64 the right end
fn swing(age: u8, vary: u8) u8 {
    return vary +% age *% swing_step;
}

fn pose(age: u8, vary: u8) Pose {
    const phase = swing(age, vary);
    // the low bit picks a tumbler
    if (vary & tumbler_bit == tumbler_bit) {
        return tumbling[(phase *% 2 +% pose_round) >> pose_bits];
    }
    return rocking[(phase +% pose_round) >> pose_bits];
}

pub const specs = std.enums.EnumArray(Kind, Spec).init(.{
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
        .cell = art.objects.leaf,
        .life = .{ 26, 34 },
        .gravity = 0.08,
        .drag = 0.92,
        .tumble = true,
    },
    .leaf_lime = leaf(.lime),
    .leaf_sand = leaf(.sand),
    .leaf_orange = leaf(.orange),
    .leaf_rust = leaf(.rust),
    .shard = .{ .cell = art.objects.shard, .life = .{ 26, 34 }, .bounce = 0.3, .grip = 0.4 },
    .straw = .{
        .cell = art.dummy.straw,
        .life = .{ 26, 34 },
        .gravity = 0.1,
        .drag = 0.94,
        .tumble = true,
    },
    .oil = .{ .cell = art.oil, .life = .{ 26, 34 }, .grip = 0.2 },
    .scrap = .{
        .cell = art.scrap,
        .life = .{ 30, 40 },
        .bounce = 0.35,
        .grip = 0.4,
        .tumble = true,
    },
    // the vampire's change: cold mist pooling low at the feet, thinning from sky into navy
    .mist = .{
        .steps = &.{
            look(.snow, .blob), look(.sky, .blob),  look(.sky, .blob),  look(.sky, .wide),
            look(.blue, .wide), look(.blue, .wide), look(.navy, .wide), look(.navy, .dot),
        },
        .life = .{ 34, 50 },
        .gravity = 0,
        .drag = 0.93,
        .sway = 1,
        .wind = 0.01,
    },
    // Fallow's sap dripping off a poisoned body: a lime bead stretching as it falls, gone green
    .sap = .{
        .steps = &.{
            look(.lime, .dot), look(.lime, .tall), look(.green, .tall), look(.green, .dot),
        },
        .life = .{ 24, 32 },
        .gravity = 0.07,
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
    // an annoying machine fuming: a puff of steam blown up and out of its top, white thinning to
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
    // a blade look's hit at the contact (kb/design.txt blade levels): its drawn frames in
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

pub fn mix(v0: u32, salt: u32) u32 {
    var v = v0 *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

// fixed point state, packed to what it must hold: ground x, y and the height in 1/32 px
// (u16 holds the 1536 x 1024 px map), speeds in 1/256 px a tick (i16, up to 128 px)
const pos_one = 32;
const vel_one = 256;
const vel_per_pos = vel_one / pos_one;
// per kind motion in those units, from the spec at compile time: z speed lost a tick,
// speed kept a tick, bounce, grip and the wind taken up as shares of 256; a leaf's speed
// sideways through its swing's middle and its sinking speed
const Motion = struct {
    gravity: i32,
    drag: i32,
    bounce: i32,
    grip: i32,
    splash: ?Kind,
    wind: i32,
    flutter: i32,
    fall: i32,
};
const motion = blk: {
    var table: std.enums.EnumArray(Kind, Motion) = undefined;
    const swing_rad = std.math.tau * swing_step / @as(f64, turn_steps);
    for (std.enums.values(Kind)) |kind| {
        const spec = specs.get(kind);
        table.set(kind, .{
            .gravity = @round(spec.gravity * vel_one),
            .drag = @round(spec.drag * share_one),
            .bounce = @round(spec.bounce * share_one),
            .grip = @round(spec.grip * share_one),
            .splash = spec.splash,
            .wind = @round(spec.wind * share_one),
            .flutter = @round(spec.flutter * swing_rad * vel_one),
            .fall = @round(spec.fall * vel_one),
        });
    }
    break :blk table;
};
const min_bounce_q: i32 = @round(min_bounce * vel_one);
const swing_lift_q: i32 = @round(swing_lift * share_one);

fn to_pos(v: f32) u16 {
    return @intFromFloat(std.math.clamp(@round(v * pos_one), 0, std.math.maxInt(u16)));
}

fn to_vel(v: f32) i16 {
    const limit: f32 = std.math.maxInt(i16);
    return @intFromFloat(std.math.clamp(@round(v * vel_one), -limit, limit));
}

fn moved(pos: u16, speed: i32) u16 {
    const target = @as(i32, pos) + @divTrunc(speed, vel_per_pos);
    return @intCast(std.math.clamp(target, 0, std.math.maxInt(u16)));
}

// a compact struct of arrays: 16 bytes a particle
pub const Pool = struct {
    x: [max]u16 = undefined,
    y: [max]u16 = undefined,
    z: [max]u16 = undefined,
    vx: [max]i16 = undefined,
    vy: [max]i16 = undefined,
    vz: [max]i16 = undefined,
    age: [max]u8 = undefined,
    life: [max]u8 = undefined,
    kind: [max]Kind = undefined,
    // a per particle pick: sway, tumble and swing phase, a leaf's pace
    vary: [max]u8 = undefined,
    n: u8 = 0,
    rng: u32 = 0,
    // the tick being stepped and the weather's wind strength (`weather.gusts`, set by what
    // spawns the air's particles) for `wind_at`
    tick: u32 = 0,
    gusts: f32 = 1,

    pub fn seed(self: *Pool, tick: u32) void {
        self.rng = mix(tick, seed_salt);
        self.tick = tick;
    }

    fn wind_speed(self: *const Pool, i: usize) i32 {
        return to_vel(blown(self.tick, self.ground(i), self.gusts));
    }

    pub fn rand(self: *Pool) u32 {
        self.rng = mix(self.rng, rand_salt);
        return self.rng;
    }

    // a pick in lo..hi
    pub fn range(self: *Pool, lo: f32, hi: f32) f32 {
        const pick: f32 = @floatFromInt(self.rand() % range_steps);
        return lo + (hi - lo) * pick / (range_steps - 1);
    }

    // true about once in `n` calls
    pub fn chance(self: *Pool, n: u32) bool {
        return self.rand() % n == 0;
    }

    // one particle at ground point `at`, `z` px up, speed `vel` (x, y, up) px a tick; a full
    // pool drops it
    pub fn emit(self: *Pool, kind: Kind, at: [2]f32, z: f32, vel: [3]f32) void {
        if (self.n == max) return;
        const spec = specs.get(kind);
        const i = self.n;
        self.x[i] = to_pos(at[0]);
        self.y[i] = to_pos(at[1]);
        self.z[i] = to_pos(z);
        self.vx[i] = to_vel(vel[0]);
        self.vy[i] = to_vel(vel[1]);
        self.vz[i] = to_vel(vel[2]);
        self.age[i] = 0;
        const life_span = spec.life[1] - spec.life[0] + 1;
        self.life[i] = spec.life[0] + @as(u8, @intCast(self.rand() % life_span));
        self.kind[i] = kind;
        self.vary[i] = @truncate(self.rand());
        self.n += 1;
    }

    // `n` particles from `at`, `z` up, flying along `dir` (radians, 0 = right, y down)
    // within `spread` either side, `speed` px per tick on the ground and `up` px per tick
    // up, each ± a third; the ground motion is squashed in y like the view
    pub fn spray(
        self: *Pool,
        kind: Kind,
        at: [2]f32,
        z: f32,
        n: usize,
        dir: f32,
        spread: f32,
        speed: f32,
        up: f32,
    ) void {
        for (0..n) |_| {
            const angle = dir + self.range(-spread, spread);
            const along = speed * self.range(spray_low, spray_high);
            const vz = up * self.range(spray_low, spray_high);
            self.emit(kind, at, z, .{ @cos(angle) * along, @sin(angle) * along * view_squash, vz });
        }
    }

    // a blade look's hit at `at`, `z` up: the pick holds the weapon, its look and the facing
    pub fn blade_hit(self: *Pool, at: [2]f32, z: f32, weapon: u4, level: u2, mirrored: bool) void {
        if (self.n == max) return;
        self.emit(.blade_hit, at, z, .{ 0, 0, 0 });
        const hit: HitPick = .{ .weapon = weapon, .level = level, .mirrored = mirrored };
        self.vary[self.n - 1] = @bitCast(hit);
    }

    // all around `at`
    pub fn burst(self: *Pool, kind: Kind, at: [2]f32, z: f32, n: usize, speed: f32, up: f32) void {
        self.spray(kind, at, z, n, 0, std.math.pi, speed, up);
    }

    pub fn count(self: *const Pool, kind: Kind) usize {
        var c: usize = 0;
        for (self.kind[0..self.n]) |k| c += @intFromBool(k == kind);
        return c;
    }

    // particle i's ground point and height, px
    pub fn ground(self: *const Pool, i: usize) [2]f32 {
        const x: f32 = @floatFromInt(self.x[i]);
        const y: f32 = @floatFromInt(self.y[i]);
        return .{ x / pos_one, y / pos_one };
    }

    pub fn height(self: *const Pool, i: usize) f32 {
        const z: f32 = @floatFromInt(self.z[i]);
        return z / pos_one;
    }

    // one tick in integers (the wind aside): move, ride the wind, swing, fall, bounce, age;
    // the dead leave (the rest keep their order), drops that landed burst into flecks
    pub fn step(self: *Pool) void {
        var landed: [max][2]u16 = undefined;
        var landed_kind: [max]Kind = undefined;
        var n_landed: usize = 0;
        var keep: u8 = 0;

        for (0..self.n) |i| {
            const moves = motion.get(self.kind[i]);
            const airborne = self.z[i] > 0;

            var vx = @as(i32, self.vx[i]) * moves.drag >> share_bits;
            var vy = @as(i32, self.vy[i]) * moves.drag >> share_bits;
            var vz = (@as(i32, self.vz[i]) * moves.drag >> share_bits) - moves.gravity;

            if (moves.wind > 0 and airborne) {
                vx += (self.wind_speed(i) - vx) * moves.wind >> share_bits;
            }

            var sideways: i32 = 0;
            if (moves.flutter > 0 and airborne) {
                const phase = swing(self.age[i], self.vary[i]);
                sideways = @divTrunc(moves.flutter * sine[phase +% quarter_turn], sine_scale);
                // each leaf its own pace, 7/8 to 9/8 of the kind's
                const pace = pace_base + @as(i32, self.vary[i] >> pace_pick_shift);
                const fall = moves.fall * pace >> share_bits;
                const lift = swing_lift_q * sine[phase *% 2 +% quarter_turn] >> share_bits;
                vz = -(fall * (share_one + lift) >> share_bits);
            }

            self.x[i] = moved(self.x[i], vx + sideways);
            self.y[i] = moved(self.y[i], vy);
            const z = @as(i32, self.z[i]) + @divTrunc(vz, vel_per_pos);
            self.age[i] += 1;
            var alive = self.age[i] < self.life[i];

            if (z <= 0 and (moves.gravity > 0 or moves.flutter > 0)) {
                if (moves.splash) |splash_kind| {
                    landed[n_landed] = .{ self.x[i], self.y[i] };
                    landed_kind[n_landed] = splash_kind;
                    n_landed += 1;
                    alive = false;
                }
                const bounces = moves.bounce > 0 and vz < -min_bounce_q;
                vx = vx * moves.grip >> share_bits;
                vy = vy * moves.grip >> share_bits;
                vz = if (bounces) -vz * moves.bounce >> share_bits else 0;
            }

            self.z[i] = @intCast(std.math.clamp(z, 0, std.math.maxInt(u16)));
            self.vx[i] = @intCast(vx);
            self.vy[i] = @intCast(vy);
            self.vz[i] = @intCast(std.math.clamp(vz, -std.math.maxInt(i16), std.math.maxInt(i16)));

            if (!alive) continue;
            self.move(keep, i);
            keep += 1;
        }
        self.n = keep;

        for (landed[0..n_landed], landed_kind[0..n_landed]) |pos, kind| {
            const ground_px = [2]f32{ @floatFromInt(pos[0]), @floatFromInt(pos[1]) };
            const spot = [2]f32{ ground_px[0] / pos_one, ground_px[1] / pos_one };
            self.emit(kind, spot, 0, .{ -fleck_speed, 0, fleck_up });
            self.emit(kind, spot, 0, .{ fleck_speed, 0, fleck_up });
        }
    }

    fn move(self: *Pool, to: usize, from: usize) void {
        if (to == from) return;
        inline for (.{ "x", "y", "z", "vx", "vy", "vz", "age", "life", "kind", "vary" }) |f| {
            @field(self, f)[to] = @field(self, f)[from];
        }
    }

    // particle i as a flat sprite on whole art px (its key: the ground y)
    pub fn sprite(self: *const Pool, i: usize) art.Sprite {
        const spec = specs.get(self.kind[i]);
        const age: f32 = @floatFromInt(self.age[i]);
        const phase: f32 = @floatFromInt(self.vary[i]);
        const wobble = if (spec.sway > 0) @sin(age * sway_rate + phase) * spec.sway else 0;
        const ground_xy = self.ground(i);
        const x = @floor(ground_xy[0] + wobble);
        const y = @floor(ground_xy[1] - self.height(i));
        if (self.kind[i] == .blade_hit) return hit_sprite_at(self, i, .{ x, y });
        if (spec.steps.len == 0) {
            var cell: art.Cell = @bitCast(spec.cell);
            cell.flip = spec.tumble and (self.age[i] / tumble_ticks +% self.vary[i]) % 2 == 0;
            const half = art.tile_px / 2;
            return art.flat(art.sprite(x - half, y - half, @bitCast(cell), 1, 1));
        }
        const at = @as(usize, self.age[i]) * spec.steps.len / self.life[i];
        var now = spec.steps[@min(at, spec.steps.len - 1)];
        // a leaf turns with its swing in the air and lies either way round
        var flip = self.vary[i] & flip_bit != 0;
        if (spec.flutter > 0 and self.z[i] > 0) {
            const swing_pose = pose(self.age[i], self.vary[i]);
            now.shape = swing_pose.shape;
            flip = swing_pose.flip;
            if (swing_pose.back) now.color = palette.ramps[@backingInt(now.color)].up;
        }
        const velocity = [3]i32{ self.vx[i], self.vy[i], self.vz[i] };
        const shape = if (spec.streak) streak(velocity) orelse now.shape else now.shape;
        var cell: art.Cell = @bitCast(shape_cell(shape, now.color, spec.glow));
        cell.flip = flip and spec.flutter > 0;
        // a mirrored cell puts the origin pixel at the far side
        const origin_x = if (cell.flip) art.tile_px - 1 - origin[0] else origin[0];
        return art.flat(art.sprite(x - origin_x, y - origin[1], @bitCast(cell), 1, 1));
    }
};

const HitPick = packed struct(u8) { weapon: u4, level: u2, mirrored: bool, rest: u1 = 0 };

// a blade hit's frame now, its cell's middle on the particle
fn hit_sprite_at(self: *const Pool, i: usize, at: [2]f32) art.Sprite {
    const pick: HitPick = @bitCast(self.vary[i]);
    const f = @as(usize, self.age[i]) * art.sword.hit_frames / self.life[i];
    const shown = art.sword.hit(pick.weapon, pick.level, @min(f, art.sword.hit_frames - 1));
    var cell: art.Cell = @bitCast(shown.cell);
    cell.flip = pick.mirrored;
    const half = art.sword.hit_cell_px / 2;
    const box_w = @as(u32, shown.w) * art.tile_px;
    const box_x = if (pick.mirrored) art.sword.hit_cell_px - shown.at[0] - box_w else shown.at[0];
    const x = at[0] - half + @as(f32, @floatFromInt(box_x));
    const y = at[1] - half + @as(f32, @floatFromInt(shown.at[1]));
    return art.flat(art.sprite(x, y, @bitCast(cell), shown.w, shown.h));
}

// the 2 px shape along a fast motion on screen (z up is screen y up), null when slow
fn streak(v: [3]i32) ?Shape {
    const sx = v[0];
    const sy = v[1] - v[2];
    const fast: i32 = @round(streak_speed * vel_one);
    if (sx * sx + sy * sy < fast * fast) return null;
    if (@abs(sx) > streak_ratio * @abs(sy)) return .wide;
    if (@abs(sy) > streak_ratio * @abs(sx)) return .tall;
    return if ((sx > 0) == (sy > 0)) .slash else .lash;
}

test "the pool: no more than max, same seed same particles, the dead leave in order" {
    const t = std.testing;
    var a: Pool = .{};
    var b: Pool = .{};
    a.seed(77);
    b.seed(77);
    a.burst(.spark, .{ 100, 100 }, 4, 200, 1.5, 1);
    b.burst(.spark, .{ 100, 100 }, 4, 200, 1.5, 1);
    try t.expectEqual(@as(usize, max), a.n);
    for (0..40) |_| {
        a.step();
        b.step();
        try t.expectEqual(a.n, b.n);
        for (0..a.n) |i| {
            try t.expectEqual(a.ground(i), b.ground(i));
            try t.expectEqual(a.sprite(i), b.sprite(i));
        }
    }
    try t.expectEqual(@as(usize, 0), a.n);
    // another seed, other picks
    var c: Pool = .{};
    c.seed(78);
    c.burst(.spark, .{ 100, 100 }, 4, 4, 1.5, 1);
    a.seed(77);
    a.burst(.spark, .{ 100, 100 }, 4, 4, 1.5, 1);
    try t.expect(a.vx[0] != c.vx[0] or a.vy[0] != c.vy[0]);
    // short lives leave first, the rest keep their order
    var p: Pool = .{};
    p.emit(.fleck, .{ 0, 0 }, 9, .{ 0, 0, 0 });
    p.emit(.mote, .{ 1, 0 }, 9, .{ 0, 0, 0 });
    p.emit(.fleck, .{ 2, 0 }, 9, .{ 0, 0, 0 });
    p.emit(.ember, .{ 3, 0 }, 9, .{ 0, 0, 0 });
    for (0..10) |_| p.step();
    try t.expectEqual(@as(usize, 2), p.n);
    try t.expectEqual(Kind.mote, p.kind[0]);
    try t.expectEqual(Kind.ember, p.kind[1]);
}

test "a leaf swings side to side as it sinks, turning; it lands, lies a while, then fades" {
    const t = std.testing;
    const edge: art.Cell = @bitCast(shape_cell(.edge, .sand, false));
    for ([_]u8{ 0, 1 }) |tumbler| {
        var p: Pool = .{};
        // still air: only its own swing moves it
        p.gusts = 0;
        p.emit(.leaf_sand, .{ 100, 100 }, 30, .{ 0, 0, 0 });
        p.vary[0] = tumbler;
        const life = p.life[0];
        var lo: f32 = 100;
        var hi: f32 = 100;
        var landed: ?u8 = null;
        var flips = [2]bool{ false, false };
        var backs: usize = 0;
        var edges: usize = 0;
        var rose = false;
        while (p.n == 1) {
            const z = p.height(0);
            const s = p.sprite(0);
            const c: art.Cell = @bitCast(s.cell);
            if (z > 0) {
                flips[@intFromBool(c.flip)] = true;
                edges += @intFromBool(c.tx == edge.tx and c.ty == edge.ty);
                backs += @intFromBool(c.tx % 16 == @backingInt(Color.snow));
                lo = @min(lo, p.ground(0)[0]);
                hi = @max(hi, p.ground(0)[0]);
            } else if (landed == null) landed = p.age[0];
            p.step();
            if (p.n == 1 and p.height(0) > z and z > 0) rose = true;
            if (landed != null and p.n == 1) try t.expect(p.height(0) == 0);
        }
        try t.expect(hi - lo > 5 and hi - lo < 9);
        try t.expect(landed.? > 90 and landed.? < 170);
        // it lies at least a second before it is gone
        try t.expect(life - landed.? > 50);
        try t.expect(flips[0] and flips[1] and edges > 0 and rose);
        // only a tumbler shows its paler back in the air
        try t.expectEqual(tumbler == 1, backs > 0);
    }
    // lying, then darker and smaller at the end
    var q: Pool = .{};
    q.emit(.leaf_lime, .{ 50, 50 }, 0, .{ 0, 0, 0 });
    const first: art.Cell = @bitCast(q.sprite(0).cell);
    q.age[0] = q.life[0] - 1;
    const last: art.Cell = @bitCast(q.sprite(0).cell);
    try t.expectEqual(@as(u8, @backingInt(Color.lime)), first.tx % 16);
    try t.expectEqual(@as(u8, @backingInt(Color.green)), last.tx % 16);
}

test "light things ride the one wind: west on the breeze, faster in a gust" {
    const t = std.testing;
    var slow: usize = 0;
    var swept: usize = 0;
    var tick: u32 = 0;
    while (tick < 3600) : (tick += 7) {
        var p: Pool = .{};
        p.seed(tick);
        const at = [2]f32{ 300 + @as(f32, @floatFromInt(tick % 400)), 200 };
        p.emit(.speck, at, 10, .{ 0, 0, 0 });
        p.step();
        const want = blown(tick, p.ground(0), 1);
        try t.expectEqual(want, wind_at(tick, p.ground(0), 1) * wind_px);
        try t.expect(want < 0);
        if (want < -0.1) try t.expect(p.vx[0] < 0);
        slow += @intFromBool(want > -0.2);
        swept += @intFromBool(want < -0.35);
    }
    // mostly a slow drift, now and then swept along by a gust
    try t.expect(slow > swept * 3 and swept > 0);
    // a windy spell blows harder
    try t.expect(@abs(blown(100, .{ 300, 200 }, 2)) > @abs(blown(100, .{ 300, 200 }, 1)));
}

test "particles fall, bounce smaller, settle; drops burst into flecks; embers rise" {
    const t = std.testing;
    var p: Pool = .{};
    p.seed(1);
    p.emit(.spark, .{ 0, 0 }, 10, .{ 0, 0, 0 });
    p.life[0] = 200;
    var bounced = false;
    var peak_after: f32 = 0;
    for (0..40) |_| {
        const before = p.vz[0];
        p.step();
        if (before < 0 and p.vz[0] > 0) bounced = true;
        if (bounced) peak_after = @max(peak_after, p.height(0));
    }
    try t.expect(bounced and peak_after > 0 and peak_after < 10);
    var d: Pool = .{};
    d.emit(.drop, .{ 5, 5 }, 2, .{ 0, 0, 0 });
    for (0..6) |_| d.step();
    try t.expectEqual(@as(usize, 2), d.count(.fleck));
    try t.expectEqual(@as(usize, 0), d.count(.drop));
    var e: Pool = .{};
    e.emit(.ember, .{ 5, 5 }, 2, .{ 0, 0, 0.1 });
    for (0..20) |_| e.step();
    try t.expect(e.height(0) > 2);
}

test "a particle draws as its shape's cell, on whole px, origin pixel on its spot" {
    const t = std.testing;
    var p: Pool = .{};
    p.emit(.dust, .{ 10.7, 20.2 }, 3.5, .{ 0, 0, 0 });
    const s = p.sprite(0);
    try t.expectEqual(@as(f32, 10 - origin[0]), s.x);
    try t.expectEqual(@as(f32, 16 - origin[1]), s.y);
    try t.expectEqual(shape_cell(.blob, .snow, false), s.cell);
    try t.expect(@as(art.Size, @bitCast(s.size)).flat);
    // every kind draws at every age and pick (cells tumble, lines sway); a blade hit's pick is
    // its look (Pool.blade_hit, tested in Game/test_particles.zig)
    for (std.enums.values(Kind)) |k| {
        if (k == .blade_hit) continue;
        var q: Pool = .{};
        q.emit(k, .{ 40, 40 }, 2, .{ 1, 1, 1 });
        for (0..256) |v| {
            q.vary[0] = @intCast(v);
            q.age[0] = @intCast(v % q.life[0]);
            const sp = q.sprite(0);
            try t.expect(@abs(sp.x - 40) < 14 and @abs(sp.y - 38) < 16);
        }
    }
    // a fast spark streaks along its motion
    try t.expectEqual(Shape.wide, streak(.{ 512, 0, 0 }).?);
    try t.expectEqual(Shape.tall, streak(.{ 0, 0, 512 }).?);
    try t.expectEqual(Shape.lash, streak(.{ 384, 0, 384 }).?);
    try t.expectEqual(@as(?Shape, null), streak(.{ 50, 0, 50 }));
    // the packed pool: 16 bytes a particle
    try t.expectEqual(16, (@sizeOf(Pool) - 16) / max);
}

test "every shape cell holds its shape, every color in the palette's place" {
    @setEvalBranchQuota(100_000);
    const pixels = std.enums.EnumArray(Shape, u8).init(.{
        .dot = 1,
        .wide = 2,
        .tall = 2,
        .blob = 4,
        .slash = 2,
        .lash = 2,
        .plus = 5,
        .seed = 3,
        .leaf = 5,
        .tilt = 4,
        .edge = 3,
    });
    for (std.enums.values(Shape)) |s| for (1..16) |ci| {
        const color: Color = @fromBackingInt(@intCast(ci));
        const c: art.Cell = @bitCast(shape_cell(s, color, false));
        const left = @as(usize, c.tx) * art.tile_px;
        const top = @as(usize, c.ty) * art.tile_px;
        // a seed's side pixel is the color's warm neighbor, a leaf's shade its step down
        const second: u8 = switch (s) {
            .seed => @backingInt(palette.warm[ci]),
            .leaf, .tilt, .edge => @backingInt(palette.ramps[ci].down),
            else => @intCast(ci),
        };
        var n: u8 = 0;
        for (0..art.tile_px) |y| for (0..art.tile_px) |x| {
            const v = art.pixel(left + x, top + y);
            if (v == 0) continue;
            if (v != ci) try std.testing.expectEqual(second, v);
            n += 1;
        };
        try std.testing.expectEqual(pixels.get(s), n);
        const ox: usize = @intFromFloat(origin[0]);
        const oy: usize = @intFromFloat(origin[1]);
        const o = art.pixel(left + ox, top + oy);
        if (s != .slash) try std.testing.expectEqual(ci, o);
    };
}

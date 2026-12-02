// short lived bits of the world: dust, grains, grass blades, droplets, sparks, embers, motes
// and the chips things shed. a fixed pool (no allocation), stepped once a tick, drawn as 1-2
// px shapes from sheet rows 6..9 (a shape per half row, a column per palette color, the
// shape's origin pixel at `origin` of its cell) or as small sheet cells; each particle sorts
// with the sprites by its ground y and flies `z` px above it. deterministic: the game seeds
// the pool with its tick, every random pick hashes on from there.
const std = @import("std");
const art = @import("art.zig");
const palette = @import("palette");

const C = palette.Color;

pub const max = 160;

// u3: a step (5 bit color, shape) stays one byte
pub const Shape = enum(u3) { dot, wide, tall, blob, slash, lash, plus, seed };
const first_row = 6;
// the origin pixel of every shape in its cell (2 px margins: the sheet bevels nothing there)
pub const origin = [2]f32{ 2, 13 };

pub fn shape_cell(s: Shape, c: C, glow: bool) u32 {
    const i: u8 = @backingInt(s);
    const col = i % 2 * palette.rgb.len + @backingInt(c);
    const cl = art.cell(@intCast(col), @intCast(first_row + i / 2));
    return if (glow) art.glowing(cl) else cl;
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
    trail,
    chaff,
    tuft,
    leaf,
    shard,
    straw,
    oil,
    scrap,
};

// a palette color and a shape in one byte
const Step = packed struct(u8) { color: C, shape: Shape };

fn st(c: C, s: Shape) Step {
    return .{ .color = c, .shape = s };
}

// how a kind looks and moves. steps share its life evenly; a cell kind shows `cell` instead.
// per tick: speed times `drag`, z speed minus `gravity`; landing it bounces back up with
// `bounce` of its fall (only falls faster than `min_bounce`) and keeps `grip` of its ground
// speed; `splash`: it dies landing into two of those. streak: fast, it shows the 2 px shape
// along its motion; tumble: a cell flips every few ticks; sway: px it wobbles sideways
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
};

const min_bounce = 0.4;
const streak_speed = 1.1;
const tumble_ticks = 4;
const sway_rate = 0.09;

pub const specs = std.enums.EnumArray(Kind, Spec).init(.{
    // a puff of dust, pale against the ground, rising a little as it thins into its color
    .dust = .{
        .steps = &.{
            st(.snow, .blob),  st(.snow, .blob), st(.peach, .blob),
            st(.peach, .blob), st(.peach, .dot), st(.sand, .dot),
        },
        .life = .{ 14, 22 },
        .gravity = -0.01,
        .drag = 0.9,
    },
    // sand flicked by a boot: a short arc of pale grains settling darker
    .grain = .{
        .steps = &.{ st(.peach, .dot), st(.peach, .dot), st(.orange, .dot) },
        .life = .{ 16, 24 },
        .grip = 0,
    },
    // earth torn up by claws
    .clod = .{
        .steps = &.{ st(.umber, .blob), st(.umber, .dot), st(.wine, .dot) },
        .life = .{ 18, 26 },
        .bounce = 0.3,
        .grip = 0.3,
    },
    // a grass blade flicked or cut, turning over as it flutters down
    .blade = .{
        .steps = &.{
            st(.green, .slash), st(.green, .tall),  st(.green, .lash),
            st(.green, .wide),  st(.green, .slash), st(.green, .dot),
        },
        .life = .{ 24, 34 },
        .gravity = 0.05,
        .drag = 0.92,
        .grip = 0,
    },
    // water thrown up by a foot in the shallows or on a wet road
    .drop = .{
        .steps = &.{ st(.snow, .dot), st(.cyan, .dot), st(.deepsea, .dot) },
        .life = .{ 12, 18 },
        .gravity = 0.18,
        .grip = 0,
        .splash = .fleck,
    },
    // a droplet bursting from a landing drop
    .fleck = .{ .steps = &.{ st(.snow, .dot), st(.cyan, .dot) }, .life = .{ 5, 8 }, .grip = 0 },
    // a drop falling off a wet crown
    .drip = .{
        .steps = &.{ st(.cyan, .tall), st(.cyan, .tall), st(.snow, .dot) },
        .life = .{ 40, 40 },
        .gravity = 0.1,
        .splash = .fleck,
    },
    // where a blade meets metal or stone: a white star, then a dot
    .glint = .{
        .steps = &.{ st(.snow, .plus), st(.lemon, .plus), st(.lemon, .dot) },
        .life = .{ 6, 6 },
        .gravity = 0,
        .glow = true,
    },
    // hot metal off a blade: white, cooling through sand and orange to rust, bouncing
    .spark = .{
        .steps = &.{ st(.cream, .dot), st(.lemon, .dot), st(.gold, .dot), st(.scarlet, .dot) },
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
            st(.snow, .plus),  st(.snow, .blob), st(.snow, .blob), st(.lemon, .blob),
            st(.lemon, .blob), st(.lemon, .dot), st(.gold, .dot),
        },
        .life = .{ 12, 14 },
        .gravity = 0,
        .glow = true,
    },
    // the crackle's sparks: high arcs that bounce once and cool through the warm ramp
    .zap = .{
        .steps = &.{
            st(.snow, .dot), st(.snow, .dot), st(.lemon, .dot),   st(.lemon, .dot),
            st(.gold, .dot), st(.gold, .dot), st(.scarlet, .dot), st(.blood, .dot),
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
            st(.cream, .tall),   st(.lemon, .tall),   st(.cream, .tall),   st(.scarlet, .tall),
            st(.lemon, .tall),   st(.gold, .tall),    st(.scarlet, .tall), st(.lemon, .tall),
            st(.scarlet, .tall), st(.gold, .tall),    st(.scarlet, .tall), st(.lemon, .tall),
            st(.scarlet, .tall), st(.scarlet, .tall), st(.gold, .tall),    st(.scarlet, .tall),
            st(.scarlet, .dot),  st(.blood, .dot),    st(.scarlet, .dot),  st(.blood, .dot),
        },
        .life = .{ 80, 110 },
        .gravity = -0.012,
        .drag = 0.96,
        .glow = true,
        .sway = 2,
    },
    // seed fluff drifting over a meadow by day: a light core with a sunlit side, catching
    // the sun now and then (a star for a few ticks), faint as it comes and goes
    .mote = .{
        .steps = &.{
            st(.peach, .dot), st(.snow, .seed), st(.snow, .seed),  st(.snow, .seed),
            st(.snow, .seed), st(.snow, .plus), st(.snow, .seed),  st(.snow, .seed),
            st(.snow, .seed), st(.snow, .seed), st(.snow, .seed),  st(.snow, .seed),
            st(.snow, .seed), st(.snow, .seed), st(.snow, .seed),  st(.snow, .plus),
            st(.snow, .seed), st(.snow, .seed), st(.snow, .seed),  st(.snow, .seed),
            st(.snow, .seed), st(.snow, .seed), st(.peach, .seed), st(.peach, .dot),
        },
        .life = .{ 160, 230 },
        .gravity = 0,
        .sway = 3,
    },
    // the glow a bolt leaves behind
    .trail = .{
        .steps = &.{ st(.snow, .dot), st(.cyan, .dot), st(.jade, .dot) },
        .life = .{ 8, 12 },
        .gravity = 0,
        .drag = 0.85,
        .glow = true,
    },
    // straw dust from the dummy, slow to settle
    .chaff = .{
        .steps = &.{ st(.gold, .dot), st(.orange, .dot) },
        .life = .{ 24, 34 },
        .gravity = 0.02,
        .drag = 0.9,
        .sway = 1,
    },
    // fur shed in a change
    .tuft = .{
        .steps = &.{ st(.magenta, .wide), st(.violet, .dot), st(.wine, .dot) },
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
// speed kept a tick, bounce and grip as shares of 256
const Motion = struct { gravity: i32, drag: i32, bounce: i32, grip: i32, splash: ?Kind };
const motion = blk: {
    var m: std.enums.EnumArray(Kind, Motion) = undefined;
    for (std.enums.values(Kind)) |k| {
        const s = specs.get(k);
        m.set(k, .{
            .gravity = @round(s.gravity * vel_one),
            .drag = @round(s.drag * 256),
            .bounce = @round(s.bounce * 256),
            .grip = @round(s.grip * 256),
            .splash = s.splash,
        });
    }
    break :blk m;
};
const min_bounce_q: i32 = @round(min_bounce * vel_one);

fn to_pos(v: f32) u16 {
    return @intFromFloat(std.math.clamp(@round(v * pos_one), 0, std.math.maxInt(u16)));
}

fn to_vel(v: f32) i16 {
    const lim: f32 = std.math.maxInt(i16);
    return @intFromFloat(std.math.clamp(@round(v * vel_one), -lim, lim));
}

fn moved(p: u16, v: i32) u16 {
    const to = @as(i32, p) + @divTrunc(v, vel_per_pos);
    return @intCast(std.math.clamp(to, 0, std.math.maxInt(u16)));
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
    // a per particle pick: sway phase, tumble phase
    vary: [max]u8 = undefined,
    n: u8 = 0,
    rng: u32 = 0,

    pub fn seed(self: *Pool, tick: u32) void {
        self.rng = mix(tick, 0x5eed);
    }

    pub fn rand(self: *Pool) u32 {
        self.rng = mix(self.rng, 0x2545);
        return self.rng;
    }

    // a pick in lo..hi
    pub fn range(self: *Pool, lo: f32, hi: f32) f32 {
        const u: f32 = @floatFromInt(self.rand() % 1024);
        return lo + (hi - lo) * u / 1023;
    }

    // true about once in `n` calls
    pub fn chance(self: *Pool, n: u32) bool {
        return self.rand() % n == 0;
    }

    // one particle at ground point `at`, `z` px up, speed `vel` (x, y, up) px a tick; a full
    // pool drops it
    pub fn emit(self: *Pool, kind: Kind, at: [2]f32, z: f32, vel: [3]f32) void {
        if (self.n == max) return;
        const s = specs.get(kind);
        const i = self.n;
        self.x[i] = to_pos(at[0]);
        self.y[i] = to_pos(at[1]);
        self.z[i] = to_pos(z);
        self.vx[i] = to_vel(vel[0]);
        self.vy[i] = to_vel(vel[1]);
        self.vz[i] = to_vel(vel[2]);
        self.age[i] = 0;
        self.life[i] = s.life[0] + @as(u8, @intCast(self.rand() % (s.life[1] - s.life[0] + 1)));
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
            const a = dir + self.range(-spread, spread);
            const v = speed * self.range(0.67, 1.33);
            const vz = up * self.range(0.67, 1.33);
            self.emit(kind, at, z, .{ @cos(a) * v, @sin(a) * v * 0.6, vz });
        }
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

    // one tick in integers: move, fall, bounce, age; the dead leave (the rest keep their
    // order), drops that landed burst into flecks
    pub fn step(self: *Pool) void {
        var landed: [max][2]u16 = undefined;
        var landed_kind: [max]Kind = undefined;
        var n_landed: usize = 0;
        var keep: u8 = 0;
        for (0..self.n) |i| {
            const m = motion.get(self.kind[i]);
            var vx = @as(i32, self.vx[i]) * m.drag >> 8;
            var vy = @as(i32, self.vy[i]) * m.drag >> 8;
            var vz = (@as(i32, self.vz[i]) * m.drag >> 8) - m.gravity;
            self.x[i] = moved(self.x[i], vx);
            self.y[i] = moved(self.y[i], vy);
            const z = @as(i32, self.z[i]) + @divTrunc(vz, vel_per_pos);
            self.age[i] += 1;
            var alive = self.age[i] < self.life[i];
            if (z <= 0 and m.gravity > 0) {
                if (m.splash) |sp| {
                    landed[n_landed] = .{ self.x[i], self.y[i] };
                    landed_kind[n_landed] = sp;
                    n_landed += 1;
                    alive = false;
                }
                const bounces = m.bounce > 0 and vz < -min_bounce_q;
                vx = vx * m.grip >> 8;
                vy = vy * m.grip >> 8;
                vz = if (bounces) -vz * m.bounce >> 8 else 0;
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
        for (landed[0..n_landed], landed_kind[0..n_landed]) |at, k| {
            const g = [2]f32{ @floatFromInt(at[0]), @floatFromInt(at[1]) };
            const p = [2]f32{ g[0] / pos_one, g[1] / pos_one };
            self.emit(k, p, 0, .{ -0.3, 0, 0.6 });
            self.emit(k, p, 0, .{ 0.3, 0, 0.6 });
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
        const s = specs.get(self.kind[i]);
        const age: f32 = @floatFromInt(self.age[i]);
        const phase: f32 = @floatFromInt(self.vary[i]);
        const wob = if (s.sway > 0) @sin(age * sway_rate + phase) * s.sway else 0;
        const g = self.ground(i);
        const x = @floor(g[0] + wob);
        const y = @floor(g[1] - self.height(i));
        if (s.steps.len == 0) {
            var c: art.Cell = @bitCast(s.cell);
            c.flip = s.tumble and (self.age[i] / tumble_ticks +% self.vary[i]) % 2 == 0;
            const half = art.tile_px / 2;
            return art.flat(art.sprite(x - half, y - half, @bitCast(c), 1, 1));
        }
        const at = @as(usize, self.age[i]) * s.steps.len / self.life[i];
        const now = s.steps[@min(at, s.steps.len - 1)];
        const v = [3]i32{ self.vx[i], self.vy[i], self.vz[i] };
        const shape = if (s.streak) streak(v) orelse now.shape else now.shape;
        const c = shape_cell(shape, now.color, s.glow);
        return art.flat(art.sprite(x - origin[0], y - origin[1], c, 1, 1));
    }
};

// the 2 px shape along a fast motion on screen (z up is screen y up), null when slow
fn streak(v: [3]i32) ?Shape {
    const sx = v[0];
    const sy = v[1] - v[2];
    const fast: i32 = @round(streak_speed * vel_one);
    if (sx * sx + sy * sy < fast * fast) return null;
    if (@abs(sx) > 2 * @abs(sy)) return .wide;
    if (@abs(sy) > 2 * @abs(sx)) return .tall;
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
    // every kind draws at every age and pick (cells tumble, lines sway)
    for (std.enums.values(Kind)) |k| {
        var q: Pool = .{};
        q.emit(k, .{ 40, 40 }, 2, .{ 1, 1, 1 });
        for (0..256) |v| {
            q.vary[0] = @intCast(v);
            q.age[0] = @intCast(v % q.life[0]);
            const sp = q.sprite(0);
            try t.expect(@abs(sp.x - 40) < 12 and @abs(sp.y - 38) < 16);
        }
    }
    // a fast spark streaks along its motion
    try t.expectEqual(Shape.wide, streak(.{ 512, 0, 0 }).?);
    try t.expectEqual(Shape.tall, streak(.{ 0, 0, 512 }).?);
    try t.expectEqual(Shape.lash, streak(.{ 384, 0, 384 }).?);
    try t.expectEqual(@as(?Shape, null), streak(.{ 50, 0, 50 }));
    // the packed pool: 16 bytes a particle
    try t.expectEqual(16, (@sizeOf(Pool) - 8) / max);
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
    });
    for (std.enums.values(Shape)) |s| for (1..palette.rgb.len) |ci| {
        const c: art.Cell = @bitCast(shape_cell(s, @fromBackingInt(@intCast(ci)), false));
        const left = @as(usize, c.tx) * art.tile_px;
        const top = @as(usize, c.ty) * art.tile_px;
        var n: u8 = 0;
        for (0..art.tile_px) |y| for (0..art.tile_px) |x| {
            const v = art.pixel(left + x, top + y);
            if (v == 0) continue;
            // a seed's side pixels are a softer color
            if (s != .seed) try std.testing.expectEqual(ci, v);
            n += 1;
        };
        try std.testing.expectEqual(pixels.get(s), n);
        const ox: usize = @intFromFloat(origin[0]);
        const oy: usize = @intFromFloat(origin[1]);
        const o = art.pixel(left + ox, top + oy);
        if (s != .slash) try std.testing.expectEqual(ci, o);
    };
}

//! who the glass meets: a crab under its coat, thrown, striking; a banger that is never held

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const blower_glass = @import("glass.zig");
const drawn = @import("cyborg_drawn").coat;
const Scratch = @import("cyborg_drawn").Scratch;

const Color = kit.Color;
const float = kit.float;
const since = kit.since;
const ground = kit.ground;
const Scene = blower_glass.Scene;

pub const Hit = struct { at: usize, push: f64 = 4, up: f64 = 0, over: f64 = 7 };

pub const Foe = struct {
    x: f64,
    // held up from below
    lift: f64 = 0,
    // walks in from this far to the right, below 0 from the left, from the frame `start` on
    from: f64 = 0,
    start: usize = 0,
    hits: []const Hit = &.{},
    dies: ?usize = null,
    // stands still in glass from the first to the second frame
    held: [2]usize = .{ 999, 999 },
};

pub const Seen = struct { x: f64, mob: kit.Mob };

const walk_in = 22;

pub fn seen(foe: Foe, t: usize) Seen {
    var out: Seen = .{ .x = foe.x, .mob = .{} };
    out.mob.flip = foe.from >= 0;
    out.mob.lift = foe.lift;
    if (foe.from != 0 and t < foe.start + walk_in) {
        out.x += foe.from * (1 - float(t -| foe.start) / walk_in);
        out.mob.walk = t / 3;
    }
    if (t >= foe.held[0] and t < foe.held[1]) out.mob.hurt = 0;
    for (foe.hits) |hit| if (since(t, hit.at)) |age| {
        const air = 2 * hit.up / 0.4;
        const now = float(age);
        if (hit.up > 0) {
            out.x += hit.push * @min(1, now / (air * 1.3));
            const again = @max(0, now - air);
            out.mob.lift += kit.toss(now, hit.up, 0.4) + kit.toss(again, hit.up * 0.34, 0.4);
        } else out.x += hit.push * ease.out(.cubic, @min(1, (now + 1) / hit.over));
        if (now < 9 or now < air) out.mob.hurt = age / 3 % 3;
        out.mob.flash = age < 1;
    };
    return out;
}

/// drawn, or flying apart once dead; its x
pub fn crab(s: Scene, foe: Foe) !f64 {
    const now = seen(foe, s.t);
    if (s.t < foe.start) return now.x;
    const dying = since(s.t, foe.dies orelse 999);
    if (dying != null and dying.? > 1) {
        const age = dying.? - 2;
        fall_apart(s, .{ now.x, ground - 7 - now.mob.lift }, age);
    } else {
        var mob = now.mob;
        if (dying != null) mob.flash = true;
        try kit.crab(s.c, s.cast, s.t, now.x, mob);
    }
    return now.x;
}

pub const Within = struct { at: [2]f64, r: f64 };

/// a crab carried round in a rolling ball: turned about its middle, which lies at `at`
pub fn tumbled(s: Scene, at: [2]f64, turn: f64, within: Within) !void {
    try kit.crab(s.layer, s.cast, 0, 88, .{ .hurt = 1, .lift = 16, .floor_shade = false });
    const middle = [2]f64{ 88, ground - 24 };
    const span = 14;
    var dy: f64 = -span;
    while (dy <= span) : (dy += 1) {
        var dx: f64 = -span;
        while (dx <= span) : (dx += 1) {
            const from = [2]f64{
                middle[0] + dx * @cos(turn) + dy * @sin(turn),
                middle[1] + dy * @cos(turn) - dx * @sin(turn),
            };
            const index = s.layer.index_at(from[0], from[1]) orelse continue;
            const p = [2]f64{ @round(at[0]) + dx, @round(at[1]) + dy };
            const far = std.math.hypot(p[0] - within.at[0], p[1] - within.at[1]);
            if (index == 0 or far >= within.r or p[1] > ground + 1) continue;
            s.c.put_raw(p[0], p[1], index);
        }
    }
    @memset(s.layer.px, 0);
}

// its plates go four ways, dust where it stood
fn fall_apart(s: Scene, at: [2]f64, age: usize) void {
    kit.puff(s.c, at[0] - 2, ground - 4, 5, age, 13, 5);
    kit.puff(s.c, at[0] + 6, ground - 2, 3, age, 11, 9);
    kit.clods(s.c, at, age, 11, .{
        .n = 7,
        .up = 3,
        .out = 1.9,
        .colors = &.{ .orange, .blue, .rust, .navy },
        .rest = 8,
    });
}

pub const Coat = drawn.Glaze;

fn stand_of(now: Seen) drawn.Stand {
    return .{ .x = now.x, .ground = ground, .lift = now.mob.lift, .flip = now.mob.flip };
}

fn shell_of(layer: Canvas) drawn.Shell {
    return .{ .px = layer.px, .w = layer.w, .h = layer.h };
}

/// a crab under glass: a wall round its shape, thicker a layer, light caught along the back
pub fn coated(s: Scene, now: Seen, coat: Coat) !void {
    var mob = now.mob;
    mob.floor_shade = false;
    form_fx.shade(s.c, now.x, ground + 1, 8);
    try kit.crab(s.layer, s.cast, s.t, now.x, mob);
    drawn.coated(s.c, shell_of(s.layer), stand_of(now), s.level, coat);
    @memset(s.layer.px, 0);
}

/// the coat springs off what it held: the wall in pieces, the crab seen between them
pub fn husk(s: Scene, now: Seen, layers: f64, age: usize) !void {
    if (age >= drawn.husk_frames) return;
    var mob = now.mob;
    mob.floor_shade = false;
    mob.flash = false;
    try kit.crab(s.layer, s.cast, s.t, now.x, mob);
    var scratch: Scratch = undefined;
    const pane = s.pane(&scratch);
    drawn.husk(pane.layer, pane.c, shell_of(s.layer), stand_of(now), s.level, .{
        .layers = layers,
        .age = age,
    });
    @memset(s.layer.px, 0);
}

const down_for = 24;

// it goes down on its knees at once, stays there, and gets up slowly
fn knelt(age: usize) f64 {
    const now = float(age);
    if (now < 4) return 5 * ease.out(.cubic, (now + 1) / 4);
    return 5 * (1 - ease.out(.cubic, std.math.clamp((now - down_for + 9) / 9, 0, 1)));
}

const bow_turn = 0.8;

// it gives, hangs a moment on its horn's weight, then goes down hard
fn fallen(age: usize) f64 {
    const now = float(age);
    if (now < 4) return 0.3 * ease.out(.cubic, (now + 1) / 4);
    const u = @min(1, (now - 3) / 5);
    return 0.3 + 0.7 * u * u;
}

pub const Bang = struct {
    at: usize,
    push: f64 = 3,
    // bumped or struck by steel: it only gives a little
    soft: bool = false,
    // off its feet for a while
    kneels: bool = true,
    // it goes over forward, its horn in the ground, and stays there
    bows: bool = false,
};

/// a banger struck by glass: nothing holds it, splinters stick in its shell, it goes down on its
/// knees and gets up again
pub fn heavy(s: Scene, from: f64, struck: []const Bang, start: usize) !f64 {
    const at = heavy_at(from, s.t, struck, start);
    if (s.t >= start) try heavy_stands(s, at, struck, s.t < start + strolls, null);
    return at;
}

/// the same at a place of its own, a plate of glass on its front where the lash hit it
pub fn heavy_stands(
    s: Scene,
    at: f64,
    struck: []const Bang,
    walks: bool,
    plate: ?Coat,
) !void {
    var how: kit.Heavy = .{ .walks = walks };
    var low: f64 = 0;
    var stuck: usize = 0;
    var over: f64 = 0;
    for (struck) |hit| if (since(s.t, hit.at)) |age| {
        how.walks = walks and age > 8;
        how.flash = age < 1;
        if (hit.soft) continue;
        low = if (hit.kneels and age < down_for) knelt(age) else 0;
        if (hit.bows) {
            low = 6 * fallen(age);
            over = bow_turn * fallen(age);
        }
        const reels = !hit.kneels and age < 9;
        how.hurt = if (low > 1 or reels) @min(age / 3, 1) else null;
        stuck += 1;
    };
    try kit.banger(s.layer, s.cast, s.t, at, how);
    var front: drawn.Front = @splat(null);
    for (&front, 0..) |*edge, row| edge.* = for (0..s.layer.w) |x| {
        const y = Canvas.ground_y - drawn.plate_top + row;
        if (s.layer.px[y * s.layer.w + x] != 0) break float(x);
    } else null;
    if (over > 0) bow(s, at, low, over) else kneel(s, at, low);
    for (0..@min(stuck * 3, spines.len)) |k| {
        const upright = [2]f64{ @round(at) + spines[k][0], ground - spines[k][1] };
        const root = bowed(upright, at, low, over);
        const end = kit.polar(root, spines[k][2] - std.math.radiansToDegrees(over), 6);
        if (@max(root[1], end[1]) > ground) continue;
        s.c.line(root[0], root[1] + 1, end[0], end[1] + 1, &.{.navy});
        s.c.line(root[0], root[1], end[0], end[1], &.{ .snow, .sky });
    }
    const coat = plate orelse return;
    var scratch: Scratch = undefined;
    const pane = s.pane(&scratch);
    drawn.slab(pane.layer, pane.c, front, ground, s.level, coat);
}

const strolls = 26;

/// where it stands now
pub fn heavy_at(from: f64, t: usize, struck: []const Bang, start: usize) f64 {
    var at = from + 40 * (1 - @min(1, float(t -| start) / strolls));
    for (struck) |hit| if (since(t, hit.at)) |age| {
        at += hit.push * ease.out(.cubic, @min(1, float(age + 1) / 6));
    };
    return at;
}

// where the splinters stick: across from its middle, up from the ground, their angle
const spines = [_][3]f64{
    .{ -3, 13, -168 }, .{ 0, 19, -122 },  .{ -4, 8, 160 },
    .{ 4, 21, -64 },   .{ -2, 16, -146 }, .{ -5, 11, 178 },
};

// the layer's body `low` px nearer the ground, its shins folded away under it
fn kneel(s: Scene, at: f64, low: f64) void {
    const down: usize = @intFromFloat(@round(low));
    const feet: usize = @intFromFloat(ground - 3);
    for (0..s.c.h) |y| for (0..s.c.w) |x| {
        const index = s.layer.px[y * s.c.w + x];
        if (index == 0) continue;
        const row = if (y > feet) y else y + down;
        if (y <= feet and row > feet) continue;
        s.c.px[row * s.c.w + x] = index;
    };
    @memset(s.layer.px, 0);
    if (down > 2) form_fx.oval(s.c, at, ground + 1, 9, 1, .navy, 0.5);
}

// a spot of its body as it stands, once it leans forward about its hip
fn bowed(p: [2]f64, at: f64, low: f64, over: f64) [2]f64 {
    const hip = [2]f64{ @round(at) + 3, ground - 6 };
    const from = [2]f64{ p[0] - hip[0], p[1] - hip[1] };
    return .{
        hip[0] + from[0] * @cos(over) + from[1] * @sin(over),
        hip[1] + from[1] * @cos(over) - from[0] * @sin(over) + low,
    };
}

// the layer's body leaned over its standing feet
fn bow(s: Scene, at: f64, low: f64, over: f64) void {
    const hip = [2]f64{ @round(at) + 3, ground - 6 };
    const feet: usize = @intFromFloat(ground - 3);
    for (feet..s.c.h) |y| for (0..s.c.w) |x| {
        const index = s.layer.px[y * s.c.w + x];
        if (index != 0) s.c.px[y * s.c.w + x] = index;
    };
    for (0..s.c.h) |y| for (0..s.c.w) |x| {
        const to = [2]f64{ float(x) - hip[0], float(y) - low - hip[1] };
        const from = [2]f64{
            hip[0] + to[0] * @cos(over) - to[1] * @sin(over),
            hip[1] + to[1] * @cos(over) + to[0] * @sin(over),
        };
        if (from[1] > ground - 3 or float(y) > ground + 2) continue;
        const index = s.layer.index_at(from[0], from[1]) orelse continue;
        if (index != 0) s.c.px[y * s.c.w + x] = index;
    };
    @memset(s.layer.px, 0);
}

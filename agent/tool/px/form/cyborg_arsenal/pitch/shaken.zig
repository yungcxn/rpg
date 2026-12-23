//! what the tone does to a foe: it shivers, loses a plate, is taken apart

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const ease = @import("engine:ease.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const parted = @import("cyborg_drawn").parted;
const overtone = @import("cyborg_drawn").overtone;

const float = form_fx.float;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
const Cast = cyborg_ideas.Cast;
const Color = palette.Color;
const part = overtone.part;

pub const Mob = struct {
    level: usize = 1,
    ringing: f64 = 0,
    flash: bool = false,
    hurt: bool = false,
    walks: bool = false,
    lift: f64 = 0,
    turn: f64 = 0,
    heavy: bool = false,
    // a frame of the claw's blow: reared 0 1, struck down 2, drawn back 3
    jab: ?usize = null,
};

// a coordinate between two pixels always falls to the same side, or a turned row is lost
fn cell(at: f64) f64 {
    return @floor(at + 0.5);
}

/// a foe the tone is in: it shivers between two brass outlines of itself
pub fn foe(c: Canvas, cast: Cast, t: usize, x: f64, how: Mob) !void {
    const way: f64 = if (t % 2 == 0) 1 else -1;
    const wide = @round(how.ringing * 2);
    const voice = overtone.voices[how.level - 1];
    if (wide >= 1 and how.turn == 0) for ([_]f64{ -1, 1 }) |side| {
        const under = try kit.fresh(cast);
        try drawn(under, cast, t, x, how);
        for (0..under.h) |y| for (0..under.w) |col| {
            const index = under.px[y * under.w + col];
            if (index == 0 or !Canvas.keep_at(float(col), float(y), 0.6)) continue;
            c.put(float(col) + side * wide, float(y), if (side == way) voice.light else voice.rim);
        };
    };
    form_fx.shade(c, x, ground + 1, @max(3, 7 - how.lift * 0.12));
    if (how.turn == 0) return drawn(c, cast, t, x + @round(how.ringing * 0.6) * way, how);
    const under = try kit.fresh(cast);
    try drawn(under, cast, t, 88, .{
        .hurt = how.jab == null,
        .jab = how.jab,
        .flash = how.flash,
        .heavy = how.heavy,
    });
    const cos = @cos(std.math.degreesToRadians(how.turn));
    const sin = @sin(std.math.degreesToRadians(how.turn));
    var dy: f64 = -20;
    while (dy <= 20) : (dy += 1) {
        var dx: f64 = -20;
        while (dx <= 20) : (dx += 1) {
            const across = cell(88 + dx * cos + dy * sin);
            const down = cell(ground - 8 - dx * sin + dy * cos);
            const index = under.index_at(across, down) orelse 0;
            c.put_raw(cell(x) + dx, cell(ground - 8 - how.lift) + dy, index);
        }
    }
}

fn drawn(c: Canvas, cast: Cast, t: usize, x: f64, how: Mob) !void {
    if (!how.flash) return plain(c, cast, t, x, how);
    const under = try kit.fresh(cast);
    try plain(under, cast, t, x, how);
    for (c.px, under.px) |*to, index| {
        if (index == 0) continue;
        to.* = if (index == @backingInt(Color.ink)) index else @backingInt(Color.snow);
    }
}

fn plain(c: Canvas, cast: Cast, t: usize, x: f64, how: Mob) !void {
    const hurt: ?usize = if (how.hurt or how.ringing > 0) (t / 3) % 3 else null;
    if (how.heavy) return kit.banger(c, cast, t, x, .{ .hurt = hurt, .walks = how.walks });
    if (how.jab) |frame| {
        const rig = try cast.env.rig("crab_jab", cast.crab_idle.spec);
        return rig.put(cast.env.arena, c, frame, x, ground - how.lift, .{
            .flip = true,
        });
    }
    try kit.crab(c, cast, t, x, .{
        .lift = how.lift,
        .hurt = hurt,
        .walk = if (how.walks) t / 3 else null,
        .floor_shade = false,
    });
}

pub const Hit = struct { at: usize, push: f64 = 4 };

/// where the blows have moved it, whether it is white or still reeling
pub fn moved(t: usize, x: f64, hits: []const Hit) struct { x: f64, flash: bool, hurt: bool } {
    var at = x;
    var flash = false;
    var hurt = false;
    for (hits) |hit| if (since(t, hit.at)) |age| {
        at += hit.push * ease.out(.cubic, @min(1, float(age + 1) / 8));
        flash = flash or age == 0;
        hurt = hurt or age < 10;
    };
    return .{ .x = @round(at), .flash = flash, .hurt = hurt };
}

const Whole = struct {
    c: Canvas,

    pub fn at(whole: Whole, x: i32, y: i32) u8 {
        return whole.c.index_at(float(x) + 88, float(y) + ground) orelse 0;
    }
};

/// a crab taken apart (parted.zig), its shade on the grass
pub fn apart(c: Canvas, cast: Cast, x: f64, age: usize, how: parted.Apart) !void {
    const whole = try kit.fresh(cast);
    try kit.crab(whole, cast, 0, 88, .{ .floor_shade = false });
    if (age < how.hang + 24 and (how.at == null or age < how.hang)) {
        form_fx.shade(c, x, ground + 1, 7 + parted.opening(age) * 6);
    }
    parted.apart(c, Whole{ .c = whole }, .{ x, ground }, age, how);
}

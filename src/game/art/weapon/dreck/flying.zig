//! filth in the air as px: a drop with its tail, a gush on its thread, a blister, a stab's tongue

// ported from agent/workfiles/art/weapons/dreck.py Clot, gush, blister, tongue
const std = @import("std");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const Cutout = @import("../Cutout.zig");
const Filth = @import("Filth.zig");
const Splash = @import("Splash.zig");

const Thins = struct {
    radius: f64,
    keeps: f64,
    least: f64 = 0.5,

    pub fn at(self: Thins, share: f64) f64 {
        return @max(self.least, self.radius * self.keeps * (1 - share));
    }
};

/// round the px it is at
pub fn clot(out: *Cutout, seen: *const Splash.Clot) void {
    var filth: Filth = undefined;
    filth.begin();
    const across: f64 = seen.going[0];
    const fast = @max(0.01, trig.hypot(across, seen.rising));
    const tail = @min(6, fast * 1.7);
    const end = [2]f64{ -across / fast * tail, seen.rising / fast * tail };
    filth.disc(0, 0, seen.radius, 1);
    filth.cord(&.{ .{ 0, 0 }, end }, Thins{ .radius = seen.radius, .keeps = 0.8 });
    filth.paint(out, seen.level, seen.seed, .{ 0, 0 });
    out.outline();
}

/// round the px `from` the wound's foot, its height over it negative
pub fn gush(out: *Cutout, seen: *const Splash.Gush, from: [2]f64) void {
    var filth: Filth = undefined;
    filth.begin();
    const age: f64 = @floatFromInt(seen.age);
    for (&seen.chains) |*chain| {
        var last: ?[2]f64 = null;
        var thick: f64 = 0;
        for (chain.lobes[0..chain.n]) |lobe| {
            if (lobe.down) {
                last = null;
                continue;
            }
            const place = lobe.place(seen);
            const at = [2]f64{ place[0] - from[0], -place[1] - from[1] };
            const rising: f64 = lobe.rising - Splash.Gush.pulls * age;
            const fast = @max(0.01, trig.hypot(@as(f64, lobe.going), rising));
            const tail = @as(f64, lobe.radius) * 2 + 2;
            const end = [2]f64{
                at[0] - lobe.going / fast * tail, at[1] + rising / fast * tail,
            };
            filth.disc(at[0], at[1], lobe.radius, 1.1);
            filth.cord(&.{ at, end }, Thins{ .radius = lobe.radius, .keeps = 0.85 });
            if (last) |before| {
                const gap = trig.hypot(at[0] - before[0], at[1] - before[1]);
                const sagged = [2]f64{
                    (at[0] + before[0]) / 2, (at[1] + before[1]) / 2 + 1,
                };
                if (gap < torn) filth.cord(&.{ before, sagged, at }, Thread{
                    .radius = lobe.radius,
                    .gap = gap,
                });
            }
            last = at;
            thick = lobe.radius;
        }
        const wound = [2]f64{ -from[0], -seen.up - from[1] };
        if (last) |before| if (seen.age < 5) filth.cord(&.{ before, wound }, Even{
            .radius = @max(0.6, thick * (0.9 - age * 0.14)),
        });
    }
    if (filth.empty()) return;
    filth.paint(out, seen.level, seen.seed, .{
        Cutout.half_even(from[0]), Cutout.half_even(from[1]),
    });
    out.outline();
}
const torn = 10;

const Thread = struct {
    radius: f64,
    gap: f64,

    pub fn at(self: Thread, share: f64) f64 {
        const bow = 4 * share * (1 - share);
        return self.radius * (0.8 - self.gap / torn * 0.75 * @sqrt(bow));
    }
};

const Even = struct {
    radius: f64,

    pub fn at(self: Even, _: f64) f64 {
        return self.radius;
    }
};

pub fn blister(out: *Cutout, seen: *const Splash.Blister) void {
    const own = &Filth.matter[seen.level];
    const age: f64 = @floatFromInt(seen.age);
    const life: f64 = @floatFromInt(seen.life);
    if (seen.age > seen.life) return rim(out, seen, @intCast(seen.age - seen.life - 1));
    const swells = @sqrt(@min(1, age / life * 1.25));
    const radius = seen.radius * (swells + @as(f64, if (age > life - 3) 0.12 else 0));
    if (radius < 0.5) return;
    const high = radius * 1.05;
    const wide: i32 = @intFromFloat(@ceil(radius));
    const tall: i32 = @intFromFloat(@ceil(high));
    var y = -tall;
    while (y < 2) : (y += 1) {
        var x = -wide;
        while (x <= wide) : (x += 1) {
            const across: f64 = @floatFromInt(x);
            const down: f64 = @floatFromInt(y);
            const off = trig.hypot(across / radius, down * @as(f64, if (y < 0) 1 else 2) / high);
            if (off > 1) continue;
            const lit = across * 0.5 + down * 0.8;
            const shines = seen.level > 0 and radius > 3 and
                across > -radius * 0.6 and across < -radius * 0.25 and
                down > -high * 0.7 and down < -high * 0.4;
            var color: Color = if (lit < radius * 0.1) own.body else own.dark;
            if (shines) color = .snow;
            if (off > 0.5 and lit < -radius * 0.3) color = .navy;
            if (off > 0.8 and lit < -radius * 0.5) color = .lime;
            out.set(.{ x, y }, color);
        }
    }
    out.outline();
}

// five shreds of its skin stand and sink
fn rim(out: *Cutout, seen: *const Splash.Blister, frame: usize) void {
    if (frame >= Splash.Blister.rim_frames) return;
    const own = &Filth.matter[seen.level];
    const share = ([Splash.Blister.rim_frames]f64{ 0.7, 0.6, 0.45, 0.3, 0.1 })[frame];
    for (0..Splash.Blister.rim_frames) |i| {
        const off = @as(f64, @floatFromInt(i)) - 2;
        const spread = 1 + @as(f64, @floatFromInt(frame + 1)) * 0.12;
        const x = Cutout.half_even(off * seen.radius * 0.5 * spread);
        const high: i32 = @intFromFloat(@round(seen.radius * share * (1 - @abs(off) * 0.14)));
        var up: i32 = 0;
        while (up < high) : (up += 1) {
            out.set(.{ x, -up }, if (up > high - 2) own.glint else own.body);
        }
    }
    out.outline();
}

/// round the rotten knife, further off while he strikes
pub fn flies(pen: anytype, round: [2]f64, beat: f64, scared: bool) void {
    const off: f64 = if (scared) 1.8 else 1;
    for ([4][3]f64{
        .{ 0.4, 0.1, 7 }, .{ 2.1, 0.13, 9 }, .{ 3.9, 0.15, 11 }, .{ 5.2, 0.09, 8 },
    }, 0..) |fly, i| {
        const salt: f64 = @floatFromInt(i * 2 + 1);
        const turn = fly[0] + beat * fly[1];
        const sways = trig.sin(beat * 0.37 + salt) * 3;
        const x = @round(round[0] + trig.cos(turn) * fly[2] * off + sways);
        const y = @round(round[1] - 3 + trig.sin(turn * 1.7) * fly[2] * 0.5 * off);
        const wing: f64 = if (@mod(beat + salt, 2) < 1) 1 else 0;
        pen.put(x, y, .ink);
        pen.put(x + 1, y, .ink);
        pen.put(x - wing, y - 1, .snow);
        pen.put(x + 1 + wing, y - 1, .sky);
    }
}

pub const tongue_frames = 3;

/// a stab's own smear: light and filth from the hand on, running out into the wound
pub fn tongue(out: *Cutout, level: u2, reach: f64, degrees: f64, frame: usize) void {
    const long = reach + 4;
    const from = ([tongue_frames]f64{ 0, 0.3, 0.62 })[frame] * long;
    const wide = ([3]f64{ 2.6, 3.4, 4.2 })[level];
    out.shape(.of(degrees), .{ .from = from, .to = long, .across = 6 }, Tongue{
        .from = from,
        .long = long,
        .wide = wide * (1 - @as(f64, @floatFromInt(frame)) * 0.2),
        .upper = ([3]Color{ .sky, .orange, .lime })[level],
        .lower = ([3]Color{ .rust, .wine, .ink })[level],
    });
    out.outline();
}

const Tongue = struct {
    from: f64,
    long: f64,
    wide: f64,
    upper: Color,
    lower: Color,

    pub fn color(self: Tongue, along: f64, across: f64) Color {
        if (along < self.from or along > self.long) return .clear;
        const share = (along - self.from) / (self.long - self.from);
        const swell = if (share < 0.55) share / 0.55 else (1 - share) / 0.45;
        const half = @max(0.5, self.wide * @sqrt(swell));
        const off = across / half;
        if (@abs(off) > 1) return .clear;
        if (@abs(off) < 0.34) return .snow;
        return if (off < 0) self.upper else self.lower;
    }
};

test "flying: all of it is on the canvas in every frame, and inked" {
    const t = std.testing;
    var cutout: Cutout = undefined;
    for (0..3) |level| {
        var splash: Splash = .{};
        splash.pour(.{ 0, 0 }, 14, @intCast(level), -60, 1.35);
        splash.fling(.{ 0, 0 }, 14, @intCast(level), 4, .{});
        for (0..8) |_| {
            splash.step();
            cutout.begin();
            gush(&cutout, &splash.gushes.items[0], .{ 10, -14 });
            try t.expect(cutout.from[0] < cutout.to[0]);
            cutout.begin();
            clot(&cutout, &splash.clots.items[0]);
            try t.expect(cutout.get(.{ 0, 0 }) != .clear);
        }
        var bubble: Splash.Blister = .{ .radius = 5, .level = @intCast(level), .life = 18 };
        for (4..23) |age| {
            bubble.age = @intCast(age);
            cutout.begin();
            blister(&cutout, &bubble);
            try t.expect(cutout.from[0] < cutout.to[0]);
        }
        for (0..tongue_frames) |frame| {
            cutout.begin();
            tongue(&cutout, @intCast(level), 16, 20, frame);
            try t.expect(cutout.from[0] < cutout.to[0]);
        }
    }
}

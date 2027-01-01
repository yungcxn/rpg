//! his limbs between the strips: they ease, stand, step, lash out, go for a foe

const std = @import("std");
const trig = @import("engine:trig.zig");
const AlienRig = @import("Rig.zig");
const alien_pack = @import("pack.zig");
const limb = @import("limb.zig");
const alien_limbs = @import("limbs.zig");

const t = std.testing;
const Arms = alien_pack.Tables.Of(.arms);
const ticks_a_frame = 2;

fn goes(rig: *AlienRig, world: AlienRig.Given) void {
    var now = world;
    rig.step(&now);
}

fn given(move: Arms.Move, level: u2, tick: usize) AlienRig.Given {
    const strip = Arms.strip(move, level, .right);
    const at = (tick / ticks_a_frame) % strip.count;
    return .{
        .now = alien_limbs.frame(move, level, .right, at),
        .strip = strip.first,
        .at = @intCast(at),
        .level = level,
        .flip = false,
        .moved = .{ 0, 0 },
        .stands = true,
        .holder = 1,
    };
}

fn tip(rig: *const AlienRig, j: usize) [2]f64 {
    return rig.arms[j].now[limb.Arm.joints - 1];
}

fn apart(a: [2]f64, b: [2]f64) f64 {
    return trig.hypot(a[0] - b[0], a[1] - b[1]);
}

test "gone and come back he starts as if he never was: arms, legs and fire" {
    for (1..alien_pack.levels + 1) |worn| for ([_]bool{ false, true }) |flip| {
        const level: u2 = @intCast(worn);
        var was: AlienRig = .{};
        for (0..45) |tick| {
            var now = given(if (tick < 25) .light1 else .held, level, tick);
            now.moved = .{ 1.6, 0 };
            now.flip = true;
            const ticks: u8 = @intCast(tick -| 31);
            if (tick > 30) now.lashes[1] = .{ .on = .{ 30, 4 }, .up = 6, .ticks = ticks };
            goes(&was, now);
        }
        was.forget();
        try t.expect(!was.known());
        var new: AlienRig = .{};
        for (0..30) |tick| {
            var now = given(.light1, level, tick);
            now.flip = flip;
            goes(&was, now);
            goes(&new, now);
            const arms = now.now.arms();
            try t.expectEqualDeep(new.arms[0..arms], was.arms[0..arms]);
            try t.expectEqual(new.fire, was.fire);
            for (new.legs[0..new.legs_shown], was.legs[0..was.legs_shown]) |*own, *leg| {
                try t.expectEqual(own.now, leg.now);
                try t.expectEqual(own.streaks(), leg.streaks());
                try t.expectEqual([2]bool{ own.planted, own.over }, .{ leg.planted, leg.over });
            }
        }
    };
}

test "from one strip to the next no arm jumps, soon each has the strip's own way" {
    for (1..alien_pack.levels + 1) |worn| {
        const level: u2 = @intCast(worn);
        var rig: AlienRig = .{};
        for (0..60) |tick| goes(&rig, given(.light1, level, tick));
        var was: [AlienRig.most][2]f64 = undefined;
        for (&was, 0..) |*at, j| at.* = tip(&rig, j);
        const count = given(.held, level, 0).now.arms();
        for (0..60) |tick| {
            const now = given(.held, level, tick);
            goes(&rig, now);
            for (was[0..count], 0..) |*at, j| {
                const own = now.now.arm(j).way()[limb.Arm.joints - 1];
                try t.expect(apart(at.*, tip(&rig, j)) < 14);
                if (tick > 40) try t.expect(apart(own, tip(&rig, j)) < 0.1);
                at.* = tip(&rig, j);
            }
        }
    }
}

test "pushed along he steps after: a foot stands or steps, none is left far behind" {
    for ([_]f64{ 0.8, 1.6 }) |speed| {
        var rig: AlienRig = .{};
        for (0..30) |tick| goes(&rig, given(.idle, 1, tick));
        const before = rig;
        var stood: usize = 0;
        for (30..120) |tick| {
            var now = given(.idle, 1, tick);
            now.moved = .{ speed, 0 };
            const was = rig;
            goes(&rig, now);
            for (rig.legs[0..now.now.legs()], was.legs[0..now.now.legs()]) |leg, old| {
                try t.expect(apart(leg.now.foot, now.now.leg(0).leg.foot) < 44);
                if (!leg.planted or !old.planted) continue;
                stood += 1;
                try t.expectApproxEqAbs(old.now.foot[0] - speed, leg.now.foot[0], 1e-6);
            }
        }
        try t.expect(stood > 60);
        for (120..200) |tick| goes(&rig, given(.idle, 1, tick));
        for (rig.legs[0..4], before.legs[0..4]) |leg, old| {
            try t.expect(apart(leg.now.foot, old.now.foot) <= 3);
        }
    }
}

test "a post is on him at its tick, then home again" {
    for (1..alien_pack.levels + 1) |worn| {
        const level: u2 = @intCast(worn);
        var rig: AlienRig = .{};
        for (0..20) |tick| goes(&rig, given(.held, level, tick));
        const home = rig.legs[2].now.foot;
        for (0..AlienRig.Lash.ticks_long + 60) |tick| {
            var now = given(.held, level, 20 + tick);
            const runs = tick < AlienRig.Lash.ticks_long;
            if (runs) now.lashes[2] = .{ .on = .{ 30, 4 }, .up = 12, .ticks = @intCast(tick) };
            goes(&rig, now);
            if (tick == AlienRig.Lash.hits_at) {
                try t.expect(apart(rig.legs[2].now.foot, .{ 30, 4 }) < 0.01);
                try t.expectApproxEqAbs(12, rig.legs[2].now.up, 0.01);
                try t.expect(rig.legs[2].streaks());
            }
        }
        try t.expect(apart(rig.legs[2].now.foot, home) <= 3);
        try t.expect(!rig.legs[2].streaks());
    }
}

test "a light's end meets the foe wherever he stands in its reach" {
    const levels = [_][2]f64{ .{ 18, 30 }, .{ 20, 38 }, .{ 24, 46 } };
    for (levels, 1..) |ways, worn| for (ways) |far| for ([_]f64{ 6, 20 }) |high| {
        const level: u2 = @intCast(worn);
        for ([_]Arms.Move{ .light1, .light2 }, 1..) |move, j| {
            var rig: AlienRig = .{};
            for (0..30) |tick| goes(&rig, given(.idle, level, tick));
            const lands = Arms.lands(move, level, .right).?;
            for (0..lands + 1) |tick| {
                var now = given(move, level, tick);
                now.foes[0] = .{ far, high };
                goes(&rig, now);
            }
            // the second arm hangs a little behind him: at the full reach it ends short
            try t.expect(apart(tip(&rig, j), .{ far, high }) < 5);
        }
    };
}

test "he turns about: every end stays where it is in the world and goes over from there" {
    var rig: AlienRig = .{};
    for (0..30) |tick| goes(&rig, given(.idle, 2, tick));
    const was = rig;
    var now = given(.idle, 2, 30);
    now.flip = true;
    goes(&rig, now);
    for (0..now.now.arms()) |j| {
        const old = tip(&was, j);
        try t.expect(apart(.{ -old[0], old[1] }, tip(&rig, j)) < 1);
    }
}

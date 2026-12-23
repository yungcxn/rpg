//! the kite's rules: the wire sweep it rides the wind on; the plain sounds

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Mobs = @import("../Mobs.zig");
const Shield = @import("Shield.zig");
const game_fight_status = @import("../../fight/status.zig");
const cue = @import("cue.zig");
const mob_kind = @import("kind.zig");

pub const row = mob_kind.kind_row(.{
    // it rides the wind on its reel line: the mist sinks below it, no joints to foul, a cloth
    // sail catches fire at once, the line runs the charge to the ground, no legs to hamstring
    .resist = game_fight_status.resist(.{
        .slow = .immune,
        .gunk = .immune,
        .hamstrung = .immune,
        .burn = .weak,
        .charge = .immune,
    }),
    .shies_light = false,
    .sound_falls_off = true,
    .hp = 60,
    .poise = 3,
    .senses = .{ .spot = fixed.sub(96), .give_up = fixed.sub(160) },
    .size = 32,
    .body = .{ 9, 9, 14, 18 },
    .base = .{ 9, 23, 14, 6 },
    .attacks = &[_]mob_kind.Attack{sweep},
    .run = fixed.sub(0.4),
    .winding = true,
    .own = true,
});

// the wire sweeps the facing's wedge (Reel.sweeps); the reel only leans into it
const sweep: mob_kind.Attack = .{
    .reach = fixed.sub(48),
    .windup = 20,
    .lock = 12,
    .active = 10,
    .recover = 24,
    .speed = fixed.sub(0.1),
    .harm = 20,
};

pub const sound = cue.plain;

/// its own way to be beaten: he walks a whole turn round the reel, either way, and winds the
/// line up tight, a crack; walking back unwinds it, going out of its sight lets it all off
pub fn wound_round(mobs: *Mobs, i: usize, to: @Vector(2, i32)) void {
    const own = mobs.own.at(i);
    if (mobs.state[i] == .patrol or !fixed.within(to, .{ 0, 0 }, mobs.spot_reach(i))) {
        own.* = .{};
        return;
    }
    const here = eighth_of(to);
    const was = own.phase;
    own.phase = here + 1;
    if (was == 0) return;
    const walked: i8 = @intCast(@mod(@as(i32, here) - (was - 1) + eighths / 2, eighths));
    // straight across says no way round
    if (walked == 0) return;
    own.count += walked - eighths / 2;
    if (@abs(own.count) < eighths) return;
    own.count = 0;
    mobs.shield[i].crack();
}

const eighths = 8;

// the eighth of the turn a way lies in, from the right clockwise (screen y points down)
fn eighth_of(way: @Vector(2, i32)) u8 {
    const x, const y = way;
    const steep = @abs(y) > @abs(x);
    if (y >= 0) {
        if (x >= 0) return if (steep) 1 else 0;
        return if (steep) 2 else 3;
    }
    if (x < 0) return if (steep) 5 else 4;
    return if (steep) 6 else 7;
}

test "a whole turn round the kite either way is a crack, half of it back again is none" {
    const t = std.testing;
    const near = 40;
    for ([_]f32{ 1, -1 }) |way| {
        var mobs = Mobs.init(&.{.{ 640, 480 }}, &.{.kite});
        mobs.state[0] = .chase;
        const steps = 90;
        for (0..Shield.hot_at * steps + steps / 2) |k| {
            wound_round(&mobs, 0, at_step(way * @as(f32, @floatFromInt(k)) / steps, near));
            // the first eighth counts as walked once he steps out of it
            const turns = (k + steps / 8) / steps;
            const cracks = mobs.shield[0].cracks;
            try t.expect(cracks <= turns and turns <= @as(usize, cracks) + 1);
        }
        try t.expect(mobs.shield[0].hot());
    }
    var mobs = Mobs.init(&.{.{ 640, 480 }}, &.{.kite});
    mobs.state[0] = .chase;
    for (0..400) |k| {
        const swing = @sin(@as(f32, @floatFromInt(k)) / 20) * 0.45;
        wound_round(&mobs, 0, at_step(swing, near));
    }
    try t.expectEqual(0, mobs.shield[0].cracks);
}

test "walking out of the kite's sight lets the line off" {
    const t = std.testing;
    var mobs = Mobs.init(&.{.{ 640, 480 }}, &.{.kite});
    mobs.state[0] = .chase;
    for (0..80) |k| wound_round(&mobs, 0, at_step(@as(f32, @floatFromInt(k)) / 100, 40));
    try t.expect(mobs.own.of(0).count != 0);
    wound_round(&mobs, 0, .{ row.senses.spot + fixed.one, 0 });
    try t.expectEqual(0, mobs.own.of(0).count);
}

fn at_step(turns: f32, far: f32) @Vector(2, i32) {
    const angle = turns * std.math.tau;
    return fixed.from_floats(.{ @cos(angle) * far, @sin(angle) * far });
}

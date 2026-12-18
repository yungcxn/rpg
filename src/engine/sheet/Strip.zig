//! a strip of animation frames on the sheet, per facing

const std = @import("std");
const Strip = @This();
const shader_layout = @import("engine:shader/layout.zig");

tx: u8,
ty: u8,
frames: u8,
flip: bool = false,
w: u8 = 1,
h: u8 = 2,
glow: bool = false,

pub const Dir = enum(u2) {
    down,
    up,
    right,
    left,

    /// a unit step the way it faces
    pub fn ahead(d: Dir) @Vector(2, f32) {
        return switch (d) {
            .down => .{ 0, 1 },
            .up => .{ 0, -1 },
            .right => .{ 1, 0 },
            .left => .{ -1, 0 },
        };
    }

    pub fn angle(d: Dir) f32 {
        const v = d.ahead();
        // FIXME perf: Dir.angle runs the software atan2 to get one of 4 constants (sound per
        //   footfall, particle spawns, Reach per rake tick, Game.zig, leopard); twins call atan2 on
        //   cardinal vectors directly (Wellchain swing_round, Boulderhead lay_crack and meets_wall,
        //   moon slam, Fire); measured: the axis inputs hit atan2's early outs, 3.3 vs 3.2 ns
        //   (probe/micro-core/math/atan.zig)
        //   fix: a switch returning 0, pi/2, pi, -pi/2 (equal to atan2's results: test them);
        //   simpler code, no measurable gain
        return std.math.atan2(v[1], v[0]);
    }

    pub fn opposite(d: Dir) Dir {
        return switch (d) {
            .down => .up,
            .up => .down,
            .right => .left,
            .left => .right,
        };
    }
};

/// the facing a direction vector shows: its larger axis
pub fn facing(direction: [2]f32) Dir {
    if (@abs(direction[0]) > @abs(direction[1])) return if (direction[0] > 0) .right else .left;
    return if (direction[1] > 0) .down else .up;
}

pub const Strips = std.enums.EnumArray(Dir, Strip);
// one held frame of a timed strip: a change whose frames last unevenly or come back
pub const Beat = struct { frame: u8, ticks: u8 };
pub const Arc = enum {
    swing,
    back,
    chop,
    thrust,
    sweep,
    stab,
    back_cut,
    turn,
    long_lunge,
    cleave,
    broad_sweep,
    reap,
    back_reap,
    hook,
    dash,
    spin,
    shiv,
    shiv_low,
    rip_back,
    twist,
    drag,
    plunge,
    clinch,
    hamstring,
    shiv_rise,
    shiv_run,
    shove_stab,
    wellchain_lash,
    wellchain_back,
    wellchain_whirl,
    wellchain_cast,
    wellchain_slam,
    shears_cross,
    shears_back,
    shears_snap,
    shears_shear,
    shears_run,
    boulderhead_swing,
    boulderhead_back,
    boulderhead_slam,
    boulderhead_spin,
    boulderhead_drop,
    reach_jab,
    reach_thrust,
    reach_level,
    reach_hook,
    reach_rake,
    glowy_throw,
    glowy_catch,
};

// the crescent a move shows: the one baked into its blade's slash frame, or a move's own (the
// class's slash and contact frames redrawn with it, art_player.sword.smeared)
pub const Smear = enum(u8) { baked, late, finisher, late_heavy, lunge };

pub const Look = struct {
    idle: Strips,
    move: Strips,
    run: Strips,
    roll: Strips,
    swing: Strips,
    hurt: Strips,
    hurt_flash: Strips,
    steps: [2]u8,
};

pub fn ticks_of(beats: []const Beat) u32 {
    var n: u32 = 0;
    for (beats) |b| n += b.ticks;
    return n;
}

// the beat that holds at a tick of the change (the last one past its end)
pub fn beat_at(beats: []const Beat, tick: u32) usize {
    var end: u32 = 0;
    for (beats, 0..) |b, i| {
        end += b.ticks;
        if (tick < end) return i;
    }
    return beats.len - 1;
}

/// the step of a chain of timed steps a tick falls in, each `lengths[k]` ticks long; the last
/// holds past the end
pub fn step_at(comptime Step: type, steps: []const Step, lengths: []const u32, tick: u32) Step {
    var end: u32 = 0;
    for (steps[0 .. steps.len - 1], lengths[0 .. steps.len - 1]) |s, n| {
        end += n;
        if (tick < end) return s;
    }
    return steps[steps.len - 1];
}

pub fn beat_start(beats: []const Beat, index: usize) u32 {
    return ticks_of(beats[0..index]);
}

/// a strip per facing from a template and the tile spots of down, up and right: left mirrors
/// right
pub fn facings(template: Strip, places: [3][2]u8) Strips {
    var out: Strips = undefined;
    for (std.enums.values(Dir)) |dir| {
        const place = places[@min(@backingInt(dir), @backingInt(Dir.right))];
        var strip = template;
        strip.tx, strip.ty = place;
        out.set(dir, mirrored(strip, dir));
    }
    return out;
}

/// the strip as drawn facing `dir`: left is the right one mirrored
pub fn mirrored(s: Strip, dir: Dir) Strip {
    var out = s;
    out.flip = dir == .left;
    return out;
}

/// the frame a countdown from `ticks` shows with `left` to go, the last once it ran out; a
/// countdown set longer than `ticks` (a ctl `mob` line) holds the first
pub fn countdown_frame(ticks: u16, left: u16, frames: u32) u32 {
    if (ticks == 0) return frames - 1;
    return @min(frames - 1, @as(u32, ticks - @min(left, ticks)) * frames / ticks);
}

pub fn cell(s: Strip, at: u32) u32 {
    // FIXME perf: a runtime modulo per sprite (14 sites a frame) though most callers pass a frame
    //   already in range; player/look.zig frame's own `% strip().frames` repeats it; more runtime
    //   divides per sprite: look.zig shown_dir `/ move_spec.active`, view/mob/grazer.zig `tick /
    //   row.lawn.?.turn_ticks` for every grazer though only .blind reads it, view/mob.zig poise
    //   fill, banger.zig, pigeonhole.zig, view/player.zig, effect.zig `% sizes`, zap.zig,
    //   thunder.zig, kittygun.zig, status.zig; countdown_frame above one per mob a frame
    //   fix: `if (at < s.frames) at else at % s.frames`; grazer computes it in its arm; comptime
    //   divisors where the divisor takes 1-3 values
    //   gain: ~10-25 cycles each, 40-100 a frame: 0.1-0.3 us at worst
    const f: u8 = @intCast(at % s.frames);
    return @bitCast(
        shader_layout.Cell{ .tx = s.tx + f * s.w, .ty = s.ty, .flip = s.flip, .glow = s.glow },
    );
}

test "facings: down, up and right at their spots, left the right one mirrored" {
    const template: Strip = .{ .tx = 0, .ty = 0, .frames = 4, .w = 2 };
    const strips = facings(template, .{ .{ 1, 2 }, .{ 3, 4 }, .{ 5, 6 } });
    const t = std.testing;
    try t.expectEqual(Strip{ .tx = 1, .ty = 2, .frames = 4, .w = 2 }, strips.get(.down));
    try t.expectEqual(Strip{ .tx = 3, .ty = 4, .frames = 4, .w = 2 }, strips.get(.up));
    try t.expectEqual(Strip{ .tx = 5, .ty = 6, .frames = 4, .w = 2 }, strips.get(.right));
    const left: Strip = .{ .tx = 5, .ty = 6, .frames = 4, .w = 2, .flip = true };
    try t.expectEqual(left, strips.get(.left));
}

test "countdown frame: the first at the start, the last as it runs out and once it is over" {
    try std.testing.expectEqual(@as(u32, 0), countdown_frame(40, 40, 4));
    try std.testing.expectEqual(@as(u32, 2), countdown_frame(40, 20, 4));
    try std.testing.expectEqual(@as(u32, 3), countdown_frame(40, 0, 4));
    try std.testing.expectEqual(@as(u32, 3), countdown_frame(0, 0, 4));
    try std.testing.expectEqual(@as(u32, 0), countdown_frame(40, 6000, 4));
}

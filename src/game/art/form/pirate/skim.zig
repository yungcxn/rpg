//! his dash, Only the Hat: he drops through his shadow, the hat runs on over black water, he rises

const std = @import("std");
const water_crown = @import("water/crown.zig");
const at_him = @import("water/at_him.zig");
const pirate_change = @import("change.zig");
const Pool = @import("water/Pool.zig");
const Road = @import("water/Road.zig");

/// frames of his body: on his way, then as he comes up
pub const way_frames = 11;
pub const up_frames = 3;
pub const frame_ticks = 2;

const depths = [way_frames + up_frames]u8{ 9, 16, 16, 17, 16, 16, 17, 16, 16, 17, 16, 9, 3, 0 };

/// px of him under water in a frame of his body
pub fn depth(frame: usize) u8 {
    return depths[@min(frame, depths.len - 1)];
}

/// where a dash is, strip frames
pub const Now = struct {
    /// since he pressed
    frame: u32,
    /// since he is where he went; null: on his way
    up: ?u32,
    /// how far on his way, 0 to 1
    share: f64,
    at: [2]f64,
};

pub const gone_after = @max(Road.dries, closes_from + closes);
const wide = 14;
const high = 5;
const closes_from = 4;
const closes = 6;
const dive: water_crown.Splash = .{ .size = 0.5, .throw = .dives, .life = 10 };

/// all of it that lies in the turf
pub fn ground(road: *const Road, pen: anytype, now: Now) void {
    road.draw(pen, now.frame);
    const lies = now.share * way_frames - 2;
    const from = if (now.up != null) 0 else 1 - @max(0, lies) * 0.21;
    puddle(from, 3).draw(pen, .{ road.from[0], road.from[1] + 1 }, now.frame, &.{});
    const to = if (now.up) |up|
        1 - @min(1, float(up -| (closes_from - 1)) / closes)
    else
        std.math.clamp((lies - 5) / 3, 0, 1);
    puddle(to, 4).draw(pen, .{ now.at[0], now.at[1] + 1 }, now.frame, &.{});
}

fn puddle(share: f64, seed: u8) Pool {
    return .{ .wide = wide * share, .high = high * share, .seed = seed };
}

pub fn thrown(road: *const Road, pen: anytype, now: Now, side: water_crown.Side) void {
    water_crown.draw(pen, road.from, dive, side, now.frame);
    const up = now.up orelse return;
    const at = [2]f64{ now.at[0] + 3 * road.way[0], now.at[1] + 2 * road.way[1] };
    water_crown.draw(pen, at, .{
        .size = 0.55,
        .throw = .surfaces,
        .lean = 0.7 * road.way[0],
        .life = 10,
    }, side, up);
}

const streams = at_him.pour(&pirate_change.brim, 0, 6, true) ++
    at_him.pour(&pirate_change.coat, 0, 6, true);

pub fn runs_off(pen: anytype, now: Now) void {
    const up = now.up orelse return;
    at_him.run_off(pen, now.at, &streams, .{
        .depth = depth(way_frames + up),
        .frame = up,
        .clock = now.frame,
    });
}

/// a bubble `back` px behind him as he has gone a share of his way
const Trailed = struct { share: f64, back: f64, bubble: at_him.Bubble };
const trailed = [_]Trailed{ of(1), of(3), of(5), of(6), of(7), of(8) };

fn of(comptime i: comptime_int) Trailed {
    return .{
        .share = (i + 3.0) / @as(f64, way_frames),
        .back = 12 + i,
        .bubble = .{ .at = .{ 0, -1 + i % 4 }, .big = i / 2 % 2, .holds = 3 + i % 3 },
    };
}

pub fn bubbles(road: *const Road, pen: anytype, frame: u32) void {
    for (trailed) |one| {
        // the frame he came by there: later than he is, not yet
        const born = road.passed(road.whole * one.share) orelse continue;
        const age = @as(f64, @floatFromInt(frame)) - born;
        if (age < 0) continue;
        const behind = road.whole * one.share - one.back;
        var bubble = one.bubble;
        for (&bubble.at, road.from, road.way) |*at, from, way| at.* += from + way * behind;
        at_him.bubble_up(pen, bubble, @intFromFloat(age));
    }
}

fn float(n: anytype) f64 {
    return @floatFromInt(n);
}

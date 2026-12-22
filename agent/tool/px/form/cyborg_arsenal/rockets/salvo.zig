//! a volley as a whole: its smoke, rockets, bursts and the crabs it throws

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const flight = @import("flight.zig");
const burst = @import("burst.zig");
const mount = @import("mount.zig");

const since = cyborg_ideas.since;
const Color = palette.Color;

pub const Order = struct {
    arena: std.mem.Allocator,
    shots: []flight.Shot,
    bursts: []burst.Blast,
    look: flight.Look,
    smoke: []const flight.Smoke,
    fire: []const Color,
    big: f64,
    crabs: [2][mount.frames]mount.Tumble,
    // the blasts come later than the hits, drawn by the idea itself
    fused: bool = false,
    dust: [3]Color = .{ .peach, .rust, .wine },
    // the frames a flame waits, not to burn the one who fires it
    choke: usize = 0,
    // the plume of the ignition against the flame after it
    first: f64 = 1.7,
    // ropes of smoke that stand for the shots' own
    threads: ?[]const flight.Shot = null,

    pub fn under(salvo: Order, c: Canvas, cast: cyborg_ideas.Cast, t: usize) void {
        for (salvo.shots, salvo.bursts, 0..) |*shot, b, i| if (since(t, shot.hit)) |age| {
            if (age < 5) burst.light(c, b.at[0], b.size * 3, .sand);
            const stays = mount.cooled(shot.hit);
            burst.scorch(c, b.at[0], b.size * 1.1, age, stays, i);
        };
        for (salvo.crabs) |crab| mount.crab(c, cast, t, crab[t]);
    }

    pub fn over(salvo: Order, c: Canvas, t: usize) !void {
        const ropes = salvo.threads orelse salvo.shots;
        for ([2]flight.Side{ .behind, .front }) |side| for (ropes, 0..) |*shot, i| {
            const how = salvo.smoke[i % salvo.smoke.len];
            try flight.smoke(salvo.arena, c, shot, t, salvo.look, how, side);
        };
        for (salvo.shots, 0..) |*shot, i| if (shot.alive(t)) {
            if (since(t, shot.lit + salvo.choke)) |age| {
                const big = salvo.big * @as(f64, if (age < 3) salvo.first else 1);
                flight.flame(c, salvo.look, shot.at[t], shot.deg[t], t + i, big, salvo.fire);
            }
            flight.rocket(c, salvo.look, shot.at[t], shot.deg[t]);
        };
        if (!salvo.fused) try salvo.blasts(c, t);
    }

    pub fn blasts(salvo: Order, c: Canvas, t: usize) !void {
        for ([2]burst.Part{ .cloud, .fire }) |part| {
            for (salvo.shots, salvo.bursts) |*shot, b| if (since(t, shot.hit)) |age| {
                try burst.blast(salvo.arena, c, b, age, part);
                if (part == .cloud) continue;
                const low = form_fx.ground + 2;
                burst.dust(c, b.at[0], low, 0.3 + b.size * 0.055, age, salvo.dust);
            };
        }
    }
};

/// the blows of the shots on one crab: every second one is its own; the near one is cut first
pub fn blows(
    arena: std.mem.Allocator,
    shots: []const flight.Shot,
    whose: usize,
    to: [2]f64,
    spin: f64,
    // the last blow sends it off the stage
    away: bool,
) ![]mount.Knock {
    var out: std.ArrayList(mount.Knock) = .empty;
    if (whose == 0) try out.append(arena, .{ .at = mount.cut_at, .to = .{ 3.4, 0 } });
    for (shots, 0..) |shot, i| {
        if (i % 2 == whose) try out.append(arena, .{ .at = shot.hit, .to = to, .spin = spin });
    }
    if (out.items.len == 0) return &.{};
    std.mem.sort(mount.Knock, out.items, {}, sooner);
    const last = &out.items[out.items.len - 1];
    if (away and last.spin != 0) last.to = .{ 5.4, 2.9 };
    return out.items;
}

fn sooner(_: void, a: mount.Knock, b: mount.Knock) bool {
    return a.at < b.at;
}

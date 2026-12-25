//! a rocket on its way over the strip: where it is each frame, the braid of smoke behind it

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const cyborg_drawn = @import("cyborg_drawn");
const arc = cyborg_drawn.arc;
const braid_art = cyborg_drawn.braid;

const float = form_fx.float;
pub const frames = cyborg_ideas.frames;

/// an empty canvas to build a shape on before it is laid over the strip
pub fn blank(arena: std.mem.Allocator, c: Canvas) !Canvas {
    const px = try arena.alloc(u8, c.px.len);
    @memset(px, 0);
    return .{ .w = c.w, .h = c.h, .px = px };
}

pub fn lay(c: Canvas, over: Canvas) void {
    for (c.px, over.px) |*under, index| {
        if (index != 0) under.* = index;
    }
}

pub const Spot = braid_art.Spot;

pub const Shot = struct {
    born: usize,
    // cold before, burning from here
    lit: usize,
    hit: usize,
    target: usize,
    at: [frames][2]f64 = @splat(.{ 0, 0 }),
    deg: [frames]f64 = @splat(0),
    way: []const Spot = &.{},

    pub fn alive(shot: *const Shot, t: usize) bool {
        return t >= shot.born and t < shot.hit;
    }

    pub fn long(shot: *const Shot) f64 {
        return if (shot.way.len == 0) 0 else shot.way[shot.way.len - 1].run;
    }

    /// how much of the way lies behind its nozzle
    pub fn flown(shot: *const Shot, t: usize, tail: f64) f64 {
        if (t <= shot.lit) return 0;
        if (t >= shot.hit) return shot.long();
        var last: f64 = 0;
        for (shot.way) |spot| {
            if (spot.born <= float(t)) last = spot.run;
        }
        return last - tail;
    }

    /// the spot at `run` along the way
    pub fn spot_at(shot: *const Shot, run: f64) Spot {
        for (shot.way) |spot| {
            if (spot.run >= run) return spot;
        }
        return shot.way[shot.way.len - 1];
    }

    /// from the hang up over the top and down on the goal; it is lit so that it hits at `hit`
    pub fn fly(shot: *Shot, arena: std.mem.Allocator, top: [2]f64, goal: [2]f64) !void {
        const from = shot.at[shot.lit];
        const half = 300;
        const way = try arena.alloc(Spot, 2 * half);
        const pace: arc.Pace = .of(from, top, goal, half);
        const start = float(shot.hit) - pace.long();
        const bends = arc.bends(from, top, goal);
        var run: f64 = 0;
        var was = from;
        for (way, 0..) |*spot, i| {
            const bend = bends[i / half];
            const u = float(i % half) / float(half - 1);
            const at = arc.curve(bend, u);
            const v = 1 - u;
            const dx = v * (bend[1][0] - bend[0][0]) + u * (bend[2][0] - bend[1][0]);
            const dy = v * (bend[1][1] - bend[0][1]) + u * (bend[2][1] - bend[1][1]);
            const far = std.math.hypot(dx, dy);
            run += std.math.hypot(at[0] - was[0], at[1] - was[1]);
            was = at;
            spot.* = .{
                .at = at,
                .side = if (far > 0.0001) .{ -dy / far, dx / far } else way[i -| 1].side,
                .run = run,
                .born = start + pace.when(run),
            };
        }
        shot.way = way;
        for (shot.lit + 1..@min(frames, shot.hit + 1)) |t| {
            const flown_by = pace.run_at(float(t) - start);
            shot.at[t] = shot.spot_at(flown_by).at;
            // the nose tips over before the body falls after it
            const side = shot.spot_at(@min(run, flown_by + nose_ahead)).side;
            const aim = std.math.radiansToDegrees(std.math.atan2(-side[0], side[1]));
            const turn = @mod(aim - shot.deg[t - 1] + 180, 360) - 180;
            shot.deg[t] = shot.deg[t - 1] + std.math.clamp(turn, -most_turn, most_turn);
        }
    }

    /// the px it moved in the last frame
    pub fn speed(shot: *const Shot, t: usize) f64 {
        if (t <= shot.lit) return 0;
        const was = shot.at[t - 1];
        return std.math.hypot(shot.at[t][0] - was[0], shot.at[t][1] - was[1]);
    }
};

const nose_ahead = 4;
// degrees a frame
const most_turn = 26;

/// strands wound round the way flown; nothing is left past its end once it hit
pub fn braid(c: Canvas, shot: *const Shot, t: usize, level: usize, seed: usize, tail: f64) void {
    if (t <= shot.lit) return;
    loom.begin(.{ 0, 0 }, .{ c.w, c.h });
    braid_art.weave_in(&loom, shot.way, .{
        .count = level,
        .life = braid_art.lives[level - 1],
        .seed = seed,
        .now = float(t),
        .whole = shot.flown(t, tail),
        .tied = t < shot.hit,
    });
    loom.lay(c);
}

var loom: cyborg_drawn.Loom = undefined;

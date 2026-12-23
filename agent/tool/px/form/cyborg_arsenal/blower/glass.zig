//! the glass pipe's matter: the pipe, molten threads, coats, bubbles, splinters, the poured sheet

const std = @import("std");
const palette = @import("palette");
const art = @import("art");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const cyborg_drawn = @import("cyborg_drawn");
const Scratch = cyborg_drawn.Scratch;
const drawn = cyborg_drawn.pipe_glass;
const drawn_gilding = cyborg_drawn.pipe_gilding;

const Color = kit.Color;
const float = kit.float;
const since = kit.since;
const ground = kit.ground;

const Aims = struct { move: []const u8, degrees: []const f64 };
const aims = [_]Aims{
    .{ .move = "gl_lash", .degrees = &.{
        10, 160, -4, -120, -50, -150, 0, -84, -24, -104, -40, -8, 28, -12,
    } },
    .{ .move = "gl_blow", .degrees = &.{ -38, 5, 5, -48, 4, -24, 0, 130, -2 } },
    .{ .move = "gl_bat", .degrees = &.{
        -50, 6, 190, 0, -40, 130, -62, -150, 14, 150, -108,
    } },
    .{ .move = "gl_far", .degrees = &.{ 2, 2, 2, 2, 20, 150 } },
    .{ .move = shouldered, .degrees = &.{ -156, -160, -156, -160, -148, -158, -70 } },
};

const pipe_long = 12;
const shouldered = "gl_easy";
/// of its frames the last one: the pipe on its way up to the shoulder or down from it
pub const lifts = 6;

fn over_shoulder(pose: kit.Pose) bool {
    return cyborg_ideas.is(pose.move, shouldered) and pose.frame != lifts;
}

/// one frame of a scene: he, his pipe, and what is drawn on
pub const Scene = struct {
    cast: kit.Cast,
    c: Canvas,
    layer: Canvas,
    t: usize,
    pose: kit.Pose,
    how: kit.Stand = .{},
    level: usize = 1,
    hand: [2]f64,
    aim: f64,
    tip: [2]f64,
    // shorter when it points at us or away
    long: f64 = pipe_long,

    pub fn at(cast: kit.Cast, c: Canvas, layer: Canvas, t: usize, pose: kit.Pose) Scene {
        return lifted(cast, c, layer, t, pose, .{});
    }

    pub fn lifted(
        cast: kit.Cast,
        c: Canvas,
        layer: Canvas,
        t: usize,
        pose: kit.Pose,
        how: kit.Stand,
    ) Scene {
        var hand = kit.hand_of(cast, pose, how);
        // it lies over the shoulder, his hand on its near end
        if (over_shoulder(pose)) hand[0] -= 6;
        var aim: f64 = 20;
        for (aims) |known| if (cyborg_ideas.is(pose.move, known.move)) {
            aim = known.degrees[pose.frame];
        };
        if (how.flip) aim = 180 - aim;
        const tip = kit.polar(hand, aim, pipe_long);
        return .{
            .cast = cast,
            .c = c,
            .layer = layer,
            .t = t,
            .pose = pose,
            .how = how,
            .hand = hand,
            .aim = aim,
            .tip = tip,
        };
    }

    pub fn pane(s: Scene, scratch: *Scratch) Pane {
        scratch.begin(.{ 0, 0 }, .{ s.c.w, s.c.h });
        return .{
            .c = s.c,
            .layer = scratch,
            .scene = s,
            .t = s.t,
            .level = s.level,
            .hand = s.hand,
            .aim = s.aim,
            .tip = s.tip,
            .long = s.long,
            .x = s.pose.x,
        };
    }

    /// the wrist turned: the pipe at another angle than the pose's
    pub fn point(s: *Scene, aim: f64) void {
        s.aim = aim;
        s.tip = kit.polar(s.hand, aim, s.long);
    }

    pub fn idles(s: Scene) bool {
        return cyborg_ideas.is(s.pose.move, "idle");
    }

    pub fn him(s: Scene, gob: f64, heat: f64) void {
        // it goes behind his head
        const back = cyborg_ideas.is(s.pose.move, shouldered);
        if (back) s.pipe(gob, heat);
        kit.figure(s.c, s.cast, s.pose, s.how);
        if (!back and !s.idles()) s.pipe(gob, heat);
    }

    /// his body is drawn there
    pub fn covers(s: Scene, x: usize, y: usize) bool {
        const rig = s.cast.rig(s.pose.move);
        const across = float(x) - @round(s.pose.x - rig.spec.center);
        const down = float(y) - @round(ground - s.how.lift - rig.spec.ground);
        const rows = rig.frames[s.pose.frame];
        if (down < 0 or across < 0 or down >= float(rows.len)) return false;
        const row = rows[@intFromFloat(down)];
        if (across >= float(row.len)) return false;
        const index = row[@intFromFloat(across)];
        return index != 0 and index != art.Grid.hole;
    }

    fn pipe(s: Scene, gob: f64, heat: f64) void {
        var scratch: Scratch = undefined;
        drawn.pipe(s.pane(&scratch), gob, heat);
    }

    /// the breath drawn in past the pipe
    pub fn breath(s: Scene) void {
        var scratch: Scratch = undefined;
        drawn.breath(s.pane(&scratch));
    }

    /// drops of melt fall off the mouth and hiss out
    pub fn drip(s: Scene, from: usize, to: usize) void {
        for (0..16) |back| {
            const born = s.t -| back;
            if (born <= from or born >= to or born % 5 != 0) continue;
            const y = s.tip[1] + 3 + 0.35 * float(back * back);
            if (y < ground) {
                s.c.put(s.tip[0], y, .sand);
                s.c.put(s.tip[0], y - 1, .orange);
            } else {
                const tone: Color = if (back < 13) .orange else .rust;
                form_fx.oval(s.c, s.tip[0], ground + 1, 2, 1, tone, 1);
            }
        }
    }
};

pub const melt = drawn.melt;
pub const cool = drawn.cool;
pub const ramp_of = drawn.ramp_of;
pub const cooling = drawn.cooling;
pub const Run = drawn.Run;
pub const cracks = drawn.cracks;
pub const forked = drawn.forked;
pub const Lobe = drawn.Lobe;
pub const Shatter = drawn.Shatter;

pub fn strand(layer: Canvas, run: Run) void {
    drawn.strand(.{ .layer = layer, .ground = ground }, run);
}

/// blown glass: one ball or several grown together, with a wall where two meet
pub fn ball(s: Scene, lobes: []const Lobe, heat: f64, neck: ?[2]f64) void {
    var scratch: Scratch = undefined;
    drawn.ball(s.pane(&scratch), lobes, heat, neck);
}

pub fn flash(s: Scene, at: [2]f64, size: f64, age: usize) void {
    var scratch: Scratch = undefined;
    drawn.flash(s.pane(&scratch), at, size, age);
}

pub fn shards(s: Scene, age: usize, how: Shatter) void {
    var scratch: Scratch = undefined;
    drawn.shards(s.pane(&scratch), age, how);
}

/// what the game's drawing asks of the strip it draws in
pub const Pane = struct {
    c: Canvas,
    layer: *Scratch,
    scene: Scene,
    t: usize,
    level: usize,
    hand: [2]f64,
    aim: f64,
    tip: [2]f64,
    long: f64,
    x: f64,
    comptime ground: f64 = kit.ground,
    comptime haze: f64 = 1,
    comptime ahead: [2]f64 = .{ 1, 0 },

    pub fn grass(pane: Pane, x: f64, y: f64) bool {
        const under = pane.c.index_at(x, y) orelse return false;
        return under == @backingInt(Color.green) or under == @backingInt(Color.lime);
    }

    /// who stands there is seen through cold glass
    pub fn chill(pane: Pane, x: f64, y: f64) void {
        const under = pane.c.index_at(x, y) orelse return;
        pane.c.put(x, y, palette.cold[under]);
    }

    pub fn behind(pane: Pane, what: drawn_gilding.Behind) Behind {
        return .{ .pane = pane, .what = what };
    }
};

const Behind = struct {
    pane: Pane,
    what: drawn_gilding.Behind,

    pub fn put(pen: Behind, x: f64, y: f64, color: Color) void {
        if (x < 0 or y < 0) return;
        const hidden = switch (pen.what) {
            .him => pen.pane.scene.covers(@intFromFloat(x), @intFromFloat(y)),
            .all => !pen.pane.grass(x, y),
        };
        if (!hidden) pen.pane.c.put(x, y, color);
    }
};

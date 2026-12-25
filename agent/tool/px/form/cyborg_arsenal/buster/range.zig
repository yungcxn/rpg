//! the light's shot: a small burning world, a crust that turns, small bodies on orbits round it

const palette = @import("palette");
const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const round = @import("round.zig");

const globe = cyborg_drawn.globe;
const little_world = cyborg_drawn.little_world;
const landing = cyborg_drawn.landing;
const Color = palette.Color;
const float = form_fx.float;
const ground = form_fx.ground;

const radius = globe.radius;

fn beat_at(_: usize, k: usize, _: bool) usize {
    return landing.beat_at(k);
}

pub const take: round.Take = .{
    .front = .{ radius[0], radius[1], radius[2], 7, radius[4], radius[5] },
    .back = .{ 1, 2, 3.4, 8, 7, 9 },
    .held = held,
    .birth = birth,
    .fly = fly,
    .behind = behind,
    .hit = hit,
    .beats = .{ 1, 2, 2, 2, 3, 4 },
    .beat_at = beat_at,
    .pass = .{ .blows = 2, .gap = 2, .leave = 2, .far = false },
};

fn both(c: Canvas) cyborg_drawn.both_ways.Of(Canvas, Canvas) {
    return .{ .pen = c, .way = c, .floor = ground, .under = ground };
}

fn held(c: Canvas, h: round.Held) void {
    little_world.held(both(c), .{ .at = h.at, .stage = h.stage, .age = h.age, .t = h.t });
}

fn birth(c: Canvas, f: round.Fly) void {
    little_world.birth(both(c), f.at, f.stage, f.age);
}

fn fly(c: Canvas, f: round.Fly) void {
    if (f.stage >= 3) kit.glow(c, f.at[0] - 3, 6 + float(f.stage) * 3, round.ramps[f.stage][1]);
    little_world.fly(both(c), .{
        .at = f.at,
        .far = f.at[0] - f.from[0],
        .speed = f.speed,
        .stage = f.stage,
        .t = f.t,
    });
}

fn behind(c: Canvas, h: round.Hit) void {
    if (h.stage < 3 or h.age > 34 or !h.last) return;
    const half = 5 + float(h.stage) * 2.4;
    const light: Color = round.ramps[h.stage][2];
    if (h.age < 9) kit.glow(c, h.at[0], half * 2 * (1 - float(h.age) / 10), light);
    landing.behind(c, h.at[0], ground, h.stage, h.age);
}

fn hit(c: Canvas, h: round.Hit) void {
    landing.hit(both(c), .{
        .at = h.at,
        .core = .{ h.mob - h.half + 4, h.at[1] },
        .foe = .{ h.mob, ground - 8 },
        .stage = h.stage,
        .age = h.age,
        .t = h.t,
        .last = h.last,
    });
}

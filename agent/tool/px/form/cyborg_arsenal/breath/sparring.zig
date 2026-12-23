//! a scene of the punch's heavy: him, his foes, the air between them, drawn in one order

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const puncher = @import("puncher.zig");
const spent = @import("spent.zig");
const breath_gale = @import("gale.zig");
const won_ram = @import("won_ram.zig");

const float = kit.float;
const ground = kit.ground;

pub const Event = union(enum) {
    // the fist goes in; well timed the foe's own blow breaks with it
    blow: struct { at: usize, size: f64, timed: bool = false },
    gasp: struct { at: usize, count: usize },
    gust: struct { at: usize, far: f64, tall: f64 },
    // breath out of a foe into his palm: how many threads, how high they climb on the way
    stream: struct { at: usize, until: usize, foe: usize, n: usize, arch: f64 },
    // a foe's blow lands on him
    slap: struct { at: usize },
};

pub const Scene = struct {
    him: puncher.Him,
    level: usize,
    foes: []const spent.Foe,
    events: []const Event,
    // the foe the gasp comes from
    gasper: usize = 0,

    pub fn play(scene: Scene, out: []Canvas) !void {
        for (out, 0..) |c, t| try scene.frame(c, t);
    }

    pub fn frame(scene: Scene, c: Canvas, t: usize) !void {
        const cast = scene.him.cast;
        const ramp = breath_gale.accent(scene.level);
        for (scene.events) |event| switch (event) {
            .blow => |blow| if (kit.since(t, blow.at)) |age| {
                // the dark ground is the well timed blow of level 3 and nothing else
                if (blow.timed and scene.level == 3 and age < 2) form_fx.dim(c);
            },
            .gust => |gust| if (kit.since(t, gust.at)) |age| {
                const from = scene.him.hand(gust.at)[0] + 18;
                breath_gale.furrow(c, from, age, gust.far, gust.tall * 0.12);
            },
            .gasp, .stream, .slap => {},
        };
        const his = scene.him.moments[t].ram;
        for (scene.him.rams, 0..) |maybe, n| if (maybe) |ram| if (ram.clock(t)) |own| {
            if (his == n or !ram.is_broken()) try won_ram.under(ram.scene, c, own);
        };
        for (scene.events) |event| switch (event) {
            .gust => |gust| if (kit.since(t, gust.at)) |age| {
                const from = scene.him.hand(gust.at);
                try breath_gale.gust(c, cast, .{ from[0] + 22, from[1] - 3 }, age, .{
                    .far = gust.far,
                    .tall = gust.tall,
                    .level = scene.level,
                });
            },
            .blow, .gasp, .stream, .slap => {},
        };
        for (scene.foes) |foe| try foe.draw(c, cast, t);
        for (scene.him.rams, 0..) |maybe, n| if (maybe) |ram| if (ram.clock(t)) |own| {
            if (his == n or !ram.is_broken()) try won_ram.over(ram.scene, c, own, his == n);
        };
        if (his == null) {
            const behind = scene.him.hides_arm(t);
            if (behind) try scene.him.arm(c, t);
            if (behind) scene.him.glove(c, t);
            scene.him.body(c, t);
            if (!behind) try scene.him.sweep(c, t);
            if (!behind) try scene.him.arm(c, t);
            if (!behind) scene.him.glove(c, t);
        }
        for (scene.events) |event| switch (event) {
            .blow => |blow| if (kit.since(t, blow.at)) |age| {
                const at = scene.him.hand(blow.at);
                try breath_gale.splash(c, cast, scene.him.hand(t), age, blow.size, ramp);
                scene.him.head(c, t);
                if (blow.timed) breath_gale.motes(c, .{ at[0] + 6, at[1] - 9 }, age, scene.level, .{
                    .aim = -90,
                    .fan = 62,
                    .n = ([_]usize{ 4, 9, 11 })[scene.level - 1],
                });
            },
            .gasp => |gasp| if (kit.since(t, gasp.at)) |age| {
                const mouth = scene.foes[scene.gasper].mouth(gasp.at);
                if (gasp.count == 0) breath_gale.wisp(c, mouth, age, 0, 1);
                try breath_gale.gasp(c, cast, .{ mouth[0] + 1, mouth[1] + 2 }, age, gasp.count);
            },
            .stream => |stream| if (t >= stream.at and t < stream.until) {
                const mouth = scene.foes[stream.foe].mouth(t);
                const palm = scene.him.hand(t);
                const u = float(t - stream.at) / float(stream.until - stream.at);
                const lips = [2]f64{ mouth[0] - 2, mouth[1] + 3 };
                try breath_gale.stream(c, cast, lips, .{ palm[0] + 4, palm[1] }, .{
                    .t = t,
                    .u = u,
                    .n = stream.n,
                    .arch = stream.arch,
                });
            },
            .slap => |slap| if (kit.since(t, slap.at)) |age| if (age < 8) {
                const x = scene.him.moments[slap.at].x + 5;
                kit.burst(c, .{ x, ground - 11 }, age, 3, 11, &.{ .snow, .sand, .orange, .wine });
            },
            .gust => {},
        };
        for (scene.foes) |foe| spent.pants(foe, c, t);
        for (scene.him.rams) |maybe| if (maybe) |ram| if (ram.clock(t)) |own| {
            won_ram.shakes(ram.scene, c, own);
        };
        for (scene.events) |event| switch (event) {
            .gust => |gust| if (kit.since(t, gust.at)) |age| {
                if (gust.tall > 20 and age < 4 and age % 2 == 0) shake(c);
            },
            .slap => |slap| if (t == slap.at) shake(c),
            .blow, .gasp, .stream => {},
        };
    }
};

fn shake(c: Canvas) void {
    std.mem.copyForwards(u8, c.px[0 .. c.px.len - c.w], c.px[c.w..]);
}

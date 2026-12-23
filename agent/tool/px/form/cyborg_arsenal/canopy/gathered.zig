//! off the ground: a drop on the cloth for every shell stabbed, all go out in one crown

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cane = @import("cane.zig");
const parts = @import("parts.zig");
const rain_crown = @import("rain_crown.zig");
const scenery = @import("scenery.zig");

const Beat = scenery.Beat;
const Blow = scenery.Blow;
const Fx = scenery.Fx;
const Crown = rain_crown.Crown;

// as many frames after the snap the crown reaches who stands where it comes down
const lands = rain_crown.lands + 1;

// feet down under the cloth
fn lit(comptime go: f64, comptime n: f64) Beat {
    return .{
        .move = parts.wind,
        .f = 7,
        .hold = 7,
        .go = go,
        .lift = 0,
        .aim = n * 360 - 90,
        .open = 1,
        .tag = "down",
    };
}

// off a shell, a long glide, down into the next one: in the air his way is even
fn across(comptime tag: []const u8, comptime foe: usize) [6]Beat {
    const glides = [_]Beat{.{
        .move = parts.mixed,
        .f = 1,
        .hold = 8,
        .go = 8,
        .aim = 275,
        .flex = true,
    }};
    var out = parts.springs(12, 0) ++ glides ++ parts.into(tag, foe, 1);
    for (out[0..4]) |*beat| beat.out = null;
    return out;
}

// low, the cloth shut, the drops run together at its tip; then it snaps open over him
fn opens(comptime go: f64, comptime n: f64) [6]Beat {
    return .{
        lit(go, n),
        .{ .move = parts.wind, .f = 10, .hold = 7, .aim = n * 360 - 94, .open = 0 },
        .{
            .move = parts.wind,
            .f = 11,
            .hold = 12,
            .aim = n * 360 - 88,
            .open = 1,
            .full = 1,
            .spin = 0.12,
            .tag = "out",
        },
        .{ .f = 5, .hold = 6, .aim = n * 360 - 60, .open = 0, .full = 0 },
        .{ .f = 0, .hold = 6, .aim = n * 360 - 60 },
        scenery.idle(9),
    };
}

fn off(comptime push: f64) Blow {
    return .{ .at = .{ "out", lands }, .push = push, .up = 3, .held = false };
}

fn wetted(comptime foe: usize) []const Fx {
    return &parts.hit(.{ "out", lands }, foe, 9, true);
}

fn crowned(play: scenery.Play, c: Canvas, t: usize, how: Crown, front: bool, rides: bool) void {
    const opened = play.when(.{ "out", 1 });
    const under = play.states[opened + 2].look;
    const top = cane.rib_end(under, 1)[1];
    var full = how;
    full.level = play.set.level;
    if (rides) if (kit.since(t, play.when(.{ "whirl", 0 }))) |now| {
        const look = play.states[t].look;
        const row = cane.rib_end(look, 1)[1];
        if (t < opened) rain_crown.ride(c, play.layer, look.at[0], row, now, full, front);
    };
    const now = kit.since(t, opened) orelse return;
    rain_crown.draw(c, play.layer, under.at[0], top, now, full, front);
}

fn played(
    cast: kit.Cast,
    out: []Canvas,
    comptime crown: Crown,
    comptime rides: bool,
    comptime set: scenery.Set,
) !void {
    var full = set;
    full.move = "um_cane";
    full.under = struct {
        fn under(play: scenery.Play, c: Canvas, t: usize) !void {
            crowned(play, c, t, crown, false, rides);
        }
    }.under;
    full.over = struct {
        fn over(play: scenery.Play, c: Canvas, t: usize) !void {
            crowned(play, c, t, crown, true, rides);
        }
    }.over;
    try scenery.play_set(cast, out, full);
}

pub fn light_1(cast: kit.Cast, out: []Canvas) !void {
    try played(cast, out, .{ .count = 6, .reach = 30, .level = 1, .struck = &.{0} }, false, .{
        .move = "",
        .start = 34,
        .beats = &(parts.start ++ parts.hop(14) ++ parts.into("one", 0, 0) ++
            parts.springs(-20, 0) ++ [_]Beat{.{
            .move = parts.mixed,
            .f = 1,
            .hold = 14,
            .go = -8,
            .out = null,
            .aim = 275,
            .tag = "hang",
        }} ++ opens(-3, 1)),
        .foes = &.{.{
            .x = 76,
            .jabs = &.{
                .{ .at = .{ "up", 4 }, .blocked = false, .rooted = true },
                .{ .at = .{ "hang", 5 }, .blocked = false },
            },
            .blows = &.{ parts.trodden("one"), off(26) },
        }},
        .drops = &.{ .{ .{ "one", 2 }, 1 }, .{ .{ "out", 1 }, -1 } },
        .fx = &(parts.pierced("one", 0) ++ parts.taken_off("up") ++ parts.taken_off("out") ++
            wetted(0)[0..2].*),
    });
}

pub fn light_2(cast: kit.Cast, out: []Canvas) !void {
    try played(cast, out, .{ .count = 8, .reach = 34, .level = 2, .struck = &.{ 0, 4 } }, false, .{
        .move = "",
        .start = 26,
        .level = 2,
        .beats = &(parts.start ++ parts.hop(14) ++ parts.into("one", 0, 0) ++
            across("two", 1) ++ parts.springs(-24, 1) ++
            opens(-9, 2)),
        .foes = &.{
            .{
                .x = 62,
                .jabs = &.{.{ .at = .{ "up", 4 }, .blocked = false, .rooted = true }},
                .blows = &.{ parts.trodden("one"), off(-22) },
            },
            .{ .x = 126, .blows = &.{ parts.trodden("two"), off(20) } },
        },
        .drops = &.{
            .{ .{ "one", 2 }, 1 },
            .{ .{ "two", 2 }, 1 },
            .{ .{ "out", 1 }, -2 },
        },
        .fx = &(parts.pierced("one", 0) ++ parts.pierced("two", 1) ++ parts.taken_off("up") ++
            parts.taken_off("out") ++
            wetted(0)[0..2].* ++ wetted(1)[0..2].*),
    });
}

pub fn light_3(cast: kit.Cast, out: []Canvas) !void {
    try played(cast, out, .{
        .count = 12,
        .reach = 38,
        .high = 13,
        .level = 3,
        .struck = &.{ 0, 6 },
    }, false, .{
        .move = "",
        .start = 10,
        .level = 3,
        .beats = &([_]Beat{scenery.idle(4)} ++ parts.hop(14) ++ parts.into("one", 0, 0) ++
            parts.springs(8, 0) ++ parts.into("two", 1, 1) ++ parts.springs(8, 1) ++
            parts.down_before("foot", 2, 2)[0..3].* ++ [_]Beat{.{
            .move = parts.mixed,
            .f = 2,
            .hold = 7,
            .go = -2,
            .lift = 15,
            .aim = 630,
            .open = 1,
        }} ++ opens(-1, 2)),
        .foes = &.{
            .{
                .x = 40,
                .blows = &.{ parts.trodden("one"), .{
                    .at = .{ "out", lands + 6 },
                    .push = -14,
                    .up = 2.4,
                    .held = false,
                } },
            },
            .{ .x = 86, .blows = &.{ parts.trodden("two"), off(-24) } },
            .{ .x = 158, .heavy = true, .blows = &.{
                .{ .at = .{ "foot", 2 }, .push = 2, .hurt = 12 },
                .{ .at = .{ "out", lands }, .push = 8, .hurt = 22 },
            } },
        },
        .drops = &.{
            .{ .{ "one", 2 }, 1 },
            .{ .{ "two", 2 }, 1 },
            .{ .{ "foot", 2 }, 2 },
            .{ .{ "out", 1 }, -4 },
        },
        .fx = &(parts.pierced("one", 0) ++ parts.pierced("two", 1) ++ parts.taken_off("up") ++
            parts.blooms("foot", .{ .leaves = 5, .size = 0.7, .lined = false, .motes = 1 }) ++
            parts.hit(.{ "foot", 2 }, 2, 9, false) ++ parts.taken_off("out") ++
            wetted(1)[0..2].* ++ wetted(2)[0..2].* ++
            parts.hit(.{ "out", lands + 6 }, 0, 7, true)),
    });
}

// a short gust turns a foe on its back: the point in its belly is worth two drops
const gusted = [_]Beat{
    .{ .move = parts.wind, .f = 10, .hold = 7, .aim = -98 },
    .{
        .move = parts.wind,
        .f = 9,
        .hold = 11,
        .go = 5,
        .out = .quart,
        .aim = 0,
        .open = 1,
        .snaps = true,
        .tag = "tap",
    },
};

const gust = [_]Fx{
    .{ .at = .{ "tap", 1 }, .what = .{
        .gust = .{ .far = 44, .bands = 2, .life = 13, .high = 9 },
    } },
    .{ .at = .{ "tap", 1 }, .what = .{ .shove = 0.7 } },
};

const over_turned: Blow = .{
    .at = .{ "tap", 2 },
    .push = 12,
    .up = 2,
    .held = false,
    .lies = 22,
};

// under the whirling cloth he turns with it, the drops run round its rim, then all fly
fn whirls(comptime go: f64, comptime turns: usize, comptime n: f64) [turns * 2 + 5]Beat {
    var out: [turns * 2 + 5]Beat = undefined;
    out[0] = lit(go, n);
    out[0].spin = 0.3;
    for (out[1..][0 .. turns * 2], 0..) |*beat, k| beat.* = .{
        .move = parts.mixed,
        .f = ([3]u8{ 4, 5, 6 })[k % 3],
        .hold = 4,
        .aim = n * 360 - 90,
        .open = 1,
        .spin = 0.6,
        .flip = k % 2 == 1,
        .tag = if (k == 0) "whirl" else "",
    };
    out[turns * 2 + 1] = .{
        .move = parts.wind,
        .f = 11,
        .hold = 14,
        .aim = n * 360 - 90,
        .open = 1,
        .full = 1,
        .spin = 0.2,
        .tag = "out",
    };
    out[turns * 2 + 2] = .{ .f = 11, .hold = 7, .aim = n * 360 - 90, .open = 0, .full = 0 };
    out[turns * 2 + 3] = .{ .f = 0, .hold = 6, .aim = n * 360 - 60 };
    out[turns * 2 + 4] = scenery.idle(9);
    return out;
}

pub fn heavy_1(cast: kit.Cast, out: []Canvas) !void {
    try played(cast, out, .{ .count = 8, .reach = 32, .level = 1, .struck = &.{ 0, 4 } }, true, .{
        .move = "",
        .start = 34,
        .beats = &(parts.start ++ gusted ++ parts.hop(16)[1..].* ++ parts.into("one", 0, 0) ++
            parts.springs(22, 0) ++ whirls(5, 1, 1)),
        .foes = &.{
            .{
                .x = 84,
                .jabs = &.{.{ .at = .{ "tap", 5 }, .cut = .{ "tap", 2 } }},
                .blows = &.{ over_turned, parts.trodden("one"), off(-22) },
            },
            .{ .x = 154, .blows = &.{off(12)} },
        },
        .drops = &.{ .{ .{ "one", 2 }, 2 }, .{ .{ "whirl", 0 }, -2 } },
        .fx = &(gust ++ parts.pierced("one", 0) ++ parts.taken_off("out") ++
            wetted(0)[0..2].* ++ wetted(1)[0..2].*),
    });
}

pub fn heavy_2(cast: kit.Cast, out: []Canvas) !void {
    try played(cast, out, .{
        .count = 10,
        .reach = 36,
        .high = 12,
        .level = 2,
        .struck = &.{ 0, 5 },
    }, true, .{
        .move = "",
        .start = 18,
        .level = 2,
        .beats = &(parts.start ++ gusted ++ parts.hop(16)[1..].* ++ parts.into("one", 0, 0) ++
            parts.springs(14, 0) ++ parts.down_before("foot", 1, 1)[0..3].* ++
            [_]Beat{.{
                .move = parts.mixed,
                .f = 2,
                .hold = 7,
                .go = -2,
                .lift = 15,
                .aim = 270,
                .open = 1,
            }} ++ whirls(-1, 1, 1)),
        .foes = &.{
            .{
                .x = 66,
                .jabs = &.{.{ .at = .{ "tap", 5 }, .cut = .{ "tap", 2 } }},
                .blows = &.{ over_turned, parts.trodden("one"), off(-24) },
            },
            .{ .x = 146, .heavy = true, .blows = &.{
                .{ .at = .{ "foot", 2 }, .push = 2, .hurt = 12 },
                .{ .at = .{ "out", lands }, .push = 9, .hurt = 22 },
            } },
        },
        .drops = &.{
            .{ .{ "one", 2 }, 2 },
            .{ .{ "foot", 2 }, 2 },
            .{ .{ "whirl", 0 }, -4 },
        },
        .fx = &(gust ++ parts.pierced("one", 0) ++
            parts.blooms("foot", .{ .leaves = 5, .size = 0.8 }) ++
            parts.hit(.{ "foot", 2 }, 1, 9, false) ++ parts.taken_off("out") ++
            wetted(0)[0..2].* ++ wetted(1)[0..2].*),
    });
}

pub fn heavy_3(cast: kit.Cast, out: []Canvas) !void {
    try played(cast, out, .{
        .count = 14,
        .reach = 34,
        .high = 16,
        .level = 3,
        .struck = &.{ 0, 7 },
    }, true, .{
        .move = "",
        .start = 18,
        .level = 3,
        .beats = &([_]Beat{scenery.idle(2)} ++ gusted ++ parts.hop(16)[1..].* ++
            parts.into("one", 0, 0) ++ across("two", 1) ++
            parts.springs(-23, 1) ++ whirls(-7, 1, 2)),
        .foes = &.{
            .{
                .x = 62,
                .jabs = &.{.{ .at = .{ "tap", 5 }, .cut = .{ "tap", 2 } }},
                .blows = &.{ over_turned, parts.trodden("one"), .{
                    .at = .{ "out", lands },
                    .push = -34,
                    .up = 3.2,
                    .held = false,
                } },
            },
            .{ .x = 134, .blows = &.{ parts.trodden("two"), .{
                .at = .{ "out", lands },
                .push = 28,
                .up = 3.2,
                .held = false,
            } } },
        },
        .drops = &.{
            .{ .{ "one", 2 }, 2 },
            .{ .{ "two", 2 }, 1 },
            .{ .{ "whirl", 0 }, -3 },
        },
        .fx = &(gust ++ parts.pierced("one", 0) ++ parts.pierced("two", 1) ++
            parts.taken_off("out") ++ wetted(0)[0..2].* ++
            wetted(1)[0..2].*),
    });
}

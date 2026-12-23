//! caught blows are his wind: a claw on the open cloth throws him up, he comes down cane first

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const parts = @import("parts.zig");
const scenery = @import("scenery.zig");

const Beat = scenery.Beat;
const Fx = scenery.Fx;
const idle = scenery.idle;

// the claw comes from below while he hangs: the cloth is held down at it
fn air_catch(comptime tag: []const u8, comptime foe: usize, comptime n: f64) [2]Beat {
    return .{
        .{
            .move = parts.wind,
            .f = 3,
            .hold = 8,
            .go = 10,
            .lift = 13,
            .aim = n * 360 + 6,
            .open = 1,
            .flex = true,
        },
        .{
            .f = 17,
            .hold = 3,
            .go = -3,
            .lift = 11,
            .aim = n * 360 - 4,
            .tag = tag,
            .onto = .{ foe, parts.guard },
        },
    };
}

const caught = Fx{ .at = .{ "fly", 0 }, .on = .{ .feet = 0 }, .what = .{ .dust = 16 } };

fn thrower(comptime tag: []const u8) Fx {
    return .{ .at = .{ tag, 1 }, .on = .{ .feet = 4 }, .what = .{ .kick = 2 } };
}

pub fn light_1(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 34,
        .beats = &(parts.start ++ parts.stab("one", false, 10) ++
            parts.stab("two", true, 8) ++ parts.opened("guard") ++
            parts.strolls(8) ++ parts.bump("claw", 3, 0) ++ parts.flung(21, 0) ++
            parts.into("in", 0, 0) ++ parts.springs(-22, 0) ++ parts.settle(-8, 1)),
        .foes = &.{.{
            .x = 82,
            .jabs = &.{.{ .at = .{ "claw", 0 } }},
            .blows = &.{
                .{ .at = .{ "one", 1 }, .push = 4 },
                .{ .at = .{ "two", 1 }, .push = 12 },
                parts.trodden("in"),
                .{
                    .at = .{ "in", 4 },
                    .push = 16,
                    .up = 2.2,
                    .held = false,
                },
            },
        }},
        .fx = &(parts.stabbed("one", 0) ++ parts.stabbed("two", 0) ++
            [_]Fx{ caught, thrower("claw") } ++
            parts.pierced("in", 0)),
    });
}

pub fn light_2(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 26,
        .level = 2,
        .beats = &(parts.start ++ parts.opened("guard") ++ parts.strolls(3) ++
            parts.bump("claw", 3, 0) ++ parts.flung(20, 0) ++ parts.into("in", 0, 0) ++
            parts.springs(6, 0) ++ air_catch("again", 1, 1) ++ parts.flung(23, 1) ++
            parts.into("deep", 1, 1) ++ parts.leaves(-30, 1)),
        .foes = &.{
            .{
                .x = 82,
                .jabs = &.{.{ .at = .{ "claw", 0 } }},
                .blows = &.{ parts.trodden("in"), .{ .at = .{ "again", 2 }, .push = -22 } },
            },
            .{
                .x = 140,
                .jabs = &.{.{ .at = .{ "again", 0 } }},
                .blows = &.{ parts.trodden("deep"), parts.thrown("deep", 4, 16) },
            },
        },
        .fx = &([_]Fx{ caught, thrower("claw"), thrower("again") } ++ parts.pierced("in", 0) ++
            parts.pierced("deep", 1) ++ [_]Fx{.{
            .at = .{ "deep", 0 },
            .on = .{ .foe = .{ 1, 0, 0 } },
            .what = .{ .flower = .{ .leaves = 7, .size = 1 } },
            .behind = true,
        }}),
    });
}

// a big one's blast on the cloth: back and up, and down again before it
pub fn blasted(comptime tag: []const u8, comptime n: f64) [3]Beat {
    return .{
        .{
            .f = 17,
            .hold = 3,
            .go = -4,
            .aim = n * 360 - 6,
            .open = 1,
            .tag = tag,
        },
        .{
            .move = parts.mixed,
            .f = 2,
            .hold = 9,
            .go = -20,
            .lift = 23,
            .aim = n * 360 - 60,
            .full = 1.6,
            .tag = "blown",
        },
        .{
            .move = parts.mixed,
            .f = 1,
            .hold = 6,
            .go = 12,
            .out = null,
            .lift = 23,
            .aim = n * 360 - 84,
            .full = 0,
            .flex = true,
        },
    };
}

pub fn light_3(cast: kit.Cast, out: []Canvas) !void {
    const air_blast = comptime blast: {
        var beats = blasted("horn", 1);
        beats[0].lift = 12;
        break :blast beats;
    };
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 24,
        .level = 3,
        .beats = &(parts.start ++ parts.opened("guard") ++ parts.strolls(3) ++
            parts.bump("claw", 3, 0) ++ parts.flung(20, 0) ++ parts.into("in", 0, 0) ++
            parts.springs(-4, 0) ++ [_]Beat{.{
            .move = parts.wind,
            .f = 3,
            .hold = 4,
            .go = 4,
            .lift = 13,
            .aim = 354,
            .open = 1,
        }} ++ air_blast ++ parts.down_before("foot", 1, 1) ++ parts.stands_up(0)),
        .foes = &.{
            .{
                .x = 74,
                .jabs = &.{.{ .at = .{ "claw", 0 } }},
                .blows = &.{ parts.trodden("in"), .{ .at = .{ "foot", 2 }, .push = -36, .up = 3 } },
            },
            .{
                .x = 136,
                .heavy = true,
                .blasts = &.{.{ "horn", 0 }},
                .blows = &.{
                    .{ .at = .{ "foot", 2 }, .push = 2, .hurt = 12 },
                    .{ .at = .{ "foot", 12 }, .push = 7, .hurt = 20 },
                },
            },
        },
        .fx = &([_]Fx{ caught, thrower("claw"), .{
            .at = .{ "blown", 0 },
            .on = .{ .feet = 4 },
            .what = .{ .kick = 3 },
        } } ++ parts.pierced("in", 0) ++ parts.hit(.{ "foot", 2 }, 1, 9, false) ++
            parts.blooms("foot", .{ .leaves = 5, .size = 0.9, .shuts = true })),
    });
}

// the short saw: it bites twice, and whoever it bites strikes back at once
fn saw(comptime hold: u8, comptime go: f64) [2]Beat {
    return .{
        .{ .f = 1, .hold = 7, .go = -4, .aim = -14, .open = 0.2 },
        .{ .f = 8, .hold = hold, .go = go, .aim = -2, .open = 1, .spin = 0.55, .tag = "saw" },
    };
}

fn bites(comptime foe: usize) [4]Fx {
    var fx: [4]Fx = undefined;
    for (0..2) |k| {
        const at: scenery.When = .{ "saw", 3 + 5 * @as(i16, @intCast(k)) };
        fx[k * 2] = .{ .at = at, .on = .{ .foe = .{ foe, -9, -11 } }, .what = .{
            .burst = .{ 7, parts.warm },
        } };
        fx[k * 2 + 1] = .{ .at = at, .what = .{ .sparks = .{
            .n = 6,
            .aim = -120,
            .fan = 30,
            .speed = 6,
            .colors = parts.warm,
        } } };
    }
    return fx;
}

// heavy held: the cloth whirls over him on the way up, he hangs longest and falls hardest
fn whirled(comptime high: f64) [3]Beat {
    var beats = parts.flung(high, 0) ++ [_]Beat{.{
        .move = parts.mixed,
        .f = 0,
        .hold = 7,
        .go = 8,
        .out = null,
        .aim = -90,
        .spin = 0.6,
        .flex = true,
    }};
    beats[0].spin = 0.4;
    beats[1].spin = 0.6;
    return beats;
}

fn bitten(comptime k: i16) scenery.Blow {
    return .{ .at = .{ "saw", 3 + 5 * k }, .push = 2, .hurt = 4 };
}

pub fn heavy_1(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 36,
        .beats = &(parts.start ++ parts.strolls(3) ++ saw(22, 14) ++
            parts.bump("claw", 3, 0) ++ whirled(22) ++
            parts.earthed("land", 0, -14, 0) ++ parts.rises(7, 0)),
        .foes = &.{
            .{
                .x = 84,
                .jabs = &.{.{ .at = .{ "claw", 0 } }},
                .blows = &.{ bitten(0), bitten(1), parts.thrown("land", 0, 30) },
            },
            .{ .x = 156, .blows = &.{parts.shoved("land", 9, 10)} },
        },
        .fx = &(bites(0) ++ [_]Fx{ caught, thrower("claw") } ++
            parts.blooms("land", .{ .leaves = 5, .size = 0.85 }) ++
            parts.hit(.{ "land", 9 }, 1, 7, false)),
    });
}

pub fn heavy_2(cast: kit.Cast, out: []Canvas) !void {
    const horn = comptime horn: {
        var beats = blasted("claw", 0);
        beats[1].spin = 0.4;
        beats[2].spin = 0.6;
        beats[2].hold = 13;
        break :horn beats;
    };
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 50,
        .level = 2,
        .beats = &(parts.start ++ saw(27, 14) ++ horn ++
            parts.down_before("land", 1, 0) ++ parts.rises(10, -1)),
        .foes = &.{
            .{
                .x = 26,
                .down = 4,
                .walks = &.{.{ .at = .{ "saw", 0 }, .hold = 30, .go = 18 }},
                .blows = &.{parts.thrown("land", 2, -30)},
            },
            .{
                .x = 100,
                .heavy = true,
                .blasts = &.{.{ "claw", 0 }},
                .blows = &.{
                    bitten(0),
                    bitten(1),
                    .{ .at = .{ "land", 2 }, .push = 11, .hurt = 26 },
                },
            },
        },
        .fx = &(bites(1) ++ [_]Fx{.{
            .at = .{ "blown", 0 },
            .on = .{ .feet = 4 },
            .what = .{ .kick = 3 },
        }} ++ parts.blooms("land", .{ .leaves = 7, .size = 1.05 }) ++
            parts.hit(.{ "land", 2 }, 1, 9, false)),
    });
}

pub fn heavy_3(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 30,
        .level = 3,
        .beats = &(parts.start ++ saw(20, 14) ++ parts.bump("claw", 3, 0) ++ whirled(23) ++
            parts.earthed("land", 0, 15, 0) ++ [_]Beat{
            .{ .move = parts.mixed, .f = 9, .hold = 6, .aim = 94, .sunk = true },
        } ++ parts.rises(5, 0)[0..3].* ++ parts.stab("after", false, 12) ++ [_]Beat{
            .{ .f = 0, .hold = 6, .aim = -60 },
            idle(9),
        }),
        .foes = &.{
            .{
                .x = 78,
                .jabs = &.{.{ .at = .{ "claw", 0 } }},
                .blows = &.{ bitten(0), bitten(1), .{
                    .at = .{ "land", 1 },
                    .push = -10,
                    .up = 3,
                    .held = false,
                }, .{ .at = .{ "land", 15 }, .push = -34, .up = 3.4 } },
            },
            .{
                .x = 142,
                .walks = &.{.{ .at = .{ "fly", 0 }, .hold = 22, .go = -15 }},
                .blows = &.{
                    .{
                        .at = .{ "land", 1 },
                        .push = 5,
                        .up = 3.2,
                        .held = false,
                    },
                    .{ .at = .{ "land", 16 }, .push = 24, .up = 3.4 },
                    .{ .at = .{ "after", 1 }, .push = 14 },
                },
            },
        },
        .fx = &(bites(0) ++ [_]Fx{ caught, thrower("claw") } ++
            parts.blooms("land", .{ .leaves = 9, .size = 1.2, .shuts = true }) ++
            parts.hit(.{ "land", 15 }, 0, 7, false) ++ parts.hit(.{ "land", 16 }, 1, 7, false) ++
            parts.stabbed("after", 1)),
    });
}

//! the umbrella: stabbed shut, or snapped open as a blow lands so that the cloth keeps its light

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cane = @import("cane.zig");
const parts = @import("parts.zig");
const scenery = @import("scenery.zig");
const ease = @import("engine:ease.zig");

const Beat = scenery.Beat;
const Fx = scenery.Fx;
const float = kit.float;
const ground = kit.ground;
const idle = scenery.idle;

const rest = [_]Beat{ .{ .f = 14, .hold = 7, .aim = -50 }, .{ .f = 0, .hold = 6, .aim = -60 } };
const turned_rest = [_]Beat{
    .{ .f = 14, .hold = 7, .aim = -130, .flip = true },
    .{ .f = 0, .hold = 5, .aim = -100 },
};
// a step after his foe, the cane low before him
const follows = [_]Beat{
    .{ .f = 6, .hold = 4, .go = 6, .out = null, .aim = -20 },
    .{ .f = 18, .hold = 4, .go = 6, .out = null },
    .{ .f = 7, .hold = 4, .go = 6, .out = null },
};

fn needles(comptime tag: []const u8, comptime foe: usize, comptime size: f64) [2]Fx {
    var out = parts.stabbed(tag, foe);
    out[0].what = .{ .needle = size };
    return out;
}

pub fn light_1(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 40,
        .beats = &(parts.start ++ parts.stab("one", false, 9) ++ parts.stab("two", true, 10) ++
            follows ++ parts.stab("three", false, 9) ++ parts.stab("four", true, 10) ++ rest ++
            [_]Beat{idle(9)}),
        .foes = &.{.{ .x = 86, .blows = &.{
            .{ .at = .{ "one", 1 }, .push = 7 },
            .{ .at = .{ "two", 1 }, .push = 18, .hurt = 14 },
            .{ .at = .{ "three", 1 }, .push = 7 },
            parts.thrown("four", 1, 24),
        } }},
        .fx = &(needles("one", 0, 1) ++ needles("two", 0, 1) ++ needles("three", 0, 1) ++
            needles("four", 0, 1.15)),
    });
}

pub fn light_2(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 34,
        .level = 2,
        .beats = &(parts.start ++ parts.stab("one", false, 9) ++ parts.stab("two", true, 11) ++
            follows ++ parts.stab("three", false, 9) ++ parts.stab("four", true, 12) ++ rest ++
            [_]Beat{idle(9)}),
        .foes = &.{
            .{ .x = 80, .down = -1, .blows = &.{
                .{ .at = .{ "one", 1 }, .push = 7 },
                .{ .at = .{ "two", 1 }, .push = 16, .hurt = 14 },
                .{ .at = .{ "three", 1 }, .push = 6 },
                parts.thrown("four", 1, 14),
            } },
            .{ .x = 105, .down = 1, .blows = &.{
                .{ .at = .{ "two", 3 }, .push = 14, .hurt = 12 },
                parts.thrown("four", 3, 26),
            } },
        },
        // the second stab goes through the first foe into the next
        .fx = &(needles("one", 0, 1) ++ needles("two", 0, 1.3) ++
            parts.hit(.{ "two", 3 }, 1, 9, false) ++ needles("three", 0, 1) ++
            needles("four", 0, 1.4) ++ parts.hit(.{ "four", 3 }, 1, 11, false)),
    });
}

fn opens_in(comptime tag: []const u8, comptime foe: usize) [1]Fx {
    return .{.{
        .at = .{ tag, 3 },
        .on = .{ .foe = .{ foe, 2, 0 } },
        .what = .{ .flower = .{ .leaves = 5, .size = 0.8 } },
        .behind = true,
    }};
}

pub fn light_3(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 30,
        .level = 3,
        .beats = &(parts.start ++ parts.stab("one", false, 9) ++ parts.stab("two", true, 11) ++
            follows ++ parts.stab("three", false, 9) ++ parts.stab("four", true, 13) ++ rest ++
            [_]Beat{idle(9)}),
        .foes = &.{
            .{ .x = 76, .down = -2, .blows = &.{
                .{ .at = .{ "one", 1 }, .push = 7 },
                .{ .at = .{ "two", 1 }, .push = 16, .hurt = 14 },
                .{ .at = .{ "three", 1 }, .push = 6 },
                parts.thrown("four", 1, 10),
            } },
            .{ .x = 101, .down = 2, .blows = &.{
                .{ .at = .{ "two", 3 }, .push = 14, .hurt = 12 },
                .{ .at = .{ "four", 3 }, .push = 16, .up = 3.4, .held = false },
            } },
            .{ .x = 142, .blows = &.{parts.thrown("four", 5, 16)} },
        },
        .fx = &(needles("one", 0, 1) ++ needles("two", 0, 1.4) ++
            parts.hit(.{ "two", 3 }, 1, 9, false) ++
            needles("three", 0, 1) ++ needles("four", 0, 1.6) ++
            parts.hit(.{ "four", 3 }, 1, 11, false) ++ parts.hit(.{ "four", 5 }, 2, 10, false) ++
            opens_in("four", 1)),
    });
}

pub fn heavy_1(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 74,
        .keeps = true,
        // caught, and let go with the stick back: he turns and shoots the one behind him
        .beats = &(parts.start ++ parts.snap("open") ++ parts.strolls(4, 1.5) ++
            parts.lets_go("back", 15, true) ++ turned_rest ++ parts.snap("again") ++
            parts.strolls(4, 2) ++ parts.lets_go("ahead", 16, false) ++ rest ++
            [_]Beat{idle(9)}),
        .foes = &.{
            .{
                .x = 108,
                .jabs = &.{ .{ .at = .{ "open", 3 } }, .{ .at = .{ "again", 3 } } },
                .blows = &.{parts.thrown("ahead", 6, 30)},
            },
            .{
                .x = 20,
                .walks = &.{.{ .at = .{ "open", 0 }, .hold = 26, .go = 12 }},
                .blows = &.{parts.thrown("back", 6, -9)},
            },
        },
        .drops = &.{ .{ .{ "back", 1 }, -1 }, .{ .{ "ahead", 1 }, -1 } },
        .fx = &(parts.shot("back", 1, 1) ++ parts.shot("ahead", 1, 0)),
    });
}

pub fn heavy_2(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 62,
        .level = 2,
        .keeps = true,
        .beats = &(parts.start ++ parts.snap("open") ++ parts.strolls(6, 2) ++
            parts.thrown_back("late", -13) ++ parts.strolls(4, 2) ++ parts.twirl("twirl") ++
            parts.strolls(1, 1.5) ++ parts.lets_go("pay", 24, false) ++ rest ++ [_]Beat{idle(9)}),
        .foes = &.{
            .{
                .x = 97,
                .down = 4,
                .jabs = &.{.{ .at = .{ "open", 3 } }},
                .walks = &.{.{ .at = .{ "open", 18 }, .hold = 26, .go = 52, .down = 1 }},
            },
            .{
                .x = 134,
                .heavy = true,
                .blasts = &.{ .{ "late", 0 }, .{ "twirl", 2 } },
                .blows = &.{
                    .{ .at = .{ "pay", 6 }, .push = 4, .hurt = 5 },
                    .{ .at = .{ "pay", 11 }, .push = 5, .hurt = 5 },
                    .{ .at = .{ "pay", 16 }, .push = 9, .hurt = 22 },
                },
            },
        },
        .drops = &.{ .{ .{ "pay", 1 }, -1 }, .{ .{ "pay", 6 }, -1 }, .{ .{ "pay", 11 }, -1 } },
        .fx = &(parts.shot("pay", 1, 1) ++ parts.shot("pay", 6, 1) ++ parts.shot("pay", 11, 1)),
    });
}

pub fn heavy_3(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 40,
        .level = 3,
        .keeps = true,
        .beats = &(parts.start ++ parts.snap("open") ++ parts.strolls(3, 1.5) ++
            parts.twirl("one") ++ parts.strolls(1, 1.5) ++ parts.twirl("two") ++
            parts.strolls(1, 1.5) ++ parts.twirl("three") ++ [_]Beat{
            .{ .f = 1, .hold = 7, .go = -4, .aim = 0, .open = 0, .tag = "shut" },
            .{ .f = 2, .hold = 22, .go = 14, .out = .quart, .aim = 0, .tag = "pay" },
        } ++ rest ++ [_]Beat{idle(9)}),
        .foes = &.{
            .{
                .x = 74,
                .down = 4,
                .blows = &.{.{ .at = .{ "pay", 3 }, .push = -20, .up = 2.6, .held = false }},
                .jabs = &.{ .{ .at = .{ "open", 3 } }, .{ .at = .{ "two", 2 } } },
            },
            .{
                .x = 112,
                .down = -5,
                .blows = &.{.{ .at = .{ "pay", 6 }, .push = -18, .up = 3, .held = false }},
                .jabs = &.{.{ .at = .{ "one", 2 } }},
                .walks = &.{
                    .{ .at = .{ "open", 0 }, .hold = 12, .go = -26 },
                    .{ .at = .{ "one", 15 }, .hold = 14, .go = 20 },
                },
            },
            .{
                .x = 148,
                .heavy = true,
                .blasts = &.{.{ "three", 2 }},
                .blows = &.{
                    .{ .at = .{ "pay", 10 }, .push = 3, .hurt = 5 },
                    .{ .at = .{ "pay", 14 }, .push = 3, .hurt = 5, .flash = false },
                    .{ .at = .{ "pay", 18 }, .push = 7, .hurt = 16, .flash = false },
                },
            },
        },
        .drops = &.{.{ .{ "pay", 1 }, -5 }},
        .fx = &([_]Fx{.{ .at = .{ "pay", 1 }, .what = .{ .needle = 1 } }} ++
            parts.hit(.{ "pay", 3 }, 0, 7, true) ++ parts.hit(.{ "pay", 6 }, 1, 7, true) ++
            parts.hit(.{ "pay", 10 }, 2, 7, true) ++ parts.hit(.{ "pay", 18 }, 2, 11, true)),
        .over = great_one,
    });
}

// five drops melted: an umbrella of light, shut as it goes through the first foe, open in the last
fn great_one(play: scenery.Play, c: Canvas, t: usize) !void {
    var layer = play.layer;
    layer.remap = &cane.of_light;
    if (play.age(t, .{ "shut", -3 })) |age| if (age < 10) {
        const end = cane.tip(play.states[t].look);
        for (0..5) |k| {
            const far = 13 * (1 - ease.out(.cubic, float(age) / 9)) + 1;
            const aim = float(k) * 72 + float(age) * 26;
            const p = kit.polar(end, aim, far);
            const q = kit.polar(end, aim - 34, far + 2);
            kit.bar(play.layer, q, p, 0.8, 2.2, &.{ .snow, .sky });
        }
        kit.lay(c, play.layer, .navy, 63);
    };
    const age = play.age(t, .{ "pay", 1 }) orelse return;
    if (age > 19) return;
    const from = cane.tip(play.states[play.when(.{ "pay", 1 })].look);
    const goal = play.foe(2, play.when(.{ "pay", 10 })).x;
    const u = @min(1, float(age + 1) / 9);
    const shove = play.foe(2, t).x - goal;
    const x = from[0] - 10 + (goal - 31 - from[0]) * u + @max(0, shove);
    const at = [2]f64{ x, from[1] };
    if (age < 9) {
        for ([_]f64{ -5, 5 }, 0..) |row, k| {
            const cut = 5 + 9 * kit.noise(k + age, 4);
            const tail = [2]f64{ x - cut, at[1] + row };
            kit.bar(play.layer, tail, .{ x + 5, at[1] + row }, 0.6, 1.4, &.{.sky});
        }
        layer.remap = &cane.of_white_light;
        cane.draw(layer, .{
            .at = at,
            .aim = 0,
            .open = 0.2,
            .turn = float(age) * 0.7,
            .size = 1.5,
        });
        kit.lay(c, play.layer, .navy, 63);
        return;
    }
    // it saws at him: open, wide, three bites, then it breaks into spans
    const now = float(age - 9);
    const seen = age < 19;
    if (seen) {
        const wide = ease.out(.cubic, @min(1, (now + 1) / 3));
        cane.opened_light(play.layer, at, 19 * wide + @sin(now * 1.6), 25 - 5 * wide, now * 0.16);
        if (age > 16) kit.tear(play.layer, float(age - 16) * 0.22, age);
        kit.lay(c, play.layer, .navy, ground + 3);
    }
    if (age >= 18) {
        const lit = ease.out(.cubic, float(age - 17) / 7);
        for (0..7) |k| {
            const aim = -75 + float(k) * 25;
            const root = [2]f64{ at[0] + 8, at[1] };
            const a = kit.polar(root, aim, 8 + 18 * lit);
            const b = kit.polar(root, aim, 8 + 18 * lit + 11 * (1 - lit) + 2);
            kit.bar(play.layer, a, b, 3.4 * (1.1 - lit), 0.6, &.{ .snow, .sky });
        }
        kit.lay(c, play.layer, .navy, 63);
    }
}

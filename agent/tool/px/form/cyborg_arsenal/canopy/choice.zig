//! his choice as the blow lands: hold on and it stays a drop, let go and it throws him over

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cane = @import("cane.zig");
const parts = @import("parts.zig");
const scenery = @import("scenery.zig");
const lofted = @import("lofted.zig");
const ease = @import("engine:ease.zig");

const Beat = scenery.Beat;
const Fx = scenery.Fx;
const float = kit.float;
const ground = kit.ground;

// he lets go: over the foe on its own blow, down behind it, round, the point in its back
fn vault(comptime foe: usize, comptime behind: f64) [8]Beat {
    return .{
        .{ .f = 9, .hold = 4, .go = -1, .aim = -60, .open = 0.4, .tag = "let" },
        .{
            .move = parts.wind,
            .f = 2,
            .hold = 7,
            .go = 16,
            .lift = 21,
            .aim = -96,
            .open = 1,
            .flex = true,
            .tag = "over",
        },
        .{
            .move = parts.mixed,
            .f = 11,
            .hold = 8,
            .go = 22,
            .out = null,
            .lift = 24,
            .aim = -190,
            .open = 0,
            .flex = true,
        },
        .{ .move = parts.wind, .f = 7, .hold = 6, .lift = 0, .aim = -200 },
        .{ .f = 1, .hold = 6, .aim = -180, .flip = true, .onto = .{ foe, behind }, .tag = "turn" },
        .{
            .f = 2,
            .hold = 15,
            .go = -11,
            .out = .quart,
            .aim = -180,
            .flip = true,
            .tag = "back",
        },
        .{ .f = 14, .hold = 7, .aim = -130, .flip = true },
        scenery.idle(9),
    };
}

// the same over two: he glides on under the cloth before he turns it over
fn far_vault(comptime foe: usize, comptime behind: f64) [9]Beat {
    var beats = vault(foe, behind);
    beats[1].hold = 9;
    beats[2].hold = 9;
    const glide = [_]Beat{.{
        .move = parts.wind,
        .f = 3,
        .hold = 8,
        .go = 22,
        .out = null,
        .lift = 24,
        .aim = -78,
        .flex = true,
    }};
    return beats[0..2].* ++ glide ++ beats[2..].*;
}

fn held(comptime tag: []const u8, comptime steps: usize, comptime foe: usize) [steps + 1]Beat {
    return parts.strolls(steps) ++ parts.bump(tag, 9, foe);
}

// he lets a big one's blast go: the cloth shut as it lands, thrown open over him, back and up
fn lets_blow(comptime tag: []const u8) [4]Beat {
    return [_]Beat{
        .{ .f = 9, .hold = 5, .go = -1, .aim = -60, .open = 0.3 },
    } ++ lofted: {
        var beats = lofted.blasted(tag, 0);
        beats[0].f = 9;
        beats[0].hold = 2;
        beats[0].aim = -70;
        beats[0].open = 0.3;
        beats[1].open = 1;
        break :lofted beats;
    };
}

const vaults = [_]Fx{
    .{ .at = .{ "over", 0 }, .on = .{ .feet = 2 }, .what = .{ .kick = 2 } },
    .{ .at = .{ "turn", 0 }, .on = .{ .feet = 0 }, .what = .{ .dust = 12 } },
    .{ .at = .{ "back", 1 }, .what = .{ .needle = 1 } },
};

const paid = [_]Beat{
    .{ .f = 1, .hold = 8, .go = -3, .aim = -4, .open = 0, .tag = "shut" },
    .{ .f = 2, .hold = 14, .go = 12, .out = .quart, .aim = 0, .tag = "pay" },
};
const rested = [_]Beat{ .{ .f = 14, .hold = 7, .aim = -50 }, .{ .f = 0, .hold = 6, .aim = -60 } };

fn shot(comptime tag: []const u8, comptime late: i16, comptime foe: usize) [3]Fx {
    return [_]Fx{.{ .at = .{ tag, late }, .what = .{ .drop = .{ foe, 4, 0, 1.3 } } }} ++
        parts.hit(.{ tag, late + 4 }, foe, 9, true);
}

pub fn light_1(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 34,
        .keeps = true,
        .beats = &(parts.start ++ parts.stab("tap", false, 9) ++ parts.opened("guard") ++
            held("one", 4, 0) ++ parts.strolls(3) ++ vault(0, 38)),
        .foes = &.{.{
            .x = 84,
            .jabs = &.{ .{ .at = .{ "one", 0 } }, .{
                .at = .{ "over", 2 },
                .blocked = false,
                .rooted = true,
            } },
            .blows = &.{
                .{ .at = .{ "tap", 1 }, .push = 6 },
                .{ .at = .{ "back", 1 }, .push = -5 },
                parts.thrown("back", 5, -26),
            },
        }},
        .drops = &.{.{ .{ "back", 1 }, -1 }},
        .fx = &(parts.stabbed("tap", 0) ++ vaults ++ shot("back", 1, 0)),
    });
}

pub fn light_2(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 18,
        .level = 2,
        .keeps = true,
        .beats = &(parts.start ++ parts.opened("guard") ++ held("one", 3, 0) ++
            held("two", 3, 0) ++ far_vault(1, 38)),
        .foes = &.{
            .{
                .x = 70,
                .jabs = &.{ .{ .at = .{ "one", 0 } }, .{ .at = .{ "two", 0 } } },
                .blows = &.{ .{ .at = .{ "back", 5 }, .push = -4 }, parts.thrown("back", 9, -20) },
            },
            .{
                .x = 118,
                .walks = &.{.{ .at = .{ "one", 0 }, .hold = 18, .go = 0 }},
                .jabs = &.{.{ .at = .{ "over", 3 }, .blocked = false, .rooted = true }},
                .blows = &.{ .{ .at = .{ "back", 1 }, .push = -5 }, parts.thrown("back", 6, -18) },
            },
        },
        .drops = &.{ .{ .{ "back", 1 }, -1 }, .{ .{ "back", 5 }, -1 } },
        .fx = &(vaults ++ shot("back", 1, 0) ++ shot("back", 5, 0) ++
            parts.hit(.{ "back", 6 }, 1, 9, false)),
    });
}

// let go with drops on the cloth: they fall on whom he passes over
fn shed(comptime late: i16, comptime foe: usize) [3]Fx {
    return [_]Fx{.{
        .at = .{ "over", late },
        .on = .{ .feet = 2 },
        .what = .{ .rain = .{ foe, 7 } },
    }} ++
        parts.hit(.{ "over", late + 7 }, foe, 8, true);
}

pub fn light_3(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 18,
        .level = 3,
        .keeps = true,
        .beats = &(parts.start ++ parts.opened("guard") ++ held("one", 2, 0) ++
            held("two", 2, 0) ++ held("three", 1, 0) ++ far_vault(1, 38)),
        .foes = &.{
            .{
                .x = 68,
                .down = 3,
                .jabs = &.{ .{ .at = .{ "one", 0 } }, .{ .at = .{ "three", 0 } } },
                .blows = &.{
                    .{ .at = .{ "over", 13 }, .push = 0 },
                    .{ .at = .{ "back", 8 }, .push = -42, .up = 3, .held = false },
                },
            },
            .{
                .x = 104,
                .down = -4,
                .jabs = &.{ .{ .at = .{ "two", 0 } }, .{
                    .at = .{ "over", 0 },
                    .blocked = false,
                    .rooted = true,
                } },
                .blows = &.{
                    .{ .at = .{ "over", 20 }, .push = 0 },
                    .{ .at = .{ "back", 1 }, .push = -4 },
                    .{ .at = .{ "back", 5 }, .push = -34, .up = 3.2, .held = false },
                },
            },
        },
        .drops = &.{ .{ .{ "over", 6 }, -1 }, .{ .{ "over", 13 }, -1 }, .{ .{ "back", 1 }, -1 } },
        .fx = &(vaults ++ shed(6, 0) ++ shed(13, 1) ++ shot("back", 1, 1)[0..1].* ++
            parts.hit(.{ "back", 8 }, 0, 7, false) ++ [_]Fx{.{
            .at = .{ "back", 6 },
            .on = .{ .foe = .{ 1, 12, 0 } },
            .what = .{ .flower = .{ .leaves = 5, .size = 0.8 } },
            .behind = true,
        }}),
    });
}

pub fn heavy_1(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 30,
        .keeps = true,
        .beats = &(parts.start ++ parts.opened("guard") ++ held("one", 2, 0) ++ paid ++
            parts.opened("again") ++ parts.strolls(3) ++ vault(1, 31)),
        .foes = &.{
            .{
                .x = 76,
                .jabs = &.{.{ .at = .{ "one", 0 } }},
                .blows = &.{.{ .at = .{ "pay", 5 }, .push = 84, .up = 3.8, .held = false }},
            },
            .{
                .x = 136,
                .walks = &.{.{ .at = .{ "pay", 8 }, .hold = 22, .go = -30 }},
                .jabs = &.{.{
                    .at = .{ "over", 2 },
                    .blocked = false,
                    .rooted = true,
                }},
                .blows = &.{ .{ .at = .{ "back", 1 }, .push = -4 }, parts.thrown("back", 4, -36) },
            },
        },
        .drops = &.{.{ .{ "pay", 1 }, -1 }},
        .fx = &([_]Fx{.{ .at = .{ "pay", 1 }, .what = .{ .needle = 1.1 } }} ++
            shot("pay", 1, 0) ++ vaults ++ parts.hit(.{ "back", 1 }, 1, 10, false)),
    });
}

pub fn heavy_2(cast: kit.Cast, out: []Canvas) !void {
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 55,
        .level = 2,
        .keeps = true,
        .beats = &(parts.start ++ parts.opened("guard") ++ [_]Beat{
            .{ .f = 5, .hold = 7, .go = 1 },
            .{ .f = 17, .hold = 9, .go = -6, .out = .quart, .tag = "one" },
        } ++ paid ++ parts.opened("again") ++ lets_blow("claw") ++
            parts.down_before("land", 0, 0) ++ parts.stands_up(-1)),
        .foes = &.{.{
            .x = 120,
            .heavy = true,
            .blasts = &.{ .{ "one", 0 }, .{ "claw", 0 } },
            .blows = &.{
                .{ .at = .{ "pay", 5 }, .push = 3, .hurt = 5 },
                .{ .at = .{ "pay", 9 }, .push = 4, .hurt = 10 },
                .{ .at = .{ "land", 2 }, .push = 9, .hurt = 24 },
            },
        }},
        .drops = &.{ .{ .{ "pay", 1 }, -1 }, .{ .{ "pay", 5 }, -1 }, .{ .{ "claw", 0 }, -2 } },
        .fx = &([_]Fx{ .{ .at = .{ "pay", 1 }, .what = .{ .needle = 1.1 } }, .{
            .at = .{ "blown", 0 },
            .on = .{ .feet = 4 },
            .what = .{ .kick = 3 },
        } } ++ shot("pay", 1, 0) ++ shot("pay", 5, 0) ++
            parts.blooms("land", .{ .leaves = 7, .size = 0.9 }) ++
            parts.hit(.{ "land", 2 }, 0, 9, false)),
    });
}

fn slides(comptime tag: []const u8) [1]Beat {
    return .{.{ .f = 17, .hold = 7, .go = -5, .out = .quart, .tag = tag }};
}

pub fn heavy_3(cast: kit.Cast, out: []Canvas) !void {
    const great = comptime great: {
        var leap = lets_blow("loose");
        leap[3].hold = 4;
        break :great leap ++ [_]Beat{
            .{ .move = parts.wind, .f = 7, .hold = 6, .go = 2, .lift = 0, .aim = -40, .open = 0 },
            .{ .f = 1, .hold = 7, .go = -4, .aim = -4, .tag = "shut" },
            .{ .f = 2, .hold = 21, .go = 18, .out = .quart, .aim = 0, .tag = "pay" },
            rested[0],
            scenery.idle(9),
        };
    };
    try scenery.play_set(cast, out, .{
        .move = "um_cane",
        .start = 40,
        .level = 3,
        .keeps = true,
        .beats = &(parts.start ++ parts.opened("guard") ++ parts.strolls(2) ++
            parts.bump("first", 6, 0) ++ parts.strolls(2) ++ slides("blast") ++
            parts.strolls(1) ++ slides("second") ++ parts.strolls(1) ++ slides("third") ++ great),
        .foes = &.{
            .{
                .x = 88,
                .down = 4,
                .blows = &.{.{ .at = .{ "pay", 3 }, .push = -25, .up = 2.6, .held = false }},
                .jabs = &.{ .{ .at = .{ "first", 0 } }, .{ .at = .{ "third", 0 } } },
            },
            .{
                .x = 120,
                .down = -5,
                .blows = &.{.{ .at = .{ "pay", 6 }, .push = -23, .up = 3, .held = false }},
                .jabs = &.{.{ .at = .{ "second", 0 } }},
                .walks = &.{
                    .{ .at = .{ "first", 3 }, .hold = 9, .go = -14 },
                    .{ .at = .{ "loose", 0 }, .hold = 14, .go = 10 },
                },
            },
            .{
                .x = 152,
                .heavy = true,
                .blasts = &.{ .{ "blast", 0 }, .{ "loose", 0 } },
                .blows = &.{
                    .{ .at = .{ "pay", 10 }, .push = 3, .hurt = 5 },
                    .{ .at = .{ "pay", 14 }, .push = 3, .hurt = 5, .flash = false },
                    .{ .at = .{ "pay", 18 }, .push = 7, .hurt = 16, .flash = false },
                },
            },
        },
        .drops = &.{
            .{ .{ "loose", 0 }, -2 },
            .{ .{ "shut", -4 }, -5 },
            .{ .{ "shut", 6 }, 5 },
            .{ .{ "pay", 1 }, -5 },
        },
        .fx = &([_]Fx{ .{ .at = .{ "pay", 1 }, .what = .{ .needle = 1 } }, .{
            .at = .{ "blown", 0 },
            .on = .{ .feet = 4 },
            .what = .{ .kick = 3 },
        } } ++ parts.hit(.{ "pay", 3 }, 0, 7, true) ++ parts.hit(.{ "pay", 6 }, 1, 7, true) ++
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

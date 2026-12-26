//! the cyborg's saber: its bodies' cells in its band, its effects drawn through a pen

const arm_band = @import("arm_band.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{ "edge", "strike" };
/// its bodies in the band, in this order (zig build px -- bodies saber)
pub const poses: []const arm_band.Pose = &.{
    .{ .name = "sb_chop", .frames = &.{ 1, 3, 4, 5, 6 } },
    .{ .name = "sb_back", .frames = &.{ 1, 2, 3, 5 } },
    .{ .name = "sb_lance", .frames = &.{ 1, 2, 3, 4, 5, 6 } },
    .{ .name = "turned_sh_roll", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "sh_leap", .frames = &.{ 0, 1 } },
    .{ .name = "sh_cleave", .frames = &.{ 1, 2, 3, 4, 5, 6, 8 } },
    .{ .name = "sh_rise", .frames = &.{ 0, 1, 2, 5, 8, 10, 11 } },
    .{ .name = "sh_boot", .frames = &.{ 0, 1, 2, 3, 4, 5 } },
    .{ .name = "sh_turn", .frames = &.{0} },
};

const std = @import("std");
const Body = @import("Body.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const bite_ticks = @import("saber/bite_ticks.zig");

fn body(
    comptime name: []const u8,
    comptime beats: []const [2]u16,
    comptime loops: u8,
) Body {
    comptime var out: [beats.len]SheetStrip.Beat = undefined;
    for (beats, &out) |beat, *to| to.* = .{ .frame = beat[0], .ticks = beat[1] };
    const own = out;
    return .of(.saber, poses, name, .{ .beats = &own, .loops = loops });
}

const after = 60;

/// a light cut: drawn back, one picture while it bites, drawn for the last one, through
const Cut = struct { back: u8, in: u8, draws: u8, through: u8, ends: ?u8 = null };

fn cut(comptime name: []const u8, comptime own: []const u16, comptime how: Cut) Body {
    const last = own[own.len - 1];
    const drawn = @min(7, last - own[own.len - 2] - 3);
    return body(name, &.{
        .{ how.back, own[0] },
        .{ how.in, last - drawn - own[0] },
        .{ how.draws, drawn },
        .{ how.through, 12 },
        .{ how.ends orelse how.through, after },
    }, 0);
}

fn by_level(
    comptime name: []const u8,
    comptime ticks: [bite_ticks.levels][]const u16,
    comptime how: Cut,
) [bite_ticks.levels]Body {
    var out: [bite_ticks.levels]Body = undefined;
    for (&out, ticks) |*to, own| to.* = cut(name, own, how);
    return out;
}

pub const chop = by_level(
    "sb_chop",
    bite_ticks.chop,
    .{ .back = 0, .in = 1, .draws = 2, .through = 3, .ends = 4 },
);
pub const back = by_level(
    "sb_back",
    bite_ticks.chop,
    .{ .back = 0, .in = 2, .draws = 1, .through = 3 },
);
/// the dash's picture stands in the ticks before the first bite
pub const lance = lances: {
    var out: [bite_ticks.levels]Body = undefined;
    for (&out, bite_ticks.lance) |*to, own| {
        const last = own[own.len - 1];
        to.* = body("sb_lance", &.{
            .{ 0, own[0] - bite_ticks.dash }, .{ 1, bite_ticks.dash }, .{ 2, last - own[0] - 6 },
            .{ 3, 6 },                        .{ 4, 14 },              .{ 5, after },
        }, 0);
    }
    break :lances out;
};
pub const saws: Body = body("sb_chop", &.{.{ 2, after }}, 0);
pub const tears: Body = body("sb_chop", &.{
    .{ 2, bite_ticks.tear }, .{ 3, 14 }, .{ 4, after },
}, 0);

pub const cleaves: Body = body("sh_cleave", &.{
    .{ 0, 24 }, .{ 2, 2 },
    .{ 3, 5 },  .{ 4, bite_ticks.cleave.slot - 31 },
    .{ 5, 22 }, .{ 6, after },
}, 0);
pub const drawn_back: Body = body("sh_cleave", &.{.{ 0, after }}, 0);
pub const sinks: Body = body("sh_cleave", &.{ .{ 0, 4 }, .{ 1, after } }, 0);

pub const rises: Body = body("sh_rise", &.{
    .{ 0, 28 }, .{ 1, 4 }, .{ 2, bite_ticks.rise.slot + 11 - 32 }, .{ 3, after },
}, 0);
pub const crouches: Body = body("sh_rise", &.{.{ 0, after }}, 0);
pub const falls: Body = body("sh_rise", &.{
    .{ 4, bite_ticks.Fall.over },
    .{ 5, bite_ticks.Fall.lands - bite_ticks.Fall.over },
    .{ 6, after },
}, 0);
pub const hammers: Body = body("sh_cleave", &.{
    .{ 1, 4 }, .{ 2, bite_ticks.slam - 4 }, .{ 3, 2 }, .{ 4, 8 }, .{ 5, 10 }, .{ 6, after },
}, 0);

pub const winds: Body = body("sh_leap", &.{ .{ 0, 7 }, .{ 1, after } }, 0);
pub const coils: Body = body("sh_leap", &.{.{ 0, after }}, 0);
/// a quarter a tick of its move: the wheel's system holds that tick at the quarter it stands in
pub const rolls: Body = body(
    "turned_sh_roll",
    &.{ .{ 0, 1 }, .{ 1, 1 }, .{ 2, 1 }, .{ 3, 1 } },
    4,
);
pub const splits: Body = body("sh_cleave", &.{ .{ 4, 2 }, .{ 5, 16 }, .{ 6, after } }, 0);

pub const hews: Body = body("sh_boot", &.{
    .{ 0, 19 }, .{ 1, 9 }, .{ 2, 8 },     .{ 1, 4 },
    .{ 4, 4 },  .{ 5, 8 }, .{ 3, after },
}, 0);
pub const twists: Body = body("sh_boot", &.{.{ 0, after }}, 0);
pub const turns: Body = body("sh_turn", &.{.{ 0, after }}, 0);

test {
    std.testing.refAllDecls(bite_ticks);
}

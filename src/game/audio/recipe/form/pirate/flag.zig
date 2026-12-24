//! the pirate's flag: wood, bone and old iron, serious and dry; each level is another thing

const layered = @import("engine:audio/layered.zig");
const machine = @import("engine:audio/made/machine.zig");
const signal = @import("engine:audio/made/signal.zig");
const Take = @import("flag/Take.zig");
const haft = @import("flag/haft.zig");
const flag_skull = @import("flag/skull.zig");
const crew = @import("flag/crew.zig");

const hold = Take.Hold.part;

const Row = struct {
    label: []const u8,
    voice: Take.Voice,
    // of full scale, for his blows, which stand on top
    share: f32,
    // of each level from `levels`, then of a second take
    seconds: []const f32,
    levels: union(enum) { from: u8, same: u8 } = .{ .from = 1 },
};

pub const sounds = named(&.{
    // the pole's own part of a blow, always; what a foe adds, only when one is met
    .{
        .label = "light_across",
        .voice = haft.swung(.across),
        .share = 0.755,
        .seconds = &.{ 0.19, 0.33, 0.36 },
    },
    .{
        .label = "light_across_hit",
        .voice = haft.landed(.across),
        .share = 0.755,
        .seconds = &.{ 0.1, 0.09, 0.11, 0.1, 0.09, 0.1 },
    },
    .{
        .label = "light_over",
        .voice = haft.swung(.over),
        .share = 0.755,
        .seconds = &.{ 0.37, 0.34 },
        .levels = .{ .from = 2 },
    },
    .{
        .label = "light_over_hit",
        .voice = haft.landed(.over),
        .share = 0.755,
        .seconds = &.{ 0.09, 0.1, 0.09, 0.11 },
        .levels = .{ .from = 2 },
    },
    .{
        .label = "light_round",
        .voice = haft.swung(.round),
        .share = 0.755,
        .seconds = &.{0.46},
        .levels = .{ .from = 3 },
    },
    .{
        .label = "light_round_hit",
        .voice = haft.landed(.round),
        .share = 0.755,
        .seconds = &.{ 0.1, 0.1 },
        .levels = .{ .from = 3 },
    },
    .{
        .label = "light_point",
        .voice = haft.swung(.point),
        .share = 0.975,
        .seconds = &.{ 0.13, 0.28, 0.23 },
    },
    .{
        .label = "light_point_hit",
        .voice = haft.landed(.point),
        .share = 0.975,
        .seconds = &.{ 0.12, 0.16, 0.27, 0.12, 0.13, 0.28 },
    },
    .{
        .label = "run_start",
        .voice = hold(haft.run, "head"),
        .share = 0.41,
        .seconds = &.{ 0.24, 0.24, 0.24 },
    },
    .{
        .label = "run_hold",
        .voice = hold(haft.run, "loop"),
        .share = 0.41,
        .seconds = &.{ 1.24, 1.24, 1.24 },
    },
    .{
        .label = "run_ram",
        .voice = haft.ram,
        .share = 0.7,
        .seconds = &.{ 0.2, 0.2, 0.43, 0.2, 0.19, 0.44 },
    },
    .{
        .label = "run_stop",
        .voice = haft.stop,
        .share = 0.49,
        .seconds = &.{ 0.21, 0.32, 0.39 },
    },
    .{
        .label = "charge_up",
        .voice = flag_skull.up,
        .share = 0.25,
        .seconds = &.{ 0.23, 0.24, 0.26 },
    },
    .{
        .label = "charge_stage1",
        .voice = hold(flag_skull.opens, "head"),
        .share = 0.41,
        .seconds = &.{ 0.24, 0.24, 0.24 },
    },
    .{
        .label = "charge_stage1_hold",
        .voice = hold(flag_skull.opens, "loop"),
        .share = 0.41,
        .seconds = &.{ 1.2, 1.2, 1.2 },
    },
    .{
        .label = "charge_stage2",
        .voice = hold(flag_skull.shuts, "head"),
        .share = 0.51,
        .seconds = &.{ 0.3, 0.3 },
        .levels = .{ .from = 2 },
    },
    .{
        .label = "charge_stage2_hold",
        .voice = hold(flag_skull.shuts, "loop"),
        .share = 0.51,
        .seconds = &.{ 1.5, 1.5 },
        .levels = .{ .from = 2 },
    },
    .{
        .label = "charge_stage3",
        .voice = hold(flag_skull.unhinges, "head"),
        .share = 0.72,
        .seconds = &.{0.6},
        .levels = .{ .from = 3 },
    },
    .{
        .label = "charge_stage3_hold",
        .voice = hold(flag_skull.unhinges, "loop"),
        .share = 0.72,
        .seconds = &.{1.6},
        .levels = .{ .from = 3 },
    },
    .{
        .label = "charge_loose",
        .voice = flag_skull.loose,
        .share = 0.42,
        .seconds = &.{ 0.09, 0.11, 0.13 },
    },
    .{
        .label = "skull_swing",
        .voice = flag_skull.swing,
        .share = 0.38,
        .seconds = &.{ 0.16, 0.16, 0.16 },
    },
    .{
        .label = "skull_off1",
        .voice = flag_skull.mows(1),
        .share = 0.81,
        .seconds = &.{ 0.49, 0.55, 0.62 },
    },
    .{
        .label = "skull_off2",
        .voice = flag_skull.mows(2),
        .share = 0.81,
        .seconds = &.{ 0.53, 0.65 },
        .levels = .{ .from = 2 },
    },
    .{
        .label = "skull_off3",
        .voice = flag_skull.mows(3),
        .share = 0.81,
        .seconds = &.{0.61},
        .levels = .{ .from = 3 },
    },
    .{
        .label = "skull_dark",
        .voice = flag_skull.dark,
        .share = 0.34,
        .seconds = &.{0.33},
        .levels = .{ .same = 1 },
    },
    .{
        .label = "bite_chew",
        .voice = flag_skull.chews,
        .share = 0.45,
        .seconds = &.{ 0.6, 0.76, 0.89 },
    },
    .{
        .label = "bite_ash",
        .voice = flag_skull.ash,
        .share = 0.3,
        .seconds = &.{ 0.66, 0.66, 0.66 },
    },
    .{
        .label = "rise_sabre",
        .voice = crew.rises(.sabre),
        .share = 0.31,
        .seconds = &.{ 0.41, 0.4, 0.43 },
    },
    .{
        .label = "rise_pike",
        .voice = crew.rises(.pike),
        .share = 0.38,
        .seconds = &.{ 0.56, 0.56 },
        .levels = .{ .from = 2 },
    },
    .{
        .label = "rise_axe",
        .voice = crew.rises(.axe),
        .share = 0.53,
        .seconds = &.{0.77},
        .levels = .{ .from = 3 },
    },
    .{
        .label = "crew_cut",
        .voice = crew.cut,
        .share = 0.235,
        .seconds = &.{ 0.19, 0.2, 0.19, 0.2, 0.2, 0.21 },
    },
    .{
        .label = "crew_pike",
        .voice = crew.thrust,
        .share = 0.18,
        .seconds = &.{0.14},
        .levels = .{ .same = 2 },
    },
    .{
        .label = "crew_feint",
        .voice = crew.feint,
        .share = 0.12,
        .seconds = &.{0.13},
        .levels = .{ .same = 3 },
    },
    .{
        .label = "crew_broken",
        .voice = crew.broken,
        .share = 0.235,
        .seconds = &.{0.55},
        .levels = .{ .same = 2 },
    },
    .{
        .label = "axe_small",
        .voice = crew.axe,
        .share = 0.85,
        .seconds = &.{0.54},
        .levels = .{ .from = 3 },
    },
    .{
        .label = "axe_big",
        .voice = crew.axe_big,
        .share = 0.85,
        .seconds = &.{0.66},
        .levels = .{ .from = 3 },
    },
    .{
        .label = "go_fade",
        .voice = crew.fades,
        .share = 0.13,
        .seconds = &.{0.27},
        .levels = .{ .same = 2 },
    },
    .{
        .label = "go_rags",
        .voice = crew.rags,
        .share = 0.2,
        .seconds = &.{ 0.66, 0.69, 0.74, 0.66, 0.69, 0.75 },
    },
});

const most_level = 3;

fn named(comptime rows: []const Row) []const machine.Sound {
    comptime {
        @setEvalBranchQuota(100_000);
        var out: []const machine.Sound = &.{};
        for (rows) |row| {
            const first, const count = switch (row.levels) {
                .from => |level| .{ level, most_level + 1 - level },
                .same => |level| .{ level, 1 },
            };
            if (row.seconds.len % count != 0) @compileError(row.label ++ ": seconds missing");
            for (row.seconds, 0..) |seconds, i| {
                const level = first + i % count;
                const take = i / count;
                const digit = if (row.levels == .same) "" else "_" ++ .{'0' + level};
                const name = "flag_" ++ row.label ++ digit ++ ([_][]const u8{ "", "_b" })[take];
                const made: layered.Made = .of(seconds, render, .{ row, seconds, level - 1, take });
                out = out ++ .{machine.Sound{ .name = name, .made = made }};
            }
        }
        return out;
    }
}

fn render(
    gpa: Take.Gpa,
    row: Row,
    seconds: f32,
    level: usize,
    take: usize,
) Take.Error!Take.Samples {
    const whole = try row.voice(gpa, level, take);
    const out = whole[0..@min(signal.samples_in(seconds), whole.len)];
    // what no one hears any more is cut off
    if (out.len < whole.len) signal.ends(out, 0, 0.008);
    return signal.scaled(out, row.share);
}

//! px grade: the strip grades command: per frame measures and the score of its issues

const std = @import("std");
const palette = @import("palette");
const film = @import("film.zig");
const Ctx = @import("Ctx.zig");
const Command = @import("Command.zig");
const art = @import("art");

const grass = @backingInt(palette.Color.green);

const Mode = enum { anim, props, fx };

fn report_issue(out: *std.Io.Writer, issue: art.grade.Issue) !void {
    try out.print("  -{d:<2} frame {d}: {s} ({d:.2})\n", .{
        issue.cost, issue.frame, issue.what, issue.value,
    });
}

fn report(
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    grid: art.Grid,
    cell_w: usize,
    cell_h: usize,
    ground: u8,
    mode: Mode,
) !u8 {
    const limits: art.grade.Limits = if (mode == .fx) art.grade.fx_limits else .{};
    const columns = grid.w / cell_w;
    const rows = grid.h / cell_h;
    var lowest: u8 = 100;
    for (0..rows) |row| {
        var frames: std.ArrayList(art.grade.Frame) = .empty;
        var changes: std.ArrayList(art.grade.Change) = .empty;
        var issues: std.ArrayList(art.grade.Issue) = .empty;
        var previous: ?art.Grid = null;
        try out.print("strip {d}\n", .{row});
        for (0..columns) |column| {
            const img = try film.cell(gpa, grid, column, row, cell_w, cell_h);
            const frame_grade = art.grade.frame(img);
            if (frame_grade.area == 0) continue;
            const still = try art.grade.still(gpa, img, ground);
            try out.print(
                "  f{d} px={d} colors={d} orphans={d} specks={d} edge_dark={d}/{d} " ++
                    "pillow={d:.2} lit={d:.2} contrast={d:.2} clusters={d} solid={d:.2} " ++
                    "jag={d} box={d},{d}..{d},{d} com={d:.1},{d:.1}",
                .{
                    column,
                    still.pixels,
                    still.colors,
                    still.orphans,
                    still.specks,
                    still.edge_dark,
                    still.edge,
                    still.pillow,
                    still.lit,
                    still.contrast,
                    still.clusters,
                    still.solidity,
                    still.jaggies,
                    frame_grade.left,
                    frame_grade.top,
                    frame_grade.right,
                    frame_grade.foot,
                    frame_grade.cx,
                    frame_grade.cy,
                },
            );
            if (previous) |before| {
                const change = art.grade.change(before, img);
                try out.print(" change={d:.2} thirds={d:.2}/{d:.2}/{d:.2}", .{
                    change.ratio, change.thirds[0], change.thirds[1], change.thirds[2],
                });
                try changes.append(gpa, change);
            }
            try out.writeByte('\n');
            try art.grade.issues_still(gpa, still, limits, column, &issues);
            try frames.append(gpa, frame_grade);
            previous = img;
        }
        if (mode == .anim) {
            try art.grade.issues_motion(gpa, frames.items, changes.items, limits, &issues);
        }
        for (issues.items) |issue| try report_issue(out, issue);
        const score = art.grade.score(issues.items);
        try out.print("  score {d}\n", .{score});
        lowest = @min(lowest, score);
    }
    return lowest;
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    var rest: []const []const u8 = &.{};
    const grid = try ctx.area(words, &rest);
    if (rest.len < 2) return error.Usage;
    const ground: u8 = if (rest.len > 2) try art.cli.number(u8, rest[2]) else grass;
    const min: u8 = if (rest.len > 3) try art.cli.number(u8, rest[3]) else 0;
    const cell_w = try art.cli.number(usize, rest[0]);
    const cell_h = try art.cli.number(usize, rest[1]);
    const mode = if (rest.len > 4) try art.cli.choice(Mode, rest[4]) else .anim;
    const lowest = try report(ctx.arena, out, grid, cell_w, cell_h, ground, mode);
    if (lowest < min) {
        out.flush() catch {};
        std.process.exit(1);
    }
}

pub const commands = [_]Command{
    .{
        .name = "grade",
        .args = "<area> <cell_w> <cell_h> [ground] [min] [anim|props|fx]",
        .help =
        \\numbers, issues and a score per strip (tools/art/grade.zig, limits from the user's
        \\art); exit 1 if a strip scores below min (default 0); props: cells are separate
        \\things, no motion checks; fx: effects, no outline or contrast rules
        ,
        .run = command,
    },
};

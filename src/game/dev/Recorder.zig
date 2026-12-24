//! writes a live session as a scenario file that test/runner.zig replays headless

const std = @import("std");
const game_overworld = @import("../overworld.zig");
const fixed = @import("engine:fixed.zig");
const input_control = @import("../input/control.zig");
const Game = @import("../Game.zig");
const Control = @import("Control.zig");
const Player = @import("../Player.zig");

const Recorder = @This();

out: *std.Io.Writer,
held: input_control.Actions = .empty,
// ticks run with `held` since the last line
ticks: u32 = 0,

pub fn start(self: *Recorder) !void {
    try self.out.writeAll("# recorded with rpg --record, replays headless (test/runner.zig)\n");
    try self.out.writeAll("dev\n");
}

// call before each tick with the actions it will run on
pub fn tick(self: *Recorder, actions: input_control.Actions) !void {
    if (!actions.eql(self.held)) {
        try self.steps();
        try self.out.writeAll("release\n");
        if (actions.count() > 0) {
            try self.out.writeAll("hold");
            var held_actions = actions.iterator();
            while (held_actions.next()) |action| try self.out.print(" {t}", .{action});
            try self.out.writeByte('\n');
        }
        self.held = actions;
    }
    self.ticks += 1;
}

// a control command as it runs; only the ones that change the sim are kept
pub fn command(self: *Recorder, line: []const u8) !void {
    const name = std.mem.sliceTo(std.mem.trim(u8, line, " \t\r"), ' ');
    if (!Control.changes_sim(name)) return;
    try self.steps();
    try self.out.print("{s}\n", .{std.mem.trim(u8, line, " \t\r")});
}

pub fn finish(self: *Recorder, player: *const Player, at_tick: u32) !void {
    try self.steps();
    const at = fixed.px(player.pos);
    try self.out.print("expect tick={d} x={d} y={d}\n", .{ at_tick, at[0], at[1] });
    try self.out.flush();
}

fn steps(self: *Recorder) !void {
    if (self.ticks == 0) return;
    try self.out.print("step {d}\n", .{self.ticks});
    self.ticks = 0;
}

test "held actions become hold, release and step lines; sim commands are kept" {
    const t = std.testing;
    var buf: [512]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&buf);
    var recorder: Recorder = .{ .out = &writer };
    for (0..3) |_| try recorder.tick(.empty);
    try recorder.command("tp 40 30");
    try recorder.command("probe");

    const right_run = input_control.Actions.initMany(&.{ .right, .run });
    for (0..5) |_| try recorder.tick(right_run);
    try recorder.tick(.empty);

    var game = Game.init();
    const spawn = game_overworld.built.spawn;
    try recorder.finish(&game.player, game.tick);
    try t.expectEqualStrings(
        comptime "step 3\ntp 40 30\nrelease\nhold right run\nstep 5\nrelease\nstep 1\n" ++
            std.fmt.comptimePrint("expect tick=0 x={d} y={d}\n", .{ spawn[0], spawn[1] }),
        writer.buffered(),
    );
}

/// it stops at the first error (logged) and the game runs on
pub const ToFile = struct {
    io: std.Io,
    file: std.Io.File,
    buf: [4096]u8 = undefined,
    writer: std.Io.File.Writer = undefined,
    recorder: ?Recorder = null,

    /// call in place: the writer points into buf
    pub fn start(self: *ToFile) void {
        self.writer = self.file.writer(self.io, &self.buf);
        self.recorder = .{ .out = &self.writer.interface };
        self.check(self.recorder.?.start());
    }

    pub fn tick(self: *ToFile, actions: input_control.Actions) void {
        if (self.recorder) |*recorder| self.check(recorder.tick(actions));
    }

    pub fn command(self: *ToFile, line: []const u8) void {
        if (self.recorder) |*recorder| self.check(recorder.command(line));
    }

    pub fn finish(self: *ToFile, player: *const Player, at_tick: u32) void {
        if (self.recorder) |*recorder| self.check(recorder.finish(player, at_tick));
        self.file.close(self.io);
    }

    fn check(self: *ToFile, result: anyerror!void) void {
        result catch |err| {
            std.log.err("record: {s}, recording stopped", .{@errorName(err)});
            self.recorder = null;
        };
    }
};

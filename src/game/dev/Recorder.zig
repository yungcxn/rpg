//! writes a live session as a scenario file that tests/runner.zig replays headless

const std = @import("std");
const controls = @import("../input/controls.zig");
const Game = @import("../Game.zig");
const control = @import("control.zig");

const Recorder = @This();

out: *std.Io.Writer,
held: controls.Actions = .empty,
// ticks run with `held` since the last line
ticks: u32 = 0,

pub fn start(self: *Recorder) !void {
    try self.out.writeAll("# recorded with rpg --record, replays headless (tests/runner.zig)\n");
    try self.out.writeAll("dev\n");
}

// call before each tick with the actions it will run on
pub fn tick(self: *Recorder, actions: controls.Actions) !void {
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
    if (!control.changes_sim(name)) return;
    try self.steps();
    try self.out.print("{s}\n", .{std.mem.trim(u8, line, " \t\r")});
}

pub fn finish(self: *Recorder, game: *const Game) !void {
    try self.steps();
    const pos = game.player.pos;
    try self.out.print("expect tick={d} x={d:.1} y={d:.1}\n", .{ game.tick, pos[0], pos[1] });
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

    const right_run = controls.Actions.initMany(&.{ .right, .run });
    for (0..5) |_| try recorder.tick(right_run);
    try recorder.tick(.empty);

    var game = Game.init(&@import("../world/overworld.zig").baked);
    try recorder.finish(&game);
    try t.expectEqualStrings(
        "step 3\ntp 40 30\nrelease\nhold right run\nstep 5\nrelease\nstep 1\n" ++
            "expect tick=0 x=640.0 y=464.0\n",
        writer.buffered(),
    );
}

/// a recording into a file: the file, its writer and the recorder; it stops at the first error
/// (logged) and the game runs on
pub const ToFile = struct {
    io: std.Io,
    file: std.Io.File,
    buf: [4096]u8 = undefined,
    writer: std.Io.File.Writer = undefined,
    rec: ?Recorder = null,

    /// call in place: the writer points into buf
    pub fn start(self: *ToFile) void {
        self.writer = self.file.writer(self.io, &self.buf);
        self.rec = .{ .out = &self.writer.interface };
        self.check(self.rec.?.start());
    }

    pub fn tick(self: *ToFile, actions: controls.Actions) void {
        if (self.rec) |*r| self.check(r.tick(actions));
    }

    pub fn command(self: *ToFile, line: []const u8) void {
        if (self.rec) |*r| self.check(r.command(line));
    }

    pub fn finish(self: *ToFile, game: *const Game) void {
        if (self.rec) |*r| self.check(r.finish(game));
        self.file.close(self.io);
    }

    fn check(self: *ToFile, err: anyerror!void) void {
        err catch |e| {
            std.log.err("record: {s}, recording stopped", .{@errorName(e)});
            self.rec = null;
        };
    }
};

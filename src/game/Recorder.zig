// a live session written as a scenario file (`rpg --record <path>`), replayed headless by
// tests/runner.zig: the held actions as `release` / `hold` lines between `step` counts,
// the commands that change the sim as they came, and an `expect` on where it ended. the
// game starts fresh at tick 0, so the same lines give the same run
const std = @import("std");
const input = @import("input.zig");
const Game = @import("Game.zig");

const Recorder = @This();

// commands that change the sim (the rest only read it or drive the window)
const sim_commands = [_][]const u8{ "tp", "clock", "weather", "give" };

out: *std.Io.Writer,
held: input.Actions = .empty,
// ticks run with `held` since the last line
ticks: u32 = 0,

pub fn start(self: *Recorder) !void {
    try self.out.writeAll("# recorded with rpg --record, replays headless (tests/runner.zig)\n");
}

// call before each tick with the actions it will run on
pub fn tick(self: *Recorder, actions: input.Actions) !void {
    if (!actions.eql(self.held)) {
        try self.steps();
        try self.out.writeAll("release\n");
        if (actions.count() > 0) {
            try self.out.writeAll("hold");
            var it = actions.iterator();
            while (it.next()) |a| try self.out.print(" {t}", .{a});
            try self.out.writeByte('\n');
        }
        self.held = actions;
    }
    self.ticks += 1;
}

// a control command as it runs; only the ones that change the sim are kept
pub fn command(self: *Recorder, line: []const u8) !void {
    const cmd = std.mem.sliceTo(std.mem.trim(u8, line, " \t\r"), ' ');
    for (sim_commands) |c| if (std.mem.eql(u8, c, cmd)) {
        try self.steps();
        try self.out.print("{s}\n", .{std.mem.trim(u8, line, " \t\r")});
        return;
    };
}

pub fn finish(self: *Recorder, game: *const Game) !void {
    try self.steps();
    const p = game.player.pos;
    try self.out.print("expect tick={d} x={d:.1} y={d:.1}\n", .{ game.tick, p[0], p[1] });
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
    var w: std.Io.Writer = .fixed(&buf);
    var r: Recorder = .{ .out = &w };
    for (0..3) |_| try r.tick(.empty);
    try r.command("tp 40 30");
    try r.command("probe");
    const right_run = input.Actions.initMany(&.{ .right, .run });
    for (0..5) |_| try r.tick(right_run);
    try r.tick(.empty);
    var g = Game.init(&@import("world.zig").overworld);
    try r.finish(&g);
    try t.expectEqualStrings(
        "step 3\ntp 40 30\nrelease\nhold right run\nstep 5\nrelease\nstep 1\n" ++
            "expect tick=0 x=640.0 y=464.0\n",
        w.buffered(),
    );
}

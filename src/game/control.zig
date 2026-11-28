// scripted play over the control socket. one reply line per command, `step` replies when done.
//   state                 one line of game state
//   hold <action..>       keep actions pressed (up down left right run roll)
//   release [action..]    let go of the given actions, or all
//   tap <action..>        press for the next tick only
//   step <n>              advance n ticks in real time, then reply with state
//   pause | resume        stop or continue free running ticks
//   tp <tx> <ty>          move the player to a tile
//   quit                  close the game
const std = @import("std");
const input = @import("input.zig");
const Game = @import("Game.zig");
const art = @import("art.zig");

pub const help = "cmds: state hold release tap step pause resume tp quit; " ++
    "actions: up down left right run roll";

pub const View = struct { cam: [2]f32, view: [2]f32 };

pub const Control = struct {
    paused: bool = false,
    steps_left: u32 = 0,
    held: input.Actions = .empty,
    tap: input.Actions = .empty,
    quit: bool = false,

    pub fn may_tick(self: *const Control) bool {
        return !self.paused or self.steps_left > 0;
    }

    // a step command is running, its reply is pending
    pub fn busy(self: *const Control) bool {
        return self.steps_left > 0;
    }

    // actions for the next tick, consumes taps
    pub fn actions(self: *Control) input.Actions {
        const a = self.held.unionWith(self.tap);
        self.tap = .empty;
        return a;
    }

    // call after each tick; true when a step just finished and its reply is due
    pub fn ticked(self: *Control) bool {
        if (self.steps_left == 0) return false;
        self.steps_left -= 1;
        return self.steps_left == 0;
    }

    // runs one command line, returns the reply or null when the reply comes later
    pub fn command(self: *Control, line: []const u8, game: *Game, v: View, buf: []u8) ?[]const u8 {
        var it = std.mem.tokenizeScalar(u8, line, ' ');
        const cmd = it.next() orelse return "err empty";
        if (eql(cmd, "state")) return state(game, self, v, buf);
        if (eql(cmd, "hold") or eql(cmd, "tap") or eql(cmd, "release")) {
            const set: ?*input.Actions =
                if (eql(cmd, "hold")) &self.held else if (eql(cmd, "tap")) &self.tap else null;
            var any = false;
            while (it.next()) |name| {
                any = true;
                const a = input.parse(name) orelse
                    return fmt(buf, "err unknown action {s}", .{name});
                if (set) |s| s.insert(a) else self.held.remove(a);
            }
            if (set == null and !any) self.held = .empty;
            return "ok";
        }
        if (eql(cmd, "step")) {
            const n = std.fmt.parseInt(u32, it.next() orelse "1", 10) catch return "err bad count";
            if (n == 0) return state(game, self, v, buf);
            self.steps_left = n;
            return null;
        }
        if (eql(cmd, "pause")) {
            self.paused = true;
            return "ok";
        }
        if (eql(cmd, "resume")) {
            self.paused = false;
            return "ok";
        }
        if (eql(cmd, "tp")) {
            const x = std.fmt.parseInt(i32, it.next() orelse "", 10) catch return "err bad x";
            const y = std.fmt.parseInt(i32, it.next() orelse "", 10) catch return "err bad y";
            game.teleport(x, y);
            return "ok";
        }
        if (eql(cmd, "quit")) {
            self.quit = true;
            return "bye";
        }
        if (eql(cmd, "help")) return help;
        return fmt(buf, "err unknown command {s}; {s}", .{ cmd, help });
    }
};

pub fn state(game: *const Game, c: *const Control, v: View, buf: []u8) []const u8 {
    const p = &game.player;
    const s = p.sprite();
    const feet = [2]f32{ s.x + art.tile_px / 2, s.y + art.tile_px * 1.5 };
    return fmt(buf, "tick={d} pos={d:.1},{d:.1} tile={d},{d} dir={t} mode={t} frame={d} " ++
        "cam={d:.1},{d:.1} view={d:.1},{d:.1} paused={d} held={d}", .{
        game.tick,
        p.pos[0],
        p.pos[1],
        @floor(feet[0] / art.tile_px),
        @floor(feet[1] / art.tile_px),
        p.dir,
        p.mode,
        p.frame(),
        v.cam[0],
        v.cam[1],
        v.view[0],
        v.view[1],
        @intFromBool(c.paused),
        c.held.bits.mask,
    });
}

fn fmt(buf: []u8, comptime f: []const u8, args: anytype) []const u8 {
    return std.fmt.bufPrint(buf, f, args) catch "err reply too long";
}

fn eql(a: []const u8, b: []const u8) bool {
    return std.mem.eql(u8, a, b);
}

test "commands drive the sim" {
    const t = std.testing;
    const world = @import("world.zig");
    var g = Game.init(&world.overworld);
    var c: Control = .{};
    var buf: [512]u8 = undefined;
    const v: View = .{ .cam = .{ 0, 0 }, .view = .{ 320, 180 } };

    try t.expectEqualStrings("ok", c.command("pause", &g, v, &buf).?);
    try t.expect(!c.may_tick());
    try t.expectEqualStrings("ok", c.command("hold right run", &g, v, &buf).?);
    try t.expect(c.command("step 3", &g, v, &buf) == null);
    var replies: usize = 0;
    while (c.may_tick()) {
        g.step(c.actions());
        if (c.ticked()) replies += 1;
    }
    try t.expectEqual(@as(usize, 1), replies);
    try t.expectEqual(@as(u32, 3), g.tick);
    try t.expect(std.mem.indexOf(u8, state(&g, &c, v, &buf), "mode=run") != null);
    try t.expectEqualStrings("ok", c.command("release", &g, v, &buf).?);
    try t.expect(c.held.count() == 0);
    try t.expect(std.mem.startsWith(u8, c.command("hold jump", &g, v, &buf).?, "err"));
    try t.expect(std.mem.startsWith(u8, c.command("fly", &g, v, &buf).?, "err"));
    try t.expectEqualStrings("bye", c.command("quit", &g, v, &buf).?);
    try t.expect(c.quit);
}

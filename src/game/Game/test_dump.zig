//! tests: the state dump of a running game, back field for field and running on the same

const std = @import("std");
const engine = @import("engine");
const Game = @import("../Game.zig");
const test_util = @import("test_util.zig");
const controls = @import("../input/controls.zig");

const Root = struct { game: *Game };
const cut = test_util.night_walk_ticks / 2;

fn dump(g: *Game, buf: *[engine.dump.size(Root)]u8) []const u8 {
    var w: std.Io.Writer = .fixed(buf);
    engine.dump.write(&w, Root{ .game = g }) catch unreachable;
    return w.buffered();
}

test "dump: a running game comes back field for field, the tick's calls rebuilt" {
    const t = std.testing;
    var a = test_util.night_walk();
    for (0..cut) |i| a.step(test_util.night_walk_input(i));
    var buf: [engine.dump.size(Root)]u8 = undefined;
    var b = Game.init_plain();
    const report = try engine.dump.read(dump(&a, &buf), Root{ .game = &b });
    try t.expect(report.same());
    b.calls = a.calls;
    try t.expect(std.meta.eql(a, b));
}

test "dump: restored halfway, the run goes on tick for tick as the uninterrupted one" {
    const t = std.testing;
    var a = test_util.night_walk();
    var b = Game.init_plain();
    var buf: [engine.dump.size(Root)]u8 = undefined;
    for (0..test_util.night_walk_ticks) |i| {
        if (i == cut) _ = try engine.dump.read(dump(&a, &buf), Root{ .game = &b });
        a.step(test_util.night_walk_input(i));
        if (i < cut) continue;
        b.step(test_util.night_walk_input(i));
        try t.expect(std.meta.eql(a, b));
    }
}

// a sign read half way, closed, then the bag opened and walked: talk, toast and window state
fn gui_input(i: usize) controls.Actions {
    return switch (i) {
        40, 120, 124, 128 => test_util.press(.interact),
        150 => test_util.press(.bag),
        160, 170, 180 => test_util.press(.right),
        190 => test_util.press(.down),
        else => .empty,
    };
}

test "dump: a talk half typed and the open bag come back and run on as before" {
    const t = std.testing;
    var a = Game.init();
    a.talk = .{ .said = .{ .sign = .dish } };
    var b = Game.init_plain();
    var buf: [engine.dump.size(Root)]u8 = undefined;
    for (0..240) |i| {
        if (i == 60 or i == 175) _ = try engine.dump.read(dump(&a, &buf), Root{ .game = &b });
        a.step(gui_input(i));
        if (i < 60) continue;
        b.step(gui_input(i));
        try t.expect(std.meta.eql(a, b));
        if (i == 60) try t.expect(b.talk != null and b.talk.?.ticks > 0);
        if (i == 175) try t.expect(b.open(.bag));
    }
}

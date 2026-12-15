//! scripted play over the control socket: the command set, one reply line each
// the commands, their usage and which change the sim: `commands` below; `help` lists them
const std = @import("std");
const Control = @This();
const stress = @import("stress.zig");
const cards = @import("../cards.zig");
const CardsBinder = @import("../cards/Binder.zig");
const input_controls = @import("../input/controls.zig");
const Game = @import("../Game.zig");
const view_scene = @import("../view/scene.zig");
const systems_laps = @import("../systems/laps.zig");
const control_input = @import("Control/input.zig");
const control_world = @import("Control/world.zig");
const control_player = @import("Control/player.zig");
const control_mobs = @import("Control/mobs.zig");
const control_frames = @import("Control/frames.zig");
const engine_input = @import("engine:input.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const player_look = @import("../player/look.zig");
const EntitiesMobs = @import("../entities/Mobs.zig");
const Player = @import("../Player.zig");

pub const max_taps = 16;

fn shares(a: input_controls.Actions, b: input_controls.Actions) bool {
    return a.intersectWith(b).count() > 0;
}

pub const View = struct { cam: [2]f32, size: [2]f32 };

// a scenario file line as a command: trimmed, null for blank lines and `#` comments
pub fn script_command(raw: []const u8) ?[]const u8 {
    const line = std.mem.trim(u8, raw, " \t\r");
    if (line.len == 0 or line[0] == '#') return null;
    return line;
}

pub const tick_seconds = 1.0 / @as(f64, engine_shaders_layout.ticks_per_second);
pub const max_catchup_ticks = 5;

paused: bool = false,
steps_left: u32 = 0,
held: input_controls.Actions = .empty,
taps: [max_taps]input_controls.Actions = undefined,
taps_len: u8 = 0,
// what the last tick pressed by tap: the next tap sharing an action waits a release tick
tapped: input_controls.Actions = .empty,
// `pad`: a fake pad standing in for a real one (tests: the headless game has none)
pad: ?engine_input.Pad = null,
quit: bool = false,
// the probe the next rendered frame answers (`probe`, `shot`, `golden`), null when none waits
probe: ?Probe = null,
// `perf <frames>`: frames left to run unpaced with scene and render, one tick each
perf_left: u32 = 0,
perf_on: bool = false,
stress_load: stress.Stress = .{},
fx: view_scene.Fx = .{},
debug: @import("debug.zig").Toggle = .{},
probe_buf: [max_state]u8 = undefined,
perf_buf: [systems_laps.max_line]u8 = undefined,
probe_len: usize = 0,
last_center: ?f32 = null,

/// a state dump keeps the toggles (paused, fx, debug); the rest is a ctl run's own
pub const dump_skip = .{
    .steps_left = "a ctl run's step count",
    .held = "a ctl run's held keys",
    .taps = "a ctl run's taps",
    .taps_len = "a ctl run's taps",
    .tapped = "a ctl run's taps",
    .pad = "a ctl run's stand in pad",
    .quit = "a quit asked for stays asked",
    .probe = "a frame probe a ctl run waits on",
    .perf_left = "a perf run under way",
    .perf_on = "a perf run under way",
    .stress_load = "a stress load is a ctl run's own",
    .probe_buf = "a probe's reply text",
    .perf_buf = "a perf run's reply text",
    .probe_len = "a probe's reply text",
    .last_center = "the last probe's center, for the next probe's delta",
};

// what the probed frame is for: its stats, written as a png at the path, or held against the
// golden of that name
pub const Probe = struct {
    then: Then = .stats,
    arg_buf: [256]u8 = undefined,
    arg_len: u16 = 0,

    pub const Then = enum { stats, shot, golden };

    pub fn arg(self: *const Probe) []const u8 {
        return self.arg_buf[0..self.arg_len];
    }
};

pub fn may_tick(self: *const Control) bool {
    return !self.paused or self.steps_left > 0;
}

// ticks to run now; a paused windowless run (headless, offscreen) runs a step's ticks at once:
// nothing watches the wall clock there; otherwise real time (`pending`, capped) decides
pub fn due_ticks(self: *const Control, pending: *f64, elapsed: f64, windowless: bool) u32 {
    if (windowless and self.paused) {
        pending.* = 0;
        return self.steps_left;
    }
    pending.* = @min(pending.* + elapsed, max_catchup_ticks * tick_seconds);
    var due: u32 = 0;
    while (pending.* >= tick_seconds) : (pending.* -= tick_seconds) due += 1;
    return due;
}

// a step or probe command is running, its reply is pending
pub fn busy(self: *const Control) bool {
    return self.steps_left > 0 or self.probe != null or self.perf_left > 0;
}

// keeps the probe result for `expect` and returns it as the reply
pub fn probed(self: *Control, stats: anytype, gpu_ms: f32) []const u8 {
    self.probe = null;
    const center: f32 = stats.center;
    const center_delta = if (self.last_center) |last| center - last else 0;
    self.last_center = center;
    const line = fmt(&self.probe_buf, "probe palette={d:.2} luma={d:.3} center={d:.3} " ++
        "edge={d:.3} diff={d:.2} flicker={d:.3} dcenter={d:.3} gpu_ms={d:.3}", .{
        stats.palette,
        stats.luma,
        center,
        stats.edge,
        stats.diff,
        stats.flicker,
        center_delta,
        gpu_ms,
    });
    self.probe_len = line.len;
    return line;
}

// actions for the next tick, consumes taps
pub fn actions(self: *Control) input_controls.Actions {
    var tap: input_controls.Actions = .empty;
    if (self.taps_len > 0 and !shares(self.taps[0], self.tapped)) {
        tap = self.taps[0];
        const rest = self.taps[1..self.taps_len];
        std.mem.copyForwards(input_controls.Actions, self.taps[0..rest.len], rest);
        self.taps_len -= 1;
    }
    self.tapped = tap;
    return self.held.unionWith(tap);
}

// call after each tick; true when a step just finished and its reply is due
pub fn ticked(self: *Control) bool {
    if (self.steps_left == 0) return false;
    self.steps_left -= 1;
    return self.steps_left == 0;
}

// runs one command line, returns the reply or null when the reply comes later
pub fn command(self: *Control, line: []const u8, game: *Game, view: View, buf: []u8) ?[]const u8 {
    var args = std.mem.tokenizeScalar(u8, line, ' ');
    const name = args.next() orelse return "err empty";
    for (commands) |entry| {
        if (eql(entry.name, name)) return entry.run(self, name, &args, game, view, buf);
    }
    return fmt(buf, "err unknown command {s}; {s}", .{ name, help });
}

pub const max_state = 384;

// space separated key=value fields, the keys `expect` can check
pub fn state(game: *const Game, control: *const Control, view: View, buf: []u8) []const u8 {
    const player = &game.player;
    const sprite = player_look.sprite(player);
    const feet = [2]f32{
        sprite.x + engine_shaders_layout.tile_px / 2,
        sprite.y + engine_shaders_layout.tile_px * 1.5,
    };
    return fmt(buf, "tick={d} hour={d:.2} x={d:.1} y={d:.1} tile={d},{d} dir={t} mode={t} " ++
        "move={t} weapon={t} mana={d:.1} wolf={d} wolf_time={d:.0} " ++
        "frame={d} cam={d:.1},{d:.1} view={d:.1},{d:.1} paused={d} held={d} talk={d} " ++
        "hand={s} bag={d} hp={d} stamina={d:.1}", .{
        game.tick,
        game.hour(),
        player.pos[0],
        player.pos[1],
        @floor(feet[0] / engine_shaders_layout.tile_px),
        @floor(feet[1] / engine_shaders_layout.tile_px),
        player.dir,
        player.mode,
        player.move,
        player.weapon,
        game.vitals.mana,
        @intFromBool(player.form == .wolf),
        game.vitals.wolf_time,
        player_look.frame(player),
        view.cam[0],
        view.cam[1],
        view.size[0],
        view.size[1],
        @intFromBool(control.paused),
        control.held.bits.mask,
        if (game.talk) |talk| @as(i32, talk.page) else -1,
        if (game.inventory.held()) |item| @tagName(item) else "-",
        game.inventory.len,
        game.vitals.health,
        game.vitals.stamina,
    });
}

// the state line plus the nearest awake mob's fields (the runner's traces keep `state` alone)
pub fn state_line(game: *const Game, control: *const Control, view: View, buf: []u8) []const u8 {
    const line = state(game, control, view, buf);
    if (line.ptr != buf.ptr) return line;
    const mob = nearest_awake_mob(&game.mobs, &game.player) orelse return line;
    const mobs = &game.mobs;
    const mob_format = " mob={t}:{d} rstate={t} rtimer={d} rhp={d} rpoise={d}";
    const fields = std.fmt.bufPrint(buf[line.len..], mob_format, .{
        mobs.kind[mob], mob, mobs.state[mob], mobs.timer[mob], mobs.hp[mob], mobs.poise[mob],
    }) catch return line;
    return buf[0 .. line.len + fields.len];
}

fn nearest_awake_mob(mobs: *const EntitiesMobs, player: *const Player) ?usize {
    const feet = player.feet_middle();
    var best: ?usize = null;
    var best_distance: f32 = std.math.inf(f32);
    for (0..mobs.n) |i| {
        if (mobs.asleep(i)) continue;
        const middle = mobs.middle(i);
        const distance = (middle[0] - feet[0]) * (middle[0] - feet[0]) +
            (middle[1] - feet[1]) * (middle[1] - feet[1]);
        if (distance < best_distance) {
            best = i;
            best_distance = distance;
        }
    }
    return best;
}

// each wanted field is `key=text` (exact), `key<number` or `key>number`
pub fn expect(
    wants: *Args,
    state_text: []const u8,
    probe_line: []const u8,
    buf: []u8,
) []const u8 {
    while (wants.next()) |want| {
        const op_at = std.mem.indexOfAny(u8, want, "=<>") orelse
            return fmt(buf, "err bad expectation {s}", .{want});
        const key = want[0..op_at];
        const wanted = want[op_at + 1 ..];
        const got = field(state_text, key) orelse field(probe_line, key) orelse
            return fmt(buf, "err unknown field {s}", .{key});
        const ok = switch (want[op_at]) {
            '=' => eql(got, wanted),
            else => cmp: {
                const got_number = std.fmt.parseFloat(f64, got) catch break :cmp false;
                const wanted_number = std.fmt.parseFloat(f64, wanted) catch
                    return fmt(buf, "err not a number {s}", .{wanted});
                break :cmp if (want[op_at] == '<')
                    got_number < wanted_number
                else
                    got_number > wanted_number;
            },
        };
        if (!ok) return fmt(buf, "fail {s} got {s}={s}", .{ want, key, got });
    }
    return "ok";
}

fn field(line: []const u8, key: []const u8) ?[]const u8 {
    var pairs = std.mem.tokenizeScalar(u8, line, ' ');
    while (pairs.next()) |pair| {
        if (pair.len > key.len and pair[key.len] == '=' and std.mem.startsWith(u8, pair, key))
            return pair[key.len + 1 ..];
    }
    return null;
}

pub fn fmt(buf: []u8, comptime format: []const u8, args: anytype) []const u8 {
    return std.fmt.bufPrint(buf, format, args) catch "err reply too long";
}

pub fn eql(a: []const u8, b: []const u8) bool {
    return std.mem.eql(u8, a, b);
}

pub fn own_cards(binder: *CardsBinder, args: *Args) []const u8 {
    const first = args.peek() orelse return "err cards all, none or card names";
    if (eql(first, "all")) {
        binder.owned = CardsBinder.full();
        return "ok";
    }
    if (eql(first, "none")) {
        binder.* = .{};
        return "ok";
    }
    var named: CardsBinder.Set = .empty;
    while (args.next()) |name| {
        named.insert(std.meta.stringToEnum(cards.Id, name) orelse return "err no such card");
    }
    binder.owned.setUnion(named);
    return "ok";
}

pub fn wear_card(binder: *CardsBinder, args: *Args) []const u8 {
    const name = args.next() orelse return "err wear <card> [slot]";
    const card = std.meta.stringToEnum(cards.Id, name) orelse return "err no such card";
    const slot = std.fmt.parseInt(u8, args.next() orelse "0", 10) catch return "err slot 0..2";
    binder.owned.insert(card);
    return switch (binder.wear(card, slot, true)) {
        .worn, .already => "ok",
        .gold_taken => "err a gold card is worn",
        else => "err slot 0..2",
    };
}

fn refused(reply: ?[]const u8) bool {
    return std.mem.startsWith(u8, reply.?, "err");
}

test "wear puts a card on a slot anywhere, hit lands a mob's hit; bad words change nothing" {
    const t = std.testing;
    var game = Game.init();
    var control: Control = .{};
    var buf: [512]u8 = undefined;
    const view: View = .{ .cam = .{ 0, 0 }, .size = .{ 320, 180 } };
    try t.expectEqualStrings("ok", control.command("wear ring_true 2", &game, view, &buf).?);
    try t.expectEqual(@as(?cards.Id, .ring_true), game.cards.worn[2]);
    try t.expectEqualStrings("ok", control.command("wear slow_soul", &game, view, &buf).?);
    try t.expectEqual(@as(?cards.Id, .slow_soul), game.cards.worn[0]);
    try t.expect(refused(control.command("wear joker", &game, view, &buf)));
    try t.expect(refused(control.command("wear haki 3", &game, view, &buf)));
    try t.expectEqual(@as(u8, 2), game.cards.worn_count());
    const hp = game.vitals.health;
    try t.expectEqualStrings("ok", control.command("hit 20 -10 0", &game, view, &buf).?);
    try t.expectEqual(hp - 20, game.vitals.health);
    try t.expect(game.player.knock[0] > 0);
    try t.expect(refused(control.command("hit x", &game, view, &buf)));
}

test "help names every command the header lists" {
    var lines = std.mem.splitScalar(u8, @embedFile("Control.zig"), '\n');
    while (lines.next()) |line| {
        if (std.mem.startsWith(u8, line, "const ")) break;
        if (!std.mem.startsWith(u8, line, "//   ") or line[5] == ' ') continue;
        const head = line[5..][0 .. std.mem.indexOf(u8, line[5..], "  ") orelse line.len - 5];
        var word = std.mem.tokenizeAny(u8, head, " |");
        while (word.next()) |name| {
            if (std.mem.indexOfAny(u8, name, "<[") != null) break;
            try std.testing.expect(std.mem.indexOf(u8, help, name) != null);
        }
    }
}

test "cards owns every card, none, or the named ones; a bad name changes nothing" {
    const t = std.testing;
    var game = Game.init();
    var control: Control = .{};
    var buf: [512]u8 = undefined;
    const view: View = .{ .cam = .{ 0, 0 }, .size = .{ 320, 180 } };
    try t.expectEqualStrings("ok", control.command("cards none", &game, view, &buf).?);
    try t.expectEqual(@as(usize, 0), game.cards.owned.count());
    try t.expectEqualStrings("ok", control.command("cards short_fuse tinder", &game, view, &buf).?);
    try t.expect(game.cards.owned.contains(.short_fuse) and game.cards.owned.contains(.tinder));
    try t.expectEqual(@as(usize, 2), game.cards.owned.count());
    try t.expect(refused(control.command("cards haki joker", &game, view, &buf)));
    try t.expect(refused(control.command("cards", &game, view, &buf)));
    try t.expectEqual(@as(usize, 2), game.cards.owned.count());
    _ = game.cards.wear(.short_fuse, 0, true);
    game.cards.fire(.short_fuse);
    try t.expectEqualStrings("ok", control.command("cards all", &game, view, &buf).?);
    try t.expectEqual(cards.count, game.cards.owned.count());
    try t.expectEqual(@as(?cards.Id, .short_fuse), game.cards.worn[0]);
    try t.expectEqualStrings("ok", control.command("cards none", &game, view, &buf).?);
    try t.expectEqual(@as(u8, 0), game.cards.worn_count());
    try t.expectEqual(@as(usize, 0), game.cards.down.count());
}

test "node owns a skill tree node, off drops it, a bad name is an error" {
    const t = std.testing;
    var game = Game.init();
    var control: Control = .{};
    var buf: [512]u8 = undefined;
    const view: View = .{ .cam = .{ 0, 0 }, .size = .{ 320, 180 } };
    try t.expectEqualStrings("ok", control.command("node red_eyes", &game, view, &buf).?);
    try t.expectEqual(@as(u3, 1), game.skilltree.level(.eyes));
    try t.expectEqualStrings("ok", control.command("node red_eyes off", &game, view, &buf).?);
    try t.expectEqual(@as(u3, 0), game.skilltree.level(.eyes));
    try t.expect(refused(control.command("node blue_eyes", &game, view, &buf)));
}

test "kind turns a mob into a blaster or a tripod with its side table row; it acts unharmed" {
    const t = std.testing;
    var game = Game.init();
    var control: Control = .{};
    var buf: [512]u8 = undefined;
    const view: View = .{ .cam = .{ 0, 0 }, .size = .{ 320, 180 } };
    try t.expectEqualStrings("ok", control.command("kind 0 banger", &game, view, &buf).?);
    try t.expect(game.mobs.blasters.has(0));
    try t.expectEqualStrings("ok", control.command("kind 1 tripod 200", &game, view, &buf).?);
    try t.expect(game.mobs.tripods.has(1) and game.mobs.hp[1] == 200);
    try t.expectEqualStrings("ok", control.command("kind 0 banger", &game, view, &buf).?);
    _ = control.command("mob 0 windup 4", &game, view, &buf);
    for (0..200) |_| game.step(.empty);
}

test "commands drive the sim" {
    const t = std.testing;
    var game = Game.init();
    var control: Control = .{};
    var buf: [512]u8 = undefined;
    const view: View = .{ .cam = .{ 0, 0 }, .size = .{ 320, 180 } };

    try t.expectEqualStrings("ok", control.command("pause", &game, view, &buf).?);
    try t.expect(!control.may_tick());
    try t.expectEqualStrings("ok", control.command("hold right run", &game, view, &buf).?);
    try t.expect(control.command("step 3", &game, view, &buf) == null);
    var replies: usize = 0;
    while (control.may_tick()) {
        game.step(control.actions());
        if (control.ticked()) replies += 1;
    }
    try t.expectEqual(@as(usize, 1), replies);
    try t.expectEqual(@as(u32, 3), game.tick);
    try t.expect(std.mem.indexOf(u8, state(&game, &control, view, &buf), "mode=run") != null);
    try t.expectEqualStrings("ok", control.command("release", &game, view, &buf).?);
    try t.expect(control.held.count() == 0);
    try t.expect(refused(control.command("hold jump", &game, view, &buf)));
    try t.expect(refused(control.command("fly", &game, view, &buf)));
    const expected = control.command("expect mode=run x>640 tick=3", &game, view, &buf).?;
    try t.expectEqualStrings("ok", expected);
    const miss = control.command("expect dir=left x<0", &game, view, &buf).?;
    try t.expectEqualStrings("fail dir=left got dir=right", miss);
    try t.expect(refused(control.command("expect magic=3", &game, view, &buf)));
    const perf_line = control.command("perf", &game, view, &buf).?;
    try t.expect(std.mem.startsWith(u8, perf_line, "perf player="));
    try t.expect(refused(control.command("perf lots", &game, view, &buf)));
    try t.expect(refused(control.command("perf 0", &game, view, &buf)));
    try t.expect(control.command("perf 3", &game, view, &buf) == null);
    try t.expect(control.busy());
    try t.expect(control.perf_left == 3);
    try t.expect(control.perf_on);
    control.perf_left = 0;
    try t.expectEqualStrings("ok", control.command("perf off", &game, view, &buf).?);
    try t.expect(!control.perf_on);
    try t.expect(control.command("probe", &game, view, &buf) == null);
    try t.expect(control.busy());
    const stats = .{
        .palette = 100.0,
        .luma = 0.5,
        .center = 0.6,
        .edge = 0.2,
        .diff = 1.0,
        .flicker = 0.0,
    };
    try t.expect(std.mem.startsWith(u8, control.probed(stats, 0.25), "probe palette=100.00"));
    try t.expect(!control.busy());
    const check = "expect palette=100.00 center>0.5 gpu_ms<1";
    try t.expectEqualStrings("ok", control.command(check, &game, view, &buf).?);
    try t.expectEqualStrings("ok", control.command("debug world", &game, view, &buf).?);
    try t.expect(control.debug.on and control.debug.layer == .world);
    try t.expectEqualStrings("ok", control.command("debug off", &game, view, &buf).?);
    try t.expect(!control.debug.on and control.debug.layer == .world);
    try t.expect(refused(control.command("debug boxes", &game, view, &buf)));
    try t.expectEqualStrings("bye", control.command("quit", &game, view, &buf).?);
    try t.expect(control.quit);
}

test "pad plugs in a fake pad holding the named buttons and axes, off pulls it out" {
    const t = std.testing;
    var game = Game.init();
    var control: Control = .{};
    var buf: [256]u8 = undefined;
    const view: View = .{ .cam = .{ 0, 0 }, .size = .{ 320, 180 } };
    try t.expectEqualStrings("ok", control.command("pad circle lx=-2 r2=0.5", &game, view, &buf).?);
    const pad = control.pad.?;
    try t.expect(pad.buttons.contains(.circle) and pad.buttons.count() == 1);
    try t.expectEqual(@as(f32, -1), pad.axes.get(.lx));
    try t.expectEqual(@as(f32, 0.5), pad.axes.get(.r2));
    try t.expectEqualStrings("ok", control.command("pad", &game, view, &buf).?);
    try t.expect(control.pad.?.buttons.count() == 0);
    for ([_][]const u8{ "pad jump", "pad lx=nan", "pad tilt=1", "pad lx=" }) |bad| {
        try t.expect(refused(control.command(bad, &game, view, &buf)));
    }
    try t.expectEqualStrings("ok", control.command("pad off", &game, view, &buf).?);
    try t.expect(control.pad == null);
}

test "mob puts a mob into a state, its attack checked against its row" {
    const t = std.testing;
    var game = Game.init();
    var control: Control = .{};
    var buf: [512]u8 = undefined;
    const view: View = .{ .cam = .{ 0, 0 }, .size = .{ 320, 180 } };
    try t.expectEqualStrings("ok", control.command("mob 0 windup 9", &game, view, &buf).?);
    try t.expect(game.mobs.state[0] == .windup and game.mobs.timer[0] == 9);
    try t.expect(refused(control.command("mob 0 windup 9 1", &game, view, &buf)));
    try t.expect(refused(control.command("mob 0 nap 9", &game, view, &buf)));
    try t.expectEqualStrings("ok", control.command("mob 0 down 0", &game, view, &buf).?);
    try t.expect(!game.mobs.alive(0) and game.mobs.hp[0] == 0);
}

test "the state line names the nearest awake mob's kind, state, timer, hp and poise" {
    const t = std.testing;
    var game = Game.init();
    var control: Control = .{};
    var buf: [max_state]u8 = undefined;
    const view: View = .{ .cam = .{ 0, 0 }, .size = .{ 320, 180 } };
    game.player.pos = game.mobs.pos[0];
    game.step(control.actions());
    const mob = nearest_awake_mob(&game.mobs, &game.player).?;
    var command_buf: [32]u8 = undefined;
    const put = try std.fmt.bufPrint(&command_buf, "mob {d} open 30", .{mob});
    try t.expectEqualStrings("ok", control.command(put, &game, view, &buf).?);
    const expected = control.command("expect rstate=open rtimer=30", &game, view, &buf).?;
    try t.expectEqualStrings("ok", expected);
    try t.expect(std.mem.indexOf(u8, state_line(&game, &control, view, &buf), " mob=") != null);
}

test "taps run one per tick in order, a release tick between taps sharing an action" {
    const t = std.testing;
    var game = Game.init();
    var control: Control = .{};
    var buf: [64]u8 = undefined;
    const view: View = .{ .cam = .{ 0, 0 }, .size = .{ 320, 180 } };
    for ([_][]const u8{ "tap attack", "tap attack", "tap roll", "tap up down" }) |line| {
        try t.expectEqualStrings("ok", control.command(line, &game, view, &buf).?);
    }
    const Action = input_controls.Action;
    const want = [_][]const Action{
        &.{.attack},
        &.{},
        &.{.attack},
        &.{.roll},
        &.{ .up, .down },
        &.{},
    };
    for (want) |wanted| {
        const got = control.actions();
        try t.expectEqual(wanted.len, got.count());
        for (wanted) |action| try t.expect(got.contains(action));
    }
    try t.expectEqual(@as(u8, 0), control.taps_len);
}

test "a full tap queue refuses the tap, every queued tap still runs" {
    const t = std.testing;
    var game = Game.init();
    var control: Control = .{};
    var buf: [64]u8 = undefined;
    const view: View = .{ .cam = .{ 0, 0 }, .size = .{ 320, 180 } };
    for (0..max_taps) |_| {
        try t.expectEqualStrings("ok", control.command("tap roll", &game, view, &buf).?);
    }
    try t.expect(refused(control.command("tap roll", &game, view, &buf)));
    var pressed: u32 = 0;
    for (0..2 * max_taps) |_| {
        if (control.actions().contains(.roll)) pressed += 1;
    }
    try t.expectEqual(@as(u32, max_taps), pressed);
}

test "every tap queue state is walked: presses never lost, never two in a row on one action" {
    const Action = input_controls.Action;
    const action_count = @typeInfo(Action).@"enum".field_names.len;
    // all sequences of 4 single-action taps (a set is no new class: `shares` reads any one
    // action); each run presses every entry in order, none twice in a row without a release
    {
        const depth = 4;
        var total: usize = 1;
        for (0..depth) |_| total *= action_count;
        for (0..total) |code| {
            var control: Control = .{};
            var rest = code;
            var sequence: [depth]Action = undefined;
            for (&sequence) |*slot| {
                slot.* = @fromBackingInt(@intCast(rest % action_count));
                rest /= action_count;
                var one: input_controls.Actions = .empty;
                one.insert(slot.*);
                control.taps[control.taps_len] = one;
                control.taps_len += 1;
            }
            var next: usize = 0;
            var prev: input_controls.Actions = .empty;
            for (0..2 * depth) |_| {
                const got = control.actions();
                if (got.count() > 1) return error.TwoPressesInOneTick;
                if (got.count() == 1) {
                    if (shares(got, prev)) return error.PressWithoutRelease;
                    if (!got.contains(sequence[next])) return error.OrderLost;
                    next += 1;
                }
                prev = got;
            }
            if (next != depth) return error.PressLost;
        }
    }
}

test "a windowless paused step runs its ticks at once, no wall clock needed" {
    const t = std.testing;
    var control: Control = .{ .paused = true, .steps_left = 1000 };
    var pending: f64 = 0;
    try t.expectEqual(@as(u32, 1000), control.due_ticks(&pending, 0, true));
    control.steps_left = 0;
    try t.expectEqual(@as(u32, 0), control.due_ticks(&pending, 0, true));
}

test "a window keeps real time: ticks follow the elapsed seconds, capped" {
    const t = std.testing;
    var control: Control = .{ .paused = true, .steps_left = 1000 };
    var pending: f64 = 0;
    try t.expectEqual(@as(u32, 0), control.due_ticks(&pending, 0, false));
    try t.expectEqual(@as(u32, max_catchup_ticks), control.due_ticks(&pending, 10, false));
    control.paused = false;
    try t.expectEqual(@as(u32, 0), control.due_ticks(&pending, 0, true));
}

pub const Args = std.mem.TokenIterator(u8, .scalar);
const Handler = *const fn (*Control, []const u8, *Args, *Game, View, []u8) ?[]const u8;

/// a ctl command: its name, its usage line, whether it changes the sim (a recording keeps those)
pub const Command = struct {
    name: []const u8,
    usage: []const u8,
    sim: bool = false,
    // it moves the player to another place or hour (a runner's loudness stretch ends)
    scene: bool = false,
    run: Handler,
};

/// every command, the one place they are listed (help, the recorder, the lookup)
pub const commands = [_]Command{
    .{
        .name = "state",
        .usage = "state one line of game state, the nearest awake mob's fields last",
        .run = control_input.cmd_state,
    },
    .{
        .name = "hold",
        .usage = "hold <action..> keep actions pressed (up down left right run roll interact " ++
            "attack heavy parry spell swap morph item bag)",
        .run = control_input.cmd_hold,
    },
    .{
        .name = "tap",
        .usage = "tap <action..> press for one tick, queued: taps run in order, a release tick " ++
            "between two taps that share an action",
        .run = control_input.cmd_hold,
    },
    .{
        .name = "release",
        .usage = "release [action..] let go of the given actions, or all",
        .run = control_input.cmd_hold,
    },
    .{
        .name = "pad",
        .usage = "pad [off|<button|axis=v>..] plug in a fake pad holding these buttons (cross " ++
            "circle square triangle l1 r1 share options ps l3 r3 dpad_up dpad_right " ++
            "dpad_down dpad_left), the rest up, axes at v (lx ly rx ry -1..1, l2 r2 0..1) " ++
            "or rest; `pad off` pulls it out (a real one counts again)",
        .run = control_input.cmd_pad,
    },
    .{
        .name = "step",
        .usage = "step <n> advance n ticks (real time in a window, at once without), then reply " ++
            "with state",
        .run = control_input.cmd_step,
    },
    .{
        .name = "pause",
        .usage = "pause | resume stop or continue free running ticks",
        .run = control_input.cmd_pause,
    },
    .{
        .name = "resume",
        .usage = "pause | resume stop or continue free running ticks",
        .run = control_input.cmd_resume,
    },
    .{
        .name = "tp",
        .scene = true,
        .usage = "tp <tx> <ty> move the player to a tile",
        .sim = true,
        .run = control_world.cmd_tp,
    },
    .{
        .name = "clock",
        .scene = true,
        .usage = "clock <hour> set the time of day, 0 to 24",
        .sim = true,
        .run = control_world.cmd_clock,
    },
    .{
        .name = "weather",
        .scene = true,
        .usage = "weather <clear|rain|storm|fog|windy> [strength 0..1] | weather auto force the " ++
            "weather (full strength by default) or give it back to the day's own",
        .sim = true,
        .run = control_world.cmd_weather,
    },
    .{
        .name = "give",
        .usage = "give <item> [n] put an item into the inventory (lantern apple), left items in " ++
            "hand",
        .sim = true,
        .run = control_player.cmd_give,
    },
    .{
        .name = "scariness",
        .usage = "scariness <1..3> own the werewolf's scariness upgrades up to that level (the " ++
            "look)",
        .sim = true,
        .run = control_player.cmd_scariness,
    },
    .{
        .name = "node",
        .usage = "node <name> [off] own a skill tree node (red_eyes ..: nodes.Id tags), off " ++
            "drops it",
        .run = control_player.cmd_node,
    },
    .{
        .name = "cards",
        .usage = "cards <all|none|name..> own every card, none (worn ones come off), or add the " ++
            "named ones (slow_soul short_fuse ..: the Card tags)",
        .sim = true,
        .run = control_player.cmd_cards,
    },
    .{
        .name = "wear",
        .usage = "wear <card> [slot] own and wear that card in slot 0..2 (0 by default), " ++
            "anywhere",
        .run = control_player.cmd_wear,
    },
    .{
        .name = "hit",
        .usage = "hit <hp> [dx dy] a mob's hit on the player from dx, dy px off its " ++
            "feet (8 0 by default), as a lunge lands it: worn cards may take it",
        .run = control_player.cmd_hit,
    },
    .{
        .name = "weapon",
        .usage = "weapon <class> the hand holds that class now (combat.Weapon tags); one the " ++
            "bag holds is owned and takes the slot of the one in hand",
        .sim = true,
        .run = control_player.cmd_weapon,
    },
    .{
        .name = "level",
        .usage = "level <class> <1-3> a class's blade level: owns its twig's nodes up to it, " ++
            "none past",
        .sim = true,
        .run = control_player.cmd_level,
    },
    .{
        .name = "status",
        .usage = "status",
        .sim = true,
        .run = control_player.cmd_status,
    },
    .{
        .name = "form",
        .usage = "form <human|wolf|cyborg|vampire> the player is that form at once (the morph " ++
            "key changes by the rules, with the gauge and the change; this is for play and " ++
            "tests)",
        .sim = true,
        .run = control_player.cmd_form,
    },
    .{
        .name = "fresh",
        .usage = "fresh a new game as a player starts it: no dev items, no rings or scrolls",
        .sim = true,
        .run = control_player.cmd_fresh,
    },
    .{
        .name = "dev",
        .usage = "dev a new game as zig build run starts it (Game.init: the dev start); a " ++
            "recording opens with it so the replay starts where the play did",
        .sim = true,
        .run = control_player.cmd_dev,
    },
    .{
        .name = "mob",
        .usage = "mob <i> <state> <ticks> [attack] put mob i into a state for that many ticks, " ++
            "in its attack k (mobs.KindRow.attack), down: no hp left; it goes on by its " ++
            "own rules (review pages, frame tests)",
        .sim = true,
        .run = control_mobs.cmd_mob,
    },
    .{
        .name = "cloud",
        .usage = "cloud <kind> <tx> <ty> [amount] more of a cloud kind (Clouds.Kind: smoke dust " ++
            "mist chaff scent musk) on a tile, 15 by default (review captures, tests)",
        .run = control_world.cmd_cloud,
    },
    .{
        .name = "kind",
        .usage = "kind <i> <kind> [hp] mob i becomes that kind where it stands (review captures " ++
            "of a kind no world places yet), with its row's hp or the given",
        .sim = true,
        .run = control_mobs.cmd_kind,
    },
    .{
        .name = "stress",
        .usage = "stress <sprites> <lights> extra render load spread over the view (perf tests)",
        .run = control_world.cmd_stress,
    },
    .{
        .name = "fx",
        .usage = "fx <shadows|normals|sun|clouds|wind|impact> <on|off> switch an effect, for " ++
            "comparing frames",
        .run = control_world.cmd_fx,
    },
    .{
        .name = "debug",
        .usage = "debug [on|off|all|actors|world] the debug view (F3, debug.zig): on (the last " ++
            "layer, `debug` alone too), off, or on with that layer",
        .run = control_frames.cmd_debug,
    },
    .{
        .name = "perf",
        .usage = "perf [frames|off] cost per system: frames runs that many unpaced frames (a " ++
            "tick, scene and render each) then replies one line avg/max ms per part; none: " ++
            "the line now",
        .run = control_frames.cmd_perf,
    },
    .{
        .name = "probe",
        .usage = "probe stats of the next rendered frame (live game only): palette %, " ++
            "brightness overall, center, sides, % changed, center change since the last " ++
            "probe, gpu ms",
        .run = control_frames.cmd_probe,
    },
    .{
        .name = "shot",
        .usage = "shot <path> probe, and write the frame as a png image (works with the window " ++
            "hidden: the game copies it, not the window manager)",
        .run = control_frames.cmd_shot,
    },
    .{
        .name = "golden",
        .usage = "golden <name> probe, and hold the frame against tests/golden/img/<name>.png " ++
            "and its render input against tests/golden/frames/<name>.bin (headless runs on " ++
            "lavapipe only, `rpg --bless` rewrites both)",
        .run = control_frames.cmd_golden,
    },
    .{
        .name = "expect",
        .usage = "expect <k=v|k<n|k>n..> check fields of the state line or the last probe, ok " ++
            "or fail",
        .run = control_frames.cmd_expect,
    },
    .{
        .name = "quit",
        .usage = "quit close the game",
        .run = control_frames.cmd_quit,
    },
    .{
        .name = "help",
        .usage = "help",
        .run = control_frames.cmd_help,
    },
};

pub const help = blk: {
    var list: []const u8 = "cmds:";
    for (commands) |entry| list = list ++ " " ++ entry.name;
    break :blk list ++ "; actions: up down left right run roll interact attack heavy parry " ++
        "spell swap morph item bag";
};

/// a command that moves the player to another place or hour
pub fn changes_scene(name: []const u8) bool {
    for (commands) |entry| if (eql(entry.name, name)) return entry.scene;
    return false;
}

/// a sim changing command (a recording writes it)
pub fn changes_sim(name: []const u8) bool {
    for (commands) |entry| if (eql(entry.name, name)) return entry.sim;
    return false;
}

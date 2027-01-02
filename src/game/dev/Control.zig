//! scripted play over the control socket: the command set, one reply line each
const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Control = @This();
const stress = @import("stress.zig");
const game_card = @import("../card.zig");
const Binder = @import("../card/Binder.zig");
const input_control = @import("../input/control.zig");
const Game = @import("../Game.zig");
const view_scene = @import("../view/scene.zig");
const lap = @import("../system/lap.zig");
const control_input = @import("Control/input.zig");
const world = @import("Control/world.zig");
const control_player = @import("Control/player.zig");
const control_mob = @import("Control/mob.zig");
const frame = @import("Control/frame.zig");
const engine_input = @import("engine:input.zig");
const layout = @import("engine:shader/layout.zig");
const player_look = @import("../player/look.zig");
const health = @import("../player/health.zig");
const Mobs = @import("../entity/Mobs.zig");
const Player = @import("../Player.zig");

pub const max_taps = 16;

fn shares(a: input_control.Actions, b: input_control.Actions) bool {
    return a.intersectWith(b).count() > 0;
}

pub const View = struct { cam: [2]f32, size: [2]f32 };

// a scenario file line as a command: trimmed, null for blank lines and `#` comments
pub fn script_command(raw: []const u8) ?[]const u8 {
    const line = std.mem.trim(u8, raw, " \t\r");
    if (line.len == 0 or line[0] == '#') return null;
    return line;
}

paused: bool = false,
steps_left: u32 = 0,
held: input_control.Actions = .empty,
taps: [max_taps]input_control.Actions = undefined,
taps_len: u8 = 0,
// what the last tick pressed by tap: the next tap sharing an action waits a release tick
tapped: input_control.Actions = .empty,
// a fake pad standing in for a real one (tests: the headless game has none)
pad: ?engine_input.Pad = null,
quit: bool = false,
// the probe the next rendered frame answers (`probe`, `shot`, `golden`), null when none waits
probe: ?Probe = null,
// `perf <frames>`: frames left to run unpaced with scene and render, one tick each
perf_left: u32 = 0,
perf_on: bool = false,
// `perf open` to `perf close`: a window whose stepped frames are measured, one tick each
perf_open: bool = false,
stress_load: stress.Load = .{},
fx: view_scene.Fx = .{},
debug: @import("debug.zig").Toggle = .{},
probe_buf: [max_state]u8 = undefined,
perf_buf: [lap.max_line]u8 = undefined,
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
    .perf_open = "a perf run under way",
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
pub fn actions(self: *Control) input_control.Actions {
    var tap: input_control.Actions = .empty;
    if (self.taps_len > 0 and !shares(self.taps[0], self.tapped)) {
        tap = self.taps[0];
        const rest = self.taps[1..self.taps_len];
        std.mem.copyForwards(input_control.Actions, self.taps[0..rest.len], rest);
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
        if (eql(entry.name, name)) return entry.run(.{
            .control = self,
            .name = name,
            .args = &args,
            .game = game,
            .view = view,
            .buf = buf,
        });
    }
    return fmt(buf, "err unknown command {s}; {s}", .{ name, help });
}

pub const max_state = 512;

// space separated key=value fields, the keys `expect` can check
pub fn state(game: *const Game, control: *const Control, view: View, buf: []u8) []const u8 {
    const player = &game.player;
    const sprite = player_look.sprite(player);
    const feet = [2]f32{
        sprite.x + layout.tile_px / 2,
        sprite.y + layout.tile_px * 1.5,
    };
    return fmt(buf, "tick={d} hour={d:.2} x={d} y={d} tile={d},{d} dir={t} mode={t} " ++
        "move={t} weapon={t} mana={d:.1} form={t} form_time={d:.0} " ++
        "frame={d} cam={d:.1},{d:.1} view={d:.1},{d:.1} paused={d} held={d} talk={d} " ++
        "hand={s} bag={d} hp={d} stamina={d:.1}", .{
        game.tick,
        game.hour(),
        fixed.px(player.pos)[0],
        fixed.px(player.pos)[1],
        @floor(feet[0] / layout.tile_px),
        @floor(feet[1] / layout.tile_px),
        player.dir,
        player.mode,
        player.move,
        player.weapon,
        points(game.vitals.mana),
        player.form,
        points(game.vitals.form_time),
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
        points(game.vitals.stamina),
    });
}

// stamina and mana points, form time ticks, as the state line prints them
fn points(parts: u32) f32 {
    return @as(f32, @floatFromInt(parts)) / health.part;
}

// the state line plus the load (awake mobs, shots, particles), the window on top, the tick's
// sounds and the ambience beds playing, and the nearest awake mob's fields (the runner's traces
// keep `state` alone)
pub fn state_line(game: *const Game, control: *const Control, view: View, buf: []u8) []const u8 {
    const head = state(game, control, view, buf);
    if (head.ptr != buf.ptr) return head;
    const mobs = &game.mobs;
    var beds: usize = 0;
    for (game.beds.values) |bed| beds += @intFromBool(bed.gain > 0);
    const load_format = " mobs_awake={d} shots={d} particles={d} window={s} sounds={d} beds={d}";
    const load = std.fmt.bufPrint(buf[head.len..], load_format, .{
        awake_mobs(mobs),
        game.shots.n,
        game.parts.n,
        if (game.windows.top) |window| @tagName(window) else "-",
        game.sounds.len,
        beds,
    }) catch return too_long;
    const line = buf[0 .. head.len + load.len];
    const mob = nearest_awake_mob(mobs, &game.player) orelse return line;
    const mob_format = " mob={t}:{d} rstate={t} rtimer={d} rhp={d} rpoise={d}" ++
        " rx={d} ry={d} rcracks={d} rphase={d}";
    const feet = fixed.px(mobs.feet(mob));
    const fields = std.fmt.bufPrint(buf[line.len..], mob_format, .{
        mobs.kind[mob],
        mob,
        mobs.state[mob],
        mobs.timer[mob],
        mobs.hp[mob],
        mobs.poise[mob],
        feet[0],
        feet[1],
        mobs.shield[mob].cracks,
        if (mobs.row(mob).own) mobs.own.of(mob).phase else 0,
    }) catch return too_long;
    return buf[0 .. line.len + fields.len];
}

fn awake_mobs(mobs: *const Mobs) usize {
    var awake: usize = 0;
    for (0..mobs.n) |i| awake += @intFromBool(!mobs.asleep(i));
    return awake;
}

fn nearest_awake_mob(mobs: *const Mobs, player: *const Player) ?usize {
    const feet = player.feet_middle();
    var best: ?usize = null;
    var best_distance: i64 = std.math.maxInt(i64);
    for (0..mobs.n) |i| {
        if (mobs.asleep(i)) continue;
        const distance = fixed.squared(mobs.middle(i) - feet);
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

const too_long = "err reply too long";

pub fn fmt(buf: []u8, comptime format: []const u8, args: anytype) []const u8 {
    return std.fmt.bufPrint(buf, format, args) catch too_long;
}

pub fn eql(a: []const u8, b: []const u8) bool {
    return std.mem.eql(u8, a, b);
}

pub fn own_cards(binder: *Binder, args: *Args) []const u8 {
    const first = args.peek() orelse return "err cards all, none or card names";
    if (eql(first, "all")) {
        binder.owned = Binder.full();
        return "ok";
    }
    if (eql(first, "none")) {
        binder.* = .{};
        return "ok";
    }
    var named: Binder.Set = .empty;
    while (args.next()) |name| {
        named.insert(std.meta.stringToEnum(game_card.Id, name) orelse return "err no such card");
    }
    binder.owned.setUnion(named);
    return "ok";
}

pub fn wear_card(binder: *Binder, args: *Args) []const u8 {
    const name = args.next() orelse return "err wear <card> [slot]";
    const id = std.meta.stringToEnum(game_card.Id, name) orelse return "err no such card";
    const slot = std.fmt.parseInt(u8, args.next() orelse "0", 10) catch return "err slot 0..2";
    binder.owned.insert(id);
    return switch (binder.wear(id, slot, true)) {
        .worn, .already => "ok",
        .gold_taken => "err a gold card is worn",
        .not_owned, .not_here, .no_slot => "err slot 0..2",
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
    try t.expectEqual(@as(?game_card.Id, .ring_true), game.cards.worn[2]);
    try t.expectEqualStrings("ok", control.command("wear slow_soul", &game, view, &buf).?);
    try t.expectEqual(@as(?game_card.Id, .slow_soul), game.cards.worn[0]);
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
    try t.expectEqual(game_card.count, game.cards.owned.count());
    try t.expectEqual(@as(?game_card.Id, .short_fuse), game.cards.worn[0]);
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
    try t.expect(std.mem.startsWith(u8, perf_line, "perf frames="));
    defer lap.set_on(false);
    try t.expect(refused(control.command("perf lots", &game, view, &buf)));
    try t.expect(refused(control.command("perf 0", &game, view, &buf)));
    try t.expect(control.command("perf 3", &game, view, &buf) == null);
    try t.expect(control.busy());
    try t.expect(control.perf_left == 3);
    try t.expect(control.perf_on);
    control.perf_left = 0;
    try t.expectEqualStrings("ok", control.command("perf off", &game, view, &buf).?);
    try t.expect(!control.perf_on);
    try t.expect(refused(control.command("perf close", &game, view, &buf)));
    try t.expectEqualStrings("ok", control.command("perf open", &game, view, &buf).?);
    try t.expect(control.perf_open and control.perf_on and !control.busy());
    for ([_][]const u8{ "perf open", "perf 3", "perf off" }) |inside| {
        try t.expect(refused(control.command(inside, &game, view, &buf)));
    }
    const window_line = control.command("perf close", &game, view, &buf).?;
    try t.expect(std.mem.startsWith(u8, window_line, "perf frames=0 "));
    try t.expect(!control.perf_open);
    try t.expectEqualStrings("ok", control.command("perf off", &game, view, &buf).?);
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
    const line = state_line(&game, &control, view, &buf);
    try t.expect(std.mem.indexOf(u8, line, " mobs_awake=") != null);
    try t.expect(std.mem.indexOf(u8, line, " mob=") != null);
}

test "around names every awake mob and loose thing, cut to what the line holds" {
    const t = std.testing;
    var game = Game.init();
    game.mobs.n = 0;
    var control: Control = .{};
    var buf: [96]u8 = undefined;
    const view: View = .{ .cam = .{ 0, 0 }, .size = .{ 320, 180 } };
    try t.expectEqualStrings("", control.command("around", &game, view, &buf).?);
    game.loose.add(.{ .kind = .coal, .at = game.player.feet_middle(), .by = 0 });
    const one = control.command("around", &game, view, &buf).?;
    try t.expect(std.mem.startsWith(u8, one, "loose:coal:0:0:0:0"));
    for (0..9) |_| game.loose.add(.{ .kind = .coal, .at = .{ 0, 0 }, .by = 0 });
    try t.expect(control.command("around", &game, view, &buf).?.len <= buf.len);
}

test "spawn puts a fresh mob on a tile in the next slot or slot i, never past the last" {
    const t = std.testing;
    var game = Game.init();
    var control: Control = .{};
    var buf: [64]u8 = undefined;
    const view: View = .{ .cam = .{ 0, 0 }, .size = .{ 320, 180 } };
    const world_mobs = game.mobs.n;
    try t.expectEqualStrings("ok", control.command("spawn tripod 3 4", &game, view, &buf).?);
    try t.expectEqual(world_mobs + 1, game.mobs.n);
    const added = world_mobs;
    try t.expect(game.mobs.kind[added] == .tripod and game.mobs.tripods.has(added));
    try t.expectEqual(fixed.from_px(.{ 48, 64 }), game.mobs.pos[added]);
    try t.expectEqual(game.mobs.row(added).hp, game.mobs.hp[added]);
    game.mobs.hp[0] = 1;
    _ = control.command("status 0 poison 2", &game, view, &buf);
    try t.expectEqualStrings("ok", control.command("spawn banger 5 6 0", &game, view, &buf).?);
    try t.expectEqual(@as(u3, 0), game.statuses.stacks(.mob(0), .poison));
    _ = control.command("status 0 breathless 2", &game, view, &buf);
    try t.expect(game.statuses.breath.gone(.mob(0)));
    try t.expect(game.mobs.kind[0] == .banger and game.mobs.blasters.has(0));
    try t.expectEqual(game.mobs.row(0).hp, game.mobs.hp[0]);
    try t.expectEqual(world_mobs + 1, game.mobs.n);
    for (game.mobs.n..game.mobs.kind.len) |_| {
        try t.expectEqualStrings("ok", control.command("spawn crab 7 8", &game, view, &buf).?);
    }
    const bad_spawns = [_][]const u8{
        "spawn crab 7 8", "spawn crab 7 8 99", "spawn wyrm 1 1", "spawn crab x 1",
    };
    for (bad_spawns) |bad| {
        try t.expect(refused(control.command(bad, &game, view, &buf)));
    }
    for (0..30) |_| game.step(.empty);
}

test "shoot sends a mob's shot at the player, it hurts him" {
    const t = std.testing;
    var game = Game.init();
    game.mobs.n = 0;
    var control: Control = .{};
    var buf: [64]u8 = undefined;
    const view: View = .{ .cam = .{ 0, 0 }, .size = .{ 320, 180 } };
    const whole = game.vitals.health;
    for ([_][]const u8{ "shoot bullet 0 0", "shoot egg 9 0", "shoot bullet 9" }) |bad| {
        try t.expect(refused(control.command(bad, &game, view, &buf)));
    }
    try t.expectEqualStrings("ok", control.command("shoot bullet 30 0", &game, view, &buf).?);
    for (0..12) |_| game.step(.empty);
    try t.expect(game.vitals.health < whole and game.shots.n == 0);
}

test "ambience off silences the land's beds; the state line names beds, sounds and the window" {
    const t = std.testing;
    var game = Game.init();
    var control: Control = .{};
    var buf: [max_state]u8 = undefined;
    const view: View = .{ .cam = .{ 0, 0 }, .size = .{ 320, 180 } };
    for (0..3) |_| game.step(.empty);
    try t.expectEqualStrings("ok", control.command("expect beds>0 window=-", &game, view, &buf).?);
    try t.expectEqualStrings("ok", control.command("ambience off", &game, view, &buf).?);
    for (0..3) |_| game.step(.empty);
    const silent = control.command("expect beds=0 sounds=0", &game, view, &buf).?;
    try t.expectEqualStrings("ok", silent);
    game.windows.top = .skilltree;
    try t.expectEqualStrings("ok", control.command("expect window=skilltree", &game, view, &buf).?);
    try t.expect(refused(control.command("ambience loud", &game, view, &buf)));
    try t.expectEqualStrings("ok", control.command("ambience on", &game, view, &buf).?);
    game.windows.top = null;
    for (0..3) |_| game.step(.empty);
    try t.expectEqualStrings("ok", control.command("expect beds>0", &game, view, &buf).?);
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
    const Action = input_control.Action;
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
    const Action = input_control.Action;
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
                var one: input_control.Actions = .empty;
                one.insert(slot.*);
                control.taps[control.taps_len] = one;
                control.taps_len += 1;
            }
            var next: usize = 0;
            var prev: input_control.Actions = .empty;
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

const Args = std.mem.TokenIterator(u8, .scalar);
pub const Call = struct {
    control: *Control,
    name: []const u8,
    args: *Args,
    game: *Game,
    view: View,
    buf: []u8,
};
const Handler = *const fn (Call) ?[]const u8;

const Command = struct {
    name: []const u8,
    usage: []const u8,
    // it changes the sim (a recording keeps it)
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
        .run = world.cmd_tp,
    },
    .{
        .name = "tide",
        .scene = true,
        .usage = "tide <turn> [moon]  set the tide, 0 high water, 0.5 low; the moon, 0.5 full",
        .sim = true,
        .run = world.cmd_tide,
    },
    .{
        .name = "clock",
        .scene = true,
        .usage = "clock <hour> set the time of day, 0 to 24",
        .sim = true,
        .run = world.cmd_clock,
    },
    .{
        .name = "weather",
        .scene = true,
        .usage = "weather <clear|rain|storm|fog|windy> [strength 0..1] | weather auto force the " ++
            "weather (full strength by default) or give it back to the day's own",
        .sim = true,
        .run = world.cmd_weather,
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
        .usage = "scariness <1..3> own the werewolf's body levels up to that one; no " ++
            "weapon of a morph acts above his body",
        .sim = true,
        .run = control_player.cmd_body(.scariness),
    },
    .{
        .name = "chassis",
        .usage = "chassis <1..3> the cyborg's body level",
        .sim = true,
        .run = control_player.cmd_body(.chassis),
    },
    .{
        .name = "coat",
        .usage = "coat <1..3> own the vampire's body levels up to that one",
        .sim = true,
        .run = control_player.cmd_body(.coat),
    },
    .{
        .name = "thorn",
        .usage = "thorn <1..3> the zombie's body level",
        .sim = true,
        .run = control_player.cmd_body(.thorn),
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
            "bag holds is owned and takes the slot of the one in hand; a vampire set (talons, " ++
            "bats, vein, shadow, bloodslash) is his",
        .sim = true,
        .run = control_player.cmd_weapon,
    },
    .{
        .name = "level",
        .usage = "level <class> <1-3> a class's blade level: owns its twig's nodes up to it, " ++
            "none past (a morph's weapon: its own level, his body comes along); level player " ++
            "<1-5> his own, by the body branch's nodes",
        .sim = true,
        .run = control_player.cmd_level,
    },
    .{
        .name = "tree",
        .usage = "tree <bare|full> no skill tree node bought and every enhancer to spend, or " ++
            "all bought (the dev start)",
        .sim = true,
        .run = control_player.cmd_tree,
    },
    .{
        .name = "blood",
        .usage = "blood <0-5> the vampire holds that many blood stacks",
        .sim = true,
        .run = control_player.cmd_blood,
    },
    .{
        .name = "beads",
        .usage = "beads [kind].. the Colony's line: the sting, then a bead each (BeadLine.Kind " ++
            "tags), no more than its level holds",
        .sim = true,
        .run = control_player.cmd_beads,
    },
    .{
        .name = "shapes",
        .usage = "shapes [shape].. what the Shard has learnt (fight/form/alien/shard/shapes.zig " ++
            "Shape tags), the last one in his hand",
        .sim = true,
        .run = control_player.cmd_shapes,
    },
    .{
        .name = "status",
        .usage = "status <i|player> <kind> [count] put count stacks (1 by default) of a " ++
            "status on mob i or the player, its rule's ticks and max; breathless: count " ++
            "seconds (review captures, tests)",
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
        .run = control_mob.cmd_mob,
    },
    .{
        .name = "cloud",
        .usage = "cloud <kind> <tx> <ty> [amount] more of a cloud kind (Clouds.Kind: smoke dust " ++
            "mist chaff scent musk) on a tile, 15 by default (review captures, tests)",
        .run = world.cmd_cloud,
    },
    .{
        .name = "around",
        .usage = "around replies mob:<i>:<kind>:<state>:<timer>:<phase>:<count>:<cracks>:<dx>:" ++
            "<dy> of each awake mob, loose:<kind>:<age>:<look>:<dx>:<dy> of each loose thing " ++
            "(bots that play a pack)",
        .sim = true,
        .run = control_mob.cmd_around,
    },
    .{
        .name = "crack",
        .usage = "crack <i> cracks mob i's shield once, as its own way to be beaten would",
        .sim = true,
        .run = control_mob.cmd_crack,
    },
    .{
        .name = "kind",
        .usage = "kind <i> <kind> [hp] mob i becomes that kind where it stands (review captures " ++
            "of a kind no world places yet), with its row's hp or the given",
        .sim = true,
        .run = control_mob.cmd_kind,
    },
    .{
        .name = "spawn",
        .usage = "spawn <kind> <tx> <ty> [i] a fresh mob of that kind at home on a tile, in " ++
            "slot i (the mob there goes) or the next free one (perf scenes up to every slot)",
        .sim = true,
        .run = control_mob.cmd_spawn,
    },
    .{
        .name = "shoot",
        .usage = "shoot <kind> <dx> <dy> a mob's shot (Shots.Kind) at the player from dx dy px " ++
            "off his feet (what meets shots: guards, wheels)",
        .sim = true,
        .run = control_mob.cmd_shoot,
    },
    .{
        .name = "ambience",
        .usage = "ambience <on|off> the land's own sounds (beds, birds, calls): off is silence " ++
            "but for what the player and the mobs make (a perf scene's tail)",
        .sim = true,
        .run = world.cmd_ambience,
    },
    .{
        .name = "stress",
        .usage = "stress <sprites> <lights> extra render load spread over the view (perf tests)",
        .run = world.cmd_stress,
    },
    .{
        .name = "fx",
        .usage = "fx <shadows|normals|sun|clouds|wind|impact> <on|off> switch an effect, for " ++
            "comparing frames",
        .run = world.cmd_fx,
    },
    .{
        .name = "debug",
        .usage = "debug [on|off|all|actors|world] the debug view (F3, debug.zig): on (the last " ++
            "layer, `debug` alone too), off, or on with that layer",
        .run = frame.cmd_debug,
    },
    .{
        .name = "perf",
        .usage = "perf [frames|open|close|off] cost per system: frames runs that many unpaced " ++
            "frames (a tick, scene and render each) then replies one line min/p50/mean/p99/max " ++
            "ms per part and the run's counters; open measures each frame a step ticks (one " ++
            "tick a frame) until close replies the line, so taps and commands land inside; " ++
            "none: the run's line again",
        .run = frame.cmd_perf,
    },
    .{
        .name = "probe",
        .usage = "probe stats of the next rendered frame (live game only): palette %, " ++
            "brightness overall, center, sides, % changed, center change since the last " ++
            "probe, gpu ms",
        .run = frame.cmd_probe,
    },
    .{
        .name = "shot",
        .usage = "shot <path> probe, and write the frame as a png image (works with the window " ++
            "hidden: the game copies it, not the window manager)",
        .run = frame.cmd_shot,
    },
    .{
        .name = "golden",
        .usage = "golden <name> probe, and hold the frame against test/golden/img/<name>.png " ++
            "and its render input against test/golden/frame/<name>.bin (headless runs on " ++
            "lavapipe only, `rpg --bless` rewrites both)",
        .run = frame.cmd_golden,
    },
    .{
        .name = "expect",
        .usage = "expect <k=v|k<n|k>n..> check fields of the state line or the last probe, ok " ++
            "or fail",
        .run = frame.cmd_expect,
    },
    .{
        .name = "quit",
        .usage = "quit close the game",
        .run = frame.cmd_quit,
    },
    .{
        .name = "help",
        .usage = "help",
        .run = frame.cmd_help,
    },
};

pub const help = blk: {
    var list: []const u8 = "cmds:";
    for (commands) |entry| list = list ++ " " ++ entry.name;
    break :blk list ++ "; actions: up down left right run roll interact attack heavy parry " ++
        "spell swap morph item bag";
};

pub fn changes_scene(name: []const u8) bool {
    for (commands) |entry| if (eql(entry.name, name)) return entry.scene;
    return false;
}

/// a recording writes it
pub fn changes_sim(name: []const u8) bool {
    for (commands) |entry| if (eql(entry.name, name)) return entry.sim;
    return false;
}

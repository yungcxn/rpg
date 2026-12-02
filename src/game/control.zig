// scripted play over the control socket. one reply line per command, `step` replies when done.
//   state                 one line of game state
//   hold <action..>       keep actions pressed (up down left right run roll interact attack
//                         heavy parry spell swap morph item bag)
//   release [action..]    let go of the given actions, or all
//   tap <action..>        press for the next tick only
//   step <n>              advance n ticks in real time, then reply with state
//   pause | resume        stop or continue free running ticks
//   tp <tx> <ty>          move the player to a tile
//   clock <hour>          set the time of day, 0 to 24
//   weather <clear|rain|storm|fog|windy> [strength 0..1] | weather auto
//                         force the weather (full strength by default) or give it back to
//                         the day's own
//   give <item> [n]       put an item into the inventory (lantern apple), key items in hand
//   stress <sprites> <lights>  extra render load spread over the view (perf tests)
//   fx <shadows|normals|sun|clouds|wind|impact> <on|off>  switch an effect, for comparing
//                         frames
//   colors <32|16|8>      the color mode (key p): the full palette, the user's 16, 8
//   probe                 stats of the next rendered frame (live game only): palette %,
//                         brightness overall, center, sides, % changed, center change
//                         since the last probe, gpu ms
//   shot <path>           probe, and write the frame as a ppm image (works with the window
//                         hidden: the game copies it, not the window manager)
//   golden <name>         probe, and hold the frame against tests/golden/img/<name>.png
//                         and its render input against tests/golden/frames/<name>.bin
//                         (headless runs on lavapipe only, `rpg --bless` rewrites both)
//   replay                every capture in tests/golden/frames rendered alone against its
//                         golden image (headless only; main.zig runs it, not `command`)
//   expect <k=v|k<n|k>n..> check fields of the state line or the last probe, ok or fail
//   quit                  close the game
const std = @import("std");
const input = @import("input.zig");
const Game = @import("Game.zig");
const art = @import("art.zig");
const scene = @import("scene.zig");
const items = @import("items.zig");
const weather = @import("weather.zig");

pub const help = "cmds: state hold release tap step pause resume tp clock weather stress fx " ++
    "colors probe " ++
    "give shot golden replay expect quit; " ++
    "actions: up down left right run roll interact attack heavy parry spell swap morph " ++
    "item bag";

pub const View = struct { cam: [2]f32, view: [2]f32 };

// a scenario file line as a command: trimmed, null for blank lines and `#` comments
pub fn script_command(raw: []const u8) ?[]const u8 {
    const line = std.mem.trim(u8, raw, " \t\r");
    if (line.len == 0 or line[0] == '#') return null;
    return line;
}

// light and scene effects, all on in normal play
pub const Fx = struct {
    shadows: bool = true,
    normals: bool = true,
    sun: bool = true,
    clouds: bool = true,
    wind: bool = true,
    // impact frames on big hits (off for photosensitive players and frame tests)
    impact: bool = true,
};

pub const Control = struct {
    paused: bool = false,
    steps_left: u32 = 0,
    held: input.Actions = .empty,
    tap: input.Actions = .empty,
    quit: bool = false,
    probe_pending: bool = false,
    // `shot`: write the probed frame here once it arrives
    shot_path: [256]u8 = undefined,
    shot_len: usize = 0,
    // `golden`: hold the probed frame against this golden image once it arrives
    golden_name: [64]u8 = undefined,
    golden_len: usize = 0,
    stress: scene.Stress = .{},
    fx: Fx = .{},
    probe_buf: [max_state]u8 = undefined,
    probe_len: usize = 0,
    last_center: ?f32 = null,

    pub fn may_tick(self: *const Control) bool {
        return !self.paused or self.steps_left > 0;
    }

    // a step or probe command is running, its reply is pending
    pub fn busy(self: *const Control) bool {
        return self.steps_left > 0 or self.probe_pending;
    }

    // keeps the probe result for `expect` and returns it as the reply
    pub fn probed(self: *Control, stats: anytype, gpu_ms: f32) []const u8 {
        self.probe_pending = false;
        const center: f32 = stats.center;
        const dcenter = if (self.last_center) |last| center - last else 0;
        self.last_center = center;
        const line = fmt(&self.probe_buf, "probe palette={d:.2} luma={d:.3} center={d:.3} " ++
            "edge={d:.3} diff={d:.2} flicker={d:.3} dcenter={d:.3} gpu_ms={d:.3}", .{
            stats.palette,
            stats.luma,
            center,
            stats.edge,
            stats.diff,
            stats.flicker,
            dcenter,
            gpu_ms,
        });
        self.probe_len = line.len;
        return line;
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
        if (eql(cmd, "clock")) {
            const h = std.fmt.parseFloat(f32, it.next() orelse "") catch return "err bad hour";
            game.set_hour(h);
            return "ok";
        }
        if (eql(cmd, "weather")) {
            const name = it.next() orelse "";
            if (eql(name, "auto")) {
                game.weather_forced = null;
                return "ok";
            }
            const kind = std.meta.stringToEnum(weather.Kind, name) orelse
                return "err weather clear rain storm fog windy auto";
            const s = std.fmt.parseFloat(f32, it.next() orelse "1") catch
                return "err bad strength";
            game.weather_forced = .{ .kind = kind, .strength = std.math.clamp(s, 0, 1) };
            return "ok";
        }
        if (eql(cmd, "colors")) {
            game.colors = std.meta.stringToEnum(art.Colors, it.next() orelse "") orelse
                return "err colors 32 16 8";
            return "ok";
        }
        if (eql(cmd, "give")) {
            const name = it.next() orelse "";
            const item = std.meta.stringToEnum(items.Item, name) orelse return "err no such item";
            const n = std.fmt.parseInt(u8, it.next() orelse "1", 10) catch return "err bad count";
            if (!game.inventory.add(item, n)) return "err the bag is full";
            return "ok";
        }
        if (eql(cmd, "stress")) {
            const sprites = std.fmt.parseInt(u32, it.next() orelse "", 10) catch
                return "err bad sprite count";
            const lights = std.fmt.parseInt(u32, it.next() orelse "0", 10) catch
                return "err bad light count";
            self.stress = .{ .sprites = sprites, .lights = lights };
            return "ok";
        }
        if (eql(cmd, "fx")) {
            const what = it.next() orelse "";
            const state_word = it.next() orelse "";
            const on = eql(state_word, "on");
            if (!on and !eql(state_word, "off")) return "err fx needs on or off";
            inline for (comptime std.meta.fieldNames(Fx)) |name| if (eql(what, name)) {
                @field(self.fx, name) = on;
                return "ok";
            };
            return "err fx shadows normals sun clouds wind impact";
        }
        if (eql(cmd, "probe")) {
            self.probe_pending = true;
            return null;
        }
        if (eql(cmd, "shot")) {
            const path = it.next() orelse return "err shot needs a path";
            if (path.len > self.shot_path.len) return "err path too long";
            @memcpy(self.shot_path[0..path.len], path);
            self.shot_len = path.len;
            self.probe_pending = true;
            return null;
        }
        if (eql(cmd, "golden")) {
            const name = it.next() orelse return "err golden needs a name";
            if (name.len > self.golden_name.len) return "err name too long";
            for (name) |ch| if (!std.ascii.isAlphanumeric(ch) and ch != '_')
                return "err golden names are letters, digits and _";
            @memcpy(self.golden_name[0..name.len], name);
            self.golden_len = name.len;
            self.probe_pending = true;
            return null;
        }
        if (eql(cmd, "expect")) {
            var state_buf: [max_state]u8 = undefined;
            const probe_line = self.probe_buf[0..self.probe_len];
            return expect(&it, state(game, self, v, &state_buf), probe_line, buf);
        }
        if (eql(cmd, "quit")) {
            self.quit = true;
            return "bye";
        }
        if (eql(cmd, "help")) return help;
        return fmt(buf, "err unknown command {s}; {s}", .{ cmd, help });
    }
};

const max_state = 256;

// space separated key=value fields, the keys `expect` can check
pub fn state(game: *const Game, c: *const Control, v: View, buf: []u8) []const u8 {
    const p = &game.player;
    const s = p.sprite();
    const feet = [2]f32{ s.x + art.tile_px / 2, s.y + art.tile_px * 1.5 };
    return fmt(buf, "tick={d} hour={d:.2} x={d:.1} y={d:.1} tile={d},{d} dir={t} mode={t} " ++
        "move={t} weapon={t} mana={d:.1} wolf={d} wolf_time={d:.0} " ++
        "frame={d} cam={d:.1},{d:.1} view={d:.1},{d:.1} paused={d} held={d} talk={d} " ++
        "hand={s} bag={d} hp={d} stamina={d:.1}", .{
        game.tick,
        game.hour(),
        p.pos[0],
        p.pos[1],
        @floor(feet[0] / art.tile_px),
        @floor(feet[1] / art.tile_px),
        p.dir,
        p.mode,
        p.move,
        p.weapon,
        game.mana,
        @intFromBool(p.wolf),
        game.wolf_time,
        p.frame(),
        v.cam[0],
        v.cam[1],
        v.view[0],
        v.view[1],
        @intFromBool(c.paused),
        c.held.bits.mask,
        if (game.talk) |t| @as(i32, t.page) else -1,
        if (game.inventory.held) |h| @tagName(h) else "-",
        game.inventory.len,
        game.health,
        game.stamina,
    });
}

// each wanted field is `key=text` (exact), `key<number` or `key>number`
fn expect(
    wants: *std.mem.TokenIterator(u8, .scalar),
    st: []const u8,
    probe_line: []const u8,
    buf: []u8,
) []const u8 {
    while (wants.next()) |want| {
        const op_at = std.mem.indexOfAny(u8, want, "=<>") orelse
            return fmt(buf, "err bad expectation {s}", .{want});
        const key = want[0..op_at];
        const wanted = want[op_at + 1 ..];
        const got = field(st, key) orelse field(probe_line, key) orelse
            return fmt(buf, "err unknown field {s}", .{key});
        const ok = switch (want[op_at]) {
            '=' => eql(got, wanted),
            else => cmp: {
                const g = std.fmt.parseFloat(f64, got) catch break :cmp false;
                const w = std.fmt.parseFloat(f64, wanted) catch
                    return fmt(buf, "err not a number {s}", .{wanted});
                break :cmp if (want[op_at] == '<') g < w else g > w;
            },
        };
        if (!ok) return fmt(buf, "fail {s} got {s}={s}", .{ want, key, got });
    }
    return "ok";
}

fn field(st: []const u8, key: []const u8) ?[]const u8 {
    var it = std.mem.tokenizeScalar(u8, st, ' ');
    while (it.next()) |kv| {
        if (kv.len > key.len and kv[key.len] == '=' and std.mem.startsWith(u8, kv, key))
            return kv[key.len + 1 ..];
    }
    return null;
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
    try t.expectEqualStrings("ok", c.command("expect mode=run x>640 tick=3", &g, v, &buf).?);
    const miss = c.command("expect dir=left x<0", &g, v, &buf).?;
    try t.expectEqualStrings("fail dir=left got dir=right", miss);
    try t.expect(std.mem.startsWith(u8, c.command("expect magic=3", &g, v, &buf).?, "err"));
    try t.expect(c.command("probe", &g, v, &buf) == null);
    try t.expect(c.busy());
    const stats = .{
        .palette = 100.0,
        .luma = 0.5,
        .center = 0.6,
        .edge = 0.2,
        .diff = 1.0,
        .flicker = 0.0,
    };
    try t.expect(std.mem.startsWith(u8, c.probed(stats, 0.25), "probe palette=100.00"));
    try t.expect(!c.busy());
    const check = "expect palette=100.00 center>0.5 gpu_ms<1";
    try t.expectEqualStrings("ok", c.command(check, &g, v, &buf).?);
    try t.expectEqualStrings("bye", c.command("quit", &g, v, &buf).?);
    try t.expect(c.quit);
}

//! scripted play over the control socket: the command set, one reply line each

//   state                 one line of game state, the nearest awake mob's fields last
//   hold <action..>       keep actions pressed (up down left right run roll interact attack
//                         heavy parry spell swap morph item bag)
//   release [action..]    let go of the given actions, or all
//   tap <action..>        press for one tick, queued: taps run in order, a release tick between
//                         two taps that share an action
//   pad [off|<button|axis=v>..]  plug in a fake pad holding these buttons (cross circle
//                         square triangle l1 r1 share options ps l3 r3 dpad_up dpad_right
//                         dpad_down dpad_left), the rest up, axes at v (lx ly rx ry -1..1,
//                         l2 r2 0..1) or rest; `pad off` pulls it out (a real one counts again)
//   step <n>              advance n ticks (real time in a window, at once without), then reply
//                         with state
//   pause | resume        stop or continue free running ticks
//   tp <tx> <ty>          move the player to a tile
//   clock <hour>          set the time of day, 0 to 24
//   weather <clear|rain|storm|fog|windy> [strength 0..1] | weather auto
//                         force the weather (full strength by default) or give it back to
//                         the day's own
//   give <item> [n]       put an item into the inventory (lantern apple), left items in hand
//   scariness <1..3>      own the werewolf's scariness upgrades up to that level (the look)
//   node <name> [off]     own a skill tree node (red_eyes ..: tree.Node tags), off drops it
//   cards <all|none|name..>  own every card, none (worn ones come off), or add the named
//                         ones (slow_soul short_fuse ..: the Card tags)
//   wear <card> [slot]    own and wear that card in slot 0..2 (0 by default), anywhere
//   hit <half_hearts> [dx dy]  a mob's hit on the player from dx, dy px off its feet
//                         (8 0 by default), as a lunge lands it: worn cards may take it
//   level <class> <1-3>  a class's blade level: owns its twig's nodes up to it, none past
//   weapon <class>        the right hand holds that class now, one the bag cannot hold yet too
//                         (combat.Weapon tags: review captures of a class before its bag slot)
//   form <human|wolf|cyborg|vampire>  the player is that form at once (the morph key changes
//                         by the rules, with the gauge and the change; this is for play and
//                         tests)
//   fresh                 a new game as a player starts it: no dev items, no rings or scrolls
//   dev                   a new game as zig build run starts it (Game.init: the dev start);
//                         a recording opens with it so the replay starts where the play did
//   mob <i> <state> <ticks> [attack]  put mob i into a state for that many ticks, in
//                         its attack k (mobs.KindRow.attack), down: no hp left; it goes
//                         on by its own rules (review pages, frame tests)
//   kind <i> <kind> [hp]   mob i becomes that kind where it stands (review captures of a
//                         kind no world places yet), with its row's hp or the given
//   cloud <kind> <tx> <ty> [amount]  more of a cloud kind (Clouds.Kind: smoke dust mist chaff
//                         scent musk) on a tile, 15 by default (review captures, tests)
//   perf [frames|off]  cost per system: frames runs that many unpaced frames (a tick, scene and
//                      render each) then replies one line avg/max ms per part; none: the line now
//   stress <sprites> <lights>  extra render load spread over the view (perf tests)
//   fx <shadows|normals|sun|clouds|wind|impact> <on|off>  switch an effect, for comparing
//                         frames
//   debug [on|off|all|actors|world]  the debug view (F3, debug.zig): on (the last layer,
//                         `debug` alone too), off, or on with that layer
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
// FIXME: the command set is kept four times: this header, the help string, the 280 line
// if eql chain in command() and Recorder.sim_commands (a test keeps two of them in step). One
// comptime table of (name, usage, changes the sim, handler fn) gives the help, this text and
// the recorder's list, and command() becomes a lookup; the file (922 lines) then splits by
// command group
const std = @import("std");
const controls = @import("../input/controls.zig");
const Game = @import("../Game.zig");
const combat = @import("../fight/combat.zig");
const art = @import("../art/art.zig");
const scene = @import("../view/scene.zig");
const items = @import("../player/items.zig");
const weather = @import("../world/weather.zig");
const engine_input = @import("engine").input;
const debug = @import("debug.zig");
const laps = @import("../Game/laps.zig");
const Player = @import("../player/Player.zig");
const Tree = @import("../player/tree.zig");
const Clouds = @import("../world/Clouds.zig");

pub const help = "cmds: state hold release tap pad step pause resume tp clock weather stress fx " ++
    "debug probe perf " ++
    "give scariness node cards wear hit status level weapon form cloud fresh dev mob kind " ++
    "shot " ++
    "golden replay " ++
    "expect " ++
    "quit; " ++
    "actions: up down left right run roll interact attack heavy parry spell swap morph " ++
    "item bag";

pub const max_taps = 16;

fn shares(a: controls.Actions, b: controls.Actions) bool {
    return a.intersectWith(b).count() > 0;
}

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

pub const tick_seconds = 1.0 / @as(f64, Game.ticks_per_second);
pub const max_catchup_ticks = 5;

pub const Control = struct {
    paused: bool = false,
    steps_left: u32 = 0,
    held: controls.Actions = .empty,
    taps: [max_taps]controls.Actions = undefined,
    taps_len: u8 = 0,
    // what the last tick pressed by tap: the next tap sharing an action waits a release tick
    tapped: controls.Actions = .empty,
    // `pad`: a fake pad standing in for a real one (tests: the headless game has none)
    pad: ?engine_input.Pad = null,
    quit: bool = false,
    probe_pending: bool = false,
    // `perf <frames>`: frames left to run unpaced with scene and render, one tick each
    perf_left: u32 = 0,
    perf_on: bool = false,
    // `shot`: write the probed frame here once it arrives
    // FIXME: two hand kept (buffer, len) pairs (shot_path, golden_name) that main.zig reads and
    // clears by hand: one pending probe request, ?union { shot: path, golden: name }
    shot_path: [256]u8 = undefined,
    shot_len: usize = 0,
    // `golden`: hold the probed frame against this golden image once it arrives
    golden_name: [64]u8 = undefined,
    golden_len: usize = 0,
    stress: scene.Stress = .{},
    fx: Fx = .{},
    debug: debug.Toggle = .{},
    probe_buf: [max_state]u8 = undefined,
    perf_buf: [laps.max_line]u8 = undefined,
    probe_len: usize = 0,
    last_center: ?f32 = null,

    pub fn may_tick(self: *const Control) bool {
        return !self.paused or self.steps_left > 0;
    }

    // ticks to run now. A paused windowless run (headless, offscreen) runs a step's ticks at once:
    // nothing watches the wall clock there. Otherwise real time (`pending`, capped) decides.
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
        return self.steps_left > 0 or self.probe_pending or self.perf_left > 0;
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
    pub fn actions(self: *Control) controls.Actions {
        var tap: controls.Actions = .empty;
        if (self.taps_len > 0 and !shares(self.taps[0], self.tapped)) {
            tap = self.taps[0];
            const rest = self.taps[1..self.taps_len];
            std.mem.copyForwards(controls.Actions, self.taps[0..rest.len], rest);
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
    pub fn command(self: *Control, line: []const u8, game: *Game, v: View, buf: []u8) ?[]const u8 {
        var it = std.mem.tokenizeScalar(u8, line, ' ');
        const cmd = it.next() orelse return "err empty";
        if (eql(cmd, "state")) return state_line(game, self, v, buf);
        if (eql(cmd, "hold") or eql(cmd, "tap") or eql(cmd, "release")) {
            const is_tap = eql(cmd, "tap");
            const set: ?*controls.Actions = if (eql(cmd, "hold")) &self.held else null;
            var tap: controls.Actions = .empty;
            var any = false;
            while (it.next()) |name| {
                any = true;
                const a = controls.parse(name) orelse
                    return fmt(buf, "err unknown action {s}", .{name});
                if (is_tap) tap.insert(a) else if (set) |s| s.insert(a) else self.held.remove(a);
            }
            if (is_tap and any) {
                if (self.taps_len == max_taps) return "err tap queue full";
                self.taps[self.taps_len] = tap;
                self.taps_len += 1;
            }
            if (set == null and !any) self.held = .empty;
            return "ok";
        }
        if (eql(cmd, "pad")) {
            var p: engine_input.Pad = .{};
            while (it.next()) |word| {
                if (eql(word, "off")) {
                    self.pad = null;
                    return "ok";
                }
                if (std.mem.indexOfScalar(u8, word, '=')) |at| {
                    const axis = std.meta.stringToEnum(engine_input.PadAxis, word[0..at]) orelse
                        return fmt(buf, "err unknown axis {s}", .{word[0..at]});
                    const val = std.fmt.parseFloat(f32, word[at + 1 ..]) catch
                        return "err bad axis value";
                    if (std.math.isNan(val)) return "err bad axis value";
                    const lo: f32 = if (axis == .l2 or axis == .r2) 0 else -1;
                    p.axes.set(axis, std.math.clamp(val, lo, 1));
                } else {
                    const b = std.meta.stringToEnum(engine_input.PadButton, word) orelse
                        return fmt(buf, "err unknown pad button {s}", .{word});
                    p.buttons.insert(b);
                }
            }
            self.pad = p;
            return "ok";
        }
        if (eql(cmd, "step")) {
            const n = std.fmt.parseInt(u32, it.next() orelse "1", 10) catch return "err bad count";
            if (n == 0) return state_line(game, self, v, buf);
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
        if (eql(cmd, "give")) {
            const name = it.next() orelse "";
            const item = std.meta.stringToEnum(items.Item, name) orelse return "err no such item";
            const n = std.fmt.parseInt(u8, it.next() orelse "1", 10) catch return "err bad count";
            if (!game.inventory.add(item, n)) return "err the bag is full";
            if (game.inventory.held() != item) game.inventory.put_left(item);
            return "ok";
        }
        if (eql(cmd, "scariness")) {
            const n = std.fmt.parseInt(u8, it.next() orelse "", 10) catch return "err bad level";
            if (n < 1 or n > 3) return "err level 1 to 3";
            game.tree.owned.setPresent(.scariness_2, n >= 2);
            game.tree.owned.setPresent(.scariness_3, n >= 3);
            return "ok";
        }
        if (eql(cmd, "node")) {
            const node = std.meta.stringToEnum(Tree.Node, it.next() orelse "") orelse
                return "err no such node";
            const off = std.mem.eql(u8, it.next() orelse "", "off");
            game.tree.owned.setPresent(node, !off);
            return "ok";
        }
        if (eql(cmd, "cards")) return own_cards(&game.cards, &it);
        if (eql(cmd, "wear")) return wear_card(&game.cards, &it);
        if (eql(cmd, "hit")) {
            const n = std.fmt.parseInt(u8, it.next() orelse "", 10) catch return "err bad hit";
            const dx = std.fmt.parseFloat(f32, it.next() orelse "8") catch return "err bad dx";
            const dy = std.fmt.parseFloat(f32, it.next() orelse "0") catch return "err bad dy";
            const f = game.player.feet_middle();
            game.mob_hit(n, .{ f[0] + dx, f[1] + dy });
            return "ok";
        }
        if (eql(cmd, "weapon")) {
            const w = std.meta.stringToEnum(combat.Weapon, it.next() orelse "") orelse
                return "err no such class";
            game.player.weapon = w;
            return "ok";
        }
        if (eql(cmd, "level")) {
            const class = std.meta.stringToEnum(combat.Weapon, it.next() orelse "") orelse
                return "err no such class";
            if (Tree.twigs.get(class) == null) return "err no levels";
            const n = std.fmt.parseInt(u2, it.next() orelse "", 10) catch return "err bad level";
            if (n == 0) return "err levels 1 to 3";
            game.tree.set_blade_level(class, n);
            return "ok";
        }
        if (eql(cmd, "status")) {
            const i = std.fmt.parseInt(usize, it.next() orelse "", 10) catch return "err bad mob";
            if (i >= game.mobs.n) return "err no such mob";
            const kind = std.meta.stringToEnum(Game.Status.Kind, it.next() orelse "") orelse
                return "err no such status";
            const n = std.fmt.parseInt(u8, it.next() orelse "1", 10) catch return "err bad count";
            const c = Game.Status.Carrier.mob(i);
            const max = Game.Status.max_for(game.mobs.kind[i], kind);
            for (0..n) |_| game.statuses.add(c, kind, Game.Status.rules.get(kind).ticks, max);
            return "ok";
        }
        if (eql(cmd, "form")) {
            const form = std.meta.stringToEnum(Player.FormId, it.next() orelse "") orelse
                return "err no such form";
            game.player.form = form;
            return "ok";
        }
        if (eql(cmd, "fresh")) {
            game.* = Game.init_plain(game.world);
            return "ok";
        }
        if (eql(cmd, "dev")) {
            game.* = Game.init(game.world);
            return "ok";
        }
        if (eql(cmd, "mob")) {
            const r = &game.mobs;
            const i = std.fmt.parseInt(usize, it.next() orelse "", 10) catch return "err bad mob";
            if (i >= r.n) return "err no such mob";
            const s = std.meta.stringToEnum(@TypeOf(r.state[0]), it.next() orelse "") orelse
                return "err bad state";
            const ticks = std.fmt.parseInt(u16, it.next() orelse "", 10) catch
                return "err bad ticks";
            const k = std.fmt.parseInt(u8, it.next() orelse "0", 10) catch
                return "err bad attack";
            const row = r.row(i);
            if (k >= row.attacks.len + @intFromBool(row.guard != null)) return "err no such attack";
            r.state[i] = s;
            r.timer[i] = ticks;
            r.pick[i] = k;
            r.aim[i] = .{ 0, 0 };
            r.hp[i] = if (s == .down) 0 else @max(r.hp[i], 1);
            return "ok";
        }
        if (eql(cmd, "cloud")) {
            const kind = std.meta.stringToEnum(Clouds.Kind, it.next() orelse "") orelse
                return "err bad cloud kind";
            const tx = std.fmt.parseInt(i32, it.next() orelse "", 10) catch return "err bad tx";
            const ty = std.fmt.parseInt(i32, it.next() orelse "", 10) catch return "err bad ty";
            const amount = std.fmt.parseInt(u4, it.next() orelse "15", 10) catch
                return "err bad amount";
            const mid = [2]f32{ @floatFromInt(tx * 16 + 8), @floatFromInt(ty * 16 + 8) };
            game.clouds.add(&game.world.cover, kind, mid, amount);
            return "ok";
        }
        if (eql(cmd, "kind")) {
            const r = &game.mobs;
            const i = std.fmt.parseInt(usize, it.next() orelse "", 10) catch return "err bad mob";
            if (i >= r.n) return "err no such mob";
            const k = std.meta.stringToEnum(@TypeOf(r.kind[0]), it.next() orelse "") orelse
                return "err bad kind";
            r.kind[i] = k;
            r.join_tables(i);
            r.hp[i] = if (it.next()) |hp| std.fmt.parseInt(u8, hp, 10) catch
                return "err bad hp" else r.row(i).hp;
            r.poise[i] = r.row(i).poise;
            r.state[i] = .patrol;
            r.timer[i] = 0;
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
        if (eql(cmd, "debug")) {
            const word = it.next() orelse "on";
            if (eql(word, "on") or eql(word, "off")) {
                self.debug.on = eql(word, "on");
                return "ok";
            }
            const layer = std.meta.stringToEnum(debug.Layer, word) orelse
                return "err debug on off all actors world";
            self.debug = .{ .on = true, .layer = layer };
            return "ok";
        }
        if (eql(cmd, "perf")) {
            const word = it.next() orelse return laps.line(&self.perf_buf);
            if (eql(word, "off")) {
                self.perf_on = false;
                return "ok";
            }
            self.perf_left = std.fmt.parseInt(u32, word, 10) catch return "err perf frames|off";
            if (self.perf_left == 0) return "err perf frames|off";
            self.perf_on = true;
            laps.laps.reset();
            return null;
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
            return expect(&it, state_line(game, self, v, &state_buf), probe_line, buf);
        }
        if (eql(cmd, "quit")) {
            self.quit = true;
            return "bye";
        }
        if (eql(cmd, "help")) return help;
        return fmt(buf, "err unknown command {s}; {s}", .{ cmd, help });
    }
};

const max_state = 384;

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
        @intFromBool(p.form == .wolf),
        game.wolf_time,
        p.frame(),
        v.cam[0],
        v.cam[1],
        v.view[0],
        v.view[1],
        @intFromBool(c.paused),
        c.held.bits.mask,
        if (game.talk) |t| @as(i32, t.page) else -1,
        if (game.inventory.held()) |h| @tagName(h) else "-",
        game.inventory.len,
        game.health,
        game.stamina,
    });
}

// the state line plus the nearest awake mob's fields (the runner's traces keep `state` alone)
pub fn state_line(game: *const Game, c: *const Control, v: View, buf: []u8) []const u8 {
    const line = state(game, c, v, buf);
    if (line.ptr != buf.ptr) return line;
    const i = nearest_awake_mob(game) orelse return line;
    const r = &game.mobs;
    const mob_format = " mob={t}:{d} rstate={t} rtimer={d} rhp={d} rpoise={d}";
    const fields = std.fmt.bufPrint(buf[line.len..], mob_format, .{
        r.kind[i], i, r.state[i], r.timer[i], r.hp[i], r.poise[i],
    }) catch return line;
    return buf[0 .. line.len + fields.len];
}

fn nearest_awake_mob(game: *const Game) ?usize {
    const me = game.player.feet_middle();
    var best: ?usize = null;
    var best_d: f32 = std.math.inf(f32);
    for (0..game.mobs.n) |i| {
        if (game.mobs.asleep(i)) continue;
        const m = game.mobs.middle(i);
        const d = (m[0] - me[0]) * (m[0] - me[0]) + (m[1] - me[1]) * (m[1] - me[1]);
        if (d < best_d) {
            best = i;
            best_d = d;
        }
    }
    return best;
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

fn fmt(buf: []u8, comptime format: []const u8, args: anytype) []const u8 {
    return std.fmt.bufPrint(buf, format, args) catch "err reply too long";
}

fn eql(a: []const u8, b: []const u8) bool {
    return std.mem.eql(u8, a, b);
}

fn own_cards(cards: *Game.Cards, it: *std.mem.TokenIterator(u8, .scalar)) []const u8 {
    const first = it.peek() orelse return "err cards all, none or card names";
    if (eql(first, "all")) {
        cards.owned = Game.Cards.full();
        return "ok";
    }
    if (eql(first, "none")) {
        cards.* = .{};
        return "ok";
    }
    var named: Game.Cards.Set = .empty;
    while (it.next()) |name| {
        named.insert(std.meta.stringToEnum(Game.Cards.Card, name) orelse return "err no such card");
    }
    cards.owned.setUnion(named);
    return "ok";
}

fn wear_card(cards: *Game.Cards, it: *std.mem.TokenIterator(u8, .scalar)) []const u8 {
    const name = it.next() orelse return "err wear <card> [slot]";
    const card = std.meta.stringToEnum(Game.Cards.Card, name) orelse return "err no such card";
    const slot = std.fmt.parseInt(u8, it.next() orelse "0", 10) catch return "err slot 0..2";
    cards.owned.insert(card);
    return switch (cards.wear(card, slot, true)) {
        .worn, .already => "ok",
        .gold_taken => "err a gold card is worn",
        else => "err slot 0..2",
    };
}

test "wear puts a card on a slot anywhere, hit lands a mob's hit; bad words change nothing" {
    const t = std.testing;
    const overworld = @import("../world/overworld.zig");
    var g = Game.init(&overworld.baked);
    var c: Control = .{};
    var buf: [512]u8 = undefined;
    const v: View = .{ .cam = .{ 0, 0 }, .view = .{ 320, 180 } };
    try t.expectEqualStrings("ok", c.command("wear ring_true 2", &g, v, &buf).?);
    try t.expectEqual(@as(?Game.Cards.Card, .ring_true), g.cards.worn[2]);
    try t.expectEqualStrings("ok", c.command("wear slow_soul", &g, v, &buf).?);
    try t.expectEqual(@as(?Game.Cards.Card, .slow_soul), g.cards.worn[0]);
    try t.expect(std.mem.startsWith(u8, c.command("wear joker", &g, v, &buf).?, "err"));
    try t.expect(std.mem.startsWith(u8, c.command("wear haki 3", &g, v, &buf).?, "err"));
    try t.expectEqual(@as(u8, 2), g.cards.worn_count());
    const hp = g.health;
    try t.expectEqualStrings("ok", c.command("hit 2 -10 0", &g, v, &buf).?);
    try t.expectEqual(hp - 2, g.health);
    try t.expect(g.player.knock[0] > 0);
    try t.expect(std.mem.startsWith(u8, c.command("hit x", &g, v, &buf).?, "err"));
}

test "help names every command the header lists" {
    var lines = std.mem.splitScalar(u8, @embedFile("control.zig"), '\n');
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
    const overworld = @import("../world/overworld.zig");
    var g = Game.init(&overworld.baked);
    var c: Control = .{};
    var buf: [512]u8 = undefined;
    const v: View = .{ .cam = .{ 0, 0 }, .view = .{ 320, 180 } };
    try t.expectEqualStrings("ok", c.command("cards none", &g, v, &buf).?);
    try t.expectEqual(@as(usize, 0), g.cards.owned.count());
    try t.expectEqualStrings("ok", c.command("cards short_fuse tinder", &g, v, &buf).?);
    try t.expect(g.cards.owned.contains(.short_fuse) and g.cards.owned.contains(.tinder));
    try t.expectEqual(@as(usize, 2), g.cards.owned.count());
    try t.expect(std.mem.startsWith(u8, c.command("cards haki joker", &g, v, &buf).?, "err"));
    try t.expect(std.mem.startsWith(u8, c.command("cards", &g, v, &buf).?, "err"));
    try t.expectEqual(@as(usize, 2), g.cards.owned.count());
    _ = g.cards.wear(.short_fuse, 0, true);
    g.cards.fire(.short_fuse);
    try t.expectEqualStrings("ok", c.command("cards all", &g, v, &buf).?);
    try t.expectEqual(Game.Cards.count, g.cards.owned.count());
    try t.expectEqual(@as(?Game.Cards.Card, .short_fuse), g.cards.worn[0]);
    try t.expectEqualStrings("ok", c.command("cards none", &g, v, &buf).?);
    try t.expectEqual(@as(u8, 0), g.cards.worn_count());
    try t.expectEqual(@as(usize, 0), g.cards.down.count());
}

test "node owns a tree node, off drops it, a bad name is an error" {
    const t = std.testing;
    const overworld = @import("../world/overworld.zig");
    var g = Game.init(&overworld.baked);
    var c: Control = .{};
    var buf: [512]u8 = undefined;
    const v: View = .{ .cam = .{ 0, 0 }, .view = .{ 320, 180 } };
    try t.expectEqualStrings("ok", c.command("node red_eyes", &g, v, &buf).?);
    try t.expectEqual(@as(u3, 1), g.tree.level(.eyes));
    try t.expectEqualStrings("ok", c.command("node red_eyes off", &g, v, &buf).?);
    try t.expectEqual(@as(u3, 0), g.tree.level(.eyes));
    try t.expect(std.mem.startsWith(u8, c.command("node blue_eyes", &g, v, &buf).?, "err"));
}

test "kind turns a mob into a blaster or a tripod with its side table row; it acts unharmed" {
    const t = std.testing;
    const overworld = @import("../world/overworld.zig");
    var g = Game.init(&overworld.baked);
    var c: Control = .{};
    var buf: [512]u8 = undefined;
    const v: View = .{ .cam = .{ 0, 0 }, .view = .{ 320, 180 } };
    try t.expectEqualStrings("ok", c.command("kind 0 banger", &g, v, &buf).?);
    try t.expect(g.mobs.blasters.has(0));
    try t.expectEqualStrings("ok", c.command("kind 1 tripod 200", &g, v, &buf).?);
    try t.expect(g.mobs.tripods.has(1) and g.mobs.hp[1] == 200);
    try t.expectEqualStrings("ok", c.command("kind 0 banger", &g, v, &buf).?);
    _ = c.command("mob 0 windup 4", &g, v, &buf);
    for (0..200) |_| g.step(.empty);
}

test "commands drive the sim" {
    const t = std.testing;
    const overworld = @import("../world/overworld.zig");
    var g = Game.init(&overworld.baked);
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
    try t.expect(std.mem.startsWith(u8, c.command("perf", &g, v, &buf).?, "perf player="));
    try t.expect(std.mem.startsWith(u8, c.command("perf lots", &g, v, &buf).?, "err"));
    try t.expect(std.mem.startsWith(u8, c.command("perf 0", &g, v, &buf).?, "err"));
    try t.expect(c.command("perf 3", &g, v, &buf) == null);
    try t.expect(c.busy() and c.perf_left == 3 and c.perf_on);
    c.perf_left = 0;
    try t.expectEqualStrings("ok", c.command("perf off", &g, v, &buf).?);
    try t.expect(!c.perf_on);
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
    try t.expectEqualStrings("ok", c.command("debug world", &g, v, &buf).?);
    try t.expect(c.debug.on and c.debug.layer == .world);
    try t.expectEqualStrings("ok", c.command("debug off", &g, v, &buf).?);
    try t.expect(!c.debug.on and c.debug.layer == .world);
    try t.expect(std.mem.startsWith(u8, c.command("debug boxes", &g, v, &buf).?, "err"));
    try t.expectEqualStrings("bye", c.command("quit", &g, v, &buf).?);
    try t.expect(c.quit);
}

test "pad plugs in a fake pad holding the named buttons and axes, off pulls it out" {
    const t = std.testing;
    var g = Game.init(&@import("../world/overworld.zig").baked);
    var c: Control = .{};
    var buf: [256]u8 = undefined;
    const v: View = .{ .cam = .{ 0, 0 }, .view = .{ 320, 180 } };
    try t.expectEqualStrings("ok", c.command("pad circle lx=-2 r2=0.5", &g, v, &buf).?);
    const p = c.pad.?;
    try t.expect(p.buttons.contains(.circle) and p.buttons.count() == 1);
    try t.expectEqual(@as(f32, -1), p.axes.get(.lx));
    try t.expectEqual(@as(f32, 0.5), p.axes.get(.r2));
    try t.expectEqualStrings("ok", c.command("pad", &g, v, &buf).?);
    try t.expect(c.pad.?.buttons.count() == 0);
    for ([_][]const u8{ "pad jump", "pad lx=nan", "pad tilt=1", "pad lx=" }) |bad| {
        try t.expect(std.mem.startsWith(u8, c.command(bad, &g, v, &buf).?, "err"));
    }
    try t.expectEqualStrings("ok", c.command("pad off", &g, v, &buf).?);
    try t.expect(c.pad == null);
}

test "mob puts a mob into a state, its attack checked against its row" {
    const t = std.testing;
    const overworld = @import("../world/overworld.zig");
    var g = Game.init(&overworld.baked);
    var c: Control = .{};
    var buf: [512]u8 = undefined;
    const v: View = .{ .cam = .{ 0, 0 }, .view = .{ 320, 180 } };
    try t.expectEqualStrings("ok", c.command("mob 0 windup 9", &g, v, &buf).?);
    try t.expect(g.mobs.state[0] == .windup and g.mobs.timer[0] == 9);
    try t.expect(std.mem.startsWith(u8, c.command("mob 0 windup 9 1", &g, v, &buf).?, "err"));
    try t.expect(std.mem.startsWith(u8, c.command("mob 0 nap 9", &g, v, &buf).?, "err"));
    try t.expectEqualStrings("ok", c.command("mob 0 down 0", &g, v, &buf).?);
    try t.expect(!g.mobs.alive(0) and g.mobs.hp[0] == 0);
}

test "the state line names the nearest awake mob's kind, state, timer, hp and poise" {
    const t = std.testing;
    var g = Game.init(&@import("../world/overworld.zig").baked);
    var c: Control = .{};
    var buf: [max_state]u8 = undefined;
    const v: View = .{ .cam = .{ 0, 0 }, .view = .{ 320, 180 } };
    g.player.pos = g.mobs.pos[0];
    g.step(c.actions());
    const i = nearest_awake_mob(&g).?;
    var cmd_buf: [32]u8 = undefined;
    const put = try std.fmt.bufPrint(&cmd_buf, "mob {d} open 30", .{i});
    try t.expectEqualStrings("ok", c.command(put, &g, v, &buf).?);
    try t.expectEqualStrings("ok", c.command("expect rstate=open rtimer=30", &g, v, &buf).?);
    try t.expect(std.mem.indexOf(u8, state_line(&g, &c, v, &buf), " mob=") != null);
}

test "taps run one per tick in order, a release tick between taps sharing an action" {
    const t = std.testing;
    var g = Game.init(&@import("../world/overworld.zig").baked);
    var c: Control = .{};
    var buf: [64]u8 = undefined;
    const v: View = .{ .cam = .{ 0, 0 }, .view = .{ 320, 180 } };
    for ([_][]const u8{ "tap attack", "tap attack", "tap roll", "tap up down" }) |cmd| {
        try t.expectEqualStrings("ok", c.command(cmd, &g, v, &buf).?);
    }
    const A = controls.Action;
    const want = [_][]const A{ &.{.attack}, &.{}, &.{.attack}, &.{.roll}, &.{ .up, .down }, &.{} };
    for (want) |w| {
        const got = c.actions();
        try t.expectEqual(w.len, got.count());
        for (w) |a| try t.expect(got.contains(a));
    }
    try t.expectEqual(@as(u8, 0), c.taps_len);
}

test "a full tap queue refuses the tap, every queued tap still runs" {
    const t = std.testing;
    var g = Game.init(&@import("../world/overworld.zig").baked);
    var c: Control = .{};
    var buf: [64]u8 = undefined;
    const v: View = .{ .cam = .{ 0, 0 }, .view = .{ 320, 180 } };
    for (0..max_taps) |_| try t.expectEqualStrings("ok", c.command("tap roll", &g, v, &buf).?);
    try t.expect(std.mem.startsWith(u8, c.command("tap roll", &g, v, &buf).?, "err"));
    var pressed: u32 = 0;
    for (0..2 * max_taps) |_| {
        if (c.actions().contains(.roll)) pressed += 1;
    }
    try t.expectEqual(@as(u32, max_taps), pressed);
}

test "every tap queue state is walked: presses never lost, never two in a row on one action" {
    const A = controls.Action;
    const n = @typeInfo(A).@"enum".field_names.len;
    // all sequences of 4 single-action taps (a set is no new class: `shares` reads any one
    // action); each run presses every entry in order, none twice in a row without a release
    {
        const depth = 4;
        var total: usize = 1;
        for (0..depth) |_| total *= n;
        for (0..total) |code| {
            var c: Control = .{};
            var x = code;
            var seq: [depth]A = undefined;
            for (&seq) |*s| {
                s.* = @fromBackingInt(@intCast(x % n));
                x /= n;
                var one: controls.Actions = .empty;
                one.insert(s.*);
                c.taps[c.taps_len] = one;
                c.taps_len += 1;
            }
            var next: usize = 0;
            var prev: controls.Actions = .empty;
            for (0..2 * depth) |_| {
                const got = c.actions();
                if (got.count() > 1) return error.TwoPressesInOneTick;
                if (got.count() == 1) {
                    if (shares(got, prev)) return error.PressWithoutRelease;
                    if (!got.contains(seq[next])) return error.OrderLost;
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
    var c: Control = .{ .paused = true, .steps_left = 1000 };
    var pending: f64 = 0;
    try t.expectEqual(@as(u32, 1000), c.due_ticks(&pending, 0, true));
    c.steps_left = 0;
    try t.expectEqual(@as(u32, 0), c.due_ticks(&pending, 0, true));
}

test "a window keeps real time: ticks follow the elapsed seconds, capped" {
    const t = std.testing;
    var c: Control = .{ .paused = true, .steps_left = 1000 };
    var pending: f64 = 0;
    try t.expectEqual(@as(u32, 0), c.due_ticks(&pending, 0, false));
    try t.expectEqual(@as(u32, max_catchup_ticks), c.due_ticks(&pending, 10, false));
    c.paused = false;
    try t.expectEqual(@as(u32, 0), c.due_ticks(&pending, 0, true));
}

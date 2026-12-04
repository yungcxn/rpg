// the gamepad as the actions the keyboard gives, sampled once a tick so the sim, recordings
// and goldens never see a pad: the souls layout (kb/design.txt pad), the stick through a
// radial dead zone with hysteresis, circle's tap (a roll on release) and hold (run), and
// which device was used last (the controls menu shows its glyphs)
const std = @import("std");
const R = @import("engine").Renderer;
const input = @import("input.zig");
const Action = input.Action;
const Actions = input.Actions;

pub const Pad = R.Pad;

// what the layout binds and the controls menu draws (art.pad has a glyph for each)
pub const Control = enum {
    cross,
    circle,
    square,
    triangle,
    l1,
    r1,
    l2,
    r2,
    share,
    options,
    stick,
    dpad_up,
    dpad_down,
    dpad_left,
    dpad_right,
};
pub const Controls = std.enums.EnumSet(Control);
// the pad button of the same name (the triggers and the stick are axes)
const button_of = blk: {
    @setEvalBranchQuota(10_000);
    var out: std.enums.EnumArray(Control, ?R.PadButton) = undefined;
    for (std.enums.values(Control)) |c| out.set(c, std.meta.stringToEnum(R.PadButton, @tagName(c)));
    break :blk out;
};

// where a press goes: the world, the bag, the controls menu (over either)
pub const Context = enum { world, bag, menu };

pub fn context(menu_open: bool, bag_open: bool) Context {
    return if (menu_open) .menu else if (bag_open) .bag else .world;
}

pub const Binds = std.enums.EnumArray(Action, []const Control);

// the touchpad is no glfw gamepad button, so the bag sits on share (create)
const world: Binds = .initDefault(@as([]const Control, &.{}), .{
    .up = &.{.stick},
    .down = &.{.stick},
    .left = &.{.stick},
    .right = &.{.stick},
    .run = &.{.circle},
    .roll = &.{.circle},
    .interact = &.{.cross},
    .item = &.{ .square, .dpad_down },
    .bag = &.{.share},
    .attack = &.{.r1},
    .heavy = &.{.r2},
    .parry = &.{.l1},
    .spell = &.{.l2},
    .swap = &.{.dpad_right},
    .morph = &.{.triangle},
    .menu = &.{.options},
});

// in a window the d-pad moves the cursor too and circle backs out of it
pub const binds = std.enums.EnumArray(Context, Binds).init(.{
    .world = world,
    .bag = in_window(back_of(.bag)),
    .menu = in_window(back_of(.menu)),
});

fn back_of(ctx: Context) Action {
    return switch (ctx) {
        .world => unreachable,
        .bag => .bag,
        .menu => .menu,
    };
}

fn in_window(back: Action) Binds {
    var window = world;
    for (std.enums.values(Action)) |action| {
        var kept: []const Control = &.{};
        for (window.get(action)) |control| {
            const keeps = switch (control) {
                .circle, .dpad_up, .dpad_down, .dpad_left, .dpad_right => false,
                else => true,
            };
            if (keeps) kept = kept ++ .{control};
        }
        window.set(action, kept);
    }
    const dirs = .{
        .{ Action.up, Control.dpad_up },
        .{ Action.down, Control.dpad_down },
        .{ Action.left, Control.dpad_left },
        .{ Action.right, Control.dpad_right },
    };
    inline for (dirs) |dir| window.set(dir[0], window.get(dir[0]) ++ .{dir[1]});
    window.set(back, &[_]Control{.circle} ++ window.get(back));
    return window;
}

// per pair of contexts the controls that give other actions in the second (circle has its
// own rule): one held across the change waits for its release
const changes = blk: {
    @setEvalBranchQuota(100_000);
    var out = std.enums.EnumArray(Context, std.enums.EnumArray(Context, Controls)).initUndefined();
    for (std.enums.values(Context)) |from| for (std.enums.values(Context)) |to| {
        var set: Controls = .empty;
        for (std.enums.values(Control)) |c| {
            if (c != .circle and !actions_of(from, c).eql(actions_of(to, c))) set.insert(c);
        }
        out.getPtr(from).set(to, set);
    };
    break :blk out;
};

fn actions_of(ctx: Context, control: Control) Actions {
    var out: Actions = .empty;
    for (std.enums.values(Action)) |action| {
        if (std.mem.indexOfScalar(Control, binds.get(ctx).get(action), control) != null) {
            out.insert(action);
        }
    }
    return out;
}

// the stick engages past `dead_on` of full tilt and lets go under `dead_off`, so a worn
// stick resting near the edge never drifts. 8 directions of 45 degrees: a direction is on
// while the tilt's share along it passes cos 67.5 = 0.383, from `dir_on`, until under
// `dir_off` (65 to 70 degrees: about 2.5 either side of the border)
const dead_on = 0.25;
const dead_off = 0.18;
const dir_on = 0.42;
const dir_off = 0.34;
// a trigger is down from `trigger_on` of its travel until it is back under `trigger_off`
const trigger_on = 0.4;
const trigger_off = 0.25;
// circle held this many ticks runs, let go sooner it rolls: 1/3 s (kb/design.txt pad)
pub const run_ticks = 20;
// the roll stays pressed this long after the release, like a key tap: it outlasts the
// longest hit stop (a felling riposte, 14 ticks), which drops presses that start in it
pub const roll_ticks = 16;

pub const Device = enum { keys, pad };

pub const Reader = struct {
    stick: Actions = .empty,
    l2: bool = false,
    r2: bool = false,
    circle: Circle(run_ticks, roll_ticks) = .{},
    // controls held into a plug in (a stuck or unmapped trigger reads as held) or across a
    // context change that gives them another action: nothing until let go
    spent: Controls = .empty,
    fresh: bool = true,
    ctx_was: Context = .world,
    held: Controls = .empty,
    // last tick's live controls and keyboard actions: the newest press picks the device
    was: Controls = .empty,
    keys_was: Actions = .empty,
    device: Device = .keys,

    // the pad's actions this tick (null: no pad; pulled out mid press it sets off nothing)
    pub fn sample(self: *Reader, src: ?Pad, ctx: Context, keys: Actions) Actions {
        const p = src orelse {
            self.* = .{ .keys_was = keys };
            return .empty;
        };
        self.read_stick(p.axes.get(.lx), p.axes.get(.ly));
        self.l2 = trigger(self.l2, p.axes.get(.l2));
        self.r2 = trigger(self.r2, p.axes.get(.r2));
        const down = self.controls(p);
        if (self.fresh) self.spent = down;
        if (ctx != self.ctx_was) {
            const moved = changes.get(self.ctx_was).get(ctx);
            self.spent = self.spent.unionWith(down.intersectWith(self.held).intersectWith(moved));
        }
        self.spent = self.spent.intersectWith(down);
        const live = down.differenceWith(self.spent);
        self.fresh = false;
        self.ctx_was = ctx;
        self.held = down;
        const pad_new = live.differenceWith(self.was).count() > 0;
        const keys_new = keys.differenceWith(self.keys_was).count() > 0;
        if (pad_new != keys_new) self.device = if (pad_new) .pad else .keys;
        self.was = live;
        self.keys_was = keys;
        var out: Actions = .empty;
        const b = binds.getPtrConst(ctx);
        for (std.enums.values(Action)) |a| for (b.get(a)) |c| switch (c) {
            .circle => {},
            .stick => if (live.contains(.stick) and self.stick.contains(a)) out.insert(a),
            else => if (live.contains(c)) out.insert(a),
        };
        switch (self.circle.step(live.contains(.circle), ctx)) {
            .none => {},
            .roll => out.insert(.roll),
            .run => out.insert(.run),
            .back => out.insert(back_of(ctx)),
        }
        return out;
    }

    fn read_stick(self: *Reader, x: f32, y: f32) void {
        const len = @sqrt(x * x + y * y);
        if (len < @as(f32, if (self.stick.count() > 0) dead_off else dead_on)) {
            self.stick = .empty;
            return;
        }
        const along = [_]struct { Action, f32 }{
            .{ .right, x },
            .{ .left, -x },
            .{ .down, y },
            .{ .up, -y },
        };
        for (along) |d| {
            const share: f32 = if (self.stick.contains(d[0])) dir_off else dir_on;
            self.stick.setPresent(d[0], d[1] >= len * share);
        }
    }

    fn controls(self: *const Reader, p: Pad) Controls {
        var s: Controls = .empty;
        inline for (comptime std.enums.values(Control)) |c| {
            if (comptime button_of.get(c)) |b| s.setPresent(c, p.buttons.contains(b));
        }
        s.setPresent(.l2, self.l2);
        s.setPresent(.r2, self.r2);
        s.setPresent(.stick, self.stick.count() > 0);
        return s;
    }
};

fn trigger(on: bool, travel: f32) bool {
    return travel >= @as(f32, if (on) trigger_off else trigger_on);
}

pub const Tap = enum { none, roll, run, back };

// circle: in the world a tap rolls when let go (the souls way: a hold can still become a
// run), the roll pressed `pulse` ticks or until the next press; held `hold` ticks it runs
// until let go; in a window a press backs out once. a press carried into another context
// waits for its release
pub fn Circle(comptime hold: u16, comptime pulse: u16) type {
    return struct {
        state: State = .{ .up = 0 },

        // up: ticks of roll left
        const State = union(enum) { up: u16, world: u16, window: Context, spent };

        pub fn step(self: *@This(), held: bool, ctx: Context) Tap {
            switch (self.state) {
                .up => |left| {
                    if (!held) {
                        if (left == 0) return .none;
                        self.state = .{ .up = left - 1 };
                        return .roll;
                    }
                    if (ctx != .world) {
                        self.state = .{ .window = ctx };
                        return .back;
                    }
                    self.state = .{ .world = 1 };
                    return if (hold <= 1) .run else .none;
                },
                .world => |t| {
                    if (!held) {
                        const roll = t < hold and ctx == .world;
                        self.state = .{ .up = if (roll) pulse - 1 else 0 };
                        return if (roll) .roll else .none;
                    }
                    if (ctx != .world) {
                        self.state = .spent;
                        return .none;
                    }
                    self.state = .{ .world = t +| 1 };
                    return if (t +| 1 >= hold) .run else .none;
                },
                .window => |w| {
                    if (!held) {
                        self.state = .{ .up = 0 };
                        return .none;
                    }
                    if (w != ctx) {
                        self.state = .spent;
                        return .none;
                    }
                    return .back;
                },
                .spent => {
                    if (!held) self.state = .{ .up = 0 };
                    return .none;
                },
            }
        }
    };
}

const testing = std.testing;

fn pad_of(buttons: []const R.PadButton) Pad {
    var p: Pad = .{};
    for (buttons) |b| p.buttons.insert(b);
    return p;
}

fn tilt(x: f32, y: f32) Pad {
    var p: Pad = .{};
    p.axes.set(.lx, x);
    p.axes.set(.ly, y);
    return p;
}

// a reader whose pad was plugged in at rest a tick ago
fn plugged(ctx: Context) Reader {
    var r: Reader = .{};
    _ = r.sample(.{}, ctx, .empty);
    return r;
}

test "the layout: each control's action in the world, the d-pad and circle in windows" {
    const cases = [_]struct { R.PadButton, Context, ?Action }{
        .{ .r1, .world, .attack },       .{ .l1, .world, .parry },
        .{ .cross, .world, .interact },  .{ .cross, .bag, .interact },
        .{ .square, .world, .item },     .{ .square, .menu, .item },
        .{ .dpad_down, .world, .item },  .{ .dpad_down, .bag, .down },
        .{ .dpad_right, .world, .swap }, .{ .dpad_right, .menu, .right },
        .{ .dpad_up, .world, null },     .{ .dpad_up, .bag, .up },
        .{ .triangle, .world, .morph },  .{ .share, .world, .bag },
        .{ .options, .world, .menu },    .{ .options, .bag, .menu },
        .{ .circle, .bag, .bag },        .{ .circle, .menu, .menu },
        .{ .circle, .world, null },      .{ .ps, .world, null },
    };
    for (cases) |c| {
        var r = plugged(c[1]);
        const got = r.sample(pad_of(&.{c[0]}), c[1], .empty);
        const want: Actions = if (c[2]) |a| .initOne(a) else .empty;
        try testing.expect(got.eql(want));
    }
    var p: Pad = .{};
    p.axes.set(.r2, 1);
    p.axes.set(.l2, 0.5);
    var r = plugged(.world);
    try testing.expect(r.sample(p, .world, .empty).eql(.initMany(&.{ .heavy, .spell })));
    // a press does one thing: every control but circle (tap or hold) and the stick (its
    // directions) is bound once in each context
    for (binds.values) |b| for (std.enums.values(Control)) |c| {
        if (c == .circle or c == .stick) continue;
        var uses: usize = 0;
        for (b.values) |cs| uses += std.mem.count(Control, cs, &.{c});
        try testing.expect(uses <= 1);
    };
}

test "triggers: down from 0.4 of the travel, up under 0.25" {
    var r = plugged(.world);
    const travel = [_]f32{ 0.3, 0.41, 0.3, 0.26, 0.24, 0.39, 0.4 };
    const down = [_]bool{ false, true, true, true, false, false, true };
    for (travel, down) |v, d| {
        var p: Pad = .{};
        p.axes.set(.r2, v);
        try testing.expectEqual(d, r.sample(p, .world, .empty).contains(.heavy));
    }
}

test "plugged in holding something (an unmapped trigger reads half pulled): nothing till let go" {
    // glfw leaves an axis the pad's mapping lacks at 0, a trigger's middle
    var half: Pad = .{};
    half.axes.set(.l2, 0.5);
    half.axes.set(.r2, 0.5);
    var r: Reader = .{};
    for (0..30) |_| try testing.expect(r.sample(half, .world, .empty).eql(.empty));
    try testing.expectEqual(Device.keys, r.device);
    // the keys still give heavy, the pad adds nothing that hides a new press
    try testing.expect(r.sample(half, .world, .initOne(.heavy)).eql(.empty));
    // a button held through the plug in counts once it is pressed again
    r = .{};
    const x = pad_of(&.{.cross});
    try testing.expect(r.sample(x, .world, .empty).eql(.empty));
    try testing.expect(r.sample(x, .world, .empty).eql(.empty));
    try testing.expect(r.sample(.{}, .world, .empty).eql(.empty));
    try testing.expect(r.sample(x, .world, .empty).eql(.initOne(.interact)));
}

test "a control held across a context change that gives it another action waits" {
    // d-pad down held in the bag (the cursor), the bag closes: no item cycle
    var r = plugged(.bag);
    const dd = pad_of(&.{.dpad_down});
    try testing.expect(r.sample(dd, .bag, .empty).eql(.initOne(.down)));
    try testing.expect(r.sample(dd, .world, .empty).eql(.empty));
    try testing.expect(r.sample(.{}, .world, .empty).eql(.empty));
    try testing.expect(r.sample(dd, .world, .empty).eql(.initOne(.item)));
    // pressed on the tick the context changed it acts at once
    r = plugged(.world);
    try testing.expect(r.sample(dd, .bag, .empty).eql(.initOne(.down)));
    // cross means the same everywhere: held into the bag it stays down
    r = plugged(.world);
    const x = pad_of(&.{.cross});
    _ = r.sample(x, .world, .empty);
    try testing.expect(r.sample(x, .bag, .empty).eql(.initOne(.interact)));
    // the stick walks on through a window
    r = plugged(.world);
    _ = r.sample(tilt(1, 0), .world, .empty);
    try testing.expect(r.sample(tilt(1, 0), .menu, .empty).eql(.initOne(.right)));
}

test "the stick: nothing at rest or drifting, 8 directions, no flicker on a border" {
    var r = plugged(.world);
    // a worn stick wandering up to 0.24 never engages
    for (0..200) |i| {
        const a: f32 = @floatFromInt(i);
        const len = 0.24 * @abs(@sin(a * 0.37));
        const got = r.sample(tilt(len * @cos(a), len * @sin(a)), .world, .empty);
        try testing.expect(got.eql(.empty));
    }
    // engaged at 0.3, held down to 0.18, let go under it
    const lens = [_]f32{ 0.3, 0.2, 0.18, 0.17, 0.2, 0.25 };
    const on = [_]bool{ true, true, true, false, false, true };
    for (lens, on) |len, o| {
        try testing.expectEqual(o, r.sample(tilt(len, 0), .world, .empty).contains(.right));
    }
    // at full tilt all around: one direction or two neighbours, never opposite ones
    r = plugged(.world);
    for (0..720) |i| {
        const deg = @as(f32, @floatFromInt(i)) * 0.5;
        const a = std.math.degreesToRadians(deg);
        const got = r.sample(tilt(@cos(a), @sin(a)), .world, .empty);
        try testing.expect(got.count() == 1 or got.count() == 2);
        try testing.expect(!(got.contains(.left) and got.contains(.right)));
        try testing.expect(!(got.contains(.up) and got.contains(.down)));
    }
    // jitter of 2 degrees across each border (22.5 + k 45) changes nothing after the first
    for (0..8) |k| {
        const border = 22.5 + 45 * @as(f32, @floatFromInt(k));
        r = plugged(.world);
        const a0 = std.math.degreesToRadians(border - 2);
        const first = r.sample(tilt(@cos(a0), @sin(a0)), .world, .empty);
        try testing.expect(first.count() > 0);
        for (0..40) |i| {
            const off: f32 = if (i % 2 == 0) 2 else -2;
            const a = std.math.degreesToRadians(border + off);
            try testing.expect(r.sample(tilt(@cos(a), @sin(a)), .world, .empty).eql(first));
        }
    }
    // straight up is up (y down)
    r = plugged(.world);
    try testing.expect(r.sample(tilt(0, -1), .world, .empty).eql(.initOne(.up)));
}

// what circle should give at sample `i`, read off the whole sequence: a press held in one
// context all along backs out (a window) or runs from its `hold`th tick (the world); let go
// in the world after a press that stayed there, sooner than `hold`, it rolls for `pulse`
// ticks while circle stays up
fn circle_spec(held: []const bool, ctx: []const Context, i: usize, hold: u16, pulse: u16) Tap {
    if (held[i]) {
        var s = i;
        while (s > 0 and held[s - 1]) s -= 1;
        for (ctx[s .. i + 1]) |c| if (c != ctx[s]) return .none;
        if (ctx[s] != .world) return .back;
        return if (i - s + 1 >= hold) .run else .none;
    }
    var j = i;
    while (j > 0 and !held[j - 1]) j -= 1;
    if (j == 0 or i - j >= pulse) return .none;
    var s = j - 1;
    while (s > 0 and held[s - 1]) s -= 1;
    for (ctx[s .. j + 1]) |c| if (c != .world) return .none;
    return if (j - s < hold) .roll else .none;
}

const spec_len = 8;
const small_hold = 3;
const small_pulse = 2;
const Small = Circle(small_hold, small_pulse);

fn walk(c: Small, held: *[spec_len]bool, ctx: *[spec_len]Context, n: usize) !void {
    if (n == spec_len) return;
    for ([_]bool{ false, true }) |h| for (std.enums.values(Context)) |x| {
        held[n] = h;
        ctx[n] = x;
        var next = c;
        const got = next.step(h, x);
        const want = circle_spec(held[0 .. n + 1], ctx[0 .. n + 1], n, small_hold, small_pulse);
        try testing.expectEqual(want, got);
        try walk(next, held, ctx, n + 1);
    };
}

test "circle: tap and hold against the spec, every sequence of 8 samples" {
    var held: [spec_len]bool = undefined;
    var ctx: [spec_len]Context = undefined;
    try walk(.{}, &held, &ctx, 0);
}

test "circle at the shipped threshold: every press length in the world" {
    for (1..run_ticks + 6) |len| {
        var c: Circle(run_ticks, roll_ticks) = .{};
        var runs: usize = 0;
        for (0..len) |_| runs += @intFromBool(c.step(true, .world) == .run);
        var rolls: usize = 0;
        for (0..roll_ticks + 4) |_| rolls += @intFromBool(c.step(false, .world) == .roll);
        const tap = len < run_ticks;
        try testing.expectEqual(@as(usize, if (tap) roll_ticks else 0), rolls);
        try testing.expectEqual(len -| (run_ticks - 1), runs);
    }
}

test "a tap's roll lands when its release falls in the longest hit stop" {
    const Game = @import("Game.zig");
    var g = Game.init(&@import("world.zig").overworld);
    var r = plugged(.world);
    const c = pad_of(&.{.circle});
    for (0..3) |_| g.step(r.sample(c, .world, .empty));
    g.hit_stop = 14;
    for (0..roll_ticks) |_| g.step(r.sample(.{}, .world, .empty));
    try testing.expectEqual(@import("Player.zig").Mode.roll, g.player.mode);
}

test "the last device used: the newest press, a pad pulled out gives the keys back" {
    var r: Reader = .{};
    const w: Actions = .initOne(.up);
    try testing.expectEqual(Device.keys, r.device);
    // a connected pad at rest changes nothing
    _ = r.sample(.{}, .world, .empty);
    try testing.expectEqual(Device.keys, r.device);
    _ = r.sample(pad_of(&.{.cross}), .world, .empty);
    try testing.expectEqual(Device.pad, r.device);
    // a key pressed while the pad holds cross
    _ = r.sample(pad_of(&.{.cross}), .world, w);
    try testing.expectEqual(Device.keys, r.device);
    // both held, nothing new: stays
    _ = r.sample(pad_of(&.{.cross}), .world, w);
    try testing.expectEqual(Device.keys, r.device);
    // the stick pushed while the key stays down
    _ = r.sample(tilt(1, 0), .world, w);
    try testing.expectEqual(Device.pad, r.device);
    // a new press on each at once: stays
    _ = r.sample(pad_of(&.{.square}), .world, w.unionWith(.initOne(.run)));
    try testing.expectEqual(Device.pad, r.device);
    _ = r.sample(null, .world, .empty);
    try testing.expectEqual(Device.keys, r.device);
}

test "hot plug: a fake pad pulled mid press and plugged back sets off nothing stale" {
    const Source = struct {
        frames: []const ?Pad,
        i: usize = 0,
        fn pad(self: *@This()) ?Pad {
            defer self.i += 1;
            return self.frames[self.i];
        }
    };
    const c = pad_of(&.{.circle});
    var src: Source = .{ .frames = &.{ .{}, c, c, null, null, .{}, c, .{}, c, c, null } };
    var r: Reader = .{};
    var rolls: usize = 0;
    var device: [11]Device = undefined;
    for (&device) |*d| {
        rolls += @intFromBool(r.sample(src.pad(), .world, .empty).contains(.roll));
        d.* = r.device;
    }
    // the tap cut by the pull never rolls; the tap after the replug does (frame 7) until
    // the next press
    try testing.expectEqual(@as(usize, 1), rolls);
    try testing.expectEqualSlices(Device, &.{
        .keys, .pad, .pad, .keys, .keys, .keys, .pad, .pad, .pad, .pad, .keys,
    }, &device);
    // a run held while the pad drops out stops; back with circle still held it neither
    // runs nor rolls until circle is let go and pressed anew
    r = plugged(.world);
    for (0..run_ticks) |_| _ = r.sample(c, .world, .empty);
    try testing.expect(r.sample(c, .world, .empty).contains(.run));
    try testing.expect(r.sample(null, .world, .empty).eql(.empty));
    for (0..run_ticks + 2) |_| try testing.expect(r.sample(c, .world, .empty).eql(.empty));
    try testing.expect(r.sample(.{}, .world, .empty).eql(.empty));
    try testing.expect(r.sample(c, .world, .empty).eql(.empty));
    try testing.expect(r.sample(.{}, .world, .empty).contains(.roll));
}

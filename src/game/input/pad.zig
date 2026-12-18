//! the gamepad as the same actions the keyboard gives, sampled once a tick

const std = @import("std");
const control = @import("control.zig");
const engine_input = @import("engine:input.zig");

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
const button_of = blk: {
    @setEvalBranchQuota(10_000);
    var out: std.enums.EnumArray(Control, ?engine_input.PadButton) = undefined;
    for (std.enums.values(Control)) |c|
        out.set(c, std.meta.stringToEnum(engine_input.PadButton, @tagName(c)));
    break :blk out;
};

pub const Context = enum { world, bag, menu, skilltree, cards };

const Binds = std.enums.EnumArray(control.Action, []const Control);

const world: Binds = .initDefault(@as([]const Control, &.{}), .{
    .up = &.{.stick},
    .down = &.{.stick},
    .left = &.{.stick},
    .right = &.{.stick},
    .run = &.{.circle},
    .roll = &.{.circle},
    .interact = &.{.cross},
    .quit = &.{.square},
    .bag = &.{.share},
    .attack = &.{.r1},
    .heavy = &.{.r2},
    .parry = &.{.l1},
    .swap = &.{.dpad_right},
    .left_hand = &.{.dpad_left},
    .morph = &.{.triangle},
    .menu = &.{.options},
});

pub const binds = std.enums.EnumArray(Context, Binds).init(.{
    .world = world,
    .bag = in_window(back_of(.bag)),
    .menu = with_cards(with_skilltree(in_window(back_of(.menu)))),
    .skilltree = with_skilltree(in_window(back_of(.skilltree))),
    .cards = with_cards(in_window(back_of(.cards))),
});

fn with_cards(window: Binds) Binds {
    var out = window;
    var kept: []const Control = &.{};
    for (window.get(.attack)) |pad_control| {
        if (pad_control != .r1) kept = kept ++ .{pad_control};
    }
    out.set(.attack, kept);
    out.set(.cards, &.{.r1});
    return out;
}

fn with_skilltree(window: Binds) Binds {
    var out = window;
    var kept: []const Control = &.{};
    for (window.get(.morph)) |pad_control| {
        if (pad_control != .triangle) kept = kept ++ .{pad_control};
    }
    out.set(.morph, kept);
    out.set(.skilltree, &.{.triangle});
    return out;
}

fn back_of(context: Context) control.Action {
    return switch (context) {
        .world => unreachable,
        .bag => .bag,
        .menu, .skilltree, .cards => .menu,
    };
}

fn in_window(back: control.Action) Binds {
    var window = world;
    for (std.enums.values(control.Action)) |action| {
        var kept: []const Control = &.{};
        for (window.get(action)) |pad_control| {
            const keeps = switch (pad_control) {
                .circle, .dpad_up, .dpad_down, .dpad_left, .dpad_right => false,
                .cross, .square, .triangle, .l1, .r1, .l2, .r2, .share, .options, .stick => true,
            };
            if (keeps) kept = kept ++ .{pad_control};
        }
        window.set(action, kept);
    }
    const dirs = .{
        .{ control.Action.up, Control.dpad_up },
        .{ control.Action.down, Control.dpad_down },
        .{ control.Action.left, Control.dpad_left },
        .{ control.Action.right, Control.dpad_right },
    };
    inline for (dirs) |dir| window.set(dir[0], window.get(dir[0]) ++ .{dir[1]});
    window.set(back, &[_]Control{.circle} ++ window.get(back));
    return window;
}

const changes = blk: {
    @setEvalBranchQuota(400_000);
    var out = std.enums.EnumArray(Context, std.enums.EnumArray(Context, Controls)).initUndefined();
    for (std.enums.values(Context)) |from| for (std.enums.values(Context)) |to| {
        var set: Controls = .empty;
        for (std.enums.values(Control)) |pad_control| {
            const moves = !actions_of(from, pad_control).eql(actions_of(to, pad_control));
            if (pad_control != .circle and moves) set.insert(pad_control);
        }
        out.getPtr(from).set(to, set);
    };
    break :blk out;
};

fn actions_of(context: Context, pad_control: Control) control.Actions {
    var out: control.Actions = .empty;
    for (std.enums.values(control.Action)) |action| {
        if (std.mem.indexOfScalar(Control, binds.get(context).get(action), pad_control) != null) {
            out.insert(action);
        }
    }
    return out;
}

const dead_on = 0.25;
const dead_off = 0.18;
const dir_on = 0.42;
const dir_off = 0.34;
pub const run_ticks = 20;
pub const roll_ticks = 16;

const Device = enum { keys, pad };

pub const Reader = struct {
    stick: control.Actions = .empty,
    l2: bool = false,
    r2: bool = false,
    circle: Circle(run_ticks, roll_ticks) = .{},
    spent: Controls = .empty,
    fresh: bool = true,
    ctx_was: Context = .world,
    held: Controls = .empty,
    was: Controls = .empty,
    keys_was: control.Actions = .empty,
    device: Device = .keys,

    pub fn sample(
        self: *Reader,
        source: ?engine_input.Pad,
        context: Context,
        keys: control.Actions,
    ) control.Actions {
        const pad = source orelse {
            self.* = .{ .keys_was = keys };
            return .empty;
        };
        self.read_stick(pad.axes.get(.lx), pad.axes.get(.ly));
        self.l2 = engine_input.trigger(self.l2, pad.axes.get(.l2));
        self.r2 = engine_input.trigger(self.r2, pad.axes.get(.r2));
        const down = self.held_controls(pad);
        if (self.fresh) self.spent = down;
        if (context != self.ctx_was) {
            const moved = changes.get(self.ctx_was).get(context);
            self.spent = self.spent.unionWith(down.intersectWith(self.held).intersectWith(moved));
        }
        self.spent = self.spent.intersectWith(down);
        const live = down.differenceWith(self.spent);
        self.fresh = false;
        self.ctx_was = context;
        self.held = down;
        const pad_new = live.differenceWith(self.was).count() > 0;
        const keys_new = keys.differenceWith(self.keys_was).count() > 0;
        if (pad_new != keys_new) self.device = if (pad_new) .pad else .keys;
        self.was = live;
        self.keys_was = keys;
        var out: control.Actions = .empty;
        const bound = binds.getPtrConst(context);
        for (std.enums.values(control.Action)) |action| {
            const by_stick = live.contains(.stick) and self.stick.contains(action);
            // FIXME perf: bound is *const Binds and .get copies the whole 320 B (20 actions x 16 B
            //   slices) per action: 20 x 320 B = 6.4 KB every tick while a pad is plugged in
            //   (rpg_frame: mov edx,0x140; call memcpy inside the 20 action loop); the context
            //   change path above has the same pattern
            //   fix: a comptime [Context][Control]control.Actions table (actions_of exists at
            //   comptime) and OR the masks of the live controls (the loop goes); at least
            //   `bound.getPtrConst(action).*`
            //   gain: 20 memcpy calls a tick, ~0.2-0.4 us release with a pad, more in debug
            for (bound.get(action)) |pad_control| switch (pad_control) {
                .circle => {},
                .stick => if (by_stick) out.insert(action),
                else => if (live.contains(pad_control)) out.insert(action),
            };
        }
        switch (self.circle.step(live.contains(.circle), context)) {
            .none => {},
            .roll => out.insert(.roll),
            .run => out.insert(.run),
            .back => out.insert(back_of(context)),
        }
        return out;
    }

    fn read_stick(self: *Reader, x: f32, y: f32) void {
        const len = @sqrt(x * x + y * y);
        if (len < @as(f32, if (self.stick.count() > 0) dead_off else dead_on)) {
            self.stick = .empty;
            return;
        }
        const along = [_]struct { control.Action, f32 }{
            .{ .right, x },
            .{ .left, -x },
            .{ .down, y },
            .{ .up, -y },
        };
        for (along) |direction| {
            const share: f32 = if (self.stick.contains(direction[0])) dir_off else dir_on;
            self.stick.setPresent(direction[0], direction[1] >= len * share);
        }
    }

    fn held_controls(self: *const Reader, pad: engine_input.Pad) Controls {
        var held: Controls = .empty;
        inline for (comptime std.enums.values(Control)) |pad_control| {
            if (comptime button_of.get(pad_control)) |button| {
                held.setPresent(pad_control, pad.buttons.contains(button));
            }
        }
        held.setPresent(.l2, self.l2);
        held.setPresent(.r2, self.r2);
        held.setPresent(.stick, self.stick.count() > 0);
        return held;
    }
};

const Tap = enum { none, roll, run, back };

fn Circle(comptime hold: u16, comptime pulse: u16) type {
    return struct {
        state: State = .{ .up = 0 },

        const State = union(enum) { up: u16, world: u16, window: Context, spent };

        pub fn step(self: *@This(), held: bool, context: Context) Tap {
            switch (self.state) {
                .up => |left| {
                    if (!held) {
                        if (left == 0) return .none;
                        self.state = .{ .up = left - 1 };
                        return .roll;
                    }
                    if (context != .world) {
                        self.state = .{ .window = context };
                        return .back;
                    }
                    self.state = .{ .world = 1 };
                    return if (hold <= 1) .run else .none;
                },
                .world => |ticks_held| {
                    if (!held) {
                        const roll = ticks_held < hold and context == .world;
                        self.state = .{ .up = if (roll) pulse - 1 else 0 };
                        return if (roll) .roll else .none;
                    }
                    if (context != .world) {
                        self.state = .spent;
                        return .none;
                    }
                    self.state = .{ .world = ticks_held +| 1 };
                    return if (ticks_held +| 1 >= hold) .run else .none;
                },
                .window => |opened| {
                    if (!held) {
                        self.state = .{ .up = 0 };
                        return .none;
                    }
                    if (opened != context) {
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

pub fn plugged(context: Context) Reader {
    var reader: Reader = .{};
    _ = reader.sample(.{}, context, .empty);
    return reader;
}

test "the layout: each control's action in the world, the d-pad and circle in windows" {
    const cases = [_]struct { engine_input.PadButton, Context, ?control.Action }{
        .{ .r1, .world, .attack },           .{ .l1, .world, .parry },
        .{ .cross, .world, .interact },      .{ .cross, .bag, .interact },
        .{ .square, .world, .quit },         .{ .square, .menu, .quit },
        .{ .dpad_down, .world, null },       .{ .dpad_down, .bag, .down },
        .{ .dpad_left, .world, .left_hand }, .{ .dpad_left, .skilltree, .left },
        .{ .dpad_right, .world, .swap },     .{ .dpad_right, .menu, .right },
        .{ .dpad_up, .world, null },         .{ .dpad_up, .bag, .up },
        .{ .triangle, .world, .morph },      .{ .share, .world, .bag },
        .{ .options, .world, .menu },        .{ .options, .bag, .menu },
        .{ .circle, .bag, .bag },            .{ .circle, .menu, .menu },
        .{ .circle, .world, null },          .{ .ps, .world, null },
    };
    for (cases) |case| {
        var reader = plugged(case[1]);
        const got = reader.sample(engine_input.Pad.of(&.{case[0]}), case[1], .empty);
        const want: control.Actions = if (case[2]) |action| .initOne(action) else .empty;
        try testing.expect(got.eql(want));
    }
    var pad: engine_input.Pad = .{};
    pad.axes.set(.r2, 1);
    pad.axes.set(.l2, 0.5);
    var reader = plugged(.world);
    try testing.expect(reader.sample(pad, .world, .empty).eql(.initOne(.heavy)));
    for (binds.values) |bound| for (std.enums.values(Control)) |pad_control| {
        if (pad_control == .circle or pad_control == .stick) continue;
        var uses: usize = 0;
        for (bound.values) |listed| uses += std.mem.count(Control, listed, &.{pad_control});
        try testing.expect(uses <= 1);
    };
}

test "triggers: down from 0.4 of the travel, up under 0.25" {
    var reader = plugged(.world);
    const travel = [_]f32{ 0.3, 0.41, 0.3, 0.26, 0.24, 0.39, 0.4 };
    const down = [_]bool{ false, true, true, true, false, false, true };
    for (travel, down) |pull, pressed| {
        var pad: engine_input.Pad = .{};
        pad.axes.set(.r2, pull);
        try testing.expectEqual(pressed, reader.sample(pad, .world, .empty).contains(.heavy));
    }
}

test "plugged in holding something (an unmapped trigger reads half pulled): nothing till let go" {
    var half: engine_input.Pad = .{};
    half.axes.set(.l2, 0.5);
    half.axes.set(.r2, 0.5);
    var reader: Reader = .{};
    for (0..30) |_| try testing.expect(reader.sample(half, .world, .empty).eql(.empty));
    try testing.expectEqual(Device.keys, reader.device);
    try testing.expect(reader.sample(half, .world, .initOne(.heavy)).eql(.empty));
    reader = .{};
    const cross = engine_input.Pad.of(&.{.cross});
    try testing.expect(reader.sample(cross, .world, .empty).eql(.empty));
    try testing.expect(reader.sample(cross, .world, .empty).eql(.empty));
    try testing.expect(reader.sample(.{}, .world, .empty).eql(.empty));
    try testing.expect(reader.sample(cross, .world, .empty).eql(.initOne(.interact)));
}

test "a control held across a context change that gives it another action waits" {
    var reader = plugged(.bag);
    const left_pad = engine_input.Pad.of(&.{.dpad_left});
    try testing.expect(reader.sample(left_pad, .bag, .empty).eql(.initOne(.left)));
    try testing.expect(reader.sample(left_pad, .world, .empty).eql(.empty));
    try testing.expect(reader.sample(.{}, .world, .empty).eql(.empty));
    try testing.expect(reader.sample(left_pad, .world, .empty).eql(.initOne(.left_hand)));
    reader = plugged(.world);
    try testing.expect(reader.sample(left_pad, .bag, .empty).eql(.initOne(.left)));
    reader = plugged(.world);
    const cross = engine_input.Pad.of(&.{.cross});
    _ = reader.sample(cross, .world, .empty);
    try testing.expect(reader.sample(cross, .bag, .empty).eql(.initOne(.interact)));
    reader = plugged(.world);
    _ = reader.sample(engine_input.Pad.tilted(1, 0), .world, .empty);
    try testing.expect(
        reader.sample(engine_input.Pad.tilted(1, 0), .menu, .empty).eql(.initOne(.right)),
    );
}

test "the stick: nothing at rest or drifting, 8 directions, no flicker on a border" {
    const tilted = engine_input.Pad.tilted;
    var reader = plugged(.world);
    for (0..200) |i| {
        const angle: f32 = @floatFromInt(i);
        const len = 0.24 * @abs(@sin(angle * 0.37));
        const got = reader.sample(tilted(len * @cos(angle), len * @sin(angle)), .world, .empty);
        try testing.expect(got.eql(.empty));
    }
    const lens = [_]f32{ 0.3, 0.2, 0.18, 0.17, 0.2, 0.25 };
    const on = [_]bool{ true, true, true, false, false, true };
    for (lens, on) |len, shown| {
        try testing.expectEqual(
            shown,
            reader.sample(tilted(len, 0), .world, .empty).contains(.right),
        );
    }
    reader = plugged(.world);
    for (0..720) |i| {
        const deg = @as(f32, @floatFromInt(i)) * 0.5;
        const angle = std.math.degreesToRadians(deg);
        const got = reader.sample(tilted(@cos(angle), @sin(angle)), .world, .empty);
        try testing.expect(got.count() == 1 or got.count() == 2);
        try testing.expect(!(got.contains(.left) and got.contains(.right)));
        try testing.expect(!(got.contains(.up) and got.contains(.down)));
    }
    for (0..8) |k| {
        const border = 22.5 + 45 * @as(f32, @floatFromInt(k));
        reader = plugged(.world);
        const start_angle = std.math.degreesToRadians(border - 2);
        const first = reader.sample(tilted(@cos(start_angle), @sin(start_angle)), .world, .empty);
        try testing.expect(first.count() > 0);
        for (0..40) |i| {
            const off: f32 = if (i % 2 == 0) 2 else -2;
            const angle = std.math.degreesToRadians(border + off);
            try testing.expect(
                reader.sample(tilted(@cos(angle), @sin(angle)), .world, .empty).eql(first),
            );
        }
    }
    reader = plugged(.world);
    try testing.expect(reader.sample(tilted(0, -1), .world, .empty).eql(.initOne(.up)));
}

fn circle_spec(held: []const bool, context: []const Context, i: usize, hold: u16, pulse: u16) Tap {
    if (held[i]) {
        var press_start = i;
        while (press_start > 0 and held[press_start - 1]) press_start -= 1;
        for (context[press_start .. i + 1]) |at| if (at != context[press_start]) return .none;
        if (context[press_start] != .world) return .back;
        return if (i - press_start + 1 >= hold) .run else .none;
    }
    var release = i;
    while (release > 0 and !held[release - 1]) release -= 1;
    if (release == 0 or i - release >= pulse) return .none;
    var press_start = release - 1;
    while (press_start > 0 and held[press_start - 1]) press_start -= 1;
    for (context[press_start .. release + 1]) |at| if (at != .world) return .none;
    return if (release - press_start < hold) .roll else .none;
}

const spec_len = 8;
const small_hold = 3;
const small_pulse = 2;
const Small = Circle(small_hold, small_pulse);

fn walk(circle: Small, held: *[spec_len]bool, context: *[spec_len]Context, n: usize) !void {
    if (n == spec_len) return;
    for ([_]bool{ false, true }) |down| for (std.enums.values(Context)) |at| {
        held[n] = down;
        context[n] = at;
        var next = circle;
        const got = next.step(down, at);
        const want = circle_spec(held[0 .. n + 1], context[0 .. n + 1], n, small_hold, small_pulse);
        try testing.expectEqual(want, got);
        try walk(next, held, context, n + 1);
    };
}

test "exhaustive: circle: tap and hold against the spec, every sequence of 8 samples" {
    try @import("engine:dev/exhaustive.zig").optimized_only();
    var held: [spec_len]bool = undefined;
    var context: [spec_len]Context = undefined;
    try walk(.{}, &held, &context, 0);
}

test "circle at the shipped threshold: every press length in the world" {
    for (1..run_ticks + 6) |len| {
        var circle: Circle(run_ticks, roll_ticks) = .{};
        var runs: usize = 0;
        for (0..len) |_| runs += @intFromBool(circle.step(true, .world) == .run);
        var rolls: usize = 0;
        for (0..roll_ticks + 4) |_| rolls += @intFromBool(circle.step(false, .world) == .roll);
        const tap = len < run_ticks;
        try testing.expectEqual(@as(usize, if (tap) roll_ticks else 0), rolls);
        try testing.expectEqual(len -| (run_ticks - 1), runs);
    }
}

test "the last device used: the newest press, a pad pulled out gives the keys back" {
    var reader: Reader = .{};
    const keys_up: control.Actions = .initOne(.up);
    try testing.expectEqual(Device.keys, reader.device);
    _ = reader.sample(.{}, .world, .empty);
    try testing.expectEqual(Device.keys, reader.device);
    _ = reader.sample(engine_input.Pad.of(&.{.cross}), .world, .empty);
    try testing.expectEqual(Device.pad, reader.device);
    _ = reader.sample(engine_input.Pad.of(&.{.cross}), .world, keys_up);
    try testing.expectEqual(Device.keys, reader.device);
    _ = reader.sample(engine_input.Pad.of(&.{.cross}), .world, keys_up);
    try testing.expectEqual(Device.keys, reader.device);
    _ = reader.sample(engine_input.Pad.tilted(1, 0), .world, keys_up);
    try testing.expectEqual(Device.pad, reader.device);
    _ = reader.sample(engine_input.Pad.of(&.{.square}), .world, keys_up.unionWith(.initOne(.run)));
    try testing.expectEqual(Device.pad, reader.device);
    _ = reader.sample(null, .world, .empty);
    try testing.expectEqual(Device.keys, reader.device);
}

test "hot plug: a fake pad pulled mid press and plugged back sets off nothing stale" {
    const Source = struct {
        frames: []const ?engine_input.Pad,
        i: usize = 0,
        fn pad(self: *@This()) ?engine_input.Pad {
            defer self.i += 1;
            return self.frames[self.i];
        }
    };
    const circle_pad = engine_input.Pad.of(&.{.circle});
    const held = circle_pad;
    var src: Source = .{
        .frames = &.{ .{}, held, held, null, null, .{}, held, .{}, held, held, null },
    };
    var reader: Reader = .{};
    var rolls: usize = 0;
    var device: [11]Device = undefined;
    for (&device) |*slot| {
        rolls += @intFromBool(reader.sample(src.pad(), .world, .empty).contains(.roll));
        slot.* = reader.device;
    }
    try testing.expectEqual(@as(usize, 1), rolls);
    try testing.expectEqualSlices(Device, &.{
        .keys, .pad, .pad, .keys, .keys, .keys, .pad, .pad, .pad, .pad, .keys,
    }, &device);
    reader = plugged(.world);
    for (0..run_ticks) |_| _ = reader.sample(circle_pad, .world, .empty);
    try testing.expect(reader.sample(circle_pad, .world, .empty).contains(.run));
    try testing.expect(reader.sample(null, .world, .empty).eql(.empty));
    for (0..run_ticks + 2) |_| {
        try testing.expect(reader.sample(circle_pad, .world, .empty).eql(.empty));
    }
    try testing.expect(reader.sample(.{}, .world, .empty).eql(.empty));
    try testing.expect(reader.sample(circle_pad, .world, .empty).eql(.empty));
    try testing.expect(reader.sample(.{}, .world, .empty).contains(.roll));
}

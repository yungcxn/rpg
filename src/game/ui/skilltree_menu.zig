//! the skill tree menu's state: cursor, view glide, confirm hold, bloom and info line

const std = @import("std");
const nodes = @import("../skilltree/nodes.zig");
const spots_file = @import("../skilltree/spots.zig");
const Skilltree = @import("../skilltree.zig");

const Menu = @This();

pub const hold_ticks = 20;
pub const light_ticks = 18;
pub const stage_ticks = 3;
pub const stages = 7;
pub const bloom_ticks = light_ticks + stages * stage_ticks;
pub const burst_from = light_ticks + 4 * stage_ticks;
pub const burst_ticks = 24;
pub const wake_ticks = 10;
pub const anim_ticks = burst_from + burst_ticks;
pub const note_ticks = 150;
pub const rise_ticks = 24;
pub const slide_ticks = 8;
pub const open_ticks = rise_ticks + slide_ticks;
pub const rise_from_y = 612;
pub const glide_div = 8;
pub const cursor_glide = 2;
const settled = 0.05;

// dark: a form's branch before its ring is found (no name, no buds); no_tool: a found thing
// it needs (a tool, or any ring) is missing
pub const Status = enum { owned, dark, locked, no_tool, too_dear, buyable };

pub const Anim = struct { node: nodes.Id, t: u16 = 0 };

node: nodes.Id = .blade_root,
focus: [2]f32 = spot_of(.blade_root),
cursor: [2]f32 = spot_of(.blade_root),
hold: u8 = 0,
anim: ?Anim = null,
note: ?Status = null,
note_t: u8 = 0,
ticks: u32 = 0,
rise_t: u8 = open_ticks,

pub const Input = struct {
    dir: [2]i8 = .{ 0, 0 },
    confirm: bool = false,
    confirm_edge: bool = false,
};

pub const Events = struct {
    moved: bool = false,
    refused: bool = false,
    bought: ?nodes.Id = null,
};

pub fn spot_of(node: nodes.Id) [2]f32 {
    const s = spots_file.spots.get(node);
    return .{ @floatFromInt(s.x), @floatFromInt(s.y) };
}

pub fn status(skilltree: *const Skilltree, node: nodes.Id) Status {
    const i = nodes.info(node);
    if (!skilltree.branch_open(i.branch)) return .dark;
    if (!skilltree.needs_met(i.needs)) return .no_tool;
    switch (skilltree.can_buy(node)) {
        .owned => return .owned,
        .locked => return .locked,
        .too_dear, .bought => {},
    }
    switch (nodes.info(node).needs) {
        .tool => |tool| if (!skilltree.tools.contains(tool)) return .no_tool,
        else => {},
    }
    return if (skilltree.can_buy(node) == .too_dear) .too_dear else .buyable;
}

pub fn open(self: *Menu) void {
    self.hold = 0;
    self.note = null;
    self.node = .blade_root;
    self.cursor = spot_of(self.node);
    self.focus = .{ self.cursor[0], rise_from_y };
    self.rise_t = 0;
}

pub fn rising(self: *const Menu) bool {
    return self.rise_t < rise_ticks;
}

pub fn rise_of(self: *const Menu) f32 {
    if (self.rise_t >= rise_ticks) return 1;
    return eased(@as(f32, @floatFromInt(self.rise_t)) / rise_ticks);
}

pub fn slide_of(self: *const Menu) f32 {
    if (self.rise_t <= rise_ticks) return 0;
    if (self.rise_t >= open_ticks) return 1;
    return eased(@as(f32, @floatFromInt(self.rise_t - rise_ticks)) / slide_ticks);
}

pub fn eased(t: f32) f32 {
    return t * t * (3 - 2 * t);
}

fn rise(self: *Menu, in: Input) void {
    const pressed = in.dir[0] != 0 or in.dir[1] != 0 or in.confirm;
    if (pressed and self.rise_t < rise_ticks) {
        self.rise_t = open_ticks;
        self.focus = spot_of(self.node);
        return;
    }
    self.rise_t += 1;
    if (self.rise_t <= rise_ticks) {
        const t = @as(f32, @floatFromInt(self.rise_t)) / rise_ticks;
        const to = spot_of(self.node);
        self.focus = .{ to[0], rise_from_y + (to[1] - rise_from_y) * eased(t) };
    }
}

pub fn step(self: *Menu, skilltree: *Skilltree, in: Input) Events {
    var ev: Events = .{};
    self.ticks +%= 1;
    if (self.rise_t < open_ticks) {
        self.rise(in);
        if (self.rising()) return ev;
    }
    self.glide();
    if (self.anim) |*a| {
        a.t += 1;
        if (a.t >= anim_ticks) self.anim = null;
    }
    self.note_t +|= 1;
    if (self.note != null and self.note_t >= note_ticks) self.note = null;

    if (in.dir[0] != 0 or in.dir[1] != 0) {
        if (neighbor(self.node, in.dir)) |next| {
            self.node = next;
            ev.moved = true;
        }
        self.hold = 0;
        self.note = null;
    }
    if (!in.confirm) {
        self.hold = 0;
        return ev;
    }
    const state = status(skilltree, self.node);
    switch (state) {
        .owned => {},
        .dark, .locked, .no_tool, .too_dear => if (in.confirm_edge) {
            self.note = state;
            self.note_t = 0;
            ev.refused = true;
        },
        .buyable => if (self.anim == null and !ev.moved) {
            self.hold += 1;
            if (self.hold >= hold_ticks) {
                self.hold = 0;
                _ = skilltree.buy(self.node);
                self.anim = .{ .node = self.node };
                self.note = null;
                ev.bought = self.node;
            }
        },
    }
    return ev;
}

fn glide(self: *Menu) void {
    const target = spot_of(self.node);
    for (&self.focus, target) |*f, t| {
        f.* += (t - f.*) / glide_div;
        if (@abs(t - f.*) < settled) f.* = t;
    }
    for (&self.cursor, target) |*c, t| {
        c.* += (t - c.*) / cursor_glide;
        if (@abs(t - c.*) < settled) c.* = t;
    }
}

pub fn stage_of(a: Anim) ?u3 {
    if (a.t < light_ticks) return null;
    return @intCast(@min((a.t - light_ticks) / stage_ticks, stages - 1));
}

pub fn light_of(a: Anim) ?f32 {
    if (a.t >= light_ticks) return null;
    return @as(f32, @floatFromInt(a.t)) / light_ticks;
}

pub fn burst_of(a: Anim) ?f32 {
    if (a.t < burst_from) return null;
    return @as(f32, @floatFromInt(a.t - burst_from)) / burst_ticks;
}

pub fn waking(a: Anim, child: nodes.Id) ?f32 {
    const i = nodes.info(child);
    if (i.parent != a.node and i.alt != a.node) return null;
    if (a.t < bloom_ticks or a.t >= bloom_ticks + wake_ticks) return null;
    return @as(f32, @floatFromInt(a.t - bloom_ticks)) / wake_ticks;
}

pub fn linked(a: nodes.Id, b: nodes.Id) bool {
    const ia = nodes.info(a);
    const ib = nodes.info(b);
    return ia.parent == b or ia.alt == b or ib.parent == a or ib.alt == a;
}

const dirs = [4][2]i8{ .{ 0, -1 }, .{ 0, 1 }, .{ -1, 0 }, .{ 1, 0 } };

fn dir_index(dir: [2]i8) ?usize {
    for (dirs, 0..) |d, i| if (d[0] == dir[0] and d[1] == dir[1]) return i;
    return null;
}

const table = blk: {
    @setEvalBranchQuota(1_000_000);
    var out: std.EnumArray(nodes.Id, [4]?nodes.Id) = .initUndefined();
    for (std.enums.values(nodes.Id)) |from| {
        const a = spot_of(from);
        var row: [4]?nodes.Id = @splat(null);
        for (dirs, 0..) |d, k| {
            var best: f32 = std.math.inf(f32);
            for (std.enums.values(nodes.Id)) |to| {
                if (to == from) continue;
                const b = spot_of(to);
                const dx = b[0] - a[0];
                const dy = b[1] - a[1];
                const ux: f32 = @floatFromInt(d[0]);
                const uy: f32 = @floatFromInt(d[1]);
                const along = dx * ux + dy * uy;
                const across = @abs(dx * uy - dy * ux);
                if (along <= 0 or across > along * 1.2) continue;
                var score = along + across * 1.5;
                if (linked(from, to)) score *= 0.5;
                if (score < best) {
                    best = score;
                    row[k] = to;
                }
            }
        }
        out.set(from, row);
    }
    break :blk out;
};

pub fn neighbor(from: nodes.Id, dir: [2]i8) ?nodes.Id {
    const k = dir_index(dir) orelse return null;
    return table.get(from)[k];
}

test "the cursor walks every node from the trunk's first bud" {
    var seen: std.EnumSet(nodes.Id) = .initOne(.blade_root);
    var todo: [64]nodes.Id = undefined;
    todo[0] = .blade_root;
    var head: usize = 0;
    var tail: usize = 1;
    while (head < tail) : (head += 1) {
        for (dirs) |d| if (neighbor(todo[head], d)) |next| {
            if (seen.contains(next)) continue;
            seen.insert(next);
            todo[tail] = next;
            tail += 1;
        };
    }
    try std.testing.expectEqual(std.enums.values(nodes.Id).len, seen.count());
}

test "every node has a way on, and a step sideways never lands on itself" {
    for (std.enums.values(nodes.Id)) |from| {
        var any = false;
        for (dirs) |d| if (neighbor(from, d)) |to| {
            any = true;
            try std.testing.expect(to != from);
        };
        try std.testing.expect(any);
    }
    try std.testing.expectEqual(@as(?nodes.Id, null), neighbor(.blade_root, .{ 1, 1 }));
}

test "a step goes the way pressed, and a node's parent is one step back toward the trunk" {
    for (std.enums.values(nodes.Id)) |node| {
        const parent = nodes.info(node).parent orelse continue;
        const a = spot_of(node);
        const b = spot_of(parent);
        const away: [2]i8 = if (@abs(b[0] - a[0]) > @abs(b[1] - a[1]))
            .{ if (b[0] > a[0]) 1 else -1, 0 }
        else
            .{ 0, if (b[1] > a[1]) 1 else -1 };
        if (neighbor(node, away)) |to| {
            const c = spot_of(to);
            const along = (c[0] - a[0]) * @as(f32, @floatFromInt(away[0])) +
                (c[1] - a[1]) * @as(f32, @floatFromInt(away[1]));
            try std.testing.expect(along > 0);
        }
    }
}

test "buying: a held confirm takes the cost on the 20th tick and starts the bloom" {
    const t = std.testing;
    var skilltree: Skilltree = .{ .enhancers = 3 };
    var m: Menu = .{ .node = .blade_root };
    const hold: Input = .{ .confirm = true, .confirm_edge = true };
    for (0..hold_ticks - 1) |_| {
        const ev = m.step(&skilltree, hold);
        try t.expectEqual(@as(?nodes.Id, null), ev.bought);
    }
    try t.expectEqual(@as(u16, 3), skilltree.enhancers);
    const ev = m.step(&skilltree, hold);
    try t.expectEqual(@as(?nodes.Id, .blade_root), ev.bought);
    try t.expectEqual(@as(u16, 2), skilltree.enhancers);
    try t.expect(skilltree.owned.contains(.blade_root));
    try t.expect(m.anim != null);
}

test "buying: letting go resets the hold, moving too" {
    const t = std.testing;
    var skilltree: Skilltree = .{ .enhancers = 3 };
    var m: Menu = .{ .node = .blade_root };
    for (0..10) |_| _ = m.step(&skilltree, .{ .confirm = true });
    try t.expectEqual(@as(u8, 10), m.hold);
    _ = m.step(&skilltree, .{});
    try t.expectEqual(@as(u8, 0), m.hold);
    for (0..10) |_| _ = m.step(&skilltree, .{ .confirm = true });
    _ = m.step(&skilltree, .{ .confirm = true, .dir = .{ 0, -1 } });
    try t.expectEqual(@as(u8, 0), m.hold);
    try t.expect(skilltree.owned.count() == 0);
}

test "a form's branch stays dark until its ring is owned; any ring opens the forms nodes" {
    const t = std.testing;
    var skilltree: Skilltree = .{
        .enhancers = 200,
        .tools = .initMany(std.enums.values(nodes.Tool)),
    };
    try t.expectEqual(Status.dark, status(&skilltree, .claws_1));
    try t.expectEqual(Status.dark, status(&skilltree, .red_eyes));
    try t.expectEqual(Status.no_tool, status(&skilltree, .change_fast));
    try t.expectEqual(Status.buyable, status(&skilltree, .blade_root));
    skilltree.strains.insert(.wolf);
    try t.expectEqual(Status.buyable, status(&skilltree, .claws_1));
    try t.expectEqual(Status.dark, status(&skilltree, .red_eyes));
    try t.expect(status(&skilltree, .change_fast) != .no_tool);
    var m: Menu = .{ .node = .red_eyes };
    try t.expect(m.step(&skilltree, .{ .confirm = true, .confirm_edge = true }).refused);
    try t.expect(!skilltree.owned.contains(.red_eyes));
}

test "refusals name what is missing, once per press, for every node and state" {
    const t = std.testing;
    for (std.enums.values(nodes.Id)) |node| {
        var skilltree: Skilltree = .{
            .enhancers = 0,
            .tools = .initMany(std.enums.values(nodes.Tool)),
            .strains = .full,
        };
        var m: Menu = .{ .node = node };
        const state = status(&skilltree, node);
        const ev = m.step(&skilltree, .{ .confirm = true, .confirm_edge = true });
        try t.expect(state == .locked or state == .too_dear);
        try t.expect(ev.refused);
        try t.expectEqual(@as(?Status, state), m.note);
        const held = m.step(&skilltree, .{ .confirm = true });
        try t.expect(!held.refused);
        try t.expectEqual(@as(u8, 0), m.hold);
    }
}

test "status: every node in every reachable state of its chain" {
    const t = std.testing;
    var skilltree: Skilltree = .{
        .enhancers = 200,
        .tools = .initMany(std.enums.values(nodes.Tool)),
        .strains = .full,
    };
    for (std.enums.values(nodes.Id)) |node| {
        const before = status(&skilltree, node);
        try t.expect(before == .buyable or before == .locked);
        if (before == .buyable) {
            _ = skilltree.buy(node);
            try t.expectEqual(Status.owned, status(&skilltree, node));
        }
    }
    var poor: Skilltree = .{ .enhancers = 0 };
    try t.expectEqual(Status.too_dear, status(&poor, .blade_root));
    try t.expectEqual(Status.locked, status(&poor, .hedgecutter_rule));
    poor.owned.insert(.blade_root);
    poor.enhancers = 1;
    try t.expectEqual(Status.buyable, status(&poor, .hedgecutter_rule));
    poor.tools = .empty;
    try t.expectEqual(Status.dark, status(&poor, .punch_2));
    poor.strains.insert(.cyborg);
    try t.expectEqual(Status.no_tool, status(&poor, .punch_2));
    poor.tools.insert(.overdrive_punch);
    try t.expectEqual(Status.buyable, status(&poor, .punch_2));
}

test "the view glides to the cursor's node without a snap and settles" {
    const t = std.testing;
    var skilltree: Skilltree = .{};
    var m: Menu = .{ .node = .blade_root };
    m.open();
    m.rise_t = open_ticks;
    m.focus = spot_of(.blade_root);
    m.node = .cannon_5;
    const goal = spot_of(.cannon_5);
    var last = std.math.inf(f32);
    var biggest_step: f32 = 0;
    var before = m.focus;
    for (0..120) |_| {
        _ = m.step(&skilltree, .{});
        const left = @abs(goal[0] - m.focus[0]) + @abs(goal[1] - m.focus[1]);
        try t.expect(left <= last);
        last = left;
        const moved = @abs(m.focus[0] - before[0]) + @abs(m.focus[1] - before[1]);
        biggest_step = @max(biggest_step, moved);
        before = m.focus;
    }
    try t.expectEqual(goal, m.focus);
    try t.expectEqual(goal, m.cursor);
    const total = @abs(goal[0] - spot_of(.blade_root)[0]) + @abs(goal[1] - spot_of(.blade_root)[1]);
    try t.expect(biggest_step < total / 4);
}

test "the bloom runs light, then seven stages, then the burst, and the children wake" {
    const t = std.testing;
    var skilltree: Skilltree = .{ .enhancers = 3 };
    var m: Menu = .{ .node = .blade_root };
    for (0..hold_ticks) |_| _ = m.step(&skilltree, .{ .confirm = true, .confirm_edge = true });
    var seen_light = false;
    var top_stage: u3 = 0;
    var woke = false;
    var burst = false;
    while (m.anim) |a| {
        seen_light = seen_light or light_of(a) != null;
        if (stage_of(a)) |s| top_stage = @max(top_stage, s);
        burst = burst or burst_of(a) != null;
        woke = woke or waking(a, .hedgecutter_rule) != null;
        try t.expect((light_of(a) == null) != (stage_of(a) == null));
        _ = m.step(&skilltree, .{});
    }
    try t.expect(seen_light and burst and woke);
    try t.expectEqual(@as(u3, stages - 1), top_stage);
}

test "the rise: eased from the roots, lands on the node, then the slide, input skips it" {
    const t = std.testing;
    var skilltree: Skilltree = .{};
    var m: Menu = .{ .node = .punch_2 };
    m.open();
    const to = spot_of(.blade_root);
    try t.expectEqual(nodes.Id.blade_root, m.node);
    try t.expect(m.rising() and m.slide_of() == 0);
    try t.expectEqual(@as(f32, rise_from_y), m.focus[1]);
    var last = m.focus[1];
    var first_step: f32 = 0;
    var biggest: f32 = 0;
    for (0..rise_ticks) |k| {
        _ = m.step(&skilltree, .{});
        const d = last - m.focus[1];
        try t.expect(d > 0);
        if (k == 0) first_step = d;
        biggest = @max(biggest, d);
        last = m.focus[1];
    }
    try t.expect(first_step < biggest / 2);
    try t.expect(!m.rising() and m.rise_of() == 1);
    try t.expectEqual(to, m.focus);
    try t.expectEqual(@as(f32, 0), m.slide_of());
    for (0..slide_ticks) |_| _ = m.step(&skilltree, .{});
    try t.expectEqual(@as(f32, 1), m.slide_of());
    try t.expectEqual(to, m.focus);

    m.open();
    for (0..5) |_| _ = m.step(&skilltree, .{});
    try t.expect(m.rising());
    _ = m.step(&skilltree, .{ .dir = .{ 1, 0 } });
    try t.expect(!m.rising() and m.slide_of() == 1);
    try t.expectEqual(to, m.focus);
    try t.expect(m.node != .blade_root);

    var fresh: Menu = .{};
    try t.expect(!fresh.rising() and fresh.slide_of() == 1);
}

//! the skill tree menu's state: cursor, view glide, confirm hold, bloom and info line

const std = @import("std");
const ease = @import("engine:ease.zig");
const node = @import("../skilltree/node.zig");
const Spot = @import("../skilltree/Spot.zig");
const Skilltree = @import("../Skilltree.zig");
const fight_form = @import("../fight/form.zig");
const fight_form_wolf = @import("../fight/form/wolf.zig");

const Menu = @This();

pub const hold_ticks = 20;
const light_ticks = 18;
const stage_ticks = 3;
pub const stages = 7;
const bloom_ticks = light_ticks + stages * stage_ticks;
const burst_from = light_ticks + 4 * stage_ticks;
const burst_ticks = 24;
pub const wake_ticks = 10;
pub const anim_ticks = burst_from + burst_ticks;
pub const note_ticks = 150;
pub const rise_ticks = 24;
pub const slide_ticks = 8;
pub const open_ticks = rise_ticks + slide_ticks;
const rise_from_y = 612;
const glide_div = 8;
const cursor_glide = 2;
const settled = 0.05;

// dark: a form's branch before its ring is found (no name, no buds); no_tool: a found thing
// it needs (a tool, or any ring) is missing; small_body: his body has not that level yet
pub const Status = enum { owned, dark, locked, no_tool, small_body, too_dear, buyable };

pub const Anim = struct { node: node.Id, t: u16 = 0 };

selected: node.Id = .blade_root,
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
    bought: ?node.Id = null,
};

pub fn spot_of(node_id: node.Id) [2]f32 {
    const spot = Spot.all.getPtrConst(node_id);
    return .{ @floatFromInt(spot.x), @floatFromInt(spot.y) };
}

pub fn status(skilltree: *const Skilltree, node_id: node.Id) Status {
    const about = node.info(node_id);
    if (!skilltree.branch_open(about.branch)) return .dark;
    if (!skilltree.needs_met(about.needs)) return .no_tool;
    const buy = skilltree.can_buy(node_id);
    switch (buy) {
        .owned => return .owned,
        .locked => return .locked,
        .small_body, .too_dear, .bought => {},
    }
    switch (about.needs) {
        .tool => |tool| if (!skilltree.tools.contains(tool)) return .no_tool,
        .found => if (!skilltree.weapon_found(node_id)) return .no_tool,
        .none, .any_form => {},
    }
    return switch (buy) {
        .small_body => .small_body,
        .too_dear => .too_dear,
        .bought => .buyable,
        .owned, .locked => unreachable,
    };
}

pub fn open(self: *Menu) void {
    self.hold = 0;
    self.note = null;
    self.selected = .blade_root;
    self.cursor = spot_of(self.selected);
    self.focus = .{ self.cursor[0], rise_from_y };
    self.rise_t = 0;
}

pub fn rising(self: *const Menu) bool {
    return self.rise_t < rise_ticks;
}

pub fn rise_of(self: *const Menu) f32 {
    if (self.rise_t >= rise_ticks) return 1;
    return ease.smoothstep(@as(f32, @floatFromInt(self.rise_t)) / rise_ticks);
}

pub fn slide_of(self: *const Menu) f32 {
    if (self.rise_t <= rise_ticks) return 0;
    if (self.rise_t >= open_ticks) return 1;
    return ease.smoothstep(@as(f32, @floatFromInt(self.rise_t - rise_ticks)) / slide_ticks);
}

fn rise(self: *Menu, input: Input) void {
    const pressed = input.dir[0] != 0 or input.dir[1] != 0 or input.confirm;
    if (pressed and self.rise_t < rise_ticks) {
        self.rise_t = open_ticks;
        self.focus = spot_of(self.selected);
        return;
    }
    self.rise_t += 1;
    if (self.rise_t <= rise_ticks) {
        const t = @as(f32, @floatFromInt(self.rise_t)) / rise_ticks;
        const to = spot_of(self.selected);
        self.focus = .{ to[0], rise_from_y + (to[1] - rise_from_y) * ease.smoothstep(t) };
    }
}

pub fn step(self: *Menu, skilltree: *Skilltree, input: Input) Events {
    var events: Events = .{};
    self.ticks +%= 1;
    if (self.rise_t < open_ticks) {
        self.rise(input);
        if (self.rising()) return events;
    }
    self.glide();
    if (self.anim) |*anim| {
        anim.t += 1;
        if (anim.t >= anim_ticks) self.anim = null;
    }
    self.note_t +|= 1;
    if (self.note != null and self.note_t >= note_ticks) self.note = null;

    if (input.dir[0] != 0 or input.dir[1] != 0) {
        if (neighbor(self.selected, input.dir)) |next| {
            self.selected = next;
            events.moved = true;
        }
        self.hold = 0;
        self.note = null;
    }
    if (!input.confirm) {
        self.hold = 0;
        return events;
    }
    const state = status(skilltree, self.selected);
    switch (state) {
        .owned => {},
        .dark, .locked, .no_tool, .small_body, .too_dear => if (input.confirm_edge) {
            self.note = state;
            self.note_t = 0;
            events.refused = true;
        },
        .buyable => if (self.anim == null and !events.moved) {
            self.hold += 1;
            if (self.hold >= hold_ticks) {
                self.hold = 0;
                _ = skilltree.buy(self.selected);
                self.anim = .{ .node = self.selected };
                self.note = null;
                events.bought = self.selected;
            }
        },
    }
    return events;
}

fn glide(self: *Menu) void {
    const target = spot_of(self.selected);
    for (&self.focus, target) |*f, t| {
        f.* += (t - f.*) / glide_div;
        if (@abs(t - f.*) < settled) f.* = t;
    }
    for (&self.cursor, target) |*c, t| {
        c.* += (t - c.*) / cursor_glide;
        if (@abs(t - c.*) < settled) c.* = t;
    }
}

pub fn stage_of(anim: Anim) ?u3 {
    if (anim.t < light_ticks) return null;
    return @intCast(@min((anim.t - light_ticks) / stage_ticks, stages - 1));
}

pub fn light_of(anim: Anim) ?f32 {
    if (anim.t >= light_ticks) return null;
    return @as(f32, @floatFromInt(anim.t)) / light_ticks;
}

pub fn burst_of(anim: Anim) ?f32 {
    if (anim.t < burst_from) return null;
    return @as(f32, @floatFromInt(anim.t - burst_from)) / burst_ticks;
}

pub fn waking(anim: Anim, child: node.Id) ?f32 {
    const about = node.info(child);
    if (about.parent != anim.node and about.alt != anim.node) return null;
    if (anim.t < bloom_ticks or anim.t >= bloom_ticks + wake_ticks) return null;
    return @as(f32, @floatFromInt(anim.t - bloom_ticks)) / wake_ticks;
}

pub fn linked(a: node.Id, b: node.Id) bool {
    const about_a = node.info(a);
    const about_b = node.info(b);
    const a_on_b = about_a.parent == b or about_a.alt == b;
    const b_on_a = about_b.parent == a or about_b.alt == a;
    return a_on_b or b_on_a;
}

const dirs = [4][2]i8{ .{ 0, -1 }, .{ 0, 1 }, .{ -1, 0 }, .{ 1, 0 } };

fn dir_index(dir: [2]i8) ?usize {
    for (dirs, 0..) |candidate, i| if (candidate[0] == dir[0] and candidate[1] == dir[1]) return i;
    return null;
}

const table = blk: {
    @setEvalBranchQuota(1_000_000);
    var out: std.EnumArray(node.Id, [4]?node.Id) = .initUndefined();
    for (std.enums.values(node.Id)) |from| {
        const from_spot = spot_of(from);
        var row: [4]?node.Id = @splat(null);
        for (dirs, 0..) |dir, k| {
            var best: f32 = std.math.inf(f32);
            for (std.enums.values(node.Id)) |to| {
                if (to == from) continue;
                const to_spot = spot_of(to);
                const dx = to_spot[0] - from_spot[0];
                const dy = to_spot[1] - from_spot[1];
                const ux: f32 = @floatFromInt(dir[0]);
                const uy: f32 = @floatFromInt(dir[1]);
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

pub fn neighbor(from: node.Id, dir: [2]i8) ?node.Id {
    const index = dir_index(dir) orelse return null;
    return table.get(from)[index];
}

test "the cursor walks every node from the trunk's first bud" {
    var seen: std.EnumSet(node.Id) = .initOne(.blade_root);
    var todo: [std.enums.values(node.Id).len]node.Id = undefined;
    todo[0] = .blade_root;
    var head: usize = 0;
    var tail: usize = 1;
    while (head < tail) : (head += 1) {
        for (dirs) |dir| if (neighbor(todo[head], dir)) |next| {
            if (seen.contains(next)) continue;
            seen.insert(next);
            todo[tail] = next;
            tail += 1;
        };
    }
    try std.testing.expectEqual(std.enums.values(node.Id).len, seen.count());
}

test "every node has a way on, and a step sideways never lands on itself" {
    for (std.enums.values(node.Id)) |from| {
        var any = false;
        for (dirs) |dir| if (neighbor(from, dir)) |to| {
            any = true;
            try std.testing.expect(to != from);
        };
        try std.testing.expect(any);
    }
    try std.testing.expectEqual(@as(?node.Id, null), neighbor(.blade_root, .{ 1, 1 }));
}

test "a step goes the way pressed, and a node's parent is one step back toward the trunk" {
    for (std.enums.values(node.Id)) |node_id| {
        const parent = node.info(node_id).parent orelse continue;
        const node_spot = spot_of(node_id);
        const parent_spot = spot_of(parent);
        const offset = [2]f32{ parent_spot[0] - node_spot[0], parent_spot[1] - node_spot[1] };
        const away: [2]i8 = if (@abs(offset[0]) > @abs(offset[1]))
            .{ if (parent_spot[0] > node_spot[0]) 1 else -1, 0 }
        else
            .{ 0, if (parent_spot[1] > node_spot[1]) 1 else -1 };
        if (neighbor(node_id, away)) |to| {
            const step_spot = spot_of(to);
            const along = (step_spot[0] - node_spot[0]) * @as(f32, @floatFromInt(away[0])) +
                (step_spot[1] - node_spot[1]) * @as(f32, @floatFromInt(away[1]));
            try std.testing.expect(along > 0);
        }
    }
}

test "the wolf's and the zombie's buds: room, a step from each to its twig's other one and back" {
    const t = std.testing;
    // a bud's box is 26 px wide: nearer than this the two read as one flower
    const room = 30;
    for (std.enums.values(node.Id)) |node_id| {
        const about = node.info(node_id);
        if (about.branch != .wolf and about.branch != .zombie) continue;
        const spot = spot_of(node_id);
        for (std.enums.values(node.Id)) |other| {
            if (other == node_id) continue;
            const to = spot_of(other);
            const far = std.math.hypot(to[0] - spot[0], to[1] - spot[1]);
            if (far < room) {
                std.debug.print("{s} {s} {d}\n", .{ @tagName(node_id), @tagName(other), far });
                return error.TooClose;
            }
        }
        const parent = about.parent orelse continue;
        try t.expect(steps_to(parent, node_id));
        try t.expect(steps_to(node_id, parent));
    }
}

fn steps_to(from: node.Id, to: node.Id) bool {
    for (dirs) |dir| if (neighbor(from, dir) == to) return true;
    return false;
}

test "buying: a held confirm takes the cost on the 20th tick and starts the bloom" {
    const t = std.testing;
    var skilltree: Skilltree = .{ .enhancers = 3 };
    var menu: Menu = .{ .selected = .blade_root };
    const hold: Input = .{ .confirm = true, .confirm_edge = true };
    for (0..hold_ticks - 1) |_| {
        const events = menu.step(&skilltree, hold);
        try t.expectEqual(@as(?node.Id, null), events.bought);
    }
    try t.expectEqual(@as(u16, 3), skilltree.enhancers);
    const events = menu.step(&skilltree, hold);
    try t.expectEqual(@as(?node.Id, .blade_root), events.bought);
    try t.expectEqual(@as(u16, 2), skilltree.enhancers);
    try t.expect(skilltree.owned.contains(.blade_root));
    try t.expect(menu.anim != null);
}

test "buying: letting go resets the hold, moving too" {
    const t = std.testing;
    var skilltree: Skilltree = .{ .enhancers = 3 };
    var menu: Menu = .{ .selected = .blade_root };
    for (0..10) |_| _ = menu.step(&skilltree, .{ .confirm = true });
    try t.expectEqual(@as(u8, 10), menu.hold);
    _ = menu.step(&skilltree, .{});
    try t.expectEqual(@as(u8, 0), menu.hold);
    for (0..10) |_| _ = menu.step(&skilltree, .{ .confirm = true });
    _ = menu.step(&skilltree, .{ .confirm = true, .dir = .{ 0, -1 } });
    try t.expectEqual(@as(u8, 0), menu.hold);
    try t.expect(skilltree.owned.count() == 0);
}

test "a form's branch stays dark until its ring is owned; any ring opens the forms nodes" {
    const t = std.testing;
    var skilltree: Skilltree = .{
        .enhancers = 200,
        .tools = .initMany(std.enums.values(node.Tool)),
    };
    try t.expectEqual(Status.dark, status(&skilltree, .claws_2));
    try t.expectEqual(Status.dark, status(&skilltree, .red_eyes));
    try t.expectEqual(Status.no_tool, status(&skilltree, .change_fast));
    try t.expectEqual(Status.buyable, status(&skilltree, .blade_root));
    skilltree.owned_forms.insert(.wolf);
    try t.expectEqual(Status.buyable, status(&skilltree, .scariness_2));
    try t.expectEqual(Status.small_body, status(&skilltree, .claws_2));
    try t.expectEqual(Status.dark, status(&skilltree, .red_eyes));
    try t.expect(status(&skilltree, .change_fast) != .no_tool);
    var menu: Menu = .{ .selected = .red_eyes };
    try t.expect(menu.step(&skilltree, .{ .confirm = true, .confirm_edge = true }).refused);
    try t.expect(!skilltree.owned.contains(.red_eyes));
}

test "refusals name what is missing, once per press, for every node and state" {
    const t = std.testing;
    for (std.enums.values(node.Id)) |node_id| {
        var skilltree: Skilltree = .{
            .enhancers = 0,
            .tools = .initMany(std.enums.values(node.Tool)),
            .owned_forms = .initMany(fight_form.non_human),
        };
        var menu: Menu = .{ .selected = node_id };
        const state = status(&skilltree, node_id);
        const events = menu.step(&skilltree, .{ .confirm = true, .confirm_edge = true });
        try t.expect(state == .locked or state == .small_body or state == .too_dear);
        try t.expect(events.refused);
        try t.expectEqual(@as(?Status, state), menu.note);
        const held = menu.step(&skilltree, .{ .confirm = true });
        try t.expect(!held.refused);
        try t.expectEqual(@as(u8, 0), menu.hold);
    }
}

test "status: every node in every reachable state of its chain" {
    const t = std.testing;
    var skilltree: Skilltree = .{
        .enhancers = node.total_cost,
        .tools = .initMany(std.enums.values(node.Tool)),
        .owned_forms = .initMany(fight_form.non_human),
    };
    for (std.enums.values(node.Id)) |node_id| {
        const before = status(&skilltree, node_id);
        try t.expect(before == .buyable or before == .locked);
        if (before == .buyable) {
            _ = skilltree.buy(node_id);
            try t.expectEqual(Status.owned, status(&skilltree, node_id));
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
    poor.owned_forms.insert(.cyborg);
    try t.expectEqual(Status.no_tool, status(&poor, .punch_2));
    poor.tools.insert(.overdrive_punch);
    try t.expectEqual(Status.small_body, status(&poor, .punch_2));
    poor.owned.insert(.chassis_2);
    try t.expectEqual(Status.buyable, status(&poor, .punch_2));
}

test "a vampire set's level 2 needs its tool, its level 3 its level 2, both his coat" {
    const t = std.testing;
    const Set = struct { node.Track, ?node.Tool, node.Id, node.Id };
    for ([_]Set{
        .{ .drain, null, .vampire_drain, .drain_3 },
        .{ .swarm, .bat_swarm, .swarm_2, .swarm_3 },
        .{ .vein, .vein_leash, .vein_2, .vein_3 },
        .{ .shadow, .abyss_shadow, .shadow_2, .shadow_3 },
        .{ .forge, .blood_forge, .forge_2, .forge_3 },
    }) |set| {
        const track, const tool, const second, const third = set;
        var skilltree: Skilltree = .{ .enhancers = 5, .owned_forms = .initOne(.vampire) };
        if (tool) |needed| {
            skilltree.tools = .full;
            skilltree.tools.remove(needed);
            try t.expectEqual(Status.no_tool, status(&skilltree, second));
            hold_to_buy(&skilltree, second);
            hold_to_buy(&skilltree, third);
            try t.expectEqual(@as(u3, 1), skilltree.level(track));
            skilltree.tools = .initOne(needed);
        }
        try t.expectEqual(Status.small_body, status(&skilltree, second));
        hold_to_buy(&skilltree, second);
        try t.expectEqual(@as(u16, 5), skilltree.enhancers);
        skilltree.owned.insert(.coat_2);
        try t.expectEqual(Status.locked, status(&skilltree, third));
        for ([_]node.Id{ third, second }) |node_id| hold_to_buy(&skilltree, node_id);
        try t.expectEqual(@as(u3, 2), skilltree.level(track));
        try t.expectEqual(Status.small_body, status(&skilltree, third));
        skilltree.owned.insert(.coat_3);
        hold_to_buy(&skilltree, third);
        try t.expectEqual(@as(u3, 3), skilltree.level(track));
        try t.expectEqual(@as(u16, 0), skilltree.enhancers);
        try t.expectEqual(@as(?node.Id, third), neighbor(second, .{ 0, -1 }));
        try t.expectEqual(@as(?node.Id, second), neighbor(third, .{ 0, 1 }));
    }
}

test "the werewolf: a node of a weapon he has not found stays shut, each weapon buys its own" {
    const t = std.testing;
    const sets = comptime std.enums.values(fight_form_wolf.Set);
    inline for (sets) |set| {
        const second = @field(node.Id, @tagName(set) ++ "_2");
        const third = @field(node.Id, @tagName(set) ++ "_3");
        var skilltree: Skilltree = .{ .enhancers = 4, .owned_forms = .initOne(.wolf) };
        skilltree.beast.set(set, 0);
        try t.expectEqual(Status.no_tool, status(&skilltree, second));
        hold_to_buy(&skilltree, second);
        try t.expectEqual(@as(u16, 4), skilltree.enhancers);
        skilltree.beast.set(set, 1);
        try t.expectEqual(Status.small_body, status(&skilltree, second));
        skilltree.owned.insert(.scariness_2);
        skilltree.owned.insert(.scariness_3);
        for ([_]node.Id{ third, second, third }) |node_id| hold_to_buy(&skilltree, node_id);
        try t.expectEqual(@as(u16, 0), skilltree.enhancers);
        for (sets) |other| {
            const want: u2 = if (other == set) 3 else 1;
            try t.expectEqual(want, skilltree.beast_levels().get(other));
        }
    }
}

fn hold_to_buy(skilltree: *Skilltree, node_id: node.Id) void {
    var menu: Menu = .{ .selected = node_id };
    for (0..hold_ticks) |_| _ = menu.step(skilltree, .{ .confirm = true });
}

test "the view glides to the cursor's node without a snap and settles" {
    const t = std.testing;
    var skilltree: Skilltree = .{};
    var menu: Menu = .{ .selected = .blade_root };
    menu.open();
    menu.rise_t = open_ticks;
    menu.focus = spot_of(.blade_root);
    menu.selected = .fork_3;
    const goal = spot_of(.fork_3);
    var last = std.math.inf(f32);
    var biggest_step: f32 = 0;
    var before = menu.focus;
    for (0..120) |_| {
        _ = menu.step(&skilltree, .{});
        const left = @abs(goal[0] - menu.focus[0]) + @abs(goal[1] - menu.focus[1]);
        try t.expect(left <= last);
        last = left;
        const moved = @abs(menu.focus[0] - before[0]) + @abs(menu.focus[1] - before[1]);
        biggest_step = @max(biggest_step, moved);
        before = menu.focus;
    }
    try t.expectEqual(goal, menu.focus);
    try t.expectEqual(goal, menu.cursor);
    const total = @abs(goal[0] - spot_of(.blade_root)[0]) + @abs(goal[1] - spot_of(.blade_root)[1]);
    try t.expect(biggest_step < total / 4);
}

test "the bloom runs light, then seven stages, then the burst, and the children wake" {
    const t = std.testing;
    var skilltree: Skilltree = .{ .enhancers = 3 };
    var menu: Menu = .{ .selected = .blade_root };
    for (0..hold_ticks) |_| _ = menu.step(&skilltree, .{ .confirm = true, .confirm_edge = true });
    var seen_light = false;
    var top_stage: u3 = 0;
    var woke = false;
    var burst = false;
    while (menu.anim) |anim| {
        seen_light = seen_light or light_of(anim) != null;
        if (stage_of(anim)) |stage| top_stage = @max(top_stage, stage);
        burst = burst or burst_of(anim) != null;
        woke = woke or waking(anim, .hedgecutter_rule) != null;
        try t.expect((light_of(anim) == null) != (stage_of(anim) == null));
        _ = menu.step(&skilltree, .{});
    }
    try t.expect(seen_light);
    try t.expect(burst);
    try t.expect(woke);
    try t.expectEqual(@as(u3, stages - 1), top_stage);
}

test "the rise: eased from the roots, lands on the node, then the slide, input skips it" {
    const t = std.testing;
    var skilltree: Skilltree = .{};
    var menu: Menu = .{ .selected = .punch_2 };
    menu.open();
    const to = spot_of(.blade_root);
    try t.expectEqual(node.Id.blade_root, menu.selected);
    try t.expect(menu.rising() and menu.slide_of() == 0);
    try t.expectEqual(@as(f32, rise_from_y), menu.focus[1]);
    var last = menu.focus[1];
    var first_step: f32 = 0;
    var biggest: f32 = 0;
    for (0..rise_ticks) |k| {
        _ = menu.step(&skilltree, .{});
        const rose = last - menu.focus[1];
        try t.expect(rose > 0);
        if (k == 0) first_step = rose;
        biggest = @max(biggest, rose);
        last = menu.focus[1];
    }
    try t.expect(first_step < biggest / 2);
    try t.expect(!menu.rising() and menu.rise_of() == 1);
    try t.expectEqual(to, menu.focus);
    try t.expectEqual(@as(f32, 0), menu.slide_of());
    for (0..slide_ticks) |_| _ = menu.step(&skilltree, .{});
    try t.expectEqual(@as(f32, 1), menu.slide_of());
    try t.expectEqual(to, menu.focus);

    menu.open();
    for (0..5) |_| _ = menu.step(&skilltree, .{});
    try t.expect(menu.rising());
    _ = menu.step(&skilltree, .{ .dir = .{ 1, 0 } });
    try t.expect(!menu.rising() and menu.slide_of() == 1);
    try t.expectEqual(to, menu.focus);
    try t.expect(menu.selected != .blade_root);

    var fresh: Menu = .{};
    try t.expect(!fresh.rising() and fresh.slide_of() == 1);
}

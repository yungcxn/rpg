//! the skill tree: nodes, branches, costs and what the player has bought

const std = @import("std");
const nodes = @import("tree/nodes.zig");
const Weapon = @import("../fight/combat.zig").Weapon;
const spots_file = @import("tree/spots.zig");
const menu_file = @import("../ui/tree_menu.zig");
const words_file = @import("tree/words.zig");

const Tree = @This();
// FIXME: twelve re-exports of the tree/ files (Node, Branch, Form, Tool, Track, Info,
// info, total_cost, Spot, spots, Menu, words): callers import tree/nodes.zig and the rest
// directly, or the tree.zig + tree/ split keeps only what Tree itself is
pub const Node = nodes.Node;
pub const Branch = nodes.Branch;
pub const Form = nodes.Form;
pub const Tool = nodes.Tool;
pub const Track = nodes.Track;
pub const Info = nodes.Info;
pub const info = nodes.info;
pub const total_cost = nodes.total_cost;
pub const Spot = spots_file.Spot;
pub const spots = spots_file.spots;
pub const Menu = menu_file;
pub const words = words_file;

pub const Owned = std.EnumSet(Node);

// FIXME: a dev switch hard coded on in the rules, so every build starts with all items,
// enhancers, hearts and forms; there are three (this, cards.zig dev_start, Game.dev_items) and
// a test below asserts it stays on: one dev start in dev/, set by a build option or the ctl,
// off by default in a release build
pub const dev_start = true;
pub const world_enhancers = 105;
pub const pieces_per = 4;
pub const heart_cap = 16;
pub const vessel_cap = 200;
pub const vessel_step = 25;
pub const start_health = 6;
pub const start_stamina = 100;

pub const Buy = enum { bought, owned, locked, too_dear };

owned: Owned = .empty,
tools: std.EnumSet(Tool) = .empty,
// the forms whose ring is owned: their branches open, the rest stay blacked out
strains: std.EnumSet(Form) = .empty,
enhancers: u16 = 0,
max_health: u8 = start_health,
heart_pieces: u8 = 0,
stamina_max: u16 = start_stamina,
stamina_pieces: u8 = 0,

pub fn start() Tree {
    var tree: Tree = .{};
    if (dev_start) tree.dev_items();
    return tree;
}

fn dev_items(self: *Tree) void {
    self.enhancers = world_enhancers;
    self.heart_pieces = 0;
    for (0..20) |_| self.add_heart_piece();
    for (0..16) |_| self.add_stamina_piece();
    self.tools = .initMany(std.enums.values(Tool));
    self.strains = .full;
}

// a branch of a form stays blacked out (no name, no nodes) until its ring is owned
pub fn branch_open(self: *const Tree, branch: Branch) bool {
    const strain: Form = switch (branch) {
        .cyborg => .cyborg,
        .vampire => .vampire,
        .werewolf => .werewolf,
        else => return true,
    };
    return self.strains.contains(strain);
}

pub fn needs_met(self: *const Tree, needs: nodes.Needs) bool {
    return switch (needs) {
        .form => |f| self.strains.contains(f),
        .any_form => self.strains.count() > 0,
        else => true,
    };
}

pub fn can_buy(self: *const Tree, node: Node) Buy {
    if (self.owned.contains(node)) return .owned;
    const i = info(node);
    if (i.parent) |p| {
        const alt = if (i.alt) |a| self.owned.contains(a) else false;
        if (!self.owned.contains(p) and !alt) return .locked;
    }
    if (self.enhancers < i.cost) return .too_dear;
    return .bought;
}

pub fn buy(self: *Tree, node: Node) Buy {
    const result = self.can_buy(node);
    if (result != .bought) return result;
    self.enhancers -= info(node).cost;
    self.owned.insert(node);
    return .bought;
}

pub fn add_heart_piece(self: *Tree) void {
    self.heart_pieces += 1;
    if (self.heart_pieces < pieces_per) return;
    self.heart_pieces = 0;
    self.max_health = @min(self.max_health + 2, heart_cap);
}

pub fn add_stamina_piece(self: *Tree) void {
    self.stamina_pieces += 1;
    if (self.stamina_pieces < pieces_per) return;
    self.stamina_pieces = 0;
    self.stamina_max = @min(self.stamina_max + vessel_step, vessel_cap);
}

pub fn level(self: *const Tree, track: Track) u3 {
    var best = nodes.base_level.get(track);
    var it = self.owned.iterator();
    while (it.next()) |node| {
        switch (info(node).unlocks) {
            .level => |l| if (l.track == track) {
                best = @max(best, l.at);
            },
            else => {},
        }
    }
    return best;
}

/// each levelled weapon's twig, its nodes <weapon>_rule (blade level 2) and <weapon>_art (3);
/// null: no levels (scrolls, the forms' own)
pub const twigs = blk: {
    var out: std.EnumArray(Weapon, ?[2]Node) = .initFill(null);
    var count = 0;
    for (std.enums.values(Weapon)) |w| {
        if (!@hasField(Node, @tagName(w) ++ "_rule")) continue;
        out.set(w, .{ @field(Node, @tagName(w) ++ "_rule"), @field(Node, @tagName(w) ++ "_art") });
        count += 1;
    }
    for (std.enums.values(Node)) |node| {
        if (info(node).unlocks == .class_rule) count -= 1;
    }
    if (count != 0) @compileError("a <name>_rule node whose name is no weapon");
    break :blk out;
};

/// a weapon's blade level (kb/design/weapons.txt blade levels): 1, 2 with its rule node, 3 with its
//second; / a weapon without a twig stays 1
pub fn blade_level(self: *const Tree, class: Weapon) u2 {
    return 1 + @as(u2, @intFromBool(self.has_class_rule(class))) +
        @intFromBool(self.has_class_art(class));
}

/// own the class's twig up to that blade level, none past it (tests and ctl level)
pub fn set_blade_level(self: *Tree, class: Weapon, blade: u2) void {
    const twig = twigs.get(class) orelse return;
    self.owned.setPresent(twig[0], blade >= 2);
    self.owned.setPresent(twig[1], blade >= 3);
}

pub fn has_class_rule(self: *const Tree, class: Weapon) bool {
    const twig = twigs.get(class) orelse return false;
    return self.owned.contains(twig[0]);
}

pub fn has_class_art(self: *const Tree, class: Weapon) bool {
    const twig = twigs.get(class) orelse return false;
    return self.owned.contains(twig[1]);
}

fn reaches(owned: Owned, node: Node) bool {
    const i = info(node);
    if (i.parent) |p| return owned.contains(p) or (i.alt != null and owned.contains(i.alt.?));
    return true;
}

test "buying checks the parent, then the cost, and refuses a second time" {
    const t = std.testing;
    var tree: Tree = .{ .enhancers = 4 };
    try t.expectEqual(Buy.locked, tree.buy(.body_a2));
    try t.expectEqual(@as(u16, 4), tree.enhancers);
    try t.expectEqual(Buy.bought, tree.buy(.body_root));
    try t.expectEqual(@as(u16, 3), tree.enhancers);
    try t.expectEqual(Buy.owned, tree.buy(.body_root));
    try t.expectEqual(@as(u16, 3), tree.enhancers);
    try t.expectEqual(Buy.bought, tree.buy(.body_a1));
    try t.expectEqual(Buy.too_dear, tree.buy(.body_tip));
    try t.expectEqual(Buy.bought, tree.buy(.body_a2));
    try t.expectEqual(@as(u16, 0), tree.enhancers);
    try t.expectEqual(Buy.too_dear, tree.buy(.body_tip));
    try t.expect(!tree.owned.contains(.body_tip));
}

test "a tip opens from either twig" {
    const t = std.testing;
    var tree: Tree = .{ .enhancers = 20 };
    _ = tree.buy(.signal_root);
    try t.expectEqual(Buy.locked, tree.buy(.signal_tip));
    _ = tree.buy(.signal_b1);
    try t.expectEqual(Buy.bought, tree.buy(.signal_tip));
}

test "levels read the highest owned node over the base" {
    const t = std.testing;
    var tree: Tree = .{ .enhancers = 20 };
    try t.expectEqual(@as(u3, 1), tree.level(.cannon));
    try t.expectEqual(Buy.locked, tree.buy(.cannon_3));
    try t.expectEqual(Buy.bought, tree.buy(.cannon_2));
    try t.expectEqual(Buy.bought, tree.buy(.cannon_3));
    try t.expectEqual(@as(u3, 3), tree.level(.cannon));
    try t.expectEqual(@as(u3, 0), tree.level(.claws));
    try t.expect(!tree.has_class_rule(.wren));
    try t.expectEqual(@as(u2, 1), tree.blade_level(.wren));
    _ = tree.buy(.blade_root);
    _ = tree.buy(.wren_rule);
    try t.expect(tree.has_class_rule(.wren) and !tree.has_class_art(.wren));
    try t.expectEqual(@as(u2, 2), tree.blade_level(.wren));
    try t.expectEqual(Buy.bought, tree.buy(.wren_art));
    try t.expectEqual(@as(u2, 3), tree.blade_level(.wren));
    try t.expectEqual(@as(u2, 1), tree.blade_level(.hedgecutter));
}

test "pieces combine: 4 a heart, 4 a vessel, with caps" {
    const t = std.testing;
    var tree: Tree = .{};
    for (0..3) |_| tree.add_heart_piece();
    try t.expectEqual(@as(u8, 6), tree.max_health);
    tree.add_heart_piece();
    try t.expectEqual(@as(u8, 8), tree.max_health);
    try t.expectEqual(@as(u8, 0), tree.heart_pieces);
    for (0..40) |_| tree.add_heart_piece();
    try t.expectEqual(@as(u8, heart_cap), tree.max_health);
    for (0..3) |_| tree.add_stamina_piece();
    try t.expectEqual(@as(u16, 100), tree.stamina_max);
    tree.add_stamina_piece();
    try t.expectEqual(@as(u16, 125), tree.stamina_max);
    for (0..40) |_| tree.add_stamina_piece();
    try t.expectEqual(@as(u16, vessel_cap), tree.stamina_max);
}

test "the development start holds every upgrade item" {
    const t = std.testing;
    const tree = start();
    try t.expect(dev_start);
    try t.expectEqual(@as(u16, world_enhancers), tree.enhancers);
    try t.expectEqual(@as(u8, 16), tree.max_health);
    try t.expectEqual(@as(u16, vessel_cap), tree.stamina_max);
    try t.expectEqual(@as(usize, std.enums.values(Tool).len), tree.tools.count());
}

test "the world's count buys the whole tree, parents first" {
    const t = std.testing;
    try t.expect(total_cost <= world_enhancers);
    var tree: Tree = .{ .enhancers = world_enhancers };
    for (std.enums.values(Node)) |node| {
        try t.expect(reaches(tree.owned, node));
        try t.expectEqual(Buy.bought, tree.buy(node));
    }
    try t.expectEqual(@as(usize, std.enums.values(Node).len), tree.owned.count());
    try t.expectEqual(@as(u16, world_enhancers - total_cost), tree.enhancers);
    try t.expectEqual(@as(u3, 5), tree.level(.punch));
}

test "the table: blade is a root plus 14, chains are contiguous, costs sum" {
    const t = std.testing;
    var blade: usize = 0;
    for (std.enums.values(Node)) |node| {
        const i = info(node);
        blade += @intFromBool(i.branch == .blade);
        switch (i.unlocks) {
            .level => |l| if (l.at > nodes.base_level.get(l.track) + 1) {
                const p = info(i.parent.?);
                try t.expectEqual(l.track, p.unlocks.level.track);
                try t.expectEqual(l.at - 1, p.unlocks.level.at);
            },
            else => {},
        }
    }
    try t.expectEqual(@as(usize, 21), blade);
    try t.expectEqual(@as(u32, 102), total_cost);
    try t.expectEqual(@as(usize, 61), std.enums.values(Node).len);
}

test "every node has a spot inside the atlas, on its twig's end" {
    const art = @import("../art/art.zig");
    for (std.enums.values(Node)) |node| {
        const s = spots_file.spots.get(node);
        try std.testing.expect(s.x < art.menu.w * 8 and s.y < art.menu.h);
        try std.testing.expect(s.twig.len >= 2);
        const end = s.twig[s.twig.len - 1];
        try std.testing.expectEqual([2]u16{ s.x, s.y }, end);
    }
}

test {
    _ = spots_file;
    _ = menu_file;
    _ = words_file;
}

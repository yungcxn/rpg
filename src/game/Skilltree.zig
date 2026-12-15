//! the skill tree: nodes, branches, costs and what the player has bought

const std = @import("std");
const skilltree_node = @import("skilltree/node.zig");
const fight_form = @import("fight/form.zig");
const skilltree_spot = @import("skilltree/spot.zig");

const Skilltree = @This();

pub const Owned = std.EnumSet(skilltree_node.Id);

/// the dev start (zig build -Ddev-start, on by default)
const art_base_sheet = @import("art/base/sheet.zig");
const fight_combat = @import("fight/combat.zig");
const fight_hp = @import("fight/hp.zig");
pub const world_enhancers = 105;
pub const pieces_per = 4;
pub const heart_cap = 8 * fight_hp.heart;
pub const start_health = 3 * fight_hp.heart;
pub const start_vessel = 25;
pub const vessel_cap = 145;
pub const vessel_step = 10;

pub const Buy = enum { bought, owned, locked, too_dear };

owned: Owned = .empty,
tools: std.EnumSet(skilltree_node.Tool) = .empty,
// the forms whose ring is owned: their branches open, the rest stay blacked out
owned_forms: std.EnumSet(fight_form.Id) = .empty,
enhancers: u16 = 0,
max_health: u16 = start_health,
heart_pieces: u8 = 0,
vessel: u16 = start_vessel,
vessel_pieces: u8 = 0,

/// a dev run's start (kb/design/code.txt dev mode): every weapon and upgrade
pub fn dev() Skilltree {
    var skilltree: Skilltree = .{};
    skilltree.dev_items();
    return skilltree;
}

fn dev_items(self: *Skilltree) void {
    self.enhancers = world_enhancers;
    self.heart_pieces = 0;
    for (0..20) |_| self.add_heart_piece();
    const vessels = (vessel_cap - start_vessel) / vessel_step;
    for (0..vessels * pieces_per) |_| self.add_vessel_piece();
    self.tools = .initMany(std.enums.values(skilltree_node.Tool));
    self.owned_forms = .initMany(fight_form.non_human);
}

// a branch of a form stays blacked out (no name, no nodes) until its ring is owned
pub fn branch_open(self: *const Skilltree, branch: skilltree_node.Branch) bool {
    const form: fight_form.Id = switch (branch) {
        .cyborg => .cyborg,
        .vampire => .vampire,
        .wolf => .wolf,
        .blade, .body, .signal, .hands, .forms => return true,
    };
    return self.owned_forms.contains(form);
}

pub fn needs_met(self: *const Skilltree, needs: skilltree_node.Needs) bool {
    return switch (needs) {
        .any_form => self.owned_forms.count() > 0,
        .none, .tool => true,
    };
}

pub fn can_buy(self: *const Skilltree, node: skilltree_node.Id) Buy {
    if (self.owned.contains(node)) return .owned;
    const i = skilltree_node.info(node);
    if (i.parent) |p| {
        const alt = if (i.alt) |a| self.owned.contains(a) else false;
        if (!self.owned.contains(p) and !alt) return .locked;
    }
    if (self.enhancers < i.cost) return .too_dear;
    return .bought;
}

pub fn buy(self: *Skilltree, node: skilltree_node.Id) Buy {
    const result = self.can_buy(node);
    if (result != .bought) return result;
    self.enhancers -= skilltree_node.info(node).cost;
    self.owned.insert(node);
    return .bought;
}

pub fn add_heart_piece(self: *Skilltree) void {
    self.heart_pieces += 1;
    if (self.heart_pieces < pieces_per) return;
    self.heart_pieces = 0;
    self.max_health = @min(self.max_health + fight_hp.heart, heart_cap);
}

pub fn add_vessel_piece(self: *Skilltree) void {
    self.vessel_pieces += 1;
    if (self.vessel_pieces < pieces_per) return;
    self.vessel_pieces = 0;
    self.vessel = @min(self.vessel + vessel_step, vessel_cap);
}

pub fn level(self: *const Skilltree, track: skilltree_node.Track) u3 {
    var best = skilltree_node.base_level.get(track);
    var owned_nodes = self.owned.iterator();
    while (owned_nodes.next()) |node| {
        switch (skilltree_node.info(node).unlocks) {
            .level => |unlock| if (unlock.track == track) {
                best = @max(best, unlock.at);
            },
            .rule, .class_rule, .class_art => {},
        }
    }
    return best;
}

/// each levelled weapon's twig, its nodes <weapon>_rule (blade level 2) and <weapon>_art (3);
/// null: no levels (scrolls, the forms' own)
pub const twigs = blk: {
    var out: std.EnumArray(fight_combat.Weapon, ?[2]skilltree_node.Id) = .initFill(null);
    var count = 0;
    for (std.enums.values(fight_combat.Weapon)) |weapon| {
        const name = @tagName(weapon);
        if (!@hasField(skilltree_node.Id, name ++ "_rule")) continue;
        out.set(
            weapon,
            .{ @field(skilltree_node.Id, name ++ "_rule"), @field(skilltree_node.Id, name ++
                "_art") },
        );
        count += 1;
    }
    for (std.enums.values(skilltree_node.Id)) |node| {
        if (skilltree_node.info(node).unlocks == .class_rule) count -= 1;
    }
    if (count != 0) @compileError("a <name>_rule node whose name is no weapon");
    break :blk out;
};

/// a weapon's blade level (kb/design/weapons.txt blade levels): 1, 2 with its rule node, 3 with
/// its second; a weapon without a twig stays 1
pub fn blade_level(self: *const Skilltree, class: fight_combat.Weapon) u2 {
    return 1 + @as(u2, @intFromBool(self.has_class_rule(class))) +
        @intFromBool(self.has_class_art(class));
}

/// own the class's twig up to that blade level, none past it (tests and ctl level)
/// the levels a weapon has over its first: each a tenth more damage (fight_combat.leveled), a look
pub fn blade_gain(self: *const Skilltree, weapon: fight_combat.Weapon) u2 {
    return self.blade_level(weapon) - 1;
}

pub fn set_blade_level(self: *Skilltree, class: fight_combat.Weapon, blade: u2) void {
    const twig = twigs.get(class) orelse return;
    self.owned.setPresent(twig[0], blade >= 2);
    self.owned.setPresent(twig[1], blade >= 3);
}

pub fn has_class_rule(self: *const Skilltree, class: fight_combat.Weapon) bool {
    const twig = twigs.get(class) orelse return false;
    return self.owned.contains(twig[0]);
}

pub fn has_class_art(self: *const Skilltree, class: fight_combat.Weapon) bool {
    const twig = twigs.get(class) orelse return false;
    return self.owned.contains(twig[1]);
}

fn reaches(owned: Owned, node: skilltree_node.Id) bool {
    const about = skilltree_node.info(node);
    const parent = about.parent orelse return true;
    const by_alt = if (about.alt) |alt| owned.contains(alt) else false;
    return owned.contains(parent) or by_alt;
}

test "buying checks the parent, then the cost, and refuses a second time" {
    const t = std.testing;
    var skilltree: Skilltree = .{ .enhancers = 4 };
    try t.expectEqual(Buy.locked, skilltree.buy(.body_a2));
    try t.expectEqual(@as(u16, 4), skilltree.enhancers);
    try t.expectEqual(Buy.bought, skilltree.buy(.body_root));
    try t.expectEqual(@as(u16, 3), skilltree.enhancers);
    try t.expectEqual(Buy.owned, skilltree.buy(.body_root));
    try t.expectEqual(@as(u16, 3), skilltree.enhancers);
    try t.expectEqual(Buy.bought, skilltree.buy(.body_a1));
    try t.expectEqual(Buy.too_dear, skilltree.buy(.body_tip));
    try t.expectEqual(Buy.bought, skilltree.buy(.body_a2));
    try t.expectEqual(@as(u16, 0), skilltree.enhancers);
    try t.expectEqual(Buy.too_dear, skilltree.buy(.body_tip));
    try t.expect(!skilltree.owned.contains(.body_tip));
}

test "a tip opens from either twig" {
    const t = std.testing;
    var skilltree: Skilltree = .{ .enhancers = 20 };
    _ = skilltree.buy(.signal_root);
    try t.expectEqual(Buy.locked, skilltree.buy(.signal_tip));
    _ = skilltree.buy(.signal_b1);
    try t.expectEqual(Buy.bought, skilltree.buy(.signal_tip));
}

test "levels read the highest owned node over the base" {
    const t = std.testing;
    var skilltree: Skilltree = .{ .enhancers = 20 };
    try t.expectEqual(@as(u3, 1), skilltree.level(.cannon));
    try t.expectEqual(Buy.locked, skilltree.buy(.cannon_3));
    try t.expectEqual(Buy.bought, skilltree.buy(.cannon_2));
    try t.expectEqual(Buy.bought, skilltree.buy(.cannon_3));
    try t.expectEqual(@as(u3, 3), skilltree.level(.cannon));
    try t.expectEqual(@as(u3, 0), skilltree.level(.claws));
    try t.expect(!skilltree.has_class_rule(.glowy));
    try t.expectEqual(@as(u2, 1), skilltree.blade_level(.glowy));
    _ = skilltree.buy(.blade_root);
    _ = skilltree.buy(.glowy_rule);
    try t.expect(skilltree.has_class_rule(.glowy) and !skilltree.has_class_art(.glowy));
    try t.expectEqual(@as(u2, 2), skilltree.blade_level(.glowy));
    try t.expectEqual(Buy.bought, skilltree.buy(.glowy_art));
    try t.expectEqual(@as(u2, 3), skilltree.blade_level(.glowy));
    try t.expectEqual(@as(u2, 1), skilltree.blade_level(.hedgecutter));
}

test "pieces combine: 4 a heart, 4 a vessel, with caps" {
    const t = std.testing;
    var skilltree: Skilltree = .{};
    for (0..3) |_| skilltree.add_heart_piece();
    try t.expectEqual(start_health, skilltree.max_health);
    skilltree.add_heart_piece();
    try t.expectEqual(start_health + fight_hp.heart, skilltree.max_health);
    try t.expectEqual(@as(u8, 0), skilltree.heart_pieces);
    for (0..40) |_| skilltree.add_heart_piece();
    try t.expectEqual(heart_cap, skilltree.max_health);
    for (0..3) |_| skilltree.add_vessel_piece();
    try t.expectEqual(@as(u16, start_vessel), skilltree.vessel);
    skilltree.add_vessel_piece();
    try t.expectEqual(@as(u16, start_vessel + vessel_step), skilltree.vessel);
    for (0..60) |_| skilltree.add_vessel_piece();
    try t.expectEqual(@as(u16, vessel_cap), skilltree.vessel);
}

test "the development start holds every upgrade item" {
    const t = std.testing;
    const skilltree = dev();
    try t.expectEqual(@as(u16, world_enhancers), skilltree.enhancers);
    try t.expectEqual(heart_cap, skilltree.max_health);
    try t.expectEqual(@as(u16, vessel_cap), skilltree.vessel);
    try t.expectEqual(
        @as(usize, std.enums.values(skilltree_node.Tool).len),
        skilltree.tools.count(),
    );
}

test "the world's count buys the whole skill tree, parents first" {
    const t = std.testing;
    try t.expect(skilltree_node.total_cost <= world_enhancers);
    var skilltree: Skilltree = .{ .enhancers = world_enhancers };
    for (std.enums.values(skilltree_node.Id)) |node| {
        try t.expect(reaches(skilltree.owned, node));
        try t.expectEqual(Buy.bought, skilltree.buy(node));
    }
    try t.expectEqual(
        @as(usize, std.enums.values(skilltree_node.Id).len),
        skilltree.owned.count(),
    );
    try t.expectEqual(@as(u16, world_enhancers - skilltree_node.total_cost), skilltree.enhancers);
    try t.expectEqual(@as(u3, 5), skilltree.level(.punch));
}

test "the table: blade is a root plus 14, chains are contiguous, costs sum" {
    const t = std.testing;
    var blade: usize = 0;
    for (std.enums.values(skilltree_node.Id)) |node| {
        const i = skilltree_node.info(node);
        blade += @intFromBool(i.branch == .blade);
        switch (i.unlocks) {
            .level => |l| if (l.at > skilltree_node.base_level.get(l.track) + 1) {
                const p = skilltree_node.info(i.parent.?);
                try t.expectEqual(l.track, p.unlocks.level.track);
                try t.expectEqual(l.at - 1, p.unlocks.level.at);
            },
            .rule, .class_rule, .class_art => {},
        }
    }
    try t.expectEqual(@as(usize, 21), blade);
    try t.expectEqual(@as(u32, 102), skilltree_node.total_cost);
    try t.expectEqual(@as(usize, 61), std.enums.values(skilltree_node.Id).len);
}

test "every node has a spot inside the atlas, on its twig's end" {
    for (std.enums.values(skilltree_node.Id)) |node| {
        const s = skilltree_spot.spots.get(node);
        try std.testing.expect(s.x < art_base_sheet.menu.w * 8 and s.y < art_base_sheet.menu.h);
        try std.testing.expect(s.twig.len >= 2);
        const end = s.twig[s.twig.len - 1];
        try std.testing.expectEqual([2]u16{ s.x, s.y }, end);
    }
}

test {
    _ = skilltree_spot;
    _ = @import("ui/SkilltreeMenu.zig");
    _ = @import("ui/skilltree_word.zig");
}

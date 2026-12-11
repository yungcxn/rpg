//! the skill tree: nodes, branches, costs and what the player has bought

const std = @import("std");
const nodes = @import("skilltree/nodes.zig");
const Weapon = @import("fight/combat.zig").Weapon;
const spots_file = @import("skilltree/spots.zig");
const menu_file = @import("ui/skilltree_menu.zig");
const words_file = @import("skilltree/words.zig");

const Skilltree = @This();
const Branch = nodes.Branch;
const Form = nodes.Form;
const Tool = nodes.Tool;
const Track = nodes.Track;
const info = nodes.info;
const total_cost = nodes.total_cost;
const spots = spots_file.spots;
const words = words_file;

pub const Owned = std.EnumSet(nodes.Id);

/// the dev start (zig build -Ddev-start, on by default)
pub const dev_start = @import("build_options").dev_start;
const art_sheet = @import("art/base/sheet.zig");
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

pub fn start() Skilltree {
    var skilltree: Skilltree = .{};
    if (dev_start) skilltree.dev_items();
    return skilltree;
}

fn dev_items(self: *Skilltree) void {
    self.enhancers = world_enhancers;
    self.heart_pieces = 0;
    for (0..20) |_| self.add_heart_piece();
    for (0..16) |_| self.add_stamina_piece();
    self.tools = .initMany(std.enums.values(Tool));
    self.strains = .full;
}

// a branch of a form stays blacked out (no name, no nodes) until its ring is owned
pub fn branch_open(self: *const Skilltree, branch: Branch) bool {
    const strain: Form = switch (branch) {
        .cyborg => .cyborg,
        .vampire => .vampire,
        .wolf => .wolf,
        else => return true,
    };
    return self.strains.contains(strain);
}

pub fn needs_met(self: *const Skilltree, needs: nodes.Needs) bool {
    return switch (needs) {
        .form => |f| self.strains.contains(f),
        .any_form => self.strains.count() > 0,
        else => true,
    };
}

pub fn can_buy(self: *const Skilltree, node: nodes.Id) Buy {
    if (self.owned.contains(node)) return .owned;
    const i = info(node);
    if (i.parent) |p| {
        const alt = if (i.alt) |a| self.owned.contains(a) else false;
        if (!self.owned.contains(p) and !alt) return .locked;
    }
    if (self.enhancers < i.cost) return .too_dear;
    return .bought;
}

pub fn buy(self: *Skilltree, node: nodes.Id) Buy {
    const result = self.can_buy(node);
    if (result != .bought) return result;
    self.enhancers -= info(node).cost;
    self.owned.insert(node);
    return .bought;
}

pub fn add_heart_piece(self: *Skilltree) void {
    self.heart_pieces += 1;
    if (self.heart_pieces < pieces_per) return;
    self.heart_pieces = 0;
    self.max_health = @min(self.max_health + 2, heart_cap);
}

pub fn add_stamina_piece(self: *Skilltree) void {
    self.stamina_pieces += 1;
    if (self.stamina_pieces < pieces_per) return;
    self.stamina_pieces = 0;
    self.stamina_max = @min(self.stamina_max + vessel_step, vessel_cap);
}

pub fn level(self: *const Skilltree, track: Track) u3 {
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
    var out: std.EnumArray(Weapon, ?[2]nodes.Id) = .initFill(null);
    var count = 0;
    for (std.enums.values(Weapon)) |w| {
        if (!@hasField(nodes.Id, @tagName(w) ++ "_rule")) continue;
        out.set(
            w,
            .{ @field(nodes.Id, @tagName(w) ++ "_rule"), @field(nodes.Id, @tagName(w) ++ "_art") },
        );
        count += 1;
    }
    for (std.enums.values(nodes.Id)) |node| {
        if (info(node).unlocks == .class_rule) count -= 1;
    }
    if (count != 0) @compileError("a <name>_rule node whose name is no weapon");
    break :blk out;
};

/// a weapon's blade level (kb/design/weapons.txt blade levels): 1, 2 with its rule node, 3 with its
//second; / a weapon without a twig stays 1
pub fn blade_level(self: *const Skilltree, class: Weapon) u2 {
    return 1 + @as(u2, @intFromBool(self.has_class_rule(class))) +
        @intFromBool(self.has_class_art(class));
}

/// own the class's twig up to that blade level, none past it (tests and ctl level)
pub fn set_blade_level(self: *Skilltree, class: Weapon, blade: u2) void {
    const twig = twigs.get(class) orelse return;
    self.owned.setPresent(twig[0], blade >= 2);
    self.owned.setPresent(twig[1], blade >= 3);
}

pub fn has_class_rule(self: *const Skilltree, class: Weapon) bool {
    const twig = twigs.get(class) orelse return false;
    return self.owned.contains(twig[0]);
}

pub fn has_class_art(self: *const Skilltree, class: Weapon) bool {
    const twig = twigs.get(class) orelse return false;
    return self.owned.contains(twig[1]);
}

fn reaches(owned: Owned, node: nodes.Id) bool {
    const i = info(node);
    if (i.parent) |p| return owned.contains(p) or (i.alt != null and owned.contains(i.alt.?));
    return true;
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
    try t.expect(!skilltree.has_class_rule(.wren));
    try t.expectEqual(@as(u2, 1), skilltree.blade_level(.wren));
    _ = skilltree.buy(.blade_root);
    _ = skilltree.buy(.wren_rule);
    try t.expect(skilltree.has_class_rule(.wren) and !skilltree.has_class_art(.wren));
    try t.expectEqual(@as(u2, 2), skilltree.blade_level(.wren));
    try t.expectEqual(Buy.bought, skilltree.buy(.wren_art));
    try t.expectEqual(@as(u2, 3), skilltree.blade_level(.wren));
    try t.expectEqual(@as(u2, 1), skilltree.blade_level(.hedgecutter));
}

test "pieces combine: 4 a heart, 4 a vessel, with caps" {
    const t = std.testing;
    var skilltree: Skilltree = .{};
    for (0..3) |_| skilltree.add_heart_piece();
    try t.expectEqual(@as(u8, 6), skilltree.max_health);
    skilltree.add_heart_piece();
    try t.expectEqual(@as(u8, 8), skilltree.max_health);
    try t.expectEqual(@as(u8, 0), skilltree.heart_pieces);
    for (0..40) |_| skilltree.add_heart_piece();
    try t.expectEqual(@as(u8, heart_cap), skilltree.max_health);
    for (0..3) |_| skilltree.add_stamina_piece();
    try t.expectEqual(@as(u16, 100), skilltree.stamina_max);
    skilltree.add_stamina_piece();
    try t.expectEqual(@as(u16, 125), skilltree.stamina_max);
    for (0..40) |_| skilltree.add_stamina_piece();
    try t.expectEqual(@as(u16, vessel_cap), skilltree.stamina_max);
}

test "the development start holds every upgrade item" {
    const t = std.testing;
    if (!dev_start) return error.SkipZigTest;
    const skilltree = start();
    try t.expectEqual(@as(u16, world_enhancers), skilltree.enhancers);
    try t.expectEqual(@as(u8, 16), skilltree.max_health);
    try t.expectEqual(@as(u16, vessel_cap), skilltree.stamina_max);
    try t.expectEqual(@as(usize, std.enums.values(Tool).len), skilltree.tools.count());
}

test "the world's count buys the whole skill tree, parents first" {
    const t = std.testing;
    try t.expect(total_cost <= world_enhancers);
    var skilltree: Skilltree = .{ .enhancers = world_enhancers };
    for (std.enums.values(nodes.Id)) |node| {
        try t.expect(reaches(skilltree.owned, node));
        try t.expectEqual(Buy.bought, skilltree.buy(node));
    }
    try t.expectEqual(@as(usize, std.enums.values(nodes.Id).len), skilltree.owned.count());
    try t.expectEqual(@as(u16, world_enhancers - total_cost), skilltree.enhancers);
    try t.expectEqual(@as(u3, 5), skilltree.level(.punch));
}

test "the table: blade is a root plus 14, chains are contiguous, costs sum" {
    const t = std.testing;
    var blade: usize = 0;
    for (std.enums.values(nodes.Id)) |node| {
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
    try t.expectEqual(@as(usize, 61), std.enums.values(nodes.Id).len);
}

test "every node has a spot inside the atlas, on its twig's end" {
    for (std.enums.values(nodes.Id)) |node| {
        const s = spots_file.spots.get(node);
        try std.testing.expect(s.x < art_sheet.menu.w * 8 and s.y < art_sheet.menu.h);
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

//! the skill tree: nodes, branches, costs and what the player has bought

const std = @import("std");
const node = @import("skilltree/node.zig");
const fight_form = @import("fight/form.zig");
const weapon_set = @import("fight/form/vampire/weapon_set.zig");
const fight_form_cyborg = @import("fight/form/cyborg.zig");
const fight_form_zombie = @import("fight/form/zombie.zig");
const fight_form_wolf = @import("fight/form/wolf.zig");
const fight_form_alien = @import("fight/form/alien.zig");
const fight_form_pirate = @import("fight/form/pirate.zig");
const arm_band = @import("art/form/cyborg/arm_band.zig");
const Spot = @import("skilltree/Spot.zig");

const Skilltree = @This();

pub const Owned = std.EnumSet(node.Id);

const base_sheet = @import("art/base/sheet.zig");
const combat = @import("fight/combat.zig");
const hp = @import("fight/hp.zig");
const world_enhancers = 247;
pub const pieces_per = 4;
pub const heart_cap = 8 * hp.heart;
pub const start_health = 3 * hp.heart;
pub const start_vessel = 25;
pub const vessel_cap = 145;
pub const vessel_step = 10;

// small_body: the weapon's level is above his body's (node.zig body_of)
pub const Buy = enum { bought, owned, locked, small_body, too_dear };

owned: Owned = .empty,
// the cyborg's arms he found (how has no item yet), their level is their nodes'
// arms_undrawn: a dev holds the unfinished too
arms: std.EnumSet(arm_band.Arm) = .full,
arms_undrawn: bool = false,
// the werewolf's weapons, 0 not found yet: how one is found has no item, its level is its nodes'
beast: fight_form_wolf.Levels = .initFill(1),
// the alien's, no node of their own yet (alien-morph)
alien: fight_form_alien.Levels = .initFill(1),
tools: std.EnumSet(node.Tool) = .empty,
// the forms whose ring is owned: their branches open, the rest stay blacked out
owned_forms: std.EnumSet(fight_form.Id) = .empty,
enhancers: u16 = 0,
max_health: u16 = start_health,
heart_pieces: u8 = 0,
vessel: u16 = start_vessel,
vessel_pieces: u8 = 0,

/// a dev run's start (kb/design/code.txt dev mode): every weapon and upgrade, the tree bought out
pub fn dev() Skilltree {
    var skilltree: Skilltree = .{};
    skilltree.dev_items();
    return skilltree;
}

fn dev_items(self: *Skilltree) void {
    self.heart_pieces = 0;
    for (0..20) |_| self.add_heart_piece();
    const vessels = (vessel_cap - start_vessel) / vessel_step;
    for (0..vessels * pieces_per) |_| self.add_vessel_piece();
    self.tools = .initMany(std.enums.values(node.Tool));
    self.owned_forms = .initMany(fight_form.non_human);
    self.buy_out();
}

/// every node bought from the world's count
pub fn buy_out(self: *Skilltree) void {
    self.owned = .full;
    self.enhancers = world_enhancers - node.total_cost;
}

/// no node bought, the world's count to spend
pub fn sell_out(self: *Skilltree) void {
    self.owned = .empty;
    self.enhancers = world_enhancers;
}

// a branch of a form stays blacked out (no name, no nodes) until its ring is owned
pub fn branch_open(self: *const Skilltree, branch: node.Branch) bool {
    const form: fight_form.Id = switch (branch) {
        .cyborg => .cyborg,
        .vampire => .vampire,
        .wolf => .wolf,
        .pirate => .pirate,
        .zombie => .zombie,
        .blade, .body, .signal, .hands, .forms => return true,
    };
    return self.owned_forms.contains(form);
}

pub fn needs_met(self: *const Skilltree, needs: node.Needs) bool {
    return switch (needs) {
        .any_form => self.owned_forms.count() > 0,
        .none, .tool, .found => true,
    };
}

pub fn can_buy(self: *const Skilltree, node_id: node.Id) Buy {
    if (self.owned.contains(node_id)) return .owned;
    const i = node.info(node_id);
    if (i.parent) |p| {
        const alt = if (i.alt) |a| self.owned.contains(a) else false;
        if (!self.owned.contains(p) and !alt) return .locked;
    }
    if (node.body_node(node_id)) |body| if (!self.owned.contains(body)) return .small_body;
    if (self.enhancers < i.cost) return .too_dear;
    return .bought;
}

pub fn buy(self: *Skilltree, node_id: node.Id) Buy {
    const result = self.can_buy(node_id);
    if (result != .bought) return result;
    self.enhancers -= node.info(node_id).cost;
    self.owned.insert(node_id);
    return .bought;
}

pub fn add_heart_piece(self: *Skilltree) void {
    self.heart_pieces += 1;
    if (self.heart_pieces < pieces_per) return;
    self.heart_pieces = 0;
    self.max_health = @min(self.max_health + hp.heart, heart_cap);
}

pub fn add_vessel_piece(self: *Skilltree) void {
    self.vessel_pieces += 1;
    if (self.vessel_pieces < pieces_per) return;
    self.vessel_pieces = 0;
    self.vessel = @min(self.vessel + vessel_step, vessel_cap);
}

/// a weapon's is never above his body's, whatever is owned
pub fn level(self: *const Skilltree, track: node.Track) u3 {
    const own = self.own_level(track);
    return if (node.body_of(track)) |body| @min(own, self.own_level(body)) else own;
}

fn own_level(self: *const Skilltree, track: node.Track) u3 {
    const base = node.base_level.getPtrConst(track).*;
    for (track_steps.getPtrConst(track).*) |step| {
        if (self.owned.contains(step.node)) return @max(base, step.at);
    }
    return base;
}

/// the player's own level, 1 to 5 (kb/design/combat.txt player levels): one for the root of the
/// body branch, for each bough done and for the tip, in whichever order they come
pub fn player_level(self: *const Skilltree) u3 {
    return level_with(self.owned);
}

/// his level once `node_id` is bought too
pub fn player_level_after(self: *const Skilltree, node_id: node.Id) u3 {
    return level_with(self.owned.unionWith(.initOne(node_id)));
}

fn level_with(owned: Owned) u3 {
    var out: u3 = 1;
    for (player_steps) |step| out += @intFromBool(step.subsetOf(owned));
    return out;
}

/// the body branch bought up to a level of the player's, none past it (dev)
pub fn set_player_level(self: *Skilltree, to: u3) void {
    for (player_steps, 2..) |step, at| {
        if (at <= to) self.owned.setUnion(step) else self.owned = self.owned.differenceWith(step);
    }
}

const player_steps = [_]Owned{
    .initOne(.body_root),
    .initMany(&.{ .body_a1, .body_a2 }),
    .initMany(&.{ .body_b1, .body_b2 }),
    .initOne(.body_tip),
};

// each track's level nodes, the highest level first
const Step = struct { node: node.Id, at: u3 };
const track_steps = blk: {
    @setEvalBranchQuota(10_000);
    var out: std.EnumArray(node.Track, []const Step) = .initFill(&.{});
    for (std.enums.values(node.Id)) |node_id| switch (node.info(node_id).unlocks) {
        .level => |unlock| {
            const steps = out.get(unlock.track);
            var at = 0;
            while (at < steps.len and steps[at].at >= unlock.at) at += 1;
            const step: Step = .{ .node = node_id, .at = unlock.at };
            out.set(unlock.track, steps[0..at] ++ &[_]Step{step} ++ steps[at..]);
        },
        .rule, .class_rule, .class_art => {},
    };
    const final = out;
    break :blk final;
};

/// each levelled weapon's twig, its nodes <weapon>_rule (blade level 2) and <weapon>_art (3);
/// null: no levels (scrolls, the forms' own)
pub const twigs = blk: {
    var out: std.EnumArray(combat.Weapon, ?[2]node.Id) = .initFill(null);
    var count = 0;
    for (std.enums.values(combat.Weapon)) |weapon| {
        const name = @tagName(weapon);
        if (!@hasField(node.Id, name ++ "_rule")) continue;
        out.set(
            weapon,
            .{ @field(node.Id, name ++ "_rule"), @field(node.Id, name ++
                "_art") },
        );
        count += 1;
    }
    for (std.enums.values(node.Id)) |node_id| {
        if (node.info(node_id).unlocks == .class_rule) count -= 1;
    }
    if (count != 0) @compileError("a <name>_rule node whose name is no weapon");
    break :blk out;
};

/// a weapon's blade level (kb/design/weapons.txt blade levels): 1, 2 with its rule node, 3 with
/// its second; a weapon without a twig stays 1
fn blade_level(self: *const Skilltree, class: combat.Weapon) u2 {
    // a set's level is its track's (kb/design/forms.txt levels: a level opens the hold)
    if (weapon_set.id_of(class)) |set| return @max(1, self.set_level(set));
    if (fight_form_cyborg.arm_of(class)) |arm| return @max(1, self.arm_level(arm));
    if (fight_form_pirate.hat_of(class)) |hat| return self.hat_level(hat);
    if (fight_form_wolf.set_of(class)) |set| return @max(1, self.beast_level(set));
    if (fight_form_alien.set_of(class)) |set| return @max(1, self.alien.get(set));
    if (fight_form_zombie.set_of(class)) |set| return self.zombie_level(set);
    return 1 + @as(u2, @intFromBool(self.has_class_rule(class))) +
        @intFromBool(self.has_class_art(class));
}

/// the vampire's weapon sets by level, 0 the ones whose tool is not found
pub fn vampire_sets(self: *const Skilltree) weapon_set.Levels {
    var out: weapon_set.Levels = undefined;
    for (std.enums.values(weapon_set.Id)) |set| out.set(set, self.set_level(set));
    return out;
}

// the tool a set comes with (none: his from the start) and its levels' track
fn source_of(set: weapon_set.Id) struct { ?node.Tool, node.Track } {
    return switch (set) {
        .slash_drink => .{ null, .drain },
        .batcall => .{ .bat_swarm, .swarm },
        .veinleash => .{ .vein_leash, .vein },
        .shadow => .{ .abyss_shadow, .shadow },
        .bloodslash => .{ .blood_forge, .forge },
    };
}

fn set_level(self: *const Skilltree, set: weapon_set.Id) u2 {
    const tool, const track = source_of(set);
    if (tool) |needed| if (!self.tools.contains(needed)) return 0;
    return @intCast(self.level(track));
}

// 0: its tool not found
fn put_set_level(self: *Skilltree, set: weapon_set.Id, to: u2) void {
    const tool, const track = source_of(set);
    if (tool) |needed| self.tools.setPresent(needed, to > 0);
    self.put_track(track, to);
}

/// a track's nodes owned up to a level, none past it; a weapon's brings his body up to it
pub fn put_track(self: *Skilltree, track: node.Track, to: u3) void {
    if (node.body_of(track)) |body| if (self.level(body) < to) self.put_track(body, to);
    for (std.enums.values(node.Id)) |node_id| switch (node.info(node_id).unlocks) {
        .level => |unlock| if (unlock.track == track) {
            self.owned.setPresent(node_id, unlock.at <= to);
        },
        .rule, .class_rule, .class_art => {},
    };
}

test "the vampire's sets: level 0 without their tool, then their track's, put as a dev asks" {
    var skilltree: Skilltree = .{};
    try std.testing.expectEqual(weapon_set.base, skilltree.vampire_sets());
    for ([_]u2{ 2, 3, 1, 0 }) |want| {
        skilltree.set_blade_level(.bats, want);
        try std.testing.expectEqual(want, skilltree.vampire_sets().get(.batcall));
        try std.testing.expectEqual(@as(u2, 1), skilltree.vampire_sets().get(.slash_drink));
    }
}

test "the werewolf's weapons: 0 not found, then their own nodes' level, his body comes along" {
    const t = std.testing;
    for (std.enums.values(fight_form_wolf.Set)) |set| {
        const class = fight_form_wolf.weapon_of(set);
        var skilltree: Skilltree = .{};
        for ([_]u2{ 2, 3, 1, 0 }, [_]u3{ 2, 3, 3, 3 }) |want, body| {
            skilltree.set_blade_level(class, want);
            var levels: fight_form_wolf.Levels = .initFill(1);
            levels.set(set, want);
            try t.expectEqual(levels, skilltree.beast_levels());
            try t.expectEqual(want -| 1, skilltree.blade_gain(class));
            try t.expectEqual(body, skilltree.level(.scariness));
        }
        skilltree.owned = .full;
        try t.expectEqual(@as(u2, 0), skilltree.beast_levels().get(set));
    }
}

fn arm_track(arm: arm_band.Arm) node.Track {
    return switch (arm) {
        inline else => |each| @field(node.Track, @tagName(each)),
    };
}

fn arm_found(self: *const Skilltree, arm: arm_band.Arm) bool {
    return switch (arm) {
        .saber => self.tools.contains(.beam_saber),
        .punch => self.tools.contains(.overdrive_punch),
        .buster => true,
        .staff, .fangs, .iron, .wheel, .umbrella => self.arms.contains(arm),
        .thrower, .pipe, .drill, .fork => self.arms.contains(arm),
    };
}

/// an arm's weapon level, 0: not found
pub fn arm_level(self: *const Skilltree, arm: arm_band.Arm) u2 {
    return if (self.arm_found(arm)) @intCast(self.level(arm_track(arm))) else 0;
}

/// 0: not found, but for the buster: that one he always has
pub fn put_arm_level(self: *Skilltree, arm: arm_band.Arm, to: u2) void {
    self.arms.setPresent(arm, to > 0);
    if (arm == .saber) self.tools.setPresent(.beam_saber, to > 0);
    if (arm == .punch) self.tools.setPresent(.overdrive_punch, to > 0);
    self.put_track(arm_track(arm), to);
}

test "an arm's level is put as a dev asks and read back" {
    var skilltree: Skilltree = .{};
    for (std.enums.values(arm_band.Arm)) |arm| for ([_]u2{ 2, 3, 1 }) |want| {
        skilltree.set_blade_level(fight_form_cyborg.weapon(arm), want);
        try std.testing.expectEqual(want, skilltree.arm_level(arm));
        try std.testing.expectEqual(want - 1, skilltree.blade_gain(fight_form_cyborg.weapon(arm)));
    };
}

/// the werewolf's weapons by level, 0 the ones not found
pub fn beast_levels(self: *const Skilltree) fight_form_wolf.Levels {
    var out: fight_form_wolf.Levels = undefined;
    for (std.enums.values(fight_form_wolf.Set)) |set| out.set(set, self.beast_level(set));
    return out;
}

fn beast_track(set: fight_form_wolf.Set) node.Track {
    return switch (set) {
        .claws => .claws,
        .night => .night,
        .jaw => .jaw,
        .tree => .tree,
        .bone => .bone,
        .howl => .howl,
        .ring => .ring,
    };
}

fn beast_level(self: *const Skilltree, set: fight_form_wolf.Set) u2 {
    return if (self.beast.get(set) == 0) 0 else @intCast(self.level(beast_track(set)));
}

// 0: not found
fn put_beast_level(self: *Skilltree, set: fight_form_wolf.Set, to: u2) void {
    self.beast.set(set, @min(to, 1));
    self.put_track(beast_track(set), to);
}

/// the pirate's weapons by level: every hat is his with the ring
pub fn hat_levels(self: *const Skilltree) fight_form_pirate.Levels {
    var out: fight_form_pirate.Levels = undefined;
    for (std.enums.values(fight_form_pirate.Hat)) |hat| out.set(hat, self.hat_level(hat));
    return out;
}

fn hat_track(hat: fight_form_pirate.Hat) node.Track {
    return switch (hat) {
        .tricorn => .flag,
        .bicorn => .gun,
        .navy => .anchor,
        .feather => .cutlass,
        .scarf => .captain,
    };
}

fn hat_level(self: *const Skilltree, hat: fight_form_pirate.Hat) u2 {
    return @intCast(self.level(hat_track(hat)));
}

test "the pirate's weapons: their own nodes' level, no body holds them back" {
    const t = std.testing;
    for (std.enums.values(fight_form_pirate.Hat)) |hat| {
        const class = fight_form_pirate.weapon_of(hat);
        var skilltree: Skilltree = .{};
        for ([_]u2{ 2, 3, 1 }) |want| {
            skilltree.set_blade_level(class, want);
            var levels: fight_form_pirate.Levels = .initFill(1);
            levels.set(hat, want);
            try t.expectEqual(levels, skilltree.hat_levels());
            try t.expectEqual(want - 1, skilltree.blade_gain(class));
        }
    }
}

/// the zombie's weapons by level, none above his body's
pub fn zombie_levels(self: *const Skilltree) fight_form_zombie.Levels {
    var out: fight_form_zombie.Levels = undefined;
    for (std.enums.values(fight_form_zombie.Set)) |set| out.set(set, self.zombie_level(set));
    return out;
}

fn zombie_level(self: *const Skilltree, set: fight_form_zombie.Set) u2 {
    return @intCast(self.level(zombie_track(set)));
}

fn zombie_track(set: fight_form_zombie.Set) node.Track {
    return switch (set) {
        inline else => |each| @field(node.Track, @tagName(each)),
    };
}

test "the zombie's weapons: their own nodes' level, his body comes along, the wolf's does not" {
    const t = std.testing;
    for (std.enums.values(fight_form_zombie.Set)) |set| {
        const class = fight_form_zombie.weapon_of(set);
        var skilltree: Skilltree = .{};
        for ([_]u2{ 2, 3, 1 }, [_]u3{ 2, 3, 3 }) |want, body| {
            skilltree.set_blade_level(class, want);
            var levels: fight_form_zombie.Levels = .initFill(1);
            levels.set(set, want);
            try t.expectEqual(levels, skilltree.zombie_levels());
            try t.expectEqual(want - 1, skilltree.blade_gain(class));
            try t.expectEqual(body, skilltree.level(.thorn));
            try t.expectEqual(1, skilltree.level(.scariness));
        }
    }
}

/// the weapon of the werewolf or the cyborg a node levels is found
pub fn weapon_found(self: *const Skilltree, node_id: node.Id) bool {
    const track = node.info(node_id).unlocks.level.track;
    for (std.enums.values(arm_band.Arm)) |arm| {
        if (arm_track(arm) == track) return self.arm_found(arm);
    }
    for (std.enums.values(fight_form_wolf.Set)) |set| {
        if (beast_track(set) == track) return self.beast.get(set) > 0;
    }
    unreachable;
}

/// the levels over the first: each a tenth more damage (fight_combat.leveled) and a look
pub fn blade_gain(self: *const Skilltree, weapon: combat.Weapon) u2 {
    return self.blade_level(weapon) - 1;
}

pub fn set_blade_level(self: *Skilltree, class: combat.Weapon, blade: u2) void {
    if (weapon_set.id_of(class)) |set| return self.put_set_level(set, blade);
    if (fight_form_cyborg.arm_of(class)) |arm| return self.put_arm_level(arm, blade);
    if (fight_form_pirate.hat_of(class)) |hat| return self.put_track(hat_track(hat), blade);
    if (fight_form_wolf.set_of(class)) |set| return self.put_beast_level(set, blade);
    if (fight_form_alien.set_of(class)) |set| return self.alien.set(set, blade);
    if (fight_form_zombie.set_of(class)) |set| return self.put_track(zombie_track(set), blade);
    const twig = twigs.get(class) orelse return;
    self.owned.setPresent(twig[0], blade >= 2);
    self.owned.setPresent(twig[1], blade >= 3);
}

pub fn has_class_rule(self: *const Skilltree, class: combat.Weapon) bool {
    const twig = twigs.get(class) orelse return false;
    return self.owned.contains(twig[0]);
}

pub fn has_class_art(self: *const Skilltree, class: combat.Weapon) bool {
    const twig = twigs.get(class) orelse return false;
    return self.owned.contains(twig[1]);
}

fn reaches(owned: Owned, node_id: node.Id) bool {
    const about = node.info(node_id);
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
    try t.expectEqual(@as(u3, 1), skilltree.level(.buster));
    try t.expectEqual(Buy.locked, skilltree.buy(.buster_3));
    try t.expectEqual(Buy.small_body, skilltree.buy(.buster_2));
    try t.expectEqual(Buy.bought, skilltree.buy(.chassis_2));
    try t.expectEqual(Buy.bought, skilltree.buy(.buster_2));
    try t.expectEqual(Buy.small_body, skilltree.buy(.buster_3));
    try t.expectEqual(Buy.bought, skilltree.buy(.chassis_3));
    try t.expectEqual(Buy.bought, skilltree.buy(.buster_3));
    try t.expectEqual(@as(u3, 3), skilltree.level(.buster));
    try t.expectEqual(@as(u3, 1), skilltree.level(.claws));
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

test "a level is the highest owned of its track's nodes over the base, for every owned subset" {
    for (std.enums.values(node.Track)) |track| {
        var nodes: [8]node.Id = undefined;
        var ats: [8]u3 = undefined;
        var n: usize = 0;
        for (std.enums.values(node.Id)) |node_id| {
            switch (node.info(node_id).unlocks) {
                .level => |unlock| if (unlock.track == track) {
                    nodes[n] = node_id;
                    ats[n] = unlock.at;
                    n += 1;
                },
                .rule, .class_rule, .class_art => {},
            }
        }
        for (0..@as(usize, 1) << @intCast(n)) |mask| {
            var skilltree: Skilltree = .{};
            if (node.body_of(track)) |body| skilltree.put_track(body, 3);
            var want = node.base_level.get(track);
            for (nodes[0..n], ats[0..n], 0..) |node_id, at, k| if (mask >> @intCast(k) & 1 == 1) {
                skilltree.owned.insert(node_id);
                want = @max(want, at);
            };
            try std.testing.expectEqual(want, skilltree.level(track));
        }
    }
}

const Pair = struct { weapon: node.Track, body: node.Track, nodes: [4]node.Id };

// every weapon of a morph whose body has levels, beside that body: the nodes of both
const pairs = blk: {
    @setEvalBranchQuota(10_000);
    var out: []const Pair = &.{};
    for (std.enums.values(node.Track)) |weapon| {
        const body = node.body_of(weapon) orelse continue;
        var nodes: []const node.Id = &.{};
        for ([_]node.Track{ body, weapon }) |track| {
            for (track_steps.get(track)) |step| nodes = nodes ++ .{step.node};
        }
        out = out ++ .{Pair{ .weapon = weapon, .body = body, .nodes = nodes[0..4].* }};
    }
    break :blk out;
};

test "the level rule: in whatever order the tree is bought, no weapon is above his body" {
    const t = std.testing;
    for (pairs) |pair| for (0..4 * 4 * 4 * 4 * 4 * 4) |order| {
        var skilltree: Skilltree = .{ .enhancers = world_enhancers };
        for (0..6) |turn| {
            const node_id = pair.nodes[order >> @intCast(2 * turn) & 3];
            const about = node.info(node_id).unlocks.level;
            const body = skilltree.level(pair.body);
            const above = about.track == pair.weapon and about.at > body;
            const answer = skilltree.buy(node_id);
            if (above) try t.expect(answer == .small_body or answer == .locked);
            if (answer == .small_body) try t.expect(above);
            try t.expect(skilltree.level(pair.weapon) <= skilltree.level(pair.body));
        }
    };
}

test "the level rule: whatever is owned or put, a weapon reads no higher than his body" {
    const t = std.testing;
    for (pairs) |pair| for (0..16) |owned| {
        var skilltree: Skilltree = .{};
        for (pair.nodes, 0..) |node_id, i| {
            skilltree.owned.setPresent(node_id, owned >> @intCast(i) & 1 == 1);
        }
        try t.expect(skilltree.level(pair.weapon) <= skilltree.level(pair.body));
        for ([_]u3{ 3, 1, 2 }) |to| {
            skilltree.put_track(pair.weapon, to);
            try t.expectEqual(to, skilltree.level(pair.weapon));
            skilltree.put_track(pair.body, 1);
            try t.expectEqual(1, skilltree.level(pair.weapon));
        }
    };
}

test "no level node of a form is dead: bought, something in the fight moves" {
    for (std.enums.values(node.Id)) |node_id| {
        const about = node.info(node_id);
        switch (about.branch) {
            .wolf, .vampire, .cyborg, .pirate, .zombie => {},
            .blade, .body, .signal, .hands, .forms => continue,
        }
        var skilltree: Skilltree = .{ .tools = .full };
        if (about.parent) |parent| skilltree.owned.insert(parent);
        if (node.body_of(about.unlocks.level.track)) |body| skilltree.put_track(body, 3);
        const before = moved_by(&skilltree);
        skilltree.owned.insert(node_id);
        const after = moved_by(&skilltree);
        if (std.meta.eql(before, after)) {
            std.debug.print("{s} changes nothing\n", .{@tagName(node_id)});
            return error.DeadNode;
        }
    }
}

// all a fight reads of the levels: his bodies, his coat, his eyes (Game.zig, view/form/vampire.zig)
// and each weapon's gain
fn moved_by(skilltree: *const Skilltree) struct { [5]u3, std.EnumArray(combat.Weapon, u2) } {
    var gains: std.EnumArray(combat.Weapon, u2) = undefined;
    for (std.enums.values(combat.Weapon)) |weapon| {
        gains.set(weapon, skilltree.blade_gain(weapon));
    }
    const own = [5]u3{
        skilltree.level(.chassis),
        skilltree.level(.scariness),
        skilltree.level(.thorn),
        skilltree.level(.coat),
        skilltree.level(.eyes),
    };
    return .{ own, gains };
}

test "pieces combine: 4 a heart, 4 a vessel, with caps" {
    const t = std.testing;
    var skilltree: Skilltree = .{};
    for (0..3) |_| skilltree.add_heart_piece();
    try t.expectEqual(start_health, skilltree.max_health);
    skilltree.add_heart_piece();
    try t.expectEqual(start_health + hp.heart, skilltree.max_health);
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

test "the development start holds every upgrade item and node, sold out it can buy again" {
    const t = std.testing;
    var skilltree = dev();
    try t.expectEqual(Owned.full, skilltree.owned);
    try t.expectEqual(heart_cap, skilltree.max_health);
    try t.expectEqual(@as(u16, vessel_cap), skilltree.vessel);
    try t.expectEqual(
        @as(usize, std.enums.values(node.Tool).len),
        skilltree.tools.count(),
    );
    skilltree.sell_out();
    try t.expectEqual(Buy.bought, skilltree.buy(.blade_root));
}

test "the player's level: a step for the root, for each bough done, for the tip, in any order" {
    const t = std.testing;
    const orders = [_][6]node.Id{
        .{ .body_root, .body_a1, .body_a2, .body_b1, .body_b2, .body_tip },
        .{ .body_root, .body_b1, .body_tip, .body_a1, .body_b2, .body_a2 },
    };
    const levels = [_][6]u3{ .{ 2, 2, 3, 3, 4, 5 }, .{ 2, 2, 3, 3, 4, 5 } };
    for (orders, levels) |order, want| {
        var skilltree: Skilltree = .{ .enhancers = world_enhancers };
        try t.expectEqual(1, skilltree.player_level());
        for (order, want) |node_id, level_now| {
            try t.expectEqual(Buy.bought, skilltree.buy(node_id));
            try t.expectEqual(level_now, skilltree.player_level());
        }
    }
    var set: Skilltree = .{};
    for ([_]u3{ 4, 1, 5, 2, 3 }) |to| {
        set.set_player_level(to);
        try t.expectEqual(to, set.player_level());
    }
}

test "the world's count buys the whole skill tree, parents first" {
    const t = std.testing;
    try t.expect(node.total_cost <= world_enhancers);
    var skilltree: Skilltree = .{ .enhancers = world_enhancers };
    for (std.enums.values(node.Id)) |node_id| {
        try t.expect(reaches(skilltree.owned, node_id));
        try t.expectEqual(Buy.bought, skilltree.buy(node_id));
    }
    try t.expectEqual(
        @as(usize, std.enums.values(node.Id).len),
        skilltree.owned.count(),
    );
    try t.expectEqual(@as(u16, world_enhancers - node.total_cost), skilltree.enhancers);
    try t.expectEqual(@as(u3, 3), skilltree.level(.punch));
}

test "the table: blade is a root plus a twig a bag blade, chains are contiguous, costs sum" {
    const t = std.testing;
    var blade: usize = 0;
    for (std.enums.values(node.Id)) |node_id| {
        const i = node.info(node_id);
        blade += @intFromBool(i.branch == .blade);
        switch (i.unlocks) {
            .level => |l| if (l.at > node.base_level.get(l.track) + 1) {
                const p = node.info(i.parent.?);
                try t.expectEqual(l.track, p.unlocks.level.track);
                try t.expectEqual(l.at - 1, p.unlocks.level.at);
            },
            .rule, .class_rule, .class_art => {},
        }
    }
    try t.expectEqual(@as(usize, 25), blade);
    try t.expectEqual(@as(u32, 247), node.total_cost);
    try t.expectEqual(@as(usize, 132), std.enums.values(node.Id).len);
}

test "every node has a spot inside the atlas, on its twig's end" {
    for (std.enums.values(node.Id)) |node_id| {
        const s = Spot.all.getPtrConst(node_id);
        try std.testing.expect(s.x < base_sheet.menu.w * 8 and s.y < base_sheet.menu.h);
        try std.testing.expect(s.twig.len >= 2);
        const end = s.twig[s.twig.len - 1];
        try std.testing.expectEqual([2]u16{ s.x, s.y }, end);
    }
}

test {
    _ = Spot;
    _ = @import("ui/SkilltreeMenu.zig");
    _ = @import("ui/skilltree_word.zig");
}

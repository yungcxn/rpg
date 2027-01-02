//! ctl commands that set the player: items, upgrades, cards, hits, statuses, class and form

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const node = @import("../../skilltree/node.zig");
const Game = @import("../../Game.zig");
const fight_form_cyborg = @import("../../fight/form/cyborg.zig");
const fight_form_zombie = @import("../../fight/form/zombie.zig");
const system_form_cyborg = @import("../../system/form/cyborg.zig");
const fight_form_wolf = @import("../../fight/form/wolf.zig");
const fight_form_alien = @import("../../fight/form/alien.zig");
const BeadLine = @import("../../fight/form/alien/BeadLine.zig");
const fight_form_alien_shard = @import("../../fight/form/alien/shard.zig");
const fight_form_pirate = @import("../../fight/form/pirate.zig");
const weapon_set = @import("../../fight/form/vampire/weapon_set.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const Skilltree = @import("../../Skilltree.zig");

const Control = @import("../Control.zig");
const game_item = @import("../../item.zig");
const Status = @import("../../entity/Status.zig");
const player_pack = @import("../../art/player/pack.zig");
const Blood = @import("../../player/Blood.zig");
const fight_form = @import("../../fight/form.zig");
const game_fight_status = @import("../../fight/status.zig");

pub fn cmd_give(call: Control.Call) ?[]const u8 {
    const name = call.args.next() orelse "";
    const id = std.meta.stringToEnum(game_item.Id, name) orelse return "err no such item";
    const count = std.fmt.parseInt(u8, call.args.next() orelse "1", 10) catch
        return "err bad count";
    if (!call.game.inventory.add(id, count)) return "err the bag is full";
    if (call.game.inventory.held() != id) call.game.inventory.put_left(id);
    return "ok";
}

/// a form's body, by its track in the tree
pub fn cmd_body(comptime track: node.Track) fn (Control.Call) ?[]const u8 {
    return struct {
        fn run(call: Control.Call) ?[]const u8 {
            const word = call.args.next() orelse "";
            const level = std.fmt.parseInt(u2, word, 10) catch return "err bad level";
            if (level < 1) return "err level 1 to 3";
            call.game.skilltree.put_track(track, level);
            return "ok";
        }
    }.run;
}

pub fn cmd_node(call: Control.Call) ?[]const u8 {
    const node_id = std.meta.stringToEnum(node.Id, call.args.next() orelse "") orelse
        return "err no such node";
    const off = std.mem.eql(u8, call.args.next() orelse "", "off");
    call.game.skilltree.owned.setPresent(node_id, !off);
    return "ok";
}

pub fn cmd_cards(call: Control.Call) ?[]const u8 {
    return Control.own_cards(&call.game.cards, call.args);
}

pub fn cmd_wear(call: Control.Call) ?[]const u8 {
    return Control.wear_card(&call.game.cards, call.args);
}

pub fn cmd_hit(call: Control.Call) ?[]const u8 {
    const damage = std.fmt.parseInt(u16, call.args.next() orelse "", 10) catch return "err bad hit";
    const dx = std.fmt.parseFloat(f32, call.args.next() orelse "8") catch return "err bad dx";
    const dy = std.fmt.parseFloat(f32, call.args.next() orelse "0") catch return "err bad dy";
    const off = fixed.from_floats(.{ dx, dy });
    call.game.mob_hit(damage, call.game.player.feet_middle() + off);
    return "ok";
}

pub fn cmd_status(call: Control.Call) ?[]const u8 {
    const who = call.args.next() orelse "";
    const on_player = std.mem.eql(u8, who, "player");
    const mob = if (on_player) 0 else std.fmt.parseInt(usize, who, 10) catch return "err bad mob";
    if (!on_player and mob >= call.game.mobs.n) return "err no such mob";
    const name = call.args.next() orelse "";
    const count = std.fmt.parseInt(u8, call.args.next() orelse "1", 10) catch
        return "err bad count";
    const carrier: Status.Carrier = if (on_player) .player else .mob(mob);
    if (std.mem.eql(u8, name, "breathless")) {
        call.game.statuses.breath.take(carrier, count * @as(u16, 60));
        return "ok";
    }
    const kind = std.meta.stringToEnum(game_fight_status.Kind, name) orelse
        return "err no such status";
    const rule = Status.rules.get(kind);
    const max = if (on_player) rule.max else Status.max_for(call.game.mobs.kind[mob], kind);
    const ticks = if (on_player)
        rule.ticks
    else
        Status.lasts(call.game.mobs.kind[mob], kind, rule.ticks);
    for (0..count) |_| call.game.statuses.add(carrier, kind, ticks, max);
    return "ok";
}

pub fn cmd_blood(call: Control.Call) ?[]const u8 {
    const stacks = std.fmt.parseInt(u3, call.args.next() orelse "", 10) catch
        return "err bad count";
    if (stacks > Blood.max) return "err too many stacks";
    call.game.player.blood = .{ .stacks = stacks };
    return "ok";
}

pub fn cmd_beads(call: Control.Call) ?[]const u8 {
    const alien = &call.game.player.alien;
    const line = &alien.colony.line;
    const level = alien.held_level();
    line.* = .{};
    while (call.args.next()) |named| {
        const kind = std.meta.stringToEnum(BeadLine.Kind, named) orelse return "err no such bead";
        if (kind == .sting) return "err it has its sting";
        if (line.n == BeadLine.holds[level - 1]) return "err the line is full";
        _ = line.takes(kind, level);
    }
    return "ok";
}

pub fn cmd_shapes(call: Control.Call) ?[]const u8 {
    const alien = &call.game.player.alien;
    const level = alien.held_level();
    alien.shard = .{};
    while (call.args.next()) |named| {
        const shape = std.meta.stringToEnum(fight_form_alien_shard.Shape, named) orelse
            return "err no such shape";
        alien.shard.takes(shape, level);
    }
    return "ok";
}

pub fn cmd_level(call: Control.Call) ?[]const u8 {
    const named = call.args.next() orelse "";
    if (std.mem.eql(u8, named, "player")) return player_level(call);
    const named_weapon = std.meta.stringToEnum(combat.Weapon, named) orelse
        return "err no such class";
    const levels = Skilltree.twigs.get(named_weapon) != null or
        weapon_set.id_of(named_weapon) != null or
        fight_form_cyborg.arm_of(named_weapon) != null or
        fight_form_pirate.hat_of(named_weapon) != null or
        fight_form_wolf.set_of(named_weapon) != null or
        fight_form_alien.set_of(named_weapon) != null or
        fight_form_zombie.set_of(named_weapon) != null;
    if (!levels) return "err no levels";
    const level = std.fmt.parseInt(u2, call.args.next() orelse "", 10) catch return "err bad level";
    if (level == 0) return "err levels 1 to 3";
    call.game.skilltree.set_blade_level(named_weapon, level);
    return "ok";
}

fn player_level(call: Control.Call) []const u8 {
    const level = std.fmt.parseInt(u3, call.args.next() orelse "", 10) catch return "err bad level";
    if (level < 1 or level > player_pack.levels) return "err levels 1 to 5";
    call.game.skilltree.set_player_level(level);
    return "ok";
}

pub fn cmd_tree(call: Control.Call) ?[]const u8 {
    const to = std.meta.stringToEnum(enum { bare, full }, call.args.next() orelse "") orelse
        return "err bare or full";
    switch (to) {
        .bare => call.game.skilltree.sell_out(),
        .full => call.game.skilltree.buy_out(),
    }
    return "ok";
}

pub fn cmd_weapon(call: Control.Call) ?[]const u8 {
    const weapon = std.meta.stringToEnum(combat.Weapon, call.args.next() orelse "") orelse
        return "err no such class";
    if (weapon_set.id_of(weapon)) |set| {
        const skilltree = &call.game.skilltree;
        if (skilltree.vampire_sets().get(set) == 0) skilltree.set_blade_level(weapon, 1);
        call.game.player.sets = .{ .set = set, .levels = skilltree.vampire_sets() };
        return "ok";
    }
    if (fight_form_cyborg.arm_of(weapon)) |arm| {
        const skilltree = &call.game.skilltree;
        skilltree.arms_undrawn = true;
        if (skilltree.arm_level(arm) == 0) skilltree.set_blade_level(weapon, 1);
        call.game.player.arms = .{ .held = arm, .levels = system_form_cyborg.levels(skilltree) };
        return "ok";
    }
    if (fight_form_pirate.hat_of(weapon)) |hat| {
        call.game.player.hats = .{ .set = hat, .levels = call.game.skilltree.hat_levels() };
        return "ok";
    }
    if (fight_form_wolf.set_of(weapon)) |set| {
        call.game.player.beast.held = .{ .set = set, .levels = call.game.skilltree.beast_levels() };
        return "ok";
    }
    if (fight_form_alien.set_of(weapon)) |set| {
        call.game.player.alien.held = .{ .set = set, .levels = call.game.skilltree.alien };
        return "ok";
    }
    if (fight_form_zombie.set_of(weapon)) |set| {
        const skilltree = &call.game.skilltree;
        call.game.player.zombie.held = .{ .set = set, .levels = skilltree.zombie_levels() };
        return "ok";
    }
    // a class the bag holds comes into the right hand, in the slot of the one in hand
    const inventory = &call.game.inventory;
    if (@backingInt(weapon) < class.in_hand) {
        inventory.own(weapon);
        const slots = &inventory.right_hand.slots;
        const slot = std.mem.indexOfScalar(
            ?combat.Weapon,
            slots,
            call.game.player.weapon,
        ) orelse 0;
        if (!inventory.right_hand.holds(weapon)) inventory.put_right_at(weapon, @intCast(slot));
    }
    call.game.player.weapon = weapon;
    return "ok";
}

pub fn cmd_form(call: Control.Call) ?[]const u8 {
    const form = std.meta.stringToEnum(fight_form.Id, call.args.next() orelse "") orelse
        return "err no such form";
    const player = &call.game.player;
    // a change that runs is over: it was another form's, as long as that one's
    if (player.mode == .morph) player.set_mode(.idle);
    player.form = form;
    return "ok";
}

pub fn cmd_fresh(call: Control.Call) ?[]const u8 {
    call.game.* = Game.init_plain();
    return "ok";
}

pub fn cmd_dev(call: Control.Call) ?[]const u8 {
    call.game.* = Game.init();
    return "ok";
}

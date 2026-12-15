//! ctl commands that set the player: items, upgrades, cards, hits, statuses, class and form

const std = @import("std");
const skilltree_node = @import("../../skilltree/node.zig");
const Game = @import("../../Game.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const Skilltree = @import("../../Skilltree.zig");

const Control = @import("../Control.zig");
const item = @import("../../item.zig");
const EntityStatus = @import("../../entity/Status.zig");
const fight_form = @import("../../fight/form.zig");
const fight_status = @import("../../fight/status.zig");

pub fn cmd_give(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    const name = args.next() orelse "";
    const id = std.meta.stringToEnum(item.Id, name) orelse return "err no such item";
    const count = std.fmt.parseInt(u8, args.next() orelse "1", 10) catch return "err bad count";
    if (!game.inventory.add(id, count)) return "err the bag is full";
    if (game.inventory.held() != id) game.inventory.put_left(id);
    return "ok";
}

pub fn cmd_scariness(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    const level = std.fmt.parseInt(u8, args.next() orelse "", 10) catch return "err bad level";
    if (level < 1 or level > 3) return "err level 1 to 3";
    game.skilltree.owned.setPresent(.scariness_2, level >= 2);
    game.skilltree.owned.setPresent(.scariness_3, level >= 3);
    return "ok";
}

pub fn cmd_node(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    const node = std.meta.stringToEnum(skilltree_node.Id, args.next() orelse "") orelse
        return "err no such node";
    const off = std.mem.eql(u8, args.next() orelse "", "off");
    game.skilltree.owned.setPresent(node, !off);
    return "ok";
}

pub fn cmd_cards(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    return Control.own_cards(&game.cards, args);
}

pub fn cmd_wear(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    return Control.wear_card(&game.cards, args);
}

pub fn cmd_hit(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    const damage = std.fmt.parseInt(u16, args.next() orelse "", 10) catch return "err bad hit";
    const dx = std.fmt.parseFloat(f32, args.next() orelse "8") catch return "err bad dx";
    const dy = std.fmt.parseFloat(f32, args.next() orelse "0") catch return "err bad dy";
    const feet = game.player.feet_middle();
    game.mob_hit(damage, .{ feet[0] + dx, feet[1] + dy });
    return "ok";
}

pub fn cmd_status(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    const mob = std.fmt.parseInt(usize, args.next() orelse "", 10) catch return "err bad mob";
    if (mob >= game.mobs.n) return "err no such mob";
    const kind = std.meta.stringToEnum(fight_status.Kind, args.next() orelse "") orelse
        return "err no such status";
    const count = std.fmt.parseInt(u8, args.next() orelse "1", 10) catch return "err bad count";
    const carrier = EntityStatus.Carrier.mob(mob);
    const max = EntityStatus.max_for(game.mobs.kind[mob], kind);
    for (0..count) |_| game.statuses.add(carrier, kind, EntityStatus.rules.get(kind).ticks, max);
    return "ok";
}

pub fn cmd_level(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    const class = std.meta.stringToEnum(fight_combat.Weapon, args.next() orelse "") orelse
        return "err no such class";
    if (Skilltree.twigs.get(class) == null) return "err no levels";
    const level = std.fmt.parseInt(u2, args.next() orelse "", 10) catch return "err bad level";
    if (level == 0) return "err levels 1 to 3";
    game.skilltree.set_blade_level(class, level);
    return "ok";
}

pub fn cmd_weapon(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    const weapon = std.meta.stringToEnum(fight_combat.Weapon, args.next() orelse "") orelse
        return "err no such class";
    // a class the bag holds comes into the right hand, in the slot of the one in hand
    const inventory = &game.inventory;
    if (@backingInt(weapon) < fight_class.in_hand) {
        inventory.own(weapon);
        const slots = &inventory.right.slots;
        const slot = std.mem.indexOfScalar(
            ?fight_combat.Weapon,
            slots,
            game.player.weapon,
        ) orelse 0;
        if (!inventory.right.holds(weapon)) inventory.put_right_at(weapon, @intCast(slot));
    }
    game.player.weapon = weapon;
    return "ok";
}

pub fn cmd_form(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    const form = std.meta.stringToEnum(fight_form.Id, args.next() orelse "") orelse
        return "err no such form";
    game.player.form = form;
    return "ok";
}

pub fn cmd_fresh(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = args;
    _ = view;
    _ = buf;
    game.* = Game.init_plain();
    return "ok";
}

pub fn cmd_dev(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = args;
    _ = view;
    _ = buf;
    game.* = Game.init();
    return "ok";
}

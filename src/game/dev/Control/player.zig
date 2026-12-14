//! ctl commands that set the player: items, upgrades, cards, hits, statuses, class and form

const std = @import("std");
const nodes = @import("../../skilltree/nodes.zig");
const Game = @import("../../Game.zig");
const combat = @import("../../fight/combat.zig");
const Skilltree = @import("../../Skilltree.zig");

const Control = @import("../Control.zig");
const items = @import("../../items.zig");
const Status = @import("../../systems/fight/Status.zig");
const Form = @import("../../player/Form.zig");
const status = @import("../../fight/status.zig");

pub fn cmd_give(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    const name = it.next() orelse "";
    const item = std.meta.stringToEnum(items.Id, name) orelse return "err no such item";
    const n = std.fmt.parseInt(u8, it.next() orelse "1", 10) catch return "err bad count";
    if (!game.inventory.add(item, n)) return "err the bag is full";
    if (game.inventory.held() != item) game.inventory.put_left(item);
    return "ok";
}

pub fn cmd_scariness(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    const n = std.fmt.parseInt(u8, it.next() orelse "", 10) catch return "err bad level";
    if (n < 1 or n > 3) return "err level 1 to 3";
    game.skilltree.owned.setPresent(.scariness_2, n >= 2);
    game.skilltree.owned.setPresent(.scariness_3, n >= 3);
    return "ok";
}

pub fn cmd_node(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    const node = std.meta.stringToEnum(nodes.Id, it.next() orelse "") orelse
        return "err no such node";
    const off = std.mem.eql(u8, it.next() orelse "", "off");
    game.skilltree.owned.setPresent(node, !off);
    return "ok";
}

pub fn cmd_cards(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    return Control.own_cards(&game.cards, it);
}

pub fn cmd_wear(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    return Control.wear_card(&game.cards, it);
}

pub fn cmd_hit(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    const n = std.fmt.parseInt(u16, it.next() orelse "", 10) catch return "err bad hit";
    const dx = std.fmt.parseFloat(f32, it.next() orelse "8") catch return "err bad dx";
    const dy = std.fmt.parseFloat(f32, it.next() orelse "0") catch return "err bad dy";
    const f = game.player.feet_middle();
    game.mob_hit(n, .{ f[0] + dx, f[1] + dy });
    return "ok";
}

pub fn cmd_status(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    const i = std.fmt.parseInt(usize, it.next() orelse "", 10) catch return "err bad mob";
    if (i >= game.mobs.n) return "err no such mob";
    const kind = std.meta.stringToEnum(status.Kind, it.next() orelse "") orelse
        return "err no such status";
    const n = std.fmt.parseInt(u8, it.next() orelse "1", 10) catch return "err bad count";
    const c = Status.Carrier.mob(i);
    const max = Status.max_for(game.mobs.kind[i], kind);
    for (0..n) |_| game.statuses.add(c, kind, Status.rules.get(kind).ticks, max);
    return "ok";
}

pub fn cmd_level(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    const class = std.meta.stringToEnum(combat.Weapon, it.next() orelse "") orelse
        return "err no such class";
    if (Skilltree.twigs.get(class) == null) return "err no levels";
    const n = std.fmt.parseInt(u2, it.next() orelse "", 10) catch return "err bad level";
    if (n == 0) return "err levels 1 to 3";
    game.skilltree.set_blade_level(class, n);
    return "ok";
}

pub fn cmd_weapon(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    const w = std.meta.stringToEnum(combat.Weapon, it.next() orelse "") orelse
        return "err no such class";
    // a class the bag holds comes into the right hand, in the slot of the one in hand
    const inv = &game.inventory;
    if (@backingInt(w) < combat.in_hand) {
        inv.own(w);
        const slots = &inv.right.slots;
        const k = std.mem.indexOfScalar(?combat.Weapon, slots, game.player.weapon) orelse 0;
        if (!inv.right.holds(w)) inv.put_right_at(w, @intCast(k));
    }
    game.player.weapon = w;
    return "ok";
}

pub fn cmd_form(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    const form = std.meta.stringToEnum(Form.FormId, it.next() orelse "") orelse
        return "err no such form";
    game.player.form = form;
    return "ok";
}

pub fn cmd_fresh(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = it;
    _ = v;
    _ = buf;
    game.* = Game.init_plain();
    return "ok";
}

pub fn cmd_dev(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = it;
    _ = v;
    _ = buf;
    game.* = Game.init();
    return "ok";
}

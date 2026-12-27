//! what each item is: a comptime table, the ring of each form, the scroll of each weapon

const std = @import("std");
const combat = @import("../fight/combat.zig");
const class = @import("../fight/class.zig");

const game_item = @import("../item.zig");
const prop = @import("../art/prop.zig");
const fight_form = @import("../fight/form.zig");

pub const Kind = enum { key, consumable };

// where a key item is used: the left hand's quickslots (lantern, rings), the right hand's
// cycle (scrolls beside the blades), or neither
const Hand = enum { none, left, right };

// a ring worn in the active left quickslot: the skill tree branch it opens and the form it allows
// (none: the form does not exist in play yet, the morph key says so)
pub const Ring = struct { form: fight_form.Id };

pub const Light = struct { radius: f32, color: u32 };

// what a consumable held in a left quickslot does when used (system/world/use.zig)
const Effect = enum { none, flare, mend, bait };

// the name and about are each language's (ui/text.zig)
pub const Info = struct {
    icon: u32,
    kind: Kind,
    // most of one consumable a bag slot holds
    stack: u8 = 1,
    // light it gives while held
    light: ?Light = null,
    // hp it gives back when eaten (consumables)
    heals: u16 = 0,
    hand: Hand = .none,
    ring: ?Ring = null,
    // the weapon class a scroll is in the right hand
    scroll: ?combat.Weapon = null,
    effect: Effect = .none,
};

pub const table = std.enums.EnumArray(game_item.Id, Info).init(.{
    .lantern = .{
        .icon = prop.items.lantern,
        .kind = .key,
        .light = .{ .radius = 72, .color = 0xffb060 },
        .hand = .left,
    },
    .apple = .{
        .icon = prop.items.apple,
        .kind = .consumable,
        .stack = 9,
        .heals = 20,
    },
    // from the old vending machine, still fizzy
    .soda = .{
        .icon = prop.items.soda,
        .kind = .consumable,
        .stack = 9,
        .heals = 10,
    },
    .moon_ring = ring(prop.items.moon_ring, .{
        .form = .wolf,
    }),
    .plated_ring = ring(
        prop.items.plated_ring,
        .{ .form = .cyborg },
    ),
    .blood_ring = ring(
        prop.items.blood_ring,
        .{ .form = .vampire },
    ),
    .salt_ring = ring(prop.items.salt_ring, .{
        .form = .pirate,
    }),
    .star_ring = ring(prop.items.star_ring, .{
        .form = .alien,
    }),
    .thorn_ring = ring(prop.items.thorn_ring, .{
        .form = .zombie,
    }),
    .dusk_ring = ring(prop.items.dusk_ring, .{
        .form = .dragon,
    }),
    .thunder_scroll = scroll(.thunder, prop.items.thunder_scroll),
    .fire_scroll = scroll(.fire, prop.items.fire_scroll),
    .hands_scroll = scroll(.glove, prop.items.hands_scroll),
    .scare_em = held(.flare),
    .slowheal = held(.mend),
    .ragebait = held(.bait),
});

// a consumable used from the left hand: it sits in a quickslot, E uses one
fn held(effect: Effect) Info {
    const icon = switch (effect) {
        .flare => prop.items.scare_em,
        .mend => prop.items.slowheal,
        .bait => prop.items.ragebait,
        .none => unreachable,
    };
    return .{
        .icon = icon,
        .kind = .consumable,
        .stack = 9,
        .hand = .left,
        .effect = effect,
    };
}

fn ring(icon: u32, ring_info: Ring) Info {
    return .{ .icon = icon, .kind = .key, .hand = .left, .ring = ring_info };
}

fn scroll(weapon: combat.Weapon, icon: u32) Info {
    return .{
        .icon = icon,
        .kind = .key,
        .hand = .right,
        .scroll = weapon,
    };
}

/// the ring of each form, from the items' table (every form but the human has one: the build
/// fails otherwise)
pub fn ring_of(form: fight_form.Id) ?game_item.Id {
    return rings.get(form);
}

const rings = blk: {
    var by_form: std.EnumArray(fight_form.Id, ?game_item.Id) = .initFill(null);
    for (std.enums.values(game_item.Id)) |id| if (table.get(id).ring) |ring_info| {
        by_form.set(ring_info.form, id);
    };
    for (std.enums.values(fight_form.Id)) |form| {
        if ((by_form.get(form) != null) != (form != .human)) {
            @compileError(@tagName(form) ++ ": only the human has no ring");
        }
    }
    break :blk by_form;
};

pub fn scroll_of(weapon: combat.Weapon) ?game_item.Id {
    return scrolls.get(weapon);
}

const scrolls = blk: {
    var by_weapon: std.EnumArray(combat.Weapon, ?game_item.Id) = .initFill(null);
    for (std.enums.values(game_item.Id)) |id| {
        if (table.get(id).scroll) |weapon| by_weapon.set(weapon, id);
    }
    break :blk by_weapon;
};

comptime {
    for (std.enums.values(game_item.Id)) |id| {
        const about = table.get(id);
        const name = @tagName(id);
        const ring_or_scroll = about.ring != null or about.scroll != null;
        if (ring_or_scroll and about.kind != .key) {
            @compileError(name ++ ": a ring or scroll is a key item");
        }
        if (about.ring != null and about.hand != .left) @compileError(name ++ ": a ring not left");
        if (about.scroll) |weapon| if (!class.is_scroll(weapon) or about.hand != .right) {
            @compileError(name ++ ": a scroll that is no scroll class");
        };
        const left_consumable = about.kind == .consumable and about.hand == .left;
        if ((about.effect != .none) != left_consumable) {
            @compileError(name ++ ": a left hand consumable needs its effect");
        }
    }
}

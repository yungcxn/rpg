//! what each item is: a comptime table, the ring of each strain, the scroll of each weapon

const std = @import("std");
const fight_combat = @import("../fight/combat.zig");
const fight_classes = @import("../fight/classes.zig");
const skilltree_nodes = @import("../skilltree/nodes.zig");

const items = @import("../items.zig");
const art_props = @import("../art/props.zig");
const fight_forms = @import("../fight/forms.zig");

pub const Kind = enum { key, consumable };

// where a key item is used: the left hand's quickslots (lantern, rings), the right hand's
// cycle (scrolls beside the blades), or neither
pub const Hand = enum { none, left, right };

// a ring worn in the active left quickslot: the skill tree branch it opens and the form it allows
// (none: the form does not exist in play yet, the morph key says so)
pub const Ring = struct { strain: skilltree_nodes.Form, form: ?fight_forms.Id };

pub const Light = struct { radius: f32, color: u32 };

// what a consumable held in a left quickslot does when used (systems/world/uses.zig)
pub const Effect = enum { none, flare, mend, bait };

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
    scroll: ?fight_combat.Weapon = null,
    effect: Effect = .none,
};

pub const table = std.enums.EnumArray(items.Id, Info).init(.{
    .lantern = .{
        .icon = art_props.items.lantern,
        .kind = .key,
        .light = .{ .radius = 72, .color = 0xffb060 },
        .hand = .left,
    },
    .apple = .{
        .icon = art_props.items.apple,
        .kind = .consumable,
        .stack = 9,
        .heals = 20,
    },
    // from the old vending machine, still fizzy
    .soda = .{
        .icon = art_props.items.soda,
        .kind = .consumable,
        .stack = 9,
        .heals = 10,
    },
    .moon_ring = ring(art_props.items.moon_ring, .{
        .strain = .wolf,
        .form = .wolf,
    }),
    .plated_ring = ring(
        art_props.items.plated_ring,
        .{ .strain = .cyborg, .form = .cyborg },
    ),
    .blood_ring = ring(
        art_props.items.blood_ring,
        .{ .strain = .vampire, .form = .vampire },
    ),
    .animal_ring = ring(
        art_props.items.animal_ring,
        .{ .strain = .leopard, .form = .leopard },
    ),
    .thunder_scroll = scroll(
        .thunder,
    ),
    .fire_scroll = scroll(.fire),
    .scare_em = held(.flare),
    .slowheal = held(.mend),
    .ragebait = held(.bait),
});

// a consumable used from the left hand: it sits in a quickslot, E uses one
fn held(effect: Effect) Info {
    const icon = switch (effect) {
        .flare => art_props.items.scare_em,
        .mend => art_props.items.slowheal,
        .bait => art_props.items.ragebait,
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

fn scroll(weapon: fight_combat.Weapon) Info {
    const items_art = art_props.items;
    const icon = if (weapon == .thunder) items_art.thunder_scroll else items_art.fire_scroll;
    return .{
        .icon = icon,
        .kind = .key,
        .hand = .right,
        .scroll = weapon,
    };
}

// the ring item of a tree strain
/// the ring of each strain, from the items' table (every strain has one: the build fails
/// otherwise)
pub fn ring_of(strain: skilltree_nodes.Form) items.Id {
    return rings.get(strain);
}

const rings = blk: {
    var by_strain: std.EnumArray(skilltree_nodes.Form, items.Id) = .initUndefined();
    var seen: std.EnumSet(skilltree_nodes.Form) = .empty;
    for (std.enums.values(items.Id)) |item| if (table.get(item).ring) |ring_info| {
        by_strain.set(ring_info.strain, item);
        seen.insert(ring_info.strain);
    };
    const strains = std.enums.values(skilltree_nodes.Form).len;
    if (seen.count() != strains) @compileError("a strain without a ring");
    break :blk by_strain;
};

/// the scroll item of a scroll weapon, null for every other weapon
pub fn scroll_of(weapon: fight_combat.Weapon) ?items.Id {
    return scrolls.get(weapon);
}

const scrolls = blk: {
    var by_weapon: std.EnumArray(fight_combat.Weapon, ?items.Id) = .initFill(null);
    for (std.enums.values(items.Id)) |item| {
        if (table.get(item).scroll) |weapon| by_weapon.set(weapon, item);
    }
    break :blk by_weapon;
};

comptime {
    for (std.enums.values(items.Id)) |item| {
        const about = table.get(item);
        const name = @tagName(item);
        const ring_or_scroll = about.ring != null or about.scroll != null;
        if (ring_or_scroll and about.kind != .key) {
            @compileError(name ++ ": a ring or scroll is a key item");
        }
        if (about.ring != null and about.hand != .left) @compileError(name ++ ": a ring not left");
        if (about.scroll) |weapon| if (!fight_classes.is_scroll(weapon) or about.hand != .right) {
            @compileError(name ++ ": a scroll that is no scroll class");
        };
        const left_consumable = about.kind == .consumable and about.hand == .left;
        if ((about.effect != .none) != left_consumable) {
            @compileError(name ++ ": a left hand consumable needs its effect");
        }
    }
}

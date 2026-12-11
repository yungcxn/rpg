//! what each item is: a comptime table, the ring of each strain, the scroll of each weapon

const std = @import("std");
const combat = @import("../fight/combat.zig");
const nodes = @import("../skilltree/nodes.zig");
const FormId = @import("../player/Form.zig").FormId;

const items = @import("../items.zig");
const art_props = @import("../art/props.zig");

pub const Kind = enum { key, consumable };

// where a key item is used: the left hand's quickslots (lantern, rings), the right hand's
// cycle (scrolls beside the blades), or neither
pub const Hand = enum { none, left, right };

// a ring worn in the active left quickslot: the skill tree branch it opens and the form it allows
// (none: the form does not exist in play yet, the morph key says so)
pub const Ring = struct { strain: nodes.Form, form: ?FormId };

pub const Light = struct { radius: f32, color: u32 };

// what a consumable held in a left quickslot does when used (Game/world/Uses.zig)
pub const Effect = enum { none, flare, mend, bait };

pub const Info = struct {
    name: []const u8,
    // the bag's item line after the name
    about: []const u8,
    icon: u32,
    kind: Kind,
    // most of one consumable a bag slot holds
    stack: u8 = 1,
    // light it gives while held
    light: ?Light = null,
    // half hearts it gives back when eaten (consumables)
    heals: u8 = 0,
    hand: Hand = .none,
    ring: ?Ring = null,
    // the weapon class a scroll is in the right hand
    scroll: ?combat.Weapon = null,
    effect: Effect = .none,
};

pub const table = std.enums.EnumArray(items.Id, Info).init(.{
    .lantern = .{
        .name = "Lantern",
        .about = "Lights the dark.",
        .icon = art_props.items.lantern,
        .kind = .key,
        .light = .{ .radius = 72, .color = 0xffb060 },
        .hand = .left,
    },
    .apple = .{
        .name = "Apple",
        .about = "Heals a heart.",
        .icon = art_props.items.apple,
        .kind = .consumable,
        .stack = 9,
        .heals = 2,
    },
    // from the old vending machine, still fizzy
    .soda = .{
        .name = "Soda",
        .about = "Heals half a heart.",
        .icon = art_props.items.soda,
        .kind = .consumable,
        .stack = 9,
        .heals = 1,
    },
    .moon_ring = ring("Moon-ring", "Worn: change into the wolf.", art_props.items.moon_ring, .{
        .strain = .wolf,
        .form = .wolf,
    }),
    .plated_ring = ring(
        "Plated-ring",
        "Worn: change into the cyborg.",
        art_props.items.plated_ring,
        .{ .strain = .cyborg, .form = .cyborg },
    ),
    .blood_ring = ring(
        "Blood-ring",
        "Worn: change into the vampire.",
        art_props.items.blood_ring,
        .{ .strain = .vampire, .form = .vampire },
    ),
    .animal_ring = ring(
        "Animal-ring",
        "Worn: change into the leopard.",
        art_props.items.animal_ring,
        .{ .strain = .leopard, .form = .leopard },
    ),
    .thunder_scroll = scroll(
        "A Billion Volt",
        "In hand: forked bolts; hold heavy, a strike.",
        .thunder,
    ),
    .fire_scroll = scroll("Back To Ashes", "In hand: fire bursts; hold heavy, a bomb.", .fire),
    .scare_em = held("Scare 'em", "A flare: lights a spot, scares the night off.", .flare),
    .slowheal = held("Slowheal", "Heals three hearts, slowly.", .mend),
    .ragebait = held("Ragebait", "Machines nearby swing at it.", .bait),
});

// a consumable used from the left hand: it sits in a quickslot, E uses one
fn held(name: []const u8, about: []const u8, e: Effect) Info {
    const icon = switch (e) {
        .flare => art_props.items.scare_em,
        .mend => art_props.items.slowheal,
        .bait => art_props.items.ragebait,
        .none => unreachable,
    };
    return .{
        .name = name,
        .about = about,
        .icon = icon,
        .kind = .consumable,
        .stack = 9,
        .hand = .left,
        .effect = e,
    };
}

fn ring(name: []const u8, about: []const u8, icon: u32, r: Ring) Info {
    return .{ .name = name, .about = about, .icon = icon, .kind = .key, .hand = .left, .ring = r };
}

fn scroll(name: []const u8, about: []const u8, w: combat.Weapon) Info {
    const icon = if (w == .thunder) art_props.items.thunder_scroll else art_props.items.fire_scroll;
    return .{
        .name = name,
        .about = about,
        .icon = icon,
        .kind = .key,
        .hand = .right,
        .scroll = w,
    };
}

// the ring item of a tree strain
/// the ring of each strain, from the items' table (every strain has one: the build fails
/// otherwise)
pub fn ring_of(strain: nodes.Form) items.Id {
    return rings.get(strain);
}

const rings = blk: {
    var t: std.EnumArray(nodes.Form, items.Id) = .initUndefined();
    var seen: std.EnumSet(nodes.Form) = .empty;
    for (std.enums.values(items.Id)) |it| if (table.get(it).ring) |r| {
        t.set(r.strain, it);
        seen.insert(r.strain);
    };
    if (seen.count() != std.enums.values(nodes.Form).len) @compileError("a strain without a ring");
    break :blk t;
};

/// the scroll item of a scroll weapon, null for every other weapon
pub fn scroll_of(w: combat.Weapon) ?items.Id {
    return scrolls.get(w);
}

const scrolls = blk: {
    var t: std.EnumArray(combat.Weapon, ?items.Id) = .initFill(null);
    for (std.enums.values(items.Id)) |it| if (table.get(it).scroll) |w| t.set(w, it);
    break :blk t;
};

comptime {
    for (std.enums.values(items.Id)) |it| {
        const i = table.get(it);
        if ((i.ring != null or i.scroll != null) and i.kind != .key)
            @compileError(@tagName(it) ++ ": a ring or scroll is a key item");
        if (i.ring != null and i.hand != .left) @compileError(@tagName(it) ++ ": a ring not left");
        if (i.scroll) |w| if (!combat.is_scroll(w) or i.hand != .right)
            @compileError(@tagName(it) ++ ": a scroll that is no scroll class");
        if ((i.effect != .none) != (i.kind == .consumable and i.hand == .left))
            @compileError(@tagName(it) ++ ": a left hand consumable needs its effect");
    }
}

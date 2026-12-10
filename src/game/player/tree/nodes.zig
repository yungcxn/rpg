//! the tree's branches and nodes as a comptime table with costs

const std = @import("std");

pub const Branch = enum(u4) { blade, body, signal, hands, forms, cyborg, vampire, werewolf };

// FIXME: Class is combat.Weapon's ten blades again under their tree names (hedgecutter is
// .rusty, bridgebreaker .great, wren .saber, reach .spear, shears .daggers, boulderhead .maul,
// fallow .scythe), mapped back by hand in Game.class_of; Form says werewolf where FormId says
// wolf: one name per weapon and form, one enum each (or the tree reads the combat one)
pub const Class = enum(u4) {
    hedgecutter,
    bridgebreaker,
    wren,
    reach,
    shears,
    boulderhead,
    chain,
    moon,
    fallow,
    dreck,
};
pub const Form = enum(u2) { cyborg, vampire, werewolf, leopard };
pub const Tool = enum(u3) { overdrive_punch, beam_saber, bat_swarm, blood_shield, howl };

pub const Track = enum(u4) {
    cannon,
    punch,
    saber,
    scariness,
    howl,
    claws,
    swarm,
    shield,
    eyes,
    drain,
};

pub const Needs = union(enum) { none, class: Class, form: Form, any_form, tool: Tool };

pub const Unlock = union(enum) {
    rule,
    class_rule: Class,
    class_art: Class,
    level: struct { track: Track, at: u3 },
};

pub const Node = enum(u8) {
    blade_root,
    hedgecutter_rule,
    hedgecutter_art,
    bridgebreaker_rule,
    bridgebreaker_art,
    wren_rule,
    wren_art,
    reach_rule,
    reach_art,
    shears_rule,
    shears_art,
    boulderhead_rule,
    boulderhead_art,
    chain_rule,
    chain_art,
    moon_rule,
    moon_art,
    fallow_rule,
    fallow_art,
    dreck_rule,
    dreck_art,
    body_root,
    body_a1,
    body_a2,
    body_b1,
    body_b2,
    body_tip,
    signal_root,
    signal_a1,
    signal_a2,
    signal_b1,
    signal_b2,
    signal_tip,
    hands_root,
    hands_a1,
    hands_a2,
    hands_b1,
    hands_b2,
    hands_tip,
    change_fast,
    change_kept,
    cannon_2,
    cannon_3,
    cannon_4,
    cannon_5,
    punch_2,
    punch_3,
    punch_4,
    punch_5,
    saber_2,
    saber_3,
    red_eyes,
    swarm_2,
    shield_2,
    vampire_drain,
    scariness_2,
    scariness_3,
    howl_2,
    howl_3,
    claws_1,
    claws_2,
};

pub const Info = struct {
    branch: Branch,
    parent: ?Node = null,
    alt: ?Node = null,
    cost: u2,
    needs: Needs = .none,
    unlocks: Unlock = .rule,
};

pub const base_level = std.enums.EnumArray(Track, u3).init(.{
    .cannon = 1,
    .punch = 1,
    .saber = 1,
    .scariness = 1,
    .howl = 1,
    .claws = 0,
    .swarm = 1,
    .shield = 1,
    .eyes = 0,
    .drain = 1,
});

/// each class's twig: its rule node (blade level 2), then its second (level 3)
// FIXME: every row is .c = .{ .c_rule, .c_art }: build it by name at comptime, so a new class
// adds its two nodes and nothing here
pub const twigs: std.EnumArray(Class, [2]Node) = .init(.{
    .hedgecutter = .{ .hedgecutter_rule, .hedgecutter_art },
    .bridgebreaker = .{ .bridgebreaker_rule, .bridgebreaker_art },
    .wren = .{ .wren_rule, .wren_art },
    .reach = .{ .reach_rule, .reach_art },
    .shears = .{ .shears_rule, .shears_art },
    .boulderhead = .{ .boulderhead_rule, .boulderhead_art },
    .chain = .{ .chain_rule, .chain_art },
    .moon = .{ .moon_rule, .moon_art },
    .fallow = .{ .fallow_rule, .fallow_art },
    .dreck = .{ .dreck_rule, .dreck_art },
});

fn class_twig(class: Class, rule: Node) [2]Info {
    const needs: Needs = .{ .class = class };
    return .{
        .{
            .branch = .blade,
            .parent = .blade_root,
            .cost = 1,
            .needs = needs,
            .unlocks = .{ .class_rule = class },
        },
        .{
            .branch = .blade,
            .parent = rule,
            .cost = 2,
            .needs = needs,
            .unlocks = .{ .class_art = class },
        },
    };
}

fn level(track: Track, at: u3, branch: Branch, parent: ?Node, cost: u2, needs: Needs) Info {
    return .{
        .branch = branch,
        .parent = parent,
        .cost = cost,
        .needs = needs,
        .unlocks = .{ .level = .{ .track = track, .at = at } },
    };
}

fn trunk(branch: Branch, root: Node, a1: Node, b1: Node) [6]Info {
    return .{
        .{ .branch = branch, .cost = 1 },
        .{ .branch = branch, .parent = root, .cost = 1 },
        .{ .branch = branch, .parent = a1, .cost = 2 },
        .{ .branch = branch, .parent = root, .cost = 1 },
        .{ .branch = branch, .parent = b1, .cost = 2 },
        .{ .branch = branch, .parent = a1, .alt = b1, .cost = 3 },
    };
}

pub const table = blk: {
    var t: std.enums.EnumArray(Node, Info) = .initUndefined();
    t.set(.blade_root, .{ .branch = .blade, .cost = 1 });
    for (std.enums.values(Class)) |class| {
        const twig = twigs.get(class);
        const pair = class_twig(class, twig[0]);
        t.set(twig[0], pair[0]);
        t.set(twig[1], pair[1]);
    }
    const trunks = [_]struct { Branch, [3]Node }{
        .{ .body, .{ .body_root, .body_a1, .body_b1 } },
        .{ .signal, .{ .signal_root, .signal_a1, .signal_b1 } },
        .{ .hands, .{ .hands_root, .hands_a1, .hands_b1 } },
    };
    for (trunks) |tr| {
        const infos = trunk(tr[0], tr[1][0], tr[1][1], tr[1][2]);
        const first = @backingInt(tr[1][0]);
        for (infos, 0..) |one, i| t.set(@fromBackingInt(@intCast(first + i)), one);
    }
    t.set(.change_fast, .{ .branch = .forms, .cost = 1, .needs = .any_form });
    t.set(.change_kept, .{
        .branch = .forms,
        .parent = .change_fast,
        .cost = 1,
        .needs = .any_form,
    });

    const cyb: Needs = .{ .form = .cyborg };
    const punch: Needs = .{ .tool = .overdrive_punch };
    const saber: Needs = .{ .tool = .beam_saber };
    t.set(.cannon_2, level(.cannon, 2, .cyborg, null, 1, cyb));
    t.set(.cannon_3, level(.cannon, 3, .cyborg, .cannon_2, 2, cyb));
    t.set(.cannon_4, level(.cannon, 4, .cyborg, .cannon_3, 2, cyb));
    t.set(.cannon_5, level(.cannon, 5, .cyborg, .cannon_4, 3, cyb));
    t.set(.punch_2, level(.punch, 2, .cyborg, null, 1, punch));
    t.set(.punch_3, level(.punch, 3, .cyborg, .punch_2, 2, punch));
    t.set(.punch_4, level(.punch, 4, .cyborg, .punch_3, 2, punch));
    t.set(.punch_5, level(.punch, 5, .cyborg, .punch_4, 3, punch));
    t.set(.saber_2, level(.saber, 2, .cyborg, null, 1, saber));
    t.set(.saber_3, level(.saber, 3, .cyborg, .saber_2, 3, saber));

    t.set(.red_eyes, level(.eyes, 1, .vampire, null, 1, .{ .form = .vampire }));
    t.set(.swarm_2, level(.swarm, 2, .vampire, null, 2, .{ .tool = .bat_swarm }));
    t.set(.shield_2, level(.shield, 2, .vampire, null, 2, .{ .tool = .blood_shield }));
    t.set(.vampire_drain, level(.drain, 2, .vampire, null, 2, .{ .form = .vampire }));

    const wolf: Needs = .{ .form = .werewolf };
    const howl: Needs = .{ .tool = .howl };
    t.set(.scariness_2, level(.scariness, 2, .werewolf, null, 1, wolf));
    t.set(.scariness_3, level(.scariness, 3, .werewolf, .scariness_2, 3, wolf));
    t.set(.howl_2, level(.howl, 2, .werewolf, null, 1, howl));
    t.set(.howl_3, level(.howl, 3, .werewolf, .howl_2, 3, howl));
    t.set(.claws_1, level(.claws, 1, .werewolf, null, 1, wolf));
    t.set(.claws_2, level(.claws, 2, .werewolf, .claws_1, 3, wolf));
    break :blk t;
};

pub fn info(node: Node) Info {
    return table.get(node);
}

pub const total_cost = blk: {
    var sum: u32 = 0;
    for (std.enums.values(Node)) |node| sum += table.get(node).cost;
    break :blk sum;
};

comptime {
    for (std.enums.values(Node)) |node| {
        const i = table.get(node);
        for ([_]?Node{ i.parent, i.alt }) |link| {
            if (link) |p| {
                if (@backingInt(p) >= @backingInt(node)) @compileError("parent after child");
                if (table.get(p).branch != i.branch) @compileError("parent in another branch");
            }
        }
        if (i.cost == 0) @compileError("a free node");
        if (i.alt != null and i.parent == null) @compileError("alt without parent");
        switch (i.unlocks) {
            .level => |l| if (l.at <= base_level.get(l.track)) @compileError("level at base"),
            else => {},
        }
    }
}

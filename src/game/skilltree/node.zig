//! the skill tree's branches and nodes as a comptime table with costs

const std = @import("std");

pub const Branch = enum(u4) { blade, body, signal, hands, forms, cyborg, vampire, wolf };

pub const Tool = enum(u3) {
    overdrive_punch,
    beam_saber,
    bat_swarm,
    vein_leash,
    abyss_shadow,
    blood_forge,
};

pub const Track = enum(u5) {
    cannon,
    punch,
    saber,
    scariness,
    claws,
    night,
    jaw,
    tree,
    bone,
    howl,
    ring,
    swarm,
    vein,
    shadow,
    forge,
    coat,
    eyes,
    drain,
};

/// beast: the werewolf's weapon the node levels, found (Skilltree.zig beast)
pub const Needs = union(enum) { none, any_form, tool: Tool, beast };

const Unlock = union(enum) {
    rule,
    class_rule,
    class_art,
    level: struct { track: Track, at: u3 },
};

pub const Id = enum(u8) {
    blade_root,
    hedgecutter_rule,
    hedgecutter_art,
    bridgebreaker_rule,
    bridgebreaker_art,
    glowy_rule,
    glowy_art,
    reach_rule,
    reach_art,
    shears_rule,
    shears_art,
    boulderhead_rule,
    boulderhead_art,
    wellchain_rule,
    wellchain_art,
    moon_rule,
    moon_art,
    fallow_rule,
    fallow_art,
    dreck_rule,
    dreck_art,
    kittygun_rule,
    kittygun_art,
    ebur_rule,
    ebur_art,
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
    vampire_drain,
    drain_3,
    swarm_2,
    swarm_3,
    vein_2,
    vein_3,
    shadow_2,
    shadow_3,
    forge_2,
    forge_3,
    coat_2,
    coat_3,
    scariness_2,
    scariness_3,
    claws_2,
    claws_3,
    night_2,
    night_3,
    jaw_2,
    jaw_3,
    tree_2,
    tree_3,
    bone_2,
    bone_3,
    howl_2,
    howl_3,
    ring_2,
    ring_3,
};

pub const Info = struct {
    branch: Branch,
    parent: ?Id = null,
    alt: ?Id = null,
    cost: u2,
    needs: Needs = .none,
    unlocks: Unlock = .rule,
};

pub const base_level = std.enums.EnumArray(Track, u3).init(.{
    .cannon = 1,
    .punch = 1,
    .saber = 1,
    .scariness = 1,
    .claws = 1,
    .night = 1,
    .jaw = 1,
    .tree = 1,
    .bone = 1,
    .howl = 1,
    .ring = 1,
    .swarm = 1,
    .vein = 1,
    .shadow = 1,
    .forge = 1,
    .coat = 1,
    .eyes = 0,
    .drain = 1,
});

// a weapon's twig (Skilltree.zig twigs): <weapon>_rule (blade level 2) off the root, then
// <weapon>_art
fn twig_info(node: Id) ?Info {
    const name = @tagName(node);
    if (std.mem.endsWith(u8, name, "_rule"))
        return .{ .branch = .blade, .parent = .blade_root, .cost = 1, .unlocks = .class_rule };
    if (!std.mem.endsWith(u8, name, "_art")) return null;
    const rule = @field(Id, name[0 .. name.len - "art".len] ++ "rule");
    return .{ .branch = .blade, .parent = rule, .cost = 2, .unlocks = .class_art };
}

fn level(track: Track, at: u3, branch: Branch, parent: ?Id, cost: u2, needs: Needs) Info {
    return .{
        .branch = branch,
        .parent = parent,
        .cost = cost,
        .needs = needs,
        .unlocks = .{ .level = .{ .track = track, .at = at } },
    };
}

fn trunk(branch: Branch, root: Id, a1: Id, b1: Id) [6]Info {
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
    var by_node: std.enums.EnumArray(Id, Info) = .initUndefined();
    by_node.set(.blade_root, .{ .branch = .blade, .cost = 1 });
    for (std.enums.values(Id)) |node| if (twig_info(node)) |one| by_node.set(node, one);
    const trunks = [_]struct { Branch, [3]Id }{
        .{ .body, .{ .body_root, .body_a1, .body_b1 } },
        .{ .signal, .{ .signal_root, .signal_a1, .signal_b1 } },
        .{ .hands, .{ .hands_root, .hands_a1, .hands_b1 } },
    };
    for (trunks) |row| {
        const branch, const ids = row;
        const infos = trunk(branch, ids[0], ids[1], ids[2]);
        const first = @backingInt(ids[0]);
        for (infos, 0..) |one, i| by_node.set(@fromBackingInt(@intCast(first + i)), one);
    }
    by_node.set(.change_fast, .{ .branch = .forms, .cost = 1, .needs = .any_form });
    by_node.set(.change_kept, .{
        .branch = .forms,
        .parent = .change_fast,
        .cost = 1,
        .needs = .any_form,
    });

    const punch: Needs = .{ .tool = .overdrive_punch };
    const saber: Needs = .{ .tool = .beam_saber };
    by_node.set(.cannon_2, level(.cannon, 2, .cyborg, null, 1, .none));
    by_node.set(.cannon_3, level(.cannon, 3, .cyborg, .cannon_2, 2, .none));
    by_node.set(.cannon_4, level(.cannon, 4, .cyborg, .cannon_3, 2, .none));
    by_node.set(.cannon_5, level(.cannon, 5, .cyborg, .cannon_4, 3, .none));
    by_node.set(.punch_2, level(.punch, 2, .cyborg, null, 1, punch));
    by_node.set(.punch_3, level(.punch, 3, .cyborg, .punch_2, 2, punch));
    by_node.set(.punch_4, level(.punch, 4, .cyborg, .punch_3, 2, punch));
    by_node.set(.punch_5, level(.punch, 5, .cyborg, .punch_4, 3, punch));
    by_node.set(.saber_2, level(.saber, 2, .cyborg, null, 1, saber));
    by_node.set(.saber_3, level(.saber, 3, .cyborg, .saber_2, 3, saber));

    by_node.set(.red_eyes, level(.eyes, 1, .vampire, null, 1, .none));
    by_node.set(.coat_2, level(.coat, 2, .vampire, null, 1, .none));
    by_node.set(.coat_3, level(.coat, 3, .vampire, .coat_2, 3, .none));
    const sets = [_]struct { Track, [2]Id, Needs }{
        .{ .drain, .{ .vampire_drain, .drain_3 }, .none },
        .{ .swarm, .{ .swarm_2, .swarm_3 }, .{ .tool = .bat_swarm } },
        .{ .vein, .{ .vein_2, .vein_3 }, .{ .tool = .vein_leash } },
        .{ .shadow, .{ .shadow_2, .shadow_3 }, .{ .tool = .abyss_shadow } },
        .{ .forge, .{ .forge_2, .forge_3 }, .{ .tool = .blood_forge } },
    };
    for (sets) |set| {
        const track, const ids, const needs = set;
        by_node.set(ids[0], level(track, 2, .vampire, null, 2, needs));
        by_node.set(ids[1], level(track, 3, .vampire, ids[0], 3, needs));
    }

    by_node.set(.scariness_2, level(.scariness, 2, .wolf, null, 1, .none));
    by_node.set(.scariness_3, level(.scariness, 3, .wolf, .scariness_2, 3, .none));
    const beast = [_]struct { Track, [2]Id }{
        .{ .claws, .{ .claws_2, .claws_3 } },
        .{ .night, .{ .night_2, .night_3 } },
        .{ .jaw, .{ .jaw_2, .jaw_3 } },
        .{ .tree, .{ .tree_2, .tree_3 } },
        .{ .bone, .{ .bone_2, .bone_3 } },
        .{ .howl, .{ .howl_2, .howl_3 } },
        .{ .ring, .{ .ring_2, .ring_3 } },
    };
    for (beast) |weapon| {
        const track, const ids = weapon;
        by_node.set(ids[0], level(track, 2, .wolf, null, 1, .beast));
        by_node.set(ids[1], level(track, 3, .wolf, ids[0], 3, .beast));
    }
    break :blk by_node;
};

pub fn info(node: Id) Info {
    // getPtrConst: EnumArray.get takes the table by value, a copy of every node a call
    return table.getPtrConst(node).*;
}

pub const total_cost = blk: {
    var sum: u32 = 0;
    for (std.enums.values(Id)) |node| sum += table.get(node).cost;
    break :blk sum;
};

comptime {
    for (std.enums.values(Id)) |node| {
        const about = table.get(node);
        for ([_]?Id{ about.parent, about.alt }) |link| {
            if (link) |linked| {
                if (@backingInt(linked) >= @backingInt(node)) @compileError("parent after child");
                if (table.get(linked).branch != about.branch) {
                    @compileError("parent in another branch");
                }
            }
        }
        if (about.cost == 0) @compileError("a free node");
        if (about.alt != null and about.parent == null) @compileError("alt without parent");
        switch (about.unlocks) {
            .level => |unlock| {
                if (unlock.at <= base_level.get(unlock.track)) @compileError("level at base");
            },
            .rule, .class_rule, .class_art => {},
        }
    }
}

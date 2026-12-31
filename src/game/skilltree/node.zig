//! the skill tree's branches and nodes as a comptime table with costs

const std = @import("std");

pub const Branch = enum(u4) {
    blade,
    body,
    signal,
    hands,
    forms,
    cyborg,
    vampire,
    wolf,
    pirate,
    zombie,
};

pub const Tool = enum(u3) {
    overdrive_punch,
    beam_saber,
    bat_swarm,
    vein_leash,
    abyss_shadow,
    blood_forge,
};

pub const Track = enum(u6) {
    chassis,
    saber,
    buster,
    punch,
    staff,
    fangs,
    iron,
    wheel,
    umbrella,
    thrower,
    pipe,
    drill,
    fork,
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
    flag,
    gun,
    anchor,
    cutlass,
    captain,
    thorn,
    sword,
    door,
    shovel,
    telly,
    arm,
    irons,
    gallows,
    candelabra,
    plough,
    casket,
};

/// the track of the body that carries a weapon's levels: none of them is above the body's own
/// (kb/design/forms.txt the level rule); null: a body itself, or no weapon
pub fn body_of(track: Track) ?Track {
    return switch (track) {
        .saber, .buster, .punch, .staff, .fangs, .iron => .chassis,
        .wheel, .umbrella, .thrower, .pipe, .drill, .fork => .chassis,
        .drain, .swarm, .vein, .shadow, .forge => .coat,
        .claws, .night, .jaw, .tree, .bone, .howl, .ring => .scariness,
        .sword, .door, .shovel, .telly, .arm, .irons => .thorn,
        .gallows, .candelabra, .plough, .casket => .thorn,
        .chassis, .coat, .scariness, .thorn, .eyes => null,
        // his body has no levels
        .flag, .gun, .anchor, .cutlass, .captain => null,
    };
}

/// found: the weapon the node levels is found (Skilltree.zig weapon_found)
pub const Needs = union(enum) { none, any_form, tool: Tool, found };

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
    chassis_2,
    chassis_3,
    saber_2,
    saber_3,
    buster_2,
    buster_3,
    punch_2,
    punch_3,
    staff_2,
    staff_3,
    fangs_2,
    fangs_3,
    iron_2,
    iron_3,
    wheel_2,
    wheel_3,
    umbrella_2,
    umbrella_3,
    thrower_2,
    thrower_3,
    pipe_2,
    pipe_3,
    drill_2,
    drill_3,
    fork_2,
    fork_3,
    red_eyes,
    coat_2,
    coat_3,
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
    flag_2,
    flag_3,
    gun_2,
    gun_3,
    anchor_2,
    anchor_3,
    cutlass_2,
    cutlass_3,
    captain_2,
    captain_3,
    thorn_2,
    thorn_3,
    sword_2,
    sword_3,
    door_2,
    door_3,
    shovel_2,
    shovel_3,
    telly_2,
    telly_3,
    arm_2,
    arm_3,
    irons_2,
    irons_3,
    gallows_2,
    gallows_3,
    candelabra_2,
    candelabra_3,
    plough_2,
    plough_3,
    casket_2,
    casket_3,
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
    .chassis = 1,
    .saber = 1,
    .buster = 1,
    .punch = 1,
    .staff = 1,
    .fangs = 1,
    .iron = 1,
    .wheel = 1,
    .umbrella = 1,
    .thrower = 1,
    .pipe = 1,
    .drill = 1,
    .fork = 1,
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
    .flag = 1,
    .gun = 1,
    .anchor = 1,
    .cutlass = 1,
    .captain = 1,
    .thorn = 1,
    .sword = 1,
    .door = 1,
    .shovel = 1,
    .telly = 1,
    .arm = 1,
    .irons = 1,
    .gallows = 1,
    .candelabra = 1,
    .plough = 1,
    .casket = 1,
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
    @setEvalBranchQuota(4000);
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

    by_node.set(.chassis_2, level(.chassis, 2, .cyborg, null, 1, .none));
    by_node.set(.chassis_3, level(.chassis, 3, .cyborg, .chassis_2, 3, .none));
    const saber: Needs = .{ .tool = .beam_saber };
    const punch: Needs = .{ .tool = .overdrive_punch };
    const arms = [_]struct { Track, [2]Id, Needs }{
        .{ .saber, .{ .saber_2, .saber_3 }, saber },
        .{ .buster, .{ .buster_2, .buster_3 }, .none },
        .{ .punch, .{ .punch_2, .punch_3 }, punch },
        .{ .staff, .{ .staff_2, .staff_3 }, .found },
        .{ .fangs, .{ .fangs_2, .fangs_3 }, .found },
        .{ .iron, .{ .iron_2, .iron_3 }, .found },
        .{ .wheel, .{ .wheel_2, .wheel_3 }, .found },
        .{ .umbrella, .{ .umbrella_2, .umbrella_3 }, .found },
        .{ .thrower, .{ .thrower_2, .thrower_3 }, .found },
        .{ .pipe, .{ .pipe_2, .pipe_3 }, .found },
        .{ .drill, .{ .drill_2, .drill_3 }, .found },
        .{ .fork, .{ .fork_2, .fork_3 }, .found },
    };
    for (arms) |arm| {
        const track, const ids, const needs = arm;
        by_node.set(ids[0], level(track, 2, .cyborg, null, 1, needs));
        by_node.set(ids[1], level(track, 3, .cyborg, ids[0], 3, needs));
    }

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
        by_node.set(ids[0], level(track, 2, .wolf, null, 1, .found));
        by_node.set(ids[1], level(track, 3, .wolf, ids[0], 3, .found));
    }

    const hats = [_]struct { Track, [2]Id }{
        .{ .flag, .{ .flag_2, .flag_3 } },
        .{ .gun, .{ .gun_2, .gun_3 } },
        .{ .anchor, .{ .anchor_2, .anchor_3 } },
        .{ .cutlass, .{ .cutlass_2, .cutlass_3 } },
        .{ .captain, .{ .captain_2, .captain_3 } },
    };
    for (hats) |weapon| {
        const track, const ids = weapon;
        by_node.set(ids[0], level(track, 2, .pirate, null, 1, .none));
        by_node.set(ids[1], level(track, 3, .pirate, ids[0], 3, .none));
    }

    by_node.set(.thorn_2, level(.thorn, 2, .zombie, null, 1, .none));
    by_node.set(.thorn_3, level(.thorn, 3, .zombie, .thorn_2, 3, .none));
    const belongings = [_]struct { Track, [2]Id }{
        .{ .sword, .{ .sword_2, .sword_3 } },
        .{ .door, .{ .door_2, .door_3 } },
        .{ .shovel, .{ .shovel_2, .shovel_3 } },
        .{ .telly, .{ .telly_2, .telly_3 } },
        .{ .arm, .{ .arm_2, .arm_3 } },
        .{ .irons, .{ .irons_2, .irons_3 } },
        .{ .gallows, .{ .gallows_2, .gallows_3 } },
        .{ .candelabra, .{ .candelabra_2, .candelabra_3 } },
        .{ .plough, .{ .plough_2, .plough_3 } },
        .{ .casket, .{ .casket_2, .casket_3 } },
    };
    for (belongings) |weapon| {
        const track, const ids = weapon;
        by_node.set(ids[0], level(track, 2, .zombie, null, 1, .none));
        by_node.set(ids[1], level(track, 3, .zombie, ids[0], 3, .none));
    }
    break :blk by_node;
};

pub fn info(node: Id) Info {
    // getPtrConst: EnumArray.get takes the table by value, a copy of every node a call
    return table.getPtrConst(node).*;
}

/// the node that brings his body the level `node` gives a weapon, null: it needs none
pub fn body_node(node: Id) ?Id {
    return body_nodes.getPtrConst(node).*;
}

const body_nodes = blk: {
    @setEvalBranchQuota(100_000);
    var out: std.enums.EnumArray(Id, ?Id) = .initFill(null);
    for (std.enums.values(Id)) |node| switch (table.get(node).unlocks) {
        .level => |unlock| if (body_of(unlock.track)) |body| {
            out.set(node, for (std.enums.values(Id)) |other| switch (table.get(other).unlocks) {
                .level => |its| if (its.track == body and its.at == unlock.at) break other,
                .rule, .class_rule, .class_art => {},
            } else @compileError(@tagName(node) ++ ": no body of that level"));
        },
        .rule, .class_rule, .class_art => {},
    };
    break :blk out;
};

pub const total_cost = blk: {
    var sum: u32 = 0;
    for (std.enums.values(Id)) |node| sum += table.get(node).cost;
    break :blk sum;
};

comptime {
    @setEvalBranchQuota(4000);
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
                const needed = body_node(node) orelse continue;
                if (@backingInt(needed) >= @backingInt(node)) @compileError("body after weapon");
                if (table.get(needed).branch != about.branch) {
                    @compileError("body in another branch");
                }
            },
            .rule, .class_rule, .class_art => {},
        }
    }
}

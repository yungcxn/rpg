//! what the info line says about each node: its name and one line

const std = @import("std");
const nodes = @import("nodes.zig");
const text = @import("../../ui/text.zig");

const Node = nodes.Node;

pub const Words = struct { name: []const u8, about: []const u8 };

pub const max_about_px = 210;
pub const max_name_px = 110;

// FIXME: player facing text lives in four kinds of places beside the rules: this table,
// cards/info.zig, the name and about fields of items.zig, ui/dialogue (signs, speeches): one
// text home (ui/text/) for every string the player reads, ready for a translation pass (if a
// translation is planned at all: ask)
pub const table = blk: {
    var t: std.EnumArray(Node, Words) = .initUndefined();
    const rows = .{
        .{ .blade_root, "Sharper blade", "A charge is full at 32 ticks, not 45." },
        .{
            .hedgecutter_rule,
            "Hedgecutter hone",
            "Wire slasher, +1 damage. The hone stacks to +2.",
        },
        .{
            .hedgecutter_art,
            "Hedge wall",
            "Saw back, +1 damage. A finisher raises brambles.",
        },
        .{ .bridgebreaker_rule, "Bridge slam", "Truss, +1 damage. The heavy after a roll slams." },
        .{
            .bridgebreaker_art,
            "Long collapse",
            "Painted span, +1 damage. Guard breaks last 2x.",
        },
        .{ .wren_rule, "Wren chain", "Lamp, +1 damage. A parried lunge chains a second." },
        .{
            .wren_art,
            "Fire swift",
            "Fire swift, +1 damage. A parried lunge burns.",
        },
        .{ .reach_rule, "Long rake", "Bell crook, +1 damage. The rake reaches 3 tiles." },
        .{
            .reach_art,
            "Black sheep",
            "Leaf blade, +1 damage. Thrown ones draw the herd.",
        },
        .{ .shears_rule, "Shears behind", "Roll through an enemy, hit it from behind." },
        .{
            .shears_art,
            "Snap shut",
            "Spring shear, +1 damage. Back hits stun.",
        },
        .{ .boulderhead_rule, "Boulder shove", "A slam shoves the target into a second enemy." },
        .{
            .boulderhead_art,
            "Millstone roll",
            "Millstone, +1 damage. The charge rolls the stone.",
        },
        .{ .wellchain_rule, "Long chain", "More reach, and it pulls enemies off ledges." },
        .{
            .wellchain_art,
            "Wrecking ball",
            "Crane magnet, +1 damage. Swing a hooked machine.",
        },
        .{ .moon_rule, "Full mist", "Broad stone, +1 damage. The mist slows twice." },
        .{ .moon_art, "Moonshot", "Pale limb, +1 damage. Heavies shoot a crescent." },
        .{ .fallow_rule, "Running sap", "Sap edge, +1 damage. A cut poisons up to 2." },
        .{ .fallow_art, "Reap and return", "Sap glass, +1 damage. Poison 3, the dash returns." },
        .{ .dreck_rule, "Eaten through", "Holed rust, +1 damage. A cut gunks up to 2." },
        .{ .dreck_art, "Rot to the stub", "Rotten stub, +1 damage. A cut gunks up to 3." },
        .{ .body_root, "Second breath", "Stamina comes back after 24 ticks, not 40." },
        .{ .body_a1, "Tumble", "A second roll in the last 6 ticks, half the cost." },
        .{ .body_a2, "Long stride", "A sprint attack after 10 ticks of running." },
        .{ .body_b1, "Turn the blow", "A clean parry refills 30 stamina." },
        .{ .body_b2, "Sure foot", "Half knockback, no flinch from a half heart hit." },
        .{ .body_tip, "Hang on", "A killing hit leaves half a heart, once a rest." },
        .{ .signal_root, "Static", "A clean parry gives 20 mana." },
        .{ .signal_a1, "Arc", "A bolt jumps once to a machine within 40 px." },
        .{ .signal_a2, "Twin bolt", "One press, a double cast." },
        .{ .signal_b1, "Ground", "The nova shoves 16 px and chips 2 poise." },
        .{ .signal_b2, "Feedback", "A parried lunge sends a free bolt back." },
        .{ .signal_tip, "Overload", "A full bar empties into a double nova." },
        .{ .hands_root, "Quick bite", "A use takes 26 ticks, not 40." },
        .{ .hands_a1, "Walk and eat", "Full walk speed while using an item." },
        .{ .hands_a2, "Second helping", "Every heal item gives half a heart more." },
        .{ .hands_b1, "Belt lantern", "The lantern at the belt with a blade in hand." },
        .{ .hands_b2, "Forager", "Cut bushes drop food 1 in 2, not 1 in 4." },
        .{ .hands_tip, "Quick hands", "A use cancels a move's recovery like a roll." },
        .{ .change_fast, "Quick change", "The change takes 24 ticks and shoves robots." },
        .{ .change_kept, "Kept form", "The shared bar refills in 90 s." },
        .{ .cannon_2, "Cannon 2 of 5", "A bright core and a wider shot." },
        .{ .cannon_3, "Cannon 3 of 5", "Sparks along the arm, pierces one machine." },
        .{ .cannon_4, "Cannon 4 of 5", "A halo, a recoil step and a split shot." },
        .{ .cannon_5, "Cannon 5 of 5", "The sprite flares, a beam crosses the view." },
        .{ .punch_2, "Punch 2 of 5", "A fist glow and a stronger shove." },
        .{ .punch_3, "Punch 3 of 5", "Lightning, a short dash, breaks tier 2 rock." },
        .{ .punch_4, "Punch 4 of 5", "A shock ring staggers all within 40 px." },
        .{ .punch_5, "Punch 5 of 5", "A white arm, a big burst, breaks tier 3 rock." },
        .{ .saber_2, "Saber 2 of 3", "More curved, a longer smear, a new color." },
        .{ .saber_3, "Saber 3 of 3", "Fully curved, an extreme smear, a wave." },
        .{ .red_eyes, "Red eyes", "Red eyes with a faint glow behind the head." },
        .{ .swarm_2, "Bat swarm 2 of 2", "More bats in a wider fan that heal on return." },
        .{ .shield_2, "Blood shield 2 of 2", "A bigger sphere that fades slower and pushes." },
        .{ .vampire_drain, "Wide drain", "The hand drain reaches further." },
        .{ .scariness_2, "Scariness 2 of 3", "A scarier look, the base stats up a little." },
        .{ .scariness_3, "Scariness 3 of 3", "The scariest look, a longer wolf state." },
        .{ .howl_2, "Howl 2 of 3", "A bigger look and more range." },
        .{ .howl_3, "Howl 3 of 3", "Range up to 72 px, stamina comes back." },
        .{ .claws_1, "Claws 1 of 2", "Claw hits strip armor in a stagger." },
        .{ .claws_2, "Claws 2 of 2", "The claw spreads to the next enemy in the swing." },
    };
    for (rows) |r| t.set(r[0], .{ .name = r[1], .about = r[2] });
    break :blk t;
};

pub fn name_of(node: Node) []const u8 {
    return table.get(node).name;
}

pub fn tool_name(tool: nodes.Tool) []const u8 {
    return switch (tool) {
        .overdrive_punch => "Overdrive punch",
        .beam_saber => "Beam saber",
        .bat_swarm => "Bat swarm",
        .blood_shield => "Blood shield",
        .howl => "Howl",
    };
}

comptime {
    @setEvalBranchQuota(1_000_000);
    for (std.enums.values(Node)) |node| {
        const w = table.get(node);
        if (w.name.len == 0 or w.about.len == 0) @compileError(@tagName(node) ++ " has no words");
        text.check(w.name);
        text.check(w.about);
        if (text.bold_px(w.name) > max_name_px) @compileError("name too wide: " ++ w.name);
        if (text.line_px(w.about) > max_about_px) @compileError("about too wide: " ++ w.about);
        const i = nodes.info(node);
        for ([_]?Node{ i.parent, i.alt }) |link| {
            if (link) |p| {
                const need = "Needs " ++ name_of(p) ++ " first";
                text.check(need);
                if (text.line_px(need) > max_about_px) @compileError("refusal too wide: " ++ need);
            }
        }
    }
}

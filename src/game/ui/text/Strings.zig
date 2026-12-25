//! every player string of one language; a language file is one value: a missing string fails

const std = @import("std");
const game_item = @import("../../item.zig");
const game_card = @import("../../card.zig");
const node = @import("../../skilltree/node.zig");
const interactable = @import("../../entity/interactable.zig");
const Onlooker = @import("../../entity/Onlooker.zig");
const fight_form = @import("../../fight/form.zig");
const input_control = @import("../../input/control.zig");
const class = @import("../../fight/class.zig");
const hint = @import("../hint.zig");
const weapon_set = @import("../../fight/form/vampire/weapon_set.zig");
const fight_form_pirate = @import("../../fight/form/pirate.zig");
const arm_band = @import("../../art/form/cyborg/arm_band.zig");

item_texts: std.EnumArray(game_item.Id, Named),
bag: Bag,
card_texts: std.EnumArray(game_card.Id, Card),
binder: Binder,
tree: std.EnumArray(node.Id, Named),
tree_menu: TreeMenu,
// the vampire's weapon sets
sets: std.EnumArray(weapon_set.Id, []const u8),
// the pirate's hats, by the weapon each is
hats: std.EnumArray(fight_form_pirate.Hat, []const u8),
// the cyborg's arms
arms: std.EnumArray(arm_band.Arm, []const u8),
signs: std.EnumArray(interactable.Text, Said),
// each person's words to the player in a form; null where the human column's words stand
replies: std.EnumArray(Onlooker.Person, std.EnumArray(fight_form.Id, ?Said)),
controls: Controls,
hints: std.EnumArray(hint.Id, []const u8),

const Named = struct { name: []const u8, about: []const u8 };

/// a speaker's tab name and what it says: each sentence a page or more (dialogue.speech wraps)
pub const Said = struct { who: []const u8, said: []const []const u8 };

const Card = struct {
    name: []const u8,
    about: []const u8,
    // a gold card's price, under its about
    catch_line: []const u8 = "",
    // the name over two rows where it would not fit one
    name_break: []const u8 = "",
};

pub const Bag = struct {
    tab: []const u8,
    left_hand: []const u8,
    right_hand: []const u8,
    blades: Blades,
    // formats: the slot number; the ordinal of the right hand's place
    left_slot: []const u8,
    right_slot: []const u8,
    // a pickup: the count taken and the item's name
    toast: []const u8,
};

/// a blade's name by its tag: a field per blade, so a missing or extra one fails
const Blades = blades: {
    const all = class.all_blades;
    var names: [all.len][]const u8 = undefined;
    const attrs: [all.len]std.lang.Type.Struct.FieldAttributes = @splat(.{});
    for (all, 0..) |blade, i| names[i] = @tagName(blade);
    const types: [all.len]type = @splat([]const u8);
    break :blades @Struct(.auto, null, &names, &types, &attrs);
};

pub const Binder = struct {
    not_here: []const u8,
    gold_taken: []const u8,
    pick_slot: []const u8,
    empty: []const u8,
    // formats: page and pages, worn and slots, the pocket's number
    page: []const u8,
    worn: []const u8,
    pocket: []const u8,
    // a card's kind line: the kind capitalised and inside a gold line, then where it holds
    kinds: std.EnumArray(game_card.Kind, [2][]const u8),
    gold: []const u8,
    fields: std.EnumArray(game_card.Field, []const u8),
    bounds: std.EnumArray(game_card.Bound, []const u8),
    rule_join: []const u8,
};

const TreeMenu = struct {
    branches: std.EnumArray(node.Branch, []const u8),
    tools: std.EnumArray(node.Tool, []const u8),
    unknown: []const u8,
    // formats: a branch's name, owned and all nodes; the enhancers held
    count: []const u8,
    // on the body's: his level, or the level the node looked at brings
    at_level: []const u8,
    raises: []const u8,
    enhancers: []const u8,
    needs_one: []const u8,
    needs_two: []const u8,
    find_tool: []const u8,
    find_its_ring: []const u8,
    find_a_ring: []const u8,
    not_yet: []const u8,
    // one enhancer short, more short
    more_enhancers: [2][]const u8,
};

pub const Controls = struct {
    tab: []const u8,
    labels: std.EnumArray(input_control.Action, []const u8),
    move: []const u8,
    fight: []const u8,
    bag_lift: []const u8,
    debug: []const u8,
    // the pad's notes beside run and roll
    hold: []const u8,
    tap: []const u8,
    shift: []const u8,
    esc: []const u8,
    arrows: []const u8,
};

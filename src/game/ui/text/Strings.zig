//! every player string of one language; a language file is one value: a missing string fails

const std = @import("std");
const game_items = @import("../../items.zig");
const game_cards = @import("../../cards.zig");
const nodes = @import("../../skilltree/nodes.zig");
const interactables = @import("../../entities/interactables.zig");
const reactions = @import("../dialogue/reactions.zig");
const Form = @import("../../player/Form.zig");
const input_controls = @import("../../input/controls.zig");
const combat = @import("../../fight/combat.zig");
const hint = @import("../hint.zig");

items: std.EnumArray(game_items.Id, Named),
bag: Bag,
cards: std.EnumArray(game_cards.Id, Card),
binder: Binder,
tree: std.EnumArray(nodes.Id, Named),
tree_menu: TreeMenu,
signs: std.EnumArray(interactables.Text, Said),
// each person's words to the player in a form; null where the human column's words stand
replies: std.EnumArray(reactions.Person, std.EnumArray(Form.FormId, ?Said)),
controls: Controls,
hints: std.EnumArray(hint.Hint, []const u8),

pub const Named = struct { name: []const u8, about: []const u8 };

/// a speaker's tab name and what it says: each sentence a page or more (dialogue.speech wraps)
pub const Said = struct { who: []const u8, said: []const []const u8 };

pub const Card = struct {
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
    blades: [combat.blades][]const u8,
    // formats: the slot number; the ordinal of the right hand's place
    left_slot: []const u8,
    right_slot: []const u8,
    ordinals: [combat.in_hand][]const u8,
    // a pickup: the count taken and the item's name
    toast: []const u8,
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
    kinds: std.EnumArray(game_cards.Kind, [2][]const u8),
    gold: []const u8,
    fields: std.EnumArray(game_cards.Field, []const u8),
    bounds: std.EnumArray(game_cards.Bound, []const u8),
    rule_join: []const u8,
};

pub const TreeMenu = struct {
    branches: std.EnumArray(nodes.Branch, []const u8),
    tools: std.EnumArray(nodes.Tool, []const u8),
    unknown: []const u8,
    // formats: a branch's name, owned and all nodes; the enhancers held
    count: []const u8,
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
    labels: std.EnumArray(input_controls.Action, []const u8),
    move: []const u8,
    fight: []const u8,
    bag_lift: []const u8,
    debug: []const u8,
    // the pad's notes beside run and roll
    hold: []const u8,
    tap: []const u8,
    ctrl: []const u8,
    esc: []const u8,
    arrows: []const u8,
};

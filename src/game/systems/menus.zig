//! the windows over the world: the pause menu, the skill tree and the binder over it, the bag
// and the arrow keys they take; the ui motion steps after every tick

const std = @import("std");
const UiWindows = @import("../ui/Windows.zig");
const Game = @import("../Game.zig");
const controls = @import("../input/controls.zig");
const catalog = @import("../items/catalog.zig");
const player_health = @import("../player/health.zig");
const items = @import("../items.zig");
const Bag = @import("../ui/Bag.zig");
const combat = @import("../fight/combat.zig");

// the skill tree or the binder up, over the pause menu when it was up
fn over(game: *Game, window: UiWindows.Id) void {
    game.windows.menu_under = game.windows.top == .menu;
    game.windows.top = window;
}

fn close_over(game: *Game) void {
    game.windows.top = if (game.windows.menu_under) .menu else null;
    game.windows.menu_under = false;
}

// in a window the arrows browse, as the d-pad does; in the world up and down do nothing yet
pub fn arrows(game: *const Game, raw: controls.Actions) controls.Actions {
    if (game.windows.top == null) return raw;
    var out = raw;
    if (raw.contains(.left_hand)) out.insert(.left);
    if (raw.contains(.swap)) out.insert(.right);
    if (raw.contains(.browse_up)) out.insert(.up);
    if (raw.contains(.browse_down)) out.insert(.down);
    return out;
}

// the bag key opens it; in it the bag key and Esc go back (a carried thing first), the
// arrows move the cursor, E lifts and drops or eats food
pub fn bag(game: *Game, key: bool, esc: bool, nav: [2]i8, use: bool) void {
    if (!game.open(.bag)) {
        game.windows.top = .bag;
        game.windows.bag = .opened(&game.inventory);
        game.ui.cursor = .{};
        game.sounds.insert(.bag_open);
        return;
    }
    const was = Bag.px_of(game.windows.bag.at);
    const right = &game.inventory.right;
    const held_at = std.mem.indexOfScalar(?combat.Weapon, &right.slots, game.player.weapon);
    const ev: Bag.Event = ev: {
        if (key or esc) break :ev game.windows.bag.back();
        if (nav[0] != 0 or nav[1] != 0) break :ev game.windows.bag.nav(nav);
        if (use) break :ev game.windows.bag.press(&game.inventory);
        break :ev .none;
    };
    switch (ev) {
        .none => {},
        .moved => {
            const now = Bag.px_of(game.windows.bag.at);
            game.ui.cursor.glide(.{ now[0] - was[0], now[1] - was[1] });
        },
        .lifted, .dropped, .put_back => {
            game.sounds.insert(.switch_item);
            game.ui.cursor.used = 0;
            // the class in hand moved out: the one now in its slot comes up, else the next
            const player = &game.player;
            const there = if (held_at) |k| right.slots[k] else null;
            if (!right.holds(player.weapon)) player.weapon = there orelse right.next(player.weapon);
        },
        .refused => game.sounds.insert(.clunk),
        .use => eat(game, Bag.food_index(&game.inventory, game.windows.bag.at).?),
        .close => {
            game.windows.top = null;
            game.sounds.insert(.bag_close);
        },
    }
}

pub fn step(game: *Game, actions: controls.Actions) bool {
    const toggle = actions.contains(.menu) and !game.prev.contains(.menu);
    const quit = actions.contains(.quit) and !game.prev.contains(.quit);
    // in the bag Esc / options is its back key
    if (game.open(.bag) and !game.open(.menu)) return false;
    const skilltree = actions.contains(.skilltree) and !game.prev.contains(.skilltree);
    const binder = actions.contains(.cards) and !game.prev.contains(.cards);
    const shown = game.open(.menu) or game.open(.skilltree) or game.open(.cards);
    const untouched = !toggle and !skilltree and !binder and !shown;
    if (untouched) return false;
    game.sounds = .empty;
    game.calls = .{};
    if (game.open(.skilltree)) {
        step_skilltree(game, actions, toggle or skilltree);
    } else if (game.open(.cards)) {
        step_cards(game, actions, toggle or binder);
    } else if (toggle) {
        game.windows.top = if (game.windows.top == .menu) null else .menu;
        game.sounds.insert(if (game.open(.menu)) .bag_open else .bag_close);
    } else if (skilltree) {
        over(game, .skilltree);
        game.windows.skilltree.open();
        game.sounds.insert(.skilltree_rise);
        game.sounds.insert(.skilltree_breath);
    } else if (binder) {
        over(game, .cards);
        game.windows.cards.open();
        game.sounds.insert(.bag_open);
    } else if (quit) {
        game.windows.quit = true;
    }
    game.prev = actions;
    return game.open(.menu) or toggle;
}

fn step_skilltree(game: *Game, actions: controls.Actions, leave: bool) void {
    if (leave) {
        close_over(game);
        game.sounds.insert(.bag_close);
        return;
    }
    const confirm = actions.contains(.interact);
    const event = game.windows.skilltree.step(&game.skilltree, .{
        .dir = arrows_moved(game, actions),
        .confirm = confirm,
        .confirm_edge = confirm and !game.prev.contains(.interact),
    });
    if (event.moved) game.sounds.insert(.switch_item);
    if (event.refused) game.sounds.insert(.skilltree_knock);
    if (event.bought != null) game.sounds.insert(.level_up);
}

fn step_cards(game: *Game, actions: controls.Actions, leave: bool) void {
    const picking = game.windows.cards.picking != null;
    if (leave and !picking) {
        close_over(game);
        game.sounds.insert(.bag_close);
        return;
    }
    const confirm = actions.contains(.interact) and !game.prev.contains(.interact);
    const event = game.windows.cards.step(&game.cards, game.near_well(), .{
        .dir = arrows_moved(game, actions),
        .confirm = confirm,
        .back = leave,
    });
    if (event.moved) game.sounds.insert(if (event.page_turned) .page else .switch_item);
    if (event.lifted or event.took_off) game.sounds.insert(.sleeve_crinkle);
    if (event.snapped) game.sounds.insert(.card_snap);
    if (event.refused) game.sounds.insert(.skilltree_knock);
}

pub fn ui(game: *Game) void {
    const screen = &game.ui;
    screen.talk.set(game.talk != null);
    screen.bag.set(game.open(.bag));
    screen.menu.set(game.open(.menu));
    screen.step();
    const bar_max = game.skilltree.vessel;
    const fill = player_health.bar_fill(game.vitals.stamina, bar_max);
    screen.hud.stamina(fill, bar_max, game.player.events.denied);
    screen.hud.mana(game.player.events.no_mana);
    screen.hud.hearts(game.vitals.health);
    screen.hud.wield(@backingInt(game.player.weapon));
    game.hint_t +|= 1;
    game.sync_strains();
    for (std.enums.values(items.Id)) |item| screen.hud.stock(item, game.inventory.count_of(item));
}

fn arrows_moved(game: *const Game, actions: controls.Actions) [2]i8 {
    const across = controls.axis(actions, game.prev, .left, .right);
    return .{ across, controls.axis(actions, game.prev, .up, .down) };
}

// E on a food slot of the bag: eat one when it heals and health is not full
pub fn eat(game: *Game, slot: u8) void {
    if (slot >= game.inventory.len) return;
    const item = game.inventory.item[slot];
    const info = catalog.table.get(item);
    const full = game.vitals.health >= game.skilltree.max_health;
    const refused = info.heals == 0 or full or !game.inventory.take(item);
    if (refused) return;
    game.vitals.health = player_health.heal(
        game.vitals.health,
        info.heals,
        game.skilltree.max_health,
    );
    game.sounds.insert(.eat);
    game.ui.cursor.used = 0;
}

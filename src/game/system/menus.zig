//! the windows over the world: pause menu, skill tree, binder, bag, their arrow keys, ui motion

const std = @import("std");
const Windows = @import("../ui/Windows.zig");
const Skilltree = @import("../Skilltree.zig");
const Player = @import("../Player.zig");
const Inventory = @import("../player/Inventory.zig");
const Binder = @import("../card/Binder.zig");
const motion = @import("../ui/motion.zig");
const Heard = @import("../world/ambience/Heard.zig");
const interact = @import("world/interact.zig");
const recipe = @import("recipe");
const Sounds = @import("engine:audio/sounds.zig").Of(recipe.Id);
const input_control = @import("../input/control.zig");
const item_catalog = @import("../item/catalog.zig");
const health = @import("../player/health.zig");
const game_item = @import("../item.zig");
const Bag = @import("../ui/Bag.zig");
const combat = @import("../fight/combat.zig");
const fight_form = @import("../fight/form.zig");

pub const Context = struct {
    windows: *Windows,
    ui: *motion.State,
    prev: *input_control.Actions,
    skilltree: *Skilltree,
    cards: *Binder,
    inventory: *Inventory,
    player: *Player,
    vitals: *health.Vitals,
    sounds: *Sounds,
    calls: *Heard.Calls,
    hint_t: *u8,
    talking: bool,
};

// the skill tree, the binder or the map up, over the pause menu when it was up
fn over(windows: *Windows, window: Windows.Id) void {
    windows.menu_under = windows.top == .menu;
    windows.top = window;
}

fn close_over(windows: *Windows) void {
    windows.top = if (windows.menu_under) .menu else null;
    windows.menu_under = false;
}

// in a window the arrows browse, as the d-pad does; in the world up and down do nothing yet
pub fn arrows(windows: *const Windows, raw: input_control.Actions) input_control.Actions {
    if (windows.top == null) return raw;
    var out = raw;
    if (raw.contains(.left_hand)) out.insert(.left);
    if (raw.contains(.swap)) out.insert(.right);
    if (raw.contains(.browse_up)) out.insert(.up);
    if (raw.contains(.browse_down)) out.insert(.down);
    return out;
}

// the bag key opens it; in it the bag key and Esc go back (a carried thing first), the
// arrows move the cursor, E lifts and drops or eats food
pub fn bag(context: Context, key: bool, esc: bool, nav: [2]i8, use: bool) void {
    if (!context.windows.open(.bag)) {
        context.windows.top = .bag;
        context.windows.bag = .opened(context.inventory, context.player.form == .human);
        context.ui.cursor = .{};
        context.sounds.insert(.bag_open);
        return;
    }
    const was = Bag.px_of(context.windows.bag.at);
    const right = context.inventory.right_hand;
    const held_at = std.mem.indexOfScalar(
        ?combat.Weapon,
        &right.slots,
        context.player.weapon,
    );
    const ev: Bag.Event = ev: {
        if (key or esc) break :ev context.windows.bag.back();
        if (nav[0] != 0 or nav[1] != 0) break :ev context.windows.bag.nav(nav);
        if (use) break :ev context.windows.bag.press(context.inventory);
        break :ev .none;
    };
    switch (ev) {
        .none => {},
        .moved => {
            const now = Bag.px_of(context.windows.bag.at);
            context.ui.cursor.glide(.{ now[0] - was[0], now[1] - was[1] });
        },
        .lifted, .dropped, .put_back => {
            context.sounds.insert(.switch_item);
            context.ui.cursor.used = 0;
            // the class in hand moved out: the one now in its slot comes up, else the next
            const player = context.player;
            const there = if (held_at) |k| right.slots[k] else null;
            if (!right.holds(player.weapon)) player.weapon = there orelse right.next(player.weapon);
        },
        .refused => context.sounds.insert(.clunk),
        .use => eat(context, Bag.food_index(context.inventory, context.windows.bag.at).?),
        .close => {
            context.windows.top = null;
            context.sounds.insert(.bag_close);
        },
    }
}

pub fn step(context: Context, actions: input_control.Actions) bool {
    const toggle = actions.contains(.menu) and !context.prev.contains(.menu);
    const quit = actions.contains(.quit) and !context.prev.contains(.quit);
    // in the bag Esc / options is its back key
    if (context.windows.open(.bag) and !context.windows.open(.menu)) return false;
    const skilltree = actions.contains(.skilltree) and !context.prev.contains(.skilltree);
    const binder = actions.contains(.cards) and !context.prev.contains(.cards);
    const map = actions.contains(.map) and !context.prev.contains(.map);
    const shown = context.windows.top != null;
    const untouched = !toggle and !skilltree and !binder and !map and !shown;
    if (untouched) return false;
    context.sounds.len = 0;
    context.calls.len = 0;
    if (context.windows.open(.skilltree)) {
        step_skilltree(context, actions, toggle or skilltree);
    } else if (context.windows.open(.cards)) {
        step_cards(context, actions, toggle or binder);
    } else if (context.windows.open(.map)) {
        step_map(context, toggle or map);
    } else if (toggle) {
        context.windows.top = if (context.windows.top == .menu) null else .menu;
        context.sounds.insert(if (context.windows.open(.menu)) .bag_open else .bag_close);
    } else if (skilltree) {
        over(context.windows, .skilltree);
        context.windows.skilltree.open();
        context.sounds.insert(.skilltree_rise);
        context.sounds.insert(.skilltree_breath);
    } else if (binder) {
        over(context.windows, .cards);
        context.windows.cards.open();
        context.sounds.insert(.bag_open);
    } else if (map) {
        over(context.windows, .map);
        context.windows.map_t = 0;
        context.sounds.insert(.page);
    } else if (quit) {
        context.windows.quit = true;
    }
    context.prev.* = actions;
    return context.windows.top != null or toggle;
}

fn step_skilltree(context: Context, actions: input_control.Actions, leave: bool) void {
    if (leave) {
        close_over(context.windows);
        context.sounds.insert(.bag_close);
        return;
    }
    const confirm = actions.contains(.interact);
    const event = context.windows.skilltree.step(context.skilltree, .{
        .dir = arrows_moved(context.prev.*, actions),
        .confirm = confirm,
        .confirm_edge = confirm and !context.prev.contains(.interact),
    });
    if (event.moved) context.sounds.insert(.switch_item);
    if (event.refused) context.sounds.insert(.skilltree_knock);
    if (event.bought != null) context.sounds.insert(.level_up);
}

fn step_cards(context: Context, actions: input_control.Actions, leave: bool) void {
    const picking = context.windows.cards.picking != null;
    if (leave and !picking) {
        close_over(context.windows);
        context.sounds.insert(.bag_close);
        return;
    }
    const confirm = actions.contains(.interact) and !context.prev.contains(.interact);
    const event = context.windows.cards.step(context.cards, interact.near_well(
        context.player,
    ), .{
        .dir = arrows_moved(context.prev.*, actions),
        .confirm = confirm,
        .back = leave,
    });
    if (event.moved) context.sounds.insert(if (event.page_turned) .page else .switch_item);
    if (event.lifted or event.took_off) context.sounds.insert(.sleeve_crinkle);
    if (event.snapped) context.sounds.insert(.card_snap);
    if (event.refused) context.sounds.insert(.skilltree_knock);
}

fn step_map(context: Context, leave: bool) void {
    context.windows.map_t +%= 1;
    if (!leave) return;
    close_over(context.windows);
    context.sounds.insert(.page);
}

pub fn ui(context: Context) void {
    const screen = context.ui;
    screen.talk.set(context.talking);
    screen.bag.set(context.windows.open(.bag));
    screen.menu.set(context.windows.open(.menu));
    screen.step();
    const bar_max = context.skilltree.vessel;
    const fill = health.bar_fill(context.vitals.stamina, bar_max);
    screen.hud.stamina(fill, bar_max, context.player.events.denied);
    screen.hud.mana(context.player.events.no_mana);
    screen.hud.hearts(context.vitals.health);
    screen.hud.wield(context.player.wielded());
    context.hint_t.* +|= 1;
    const counts = context.inventory.counts();
    sync_forms(context.skilltree, &counts);
    for (std.enums.values(game_item.Id)) |id| screen.hud.stock(id, counts.getPtrConst(id).*);
}

fn arrows_moved(prev: input_control.Actions, actions: input_control.Actions) [2]i8 {
    const across = input_control.axis(actions, prev, .left, .right);
    return .{ across, input_control.axis(actions, prev, .up, .down) };
}

// E on a food slot of the bag
pub fn eat(context: Context, slot: u8) void {
    if (slot >= context.inventory.len) return;
    const id = context.inventory.bag_item[slot];
    const info = item_catalog.table.getPtrConst(id);
    const full = context.vitals.health >= context.skilltree.max_health;
    const refused = info.heals == 0 or full or !context.inventory.take(id);
    if (refused) return;
    context.vitals.health = health.heal(
        context.vitals.health,
        info.heals,
        context.skilltree.max_health,
    );
    context.sounds.insert(.eat);
    context.ui.cursor.used = 0;
}

// the skill tree opens a form's branch once its ring is owned
pub fn sync_forms(skilltree: *Skilltree, counts: *const std.EnumArray(game_item.Id, u16)) void {
    for (fight_form.non_human) |form| {
        const owned = counts.getPtrConst(item_catalog.ring_of(form).?).* > 0;
        skilltree.owned_forms.setPresent(form, owned);
    }
}

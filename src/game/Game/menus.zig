//! the windows over the world: the pause menu, the skill tree and the binder over it, the bag
// and the arrow keys they take; the ui motion steps after every tick

const std = @import("std");
const Game = @import("../Game.zig");
const controls = @import("../input/controls.zig");
const catalog = @import("../items/catalog.zig");
const player_health = @import("../player/health.zig");
const items = @import("../items.zig");
const Bag = @import("../ui/Bag.zig");
const combat = @import("../fight/combat.zig");

// the skill tree or the binder up, over the pause menu when it was up
fn over(self: *Game, w: Game.Window) void {
    self.windows.menu_under = self.windows.top == .menu;
    self.windows.top = w;
}

fn close_over(self: *Game) void {
    self.windows.top = if (self.windows.menu_under) .menu else null;
    self.windows.menu_under = false;
}

// in a window the arrows browse, as the d-pad does; in the world up and down do nothing yet
pub fn arrows(self: *const Game, raw: controls.Actions) controls.Actions {
    if (self.windows.top == null) return raw;
    var out = raw;
    if (raw.contains(.left_hand)) out.insert(.left);
    if (raw.contains(.swap)) out.insert(.right);
    if (raw.contains(.browse_up)) out.insert(.up);
    if (raw.contains(.browse_down)) out.insert(.down);
    return out;
}

// the bag key opens it; in it the bag key and Esc go back (a carried thing first), the
// arrows move the cursor, E lifts and drops or eats food
pub fn bag(self: *Game, key: bool, esc: bool, nav: [2]i8, use: bool) void {
    if (!self.open(.bag)) {
        self.windows.top = .bag;
        self.windows.bag = .opened(&self.inventory);
        self.ui.cursor = .{};
        self.sounds.insert(.bag_open);
        return;
    }
    const was = Bag.px_of(self.windows.bag.at);
    const right = &self.inventory.right;
    const held_at = std.mem.indexOfScalar(?combat.Weapon, &right.slots, self.player.weapon);
    const ev: Bag.Event = if (key or esc)
        self.windows.bag.back()
    else if (nav[0] != 0 or nav[1] != 0)
        self.windows.bag.nav(nav)
    else if (use)
        self.windows.bag.press(&self.inventory)
    else
        .none;
    switch (ev) {
        .none => {},
        .moved => {
            const now = Bag.px_of(self.windows.bag.at);
            self.ui.cursor.glide(.{ now[0] - was[0], now[1] - was[1] });
        },
        .lifted, .dropped, .put_back => {
            self.sounds.insert(.switch_item);
            self.ui.cursor.used = 0;
            // the class in hand moved out: the one now in its slot comes up, else the next
            const p = &self.player;
            const there = if (held_at) |k| right.slots[k] else null;
            if (!right.holds(p.weapon)) p.weapon = there orelse right.next(p.weapon);
        },
        .refused => self.sounds.insert(.clunk),
        .use => eat(self, Bag.food_index(&self.inventory, self.windows.bag.at).?),
        .close => {
            self.windows.top = null;
            self.sounds.insert(.bag_close);
        },
    }
}

pub fn step(self: *Game, actions: controls.Actions) bool {
    const toggle = actions.contains(.menu) and !self.prev.contains(.menu);
    const quit = actions.contains(.quit) and !self.prev.contains(.quit);
    // in the bag Esc / options is its back key
    if (self.open(.bag) and !self.open(.menu)) return false;
    const skilltree = actions.contains(.skilltree) and !self.prev.contains(.skilltree);
    const binder = actions.contains(.cards) and !self.prev.contains(.cards);
    const shown = self.open(.menu) or self.open(.skilltree) or self.open(.cards);
    if (!toggle and !skilltree and !binder and !shown) return false;
    self.sounds = .empty;
    self.calls = .{};
    if (self.open(.skilltree)) {
        step_skilltree(self, actions, toggle or skilltree);
    } else if (self.open(.cards)) {
        step_cards(self, actions, toggle or binder);
    } else if (toggle) {
        self.windows.top = if (self.windows.top == .menu) null else .menu;
        self.sounds.insert(if (self.open(.menu)) .bag_open else .bag_close);
    } else if (skilltree) {
        over(self, .skilltree);
        self.windows.skilltree.open();
        self.sounds.insert(.skilltree_rise);
        self.sounds.insert(.skilltree_breath);
    } else if (binder) {
        over(self, .cards);
        self.windows.cards.open();
        self.sounds.insert(.bag_open);
    } else if (quit) {
        self.windows.quit = true;
    }
    self.prev = actions;
    return self.open(.menu) or toggle;
}

fn step_skilltree(self: *Game, actions: controls.Actions, leave: bool) void {
    if (leave) {
        close_over(self);
        self.sounds.insert(.bag_close);
        return;
    }
    const confirm = actions.contains(.interact);
    const ev = self.windows.skilltree.step(&self.skilltree, .{
        .dir = arrows_moved(self, actions),
        .confirm = confirm,
        .confirm_edge = confirm and !self.prev.contains(.interact),
    });
    if (ev.moved) self.sounds.insert(.switch_item);
    if (ev.refused) self.sounds.insert(.skilltree_knock);
    if (ev.bought != null) self.sounds.insert(.level_up);
}

fn step_cards(self: *Game, actions: controls.Actions, leave: bool) void {
    const picking = self.windows.cards.picking != null;
    if (leave and !picking) {
        close_over(self);
        self.sounds.insert(.bag_close);
        return;
    }
    const confirm = actions.contains(.interact) and !self.prev.contains(.interact);
    const ev = self.windows.cards.step(&self.cards, self.near_well(), .{
        .dir = arrows_moved(self, actions),
        .confirm = confirm,
        .back = leave,
    });
    if (ev.moved) self.sounds.insert(if (ev.page_turned) .page else .switch_item);
    if (ev.lifted or ev.took_off) self.sounds.insert(.sleeve_crinkle);
    if (ev.snapped) self.sounds.insert(.card_snap);
    if (ev.refused) self.sounds.insert(.skilltree_knock);
}

pub fn ui(self: *Game) void {
    const u = &self.ui;
    u.talk.set(self.talk != null);
    u.bag.set(self.open(.bag));
    u.menu.set(self.open(.menu));
    u.step();
    const bar_max = self.skilltree.stamina_max;
    const fill = player_health.stamina_px(self.vitals.stamina, bar_max);
    u.hud.stamina(fill, bar_max, self.player.events.denied);
    u.hud.mana(self.player.events.no_mana);
    u.hud.hearts(self.vitals.health);
    u.hud.wield(@backingInt(self.player.weapon));
    self.hint_t +|= 1;
    self.sync_strains();
    for (std.enums.values(items.Id)) |it| u.hud.stock(it, self.inventory.count_of(it));
}

fn arrows_moved(self: *const Game, actions: controls.Actions) [2]i8 {
    const across = Game.axis(actions, self.prev, .left, .right);
    return .{ across, Game.axis(actions, self.prev, .up, .down) };
}

// E on a food slot of the bag: eat one when it heals and health is not full
pub fn eat(self: *Game, slot: u8) void {
    if (slot >= self.inventory.len) return;
    const it = self.inventory.item[slot];
    const info = catalog.table.get(it);
    const full = self.vitals.health >= self.skilltree.max_health;
    if (info.heals == 0 or full or !self.inventory.take(it)) return;
    self.vitals.health = player_health.heal(
        self.vitals.health,
        info.heals,
        self.skilltree.max_health,
    );
    self.sounds.insert(.eat);
    self.ui.cursor.used = 0;
}

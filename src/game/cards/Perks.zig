//! the worn cards in play: each perk's state, stepped and asked at its trigger site in the game

const std = @import("std");
const art = @import("../art.zig");
const Game = @import("../Game.zig");
const Cards = @import("../cards.zig");
const Player = @import("../Player.zig");
const health_rules = @import("../health.zig");
const combat = @import("../combat.zig");
const Effects = @import("../Game/Effects.zig");
pub const SlowSoul = @import("SlowSoul.zig");
pub const Homesick = @import("Homesick.zig");

const Perks = @This();
const Card = Cards.Card;

// how long a fired trigger lies face down before it stands up again (open question:
// kb/cards.txt says only "until ready"; one number for every trigger until the user picks)
pub const face_down_ticks = 10 * Game.ticks_per_second;
pub const clang_reach_px = 24;
const soak_sparks = 10;
const stagger_sparks = 6;
const snap_dust = 8;

soul: SlowSoul = .{},
home: Homesick = .{},
// the body as drawn the tick before, where a roll's image may take its pose from
stood: ?art.Sprite = null,
health_was: u8 = 0,
down_left: std.EnumArray(Card, u16) = .initFill(0),

// what happened to the player this tick, as the perks read it
pub const Events = struct {
    // the body as it stood when a roll began now
    rolled: ?art.Sprite = null,
    at: [2]f32 = .{ 0, 0 },
    // health lost since the tick before
    hit: bool = false,
};

pub const Out = struct {
    // Homesick: put the player here
    home: ?[2]f32 = null,
};

// a worn card, face up, live in this world context
pub fn armed(cards: *const Cards, card: Card, ctx: Cards.Context) bool {
    if (cards.slot_of(card) == null or cards.is_down(card)) return false;
    return Cards.live(card, ctx);
}

pub fn fire(self: *Perks, cards: *Cards, card: Card) void {
    cards.fire(card);
    if (cards.is_down(card)) self.down_left.set(card, face_down_ticks);
}

// one tick of the perks: fired triggers stand up in time, then each perk reads the tick
pub fn tick(self: *Perks, cards: *Cards, ctx: Cards.Context, ev: Events) Out {
    for (std.enums.values(Card)) |card| {
        const left = self.down_left.getPtr(card);
        if (left.* == 0) continue;
        left.* -= 1;
        if (left.* == 0) cards.ready(card);
    }
    var out: Out = .{};
    self.soul.step();
    if (cards.slot_of(.slow_soul) == null) self.soul = .{};
    if (ev.rolled) |image| if (armed(cards, .slow_soul, ctx)) {
        self.soul.leave(image, Player.roll_ticks);
    };
    self.home.step(ev.at, ev.hit);
    if (ev.rolled != null and armed(cards, .homesick, ctx) and self.home.open()) {
        out.home = self.home.back();
        self.home.spend();
        self.fire(cards, .homesick);
    }
    return out;
}

// a landed parry's clang: true when Ring True rings with it
pub fn clang(self: *Perks, cards: *Cards, ctx: Cards.Context) bool {
    if (!armed(cards, .ring_true, ctx)) return false;
    self.fire(cards, .ring_true);
    return true;
}

pub fn take_hit(self: *Perks, cards: *Cards) SlowSoul.Soak {
    const got = self.soul.soak();
    if (got == .took) self.fire(cards, .slow_soul);
    return got;
}

// the image's pose: the roll's first frame, or the step before it (review 2026-12-07-card-perks)
pub const ImagePose = enum { roll, before };
pub const image_pose: ImagePose = .before;

// after the player's update
pub fn moved(game: *Game) void {
    const self = &game.perks;
    const p = &game.player;
    const first = p.drawn(p.sprite_at(0));
    const pose = if (image_pose == .before) self.stood orelse first else first;
    const out = self.tick(&game.cards, game.card_context(), .{
        .rolled = if (p.events.rolled) pose else null,
        .at = p.pos,
        .hit = game.health < self.health_was,
    });
    if (out.home) |to| {
        Effects.burst_off(game, .dust, p.feet_middle(), p.feet_middle()[1], snap_dust, 0.6);
        p.place(to);
        p.set_mode(.idle);
        const full = game.tree.max_health;
        game.health = health_rules.heal(game.health, Homesick.returns_half_hearts, full);
        game.stamina = 0;
        Effects.burst_off(game, .dust, p.feet_middle(), p.feet_middle()[1], snap_dust, 0.6);
        game.sounds.insert(.home_snap);
    }
    self.health_was = game.health;
    self.stood = p.drawn(p.sprite());
}

// after a landed parry opened machine `opened`: Ring True staggers the machines near
pub fn parried(game: *Game, opened: usize) void {
    if (!game.perks.clang(&game.cards, game.card_context())) return;
    const me = game.player.feet_middle();
    const r = &game.robots;
    for (0..r.n) |i| {
        if (i == opened) continue;
        const m = r.middle(i);
        const d = [2]f32{ m[0] - me[0], m[1] - me[1] };
        if (d[0] * d[0] + d[1] * d[1] > clang_reach_px * clang_reach_px) continue;
        if (!r.stagger(i, me)) continue;
        Effects.spark_off(game, m, m[1] + Game.feet_dy(r.kind[i]), me, stagger_sparks);
    }
}

pub const feather_knock = 2;

// the player was just knocked back by a hit: Featherweight doubles it
pub fn knocked(game: *Game) void {
    if (!armed(&game.cards, .featherweight, game.card_context())) return;
    const k = &game.player.knock;
    k.* = .{ k[0] * feather_knock, k[1] * feather_knock };
}

// before the player's update: Featherweight ends the flight so a roll starts at once
pub fn roll_out(game: *Game, press: combat.Press) void {
    if (press != .roll or !game.player.flinching()) return;
    if (armed(&game.cards, .featherweight, game.card_context())) game.player.knock = .{ 0, 0 };
}

// a hit aimed at the player: true when a perk takes it instead
pub fn soaks(game: *Game, from: [2]f32) bool {
    const at = game.perks.soul.middle();
    switch (game.perks.take_hit(&game.cards)) {
        .none => return false,
        .spared => return true,
        .took => {
            const m = at.?;
            Effects.spark_off(game, m, m[1] + 8, from, soak_sparks);
            game.play_at(.soul_break, m[0]);
            return true;
        },
    }
}

test {
    _ = SlowSoul;
    _ = Homesick;
    _ = @import("test_perks.zig");
    _ = @import("walk_perks.zig");
}

//! the worn cards in play: each card's state, stepped and asked at its trigger site in the game

const std = @import("std");
const cards = @import("../../cards.zig");
const Game = @import("../../Game.zig");
const Binder = @import("../../cards/Binder.zig");
const Player = @import("../../Player.zig");
const player_health = @import("../../player/health.zig");
const combat = @import("../../fight/combat.zig");
const particles = @import("../world/particles.zig");
const recipes = @import("recipes");
const SlowSoul = @import("../../cards/SlowSoul.zig");
const Homesick = @import("../../cards/Homesick.zig");
const Rewind = @import("../../cards/Homesick/Rewind.zig");
const engine = @import("engine");
const game_sound = @import("../sound.zig");
const player_look = @import("../../player/look.zig");

const Worn = @This();

// how long a fired trigger lies face down before it stands up again (open question:
// plans/ui.txt says only "until ready"; one number for every trigger until the user picks)
pub const face_down_ticks = 10 * engine.layout.ticks_per_second;
const clang_reach_px = 24;
const soak_sparks = 10;
const stagger_sparks = 6;
const snap_dust = 8;

soul: SlowSoul = .{},
home: Homesick = .{},
rewind: Rewind = .{},
// the body as drawn the tick before, where a roll's image may take its pose from
stood: ?engine.layout.Sprite = null,
health_was: u8 = 0,
down_left: std.EnumArray(cards.Id, u16) = .initFill(0),

// what happened to the player this tick, as the worn cards read it
pub const Events = struct {
    // the body as it stood when a roll began now
    rolled: ?engine.layout.Sprite = null,
    roll_ticks: u16 = Player.roll_ticks,
    at: @Vector(2, f32) = .{ 0, 0 },
    // health lost since the tick before
    hit: bool = false,
};

pub const Out = struct {
    // Homesick: put the player here
    home: ?@Vector(2, f32) = null,
};

// a worn card, face up, live in this world context
pub fn armed(binder: *const Binder, card: cards.Id, ctx: Binder.Context) bool {
    if (binder.slot_of(card) == null or binder.is_down(card)) return false;
    return Binder.live(card, ctx);
}

pub fn fire(self: *Worn, binder: *Binder, card: cards.Id) void {
    binder.fire(card);
    if (binder.is_down(card)) self.down_left.set(card, face_down_ticks);
}

// one tick of the worn cards: fired triggers stand up in time, then each card reads the tick
pub fn tick(self: *Worn, binder: *Binder, ctx: Binder.Context, ev: Events) Out {
    for (std.enums.values(cards.Id)) |card| {
        const left = self.down_left.getPtr(card);
        if (left.* == 0) continue;
        left.* -= 1;
        if (left.* == 0) binder.ready(card);
    }
    var out: Out = .{};
    self.soul.step();
    if (binder.slot_of(.slow_soul) == null) self.soul = .{};
    if (ev.rolled) |image| if (armed(binder, .slow_soul, ctx)) {
        self.soul.leave(image, ev.roll_ticks);
    };
    self.home.step(ev.at, ev.hit);
    if (ev.rolled != null and armed(binder, .homesick, ctx) and self.home.open()) {
        out.home = self.home.back();
        self.home.spend();
        self.fire(binder, .homesick);
    }
    return out;
}

// a landed parry's clang: true when Ring True rings with it
pub fn clang(self: *Worn, binder: *Binder, ctx: Binder.Context) bool {
    if (!armed(binder, .ring_true, ctx)) return false;
    self.fire(binder, .ring_true);
    return true;
}

pub fn take_hit(self: *Worn, binder: *Binder) SlowSoul.Soak {
    const got = self.soul.soak();
    if (got == .took) self.fire(binder, .slow_soul);
    return got;
}

// after the player's update
pub fn moved(game: *Game) void {
    const self = &game.worn;
    const p = &game.player;
    const first = player_look.drawn(p, player_look.sprite_at(p, 0));
    // the image takes the step before the roll, not its first frame (the user's pick, 2026-12-07)
    const pose = self.stood orelse first;
    const out = self.tick(&game.cards, game.card_context(), .{
        .rolled = if (p.events.rolled) pose else null,
        .roll_ticks = p.rolling.ticks,
        .at = p.pos,
        .hit = game.vitals.health < self.health_was,
    });
    if (out.home != null) {
        particles.burst_off(game, .dust, p.feet_middle(), p.feet_middle()[1], snap_dust, 0.6);
        p.place(p.pos);
        const feet = p.feet_middle();
        self.rewind.begin(&self.home, feet - p.pos);
        game.shake = 0;
        game.sounds.insert(.home_freeze);
    }
    self.health_was = game.vitals.health;
    self.stood = player_look.drawn(p, player_look.sprite(p));
}

// before the world steps: true while Homesick's rewind holds it still (every actor,
// particle and clock, the ambience hushed), the player riding the line home
pub fn rewinding(game: *Game) bool {
    const r = &game.worn.rewind;
    if (r.beat() == .none) return false;
    r.step();
    if (!r.holding()) return false;
    game.sounds = .empty;
    game.calls = .{};
    game.shake = 0;
    for (&game.beds.values) |*bed| bed.gain = 0;
    const p = &game.player;
    if (r.beat() == .trace) {
        if (r.traced() == 1) game.sounds.insert(.home_rewind);
        p.prev_pos = p.pos;
        p.pos = r.head(r.traced());
    }
    if (r.landed()) {
        p.set_mode(.idle);
        const full = game.skilltree.max_health;
        const back = Homesick.returns_half_hearts;
        game.vitals.health = player_health.heal(game.vitals.health, back, full);
        game.vitals.stamina = 0;
        particles.burst_off(game, .dust, p.feet_middle(), p.feet_middle()[1], snap_dust, 0.6);
        game.sounds.insert(.home_snap);
    }
    return true;
}

comptime {
    const per_tick = 1.0 / @as(f32, engine.layout.ticks_per_second);
    const freeze: f32 = Rewind.freeze_ticks * per_tick;
    const trace: f32 = Rewind.trace_ticks * per_tick;
    const off = @abs(seconds(.home_freeze) - freeze) + @abs(seconds(.home_rewind) - trace);
    if (off > 1e-4) @compileError("Homesick's freeze and rewind sounds no longer last their beats");
}

fn seconds(sound: recipes.Id) f32 {
    var sum: f32 = 0;
    for (recipes.segments.get(sound)) |seg| sum += seg.dur;
    return sum;
}

// after a landed parry opened mob `opened`: Ring True staggers the mobs near
pub fn parried(game: *Game, opened: usize) void {
    if (!game.worn.clang(&game.cards, game.card_context())) return;
    const me = game.player.feet_middle();
    const r = &game.mobs;
    for (0..r.n) |i| {
        if (i == opened) continue;
        const m = r.middle(i);
        const d = m - me;
        if (@reduce(.Add, d * d) > clang_reach_px * clang_reach_px) continue;
        if (!r.stagger(i, me)) continue;
        particles.spark_off(game, m, r.foot_y(i), me, stagger_sparks);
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
pub fn soaks(game: *Game, from: @Vector(2, f32)) bool {
    const at = game.worn.soul.middle();
    switch (game.worn.take_hit(&game.cards)) {
        .none => return false,
        .spared => return true,
        .took => {
            const m = at.?;
            particles.spark_off(game, m, m[1] + 8, from, soak_sparks);
            game_sound.play_at(game, .soul_break, m[0]);
            return true;
        },
    }
}

test {
    _ = SlowSoul;
    _ = Homesick;
    _ = Rewind;
    _ = @import("test_cards.zig");
}

//! the worn cards in play: each card's state, stepped and asked at its trigger site in the game

const std = @import("std");
const cards = @import("../../cards.zig");
const FightScene = @import("../fight/Scene.zig");
const Binder = @import("../../cards/Binder.zig");
const Player = @import("../../Player.zig");
const player_health = @import("../../player/health.zig");
const combat = @import("../../fight/combat.zig");
const particles = @import("../fx/particles.zig");
const recipes = @import("recipes");
const SlowSoul = @import("../../cards/SlowSoul.zig");
const Homesick = @import("../../cards/Homesick.zig");
const Rewind = @import("../../cards/Homesick/Rewind.zig");
const engine = @import("engine");
const player_look = @import("../../player/look.zig");
const PlayerInventory = @import("../../player/Inventory.zig");
const AudioAmbienceHeard = @import("../../audio/ambience/Heard.zig");
const audio_ambience_beds = @import("../../audio/ambience/beds.zig");
const world_flora = @import("../../world/flora.zig");
const world_lighting = @import("../../world/lighting.zig");
const world_overworld = @import("../../world/overworld.zig");
const world_overworld_grid = @import("../../world/overworld/grid.zig");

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
health_was: u16 = 0,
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
pub fn tick(self: *Worn, binder: *Binder, ctx: Binder.Context, events: Events) Out {
    for (std.enums.values(cards.Id)) |card| {
        const left = self.down_left.getPtr(card);
        if (left.* == 0) continue;
        left.* -= 1;
        if (left.* == 0) binder.ready(card);
    }
    var out: Out = .{};
    self.soul.step();
    if (binder.slot_of(.slow_soul) == null) self.soul = .{};
    if (events.rolled) |image| if (armed(binder, .slow_soul, ctx)) {
        self.soul.leave(image, events.roll_ticks);
    };
    self.home.step(events.at, events.hit);
    const heads_home = events.rolled != null and armed(binder, .homesick, ctx) and
        self.home.open();
    if (heads_home) {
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

/// what the card triggers ask of the moment: night, tall plants, the form, the hands
pub fn context(
    player: *const Player,
    inventory: *const PlayerInventory,
    hour: f32,
) Binder.Context {
    return .{
        .night = world_lighting.is_night(hour),
        .tall_plants = wade(player).kind != .none,
        .wolf = player.form == .wolf,
        .vampire = player.form == .vampire,
        .cyborg = player.form == .cyborg,
        .blades = player.form == .human and !player.casts(),
        .lantern = inventory.held() == .lantern,
    };
}

/// the tall plants the player wades in, none mid hop
pub fn wade(player: *const Player) world_flora.Wade {
    if (player.ledge_hop != null) return .none;

    const feet = player.feet_middle();
    return world_flora.wade_at(&world_overworld.baked.tall, world_overworld_grid.w, feet);
}

// after the player's update
pub fn moved(self: *Worn, scene: FightScene) void {
    const player = scene.player;
    const first = player_look.drawn(player, player_look.sprite_at(player, 0));
    // the image takes the step before the roll, not its first frame (the user's pick, 2026-12-07)
    const pose = self.stood orelse first;
    const out = self.tick(scene.cards, context(scene.player, scene.inventory, scene.hour), .{
        .rolled = if (player.events.rolled) pose else null,
        .roll_ticks = player.rolling.ticks,
        .at = player.pos,
        .hit = scene.vitals.health < self.health_was,
    });
    if (out.home != null) {
        const left_from = player.feet_middle();
        particles.burst_off(scene.parts, .dust, left_from, left_from[1], snap_dust, 0.6);
        player.place(player.pos);
        const feet = player.feet_middle();
        self.rewind.begin(&self.home, feet - player.pos);
        scene.juice.shake = 0;
        scene.sounds.insert(.home_freeze);
    }
    self.health_was = scene.vitals.health;
    self.stood = player_look.drawn(player, player_look.sprite(player));
}

// before the world steps: true while Homesick's rewind holds it still (every actor,
// particle and clock, the ambience hushed), the player riding the line home
pub fn rewinding(
    self: *Worn,
    scene: FightScene,
    calls: *AudioAmbienceHeard.Calls,
    beds: *audio_ambience_beds.Levels,
) bool {
    const rewind = &self.rewind;
    if (rewind.beat() == .none) return false;
    rewind.step();
    if (!rewind.holding()) return false;
    scene.sounds.* = .empty;
    calls.* = .{};
    scene.juice.shake = 0;
    for (&beds.values) |*bed| bed.gain = 0;
    const player = scene.player;
    if (rewind.beat() == .trace) {
        if (rewind.traced() == 1) scene.sounds.insert(.home_rewind);
        player.prev_pos = player.pos;
        player.pos = rewind.head(rewind.traced());
    }
    if (rewind.landed()) {
        player.set_mode(.idle);
        const full = scene.skilltree.max_health;
        const back = Homesick.returns_hp;
        scene.vitals.health = player_health.heal(scene.vitals.health, back, full);
        scene.vitals.stamina = 0;
        const feet = player.feet_middle();
        particles.burst_off(scene.parts, .dust, feet, feet[1], snap_dust, 0.6);
        scene.sounds.insert(.home_snap);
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
pub fn parried(self: *Worn, scene: FightScene, opened: usize) void {
    if (!self.clang(scene.cards, context(scene.player, scene.inventory, scene.hour))) return;
    const player_at = scene.player.feet_middle();
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (i == opened) continue;
        const middle = mobs.middle(i);
        const offset = middle - player_at;
        if (@reduce(.Add, offset * offset) > clang_reach_px * clang_reach_px) continue;
        if (!mobs.stagger(i, player_at)) continue;
        particles.spark_off(scene.parts, middle, mobs.foot_y(i), player_at, stagger_sparks);
    }
}

pub const feather_knock = 2;

// the player was just knocked back by a hit: Featherweight doubles it
pub fn knocked(scene: FightScene) void {
    const moment = context(scene.player, scene.inventory, scene.hour);
    if (!armed(scene.cards, .featherweight, moment)) return;
    const knock = &scene.player.knock;
    knock.* = .{ knock[0] * feather_knock, knock[1] * feather_knock };
}

// before the player's update: Featherweight ends the flight so a roll starts at once
pub fn roll_out(scene: FightScene, press: combat.Press) void {
    if (press != .roll or !scene.player.flinching()) return;
    const moment = context(scene.player, scene.inventory, scene.hour);
    if (armed(scene.cards, .featherweight, moment)) scene.player.knock = .{ 0, 0 };
}

// a hit aimed at the player: true when a perk takes it instead
pub fn soaks(self: *Worn, scene: FightScene, from: @Vector(2, f32)) bool {
    const at = self.soul.middle();
    switch (self.take_hit(scene.cards)) {
        .none => return false,
        .spared => return true,
        .took => {
            const soul_at = at.?;
            particles.spark_off(scene.parts, soul_at, soul_at[1] + 8, from, soak_sparks);
            scene.play_at(.soul_break, soul_at[0]);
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

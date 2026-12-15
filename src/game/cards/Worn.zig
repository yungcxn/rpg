//! the worn cards in play: each card's state, stepped and asked at its trigger site in the game
// (what a card does to the run: systems/cards/worn.zig)

const std = @import("std");
const cards = @import("../cards.zig");
const Binder = @import("../cards/Binder.zig");
const Player = @import("../Player.zig");
const SlowSoul = @import("../cards/SlowSoul.zig");
const Homesick = @import("../cards/Homesick.zig");
const HomesickRewind = @import("../cards/Homesick/Rewind.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const PlayerInventory = @import("../player/Inventory.zig");
const world_flora = @import("../world/flora.zig");
const world_lighting = @import("../world/lighting.zig");
const overworld = @import("../overworld.zig");
const world_grid = @import("../world/grid.zig");

const Worn = @This();

// how long a fired trigger lies face down before it stands up again (open question:
// plans/ui.txt says only "until ready"; one number for every trigger until the user picks)
pub const face_down_ticks = 10 * engine_shaders_layout.ticks_per_second;

soul: SlowSoul = .{},
home: Homesick = .{},
rewind: HomesickRewind = .{},
// the body as drawn the tick before, where a roll's image may take its pose from
stood: ?engine_shaders_layout.Sprite = null,
health_was: u16 = 0,
down_left: std.EnumArray(cards.Id, u16) = .initFill(0),

// what happened to the player this tick, as the worn cards read it
pub const Events = struct {
    // the body as it stood when a roll began now
    rolled: ?engine_shaders_layout.Sprite = null,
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
    return world_flora.wade_at(&overworld.baked.tall, world_grid.w, feet);
}

test {
    _ = SlowSoul;
    _ = Homesick;
    _ = HomesickRewind;
}

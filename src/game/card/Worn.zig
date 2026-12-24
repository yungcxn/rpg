//! the worn cards' state, stepped and asked where each triggers (effects: system/card/worn.zig)

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_card = @import("../card.zig");
const Binder = @import("Binder.zig");
const Player = @import("../Player.zig");
const SlowSoul = @import("SlowSoul.zig");
const Homesick = @import("Homesick.zig");
const Rewind = @import("Homesick/Rewind.zig");
const layout = @import("engine:shader/layout.zig");
const Inventory = @import("../player/Inventory.zig");
const world_flora = @import("../world/flora.zig");
const lighting = @import("../world/lighting.zig");
const game_overworld = @import("../overworld.zig");
const world_grid = @import("../world/grid.zig");

const Worn = @This();

// how long a fired trigger lies face down before it stands up again (open question:
// plans/ui.txt says only "until ready"; one number for every trigger until the user picks)
pub const face_down_ticks = 10 * layout.ticks_per_second;

soul: SlowSoul = .{},
home: Homesick = .{},
rewind: Rewind = .{},
// the body as drawn the tick before, where a roll's image may take its pose from
stood: ?layout.Sprite = null,
health_was: u16 = 0,
down_left: std.EnumArray(game_card.Id, u16) = .initFill(0),

// what happened to the player this tick, as the worn cards read it
pub const Events = struct {
    rolled: ?Roll = null,
    roll_ticks: u16 = Player.roll_ticks,
    // subpixels
    at: @Vector(2, i32) = .{ 0, 0 },
    lost_health: bool = false,
};

// a roll begun now: the body as it stood, the moment the cards are armed in
pub const Roll = struct { image: layout.Sprite, ctx: Binder.Context };

pub const Out = struct {
    // Homesick: put the player here, subpixels
    home: ?@Vector(2, i32) = null,
};

// a worn card, face up, live in this world context
pub fn armed(binder: *const Binder, id: game_card.Id, ctx: Binder.Context) bool {
    if (binder.slot_of(id) == null or binder.is_down(id)) return false;
    return Binder.live(id, ctx);
}

pub fn fire(self: *Worn, binder: *Binder, id: game_card.Id) void {
    binder.fire(id);
    if (binder.is_down(id)) self.down_left.set(id, face_down_ticks);
}

pub fn tick(self: *Worn, binder: *Binder, events: Events) Out {
    for (std.enums.values(game_card.Id)) |id| {
        const left = self.down_left.getPtr(id);
        if (left.* == 0) continue;
        left.* -= 1;
        if (left.* == 0) binder.ready(id);
    }
    var out: Out = .{};
    self.soul.step();
    if (binder.slot_of(.slow_soul) == null) self.soul = .{};
    if (events.rolled) |roll| if (armed(binder, .slow_soul, roll.ctx)) {
        self.soul.leave(roll.image, events.roll_ticks);
    };
    self.home.step(events.at, events.lost_health);
    const heads_home = if (events.rolled) |roll|
        armed(binder, .homesick, roll.ctx) and self.home.open()
    else
        false;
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

pub fn context(
    player: *const Player,
    inventory: *const Inventory,
    hour: f32,
) Binder.Context {
    return .{
        .night = lighting.is_night(hour),
        .tall_plants = wade(player).kind != .none,
        .wolf = player.form == .wolf,
        .vampire = player.form == .vampire,
        .cyborg = player.form == .cyborg,
        .blades = player.form == .human and !player.casts(),
        .lantern = inventory.held() == .lantern,
    };
}

pub fn wade(player: *const Player) world_flora.Wade {
    if (player.ledge_hop != null) return .none;

    const feet = fixed.px(player.feet_middle());
    return world_flora.wade_at(&game_overworld.grids.tall, world_grid.w, feet);
}

test {
    _ = SlowSoul;
    _ = Homesick;
    _ = Rewind;
}

//! the forge: the circle he holds open in front of him, the great sword growing out of it

open: bool = false,
level: u2 = 1,
// its charge, 0 to 1
grow: f32 = 0,
// ticks since it shut
shut: u8 = shut_ticks,

const Forge = @This();

const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_vampire_bloodslash = @import("../../../fight/form/vampire/bloodslash.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Context = @import("../Context.zig");
const Great = @import("Great.zig");
const Bloodslash = @import("../Bloodslash.zig");

pub const shut_ticks = 10;

pub fn shape(self: Forge) fight_form_vampire_bloodslash.Forge {
    return fight_form_vampire_bloodslash.forges[self.level - 1];
}

/// the ticks of a hold, from its press, that make it full
pub const full = fight_form_vampire_bloodslash.full;
/// px the circle stands in front of him
pub const circle_ahead = 19;

/// px the forge's circle stands in front of him and over his ground, off his drawn feet on the
/// screen (facing left as if right)
pub fn circle_spot(dir: SheetStrip.Dir) [2]f64 {
    return switch (dir) {
        .right, .left => .{ circle_ahead, -circle_up },
        .down => .{ 0, circle_ahead - circle_up },
        .up => .{ 0, -circle_ahead - circle_up },
    };
}

const circle_up = 10;
// ticks between two of the growing sword's beats, each this much higher
const grow_every = 12;
const grow_rise = 20;
/// px round him the red dark leaves clear
pub const clear = 54;

/// held it grows to its bling; let go full the great sword flies, let go early the circle shuts
pub fn forging(run: *Bloodslash, context: Context, motion: ?combat.Motion) void {
    const scene = context.scene;
    const player = scene.player;
    const forge = &run.forge;
    const x = player.feet_middle()[0];
    if (motion == .forge) {
        const owed = fight_form_vampire_bloodslash.forge_stacks - run.paid;
        if (!forge.open) {
            if (!Bloodslash.affords(scene, owed)) return run.refuse(scene);
            forge.* = .{ .open = true, .level = Bloodslash.level_of(player) };
            scene.play_at(.vamp_forge_open, x);
        }
        const from = fight_form_vampire_bloodslash.light_windup;
        const span = fight_form_vampire_bloodslash.full - from;
        const held = player.mode_ticks -| from;
        forge.grow = @min(1, @as(f32, @floatFromInt(held)) / span);
        if (held == span) {
            scene.play_at(.vamp_forge_full, x);
            scene.juice.shake = @max(scene.juice.shake, Bloodslash.full_shake);
        }
        if (held > 0 and held < span and held % grow_every == 0) {
            const pitch: i8 = @intCast(held / grow_every * grow_rise);
            scene.play_pitched(.vamp_forge_grow, x, Mixer.full, pitch);
        }
        if (forge.level == 3) run.darken(scene, forge.grow, clear, circle_ahead);
        return;
    }
    if (forge.open) {
        forge.open = false;
        forge.shut = 0;
        if (motion == .forge_throw and !Great.throw(run, scene)) return run.refuse(scene);
    } else if (forge.shut < shut_ticks) forge.shut += 1;
}

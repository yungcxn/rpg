//! what burns of the captain's lights the ground about it by night: patch, coals, guns, his pole

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const daylight = @import("engine:daylight.zig");
const Game = @import("../../../../Game.zig");
const blink = @import("../../../blink.zig");
const Lookout = @import("Lookout.zig");
const Captain = @import("../../../../system/weapon/Captain.zig");
const PoleInHands = @import("../../../../system/weapon/Captain/PoleInHands.zig");
const player_form_pirate = @import("../../../../player/form/pirate.zig");
const broadside = @import("../../../../art/form/pirate/captain/broadside.zig");
const fire_pole = @import("../../../../art/form/pirate/captain/fire_pole.zig");
const flare = @import("../../../../art/form/pirate/captain/flare.zig");

// the color of every fire of his, as his gun's
const fire_color = 0xffa040;
// a gun's flash is seen on the ground a little longer than its flame
const flash_life = broadside.flame_life + 3;

const Shine = struct { radius: f32, height: f32, age: u32 = 0, life: u32 = 1 };

const List = struct {
    lights: std.ArrayList(layout.Light),
    color: u32,

    // less and less till its fire is out, as the gun's
    fn add(list: *List, at: [2]f64, one: Shine) void {
        if (one.age >= one.life or list.lights.items.len == list.lights.capacity) return;
        const gone = @as(f32, @floatFromInt(one.age)) / @as(f32, @floatFromInt(one.life));
        list.lights.appendAssumeCapacity(.{
            .x = @floatCast(at[0]),
            .y = @floatCast(at[1]),
            .radius = one.radius * (1 - 0.6 * gone * gone),
            .color = list.color,
            .height = one.height,
        });
    }
};

/// written to `out`, how many; by day none
pub fn lights(game: *const Game, sun: [3]f32, out: []layout.Light) usize {
    const captain = &game.runs.captain;
    const color = daylight.by_night(fire_color, sun);
    if (!captain.awake or color == 0) return 0;
    const now = Lookout.now(game);
    var list: List = .{ .lights = .initBuffer(out), .color = color };
    if (captain.patch_there()) |patch| if (patch.lit) list.add(
        .{ patch.at[0], patch.at[1] + Lookout.soles_px },
        .{ .radius = @floatCast(12 + 1.3 * patch.radius), .height = 4 },
    );
    pole(&list, game, now);
    guns(&list, captain, now);
    for (&captain.marks.list) |*mark| {
        const age = mark.age(now) orelse continue;
        const at = Lookout.ground(mark.at);
        if (mark.kind == .flare) list.add(at, .{
            .radius = 16 + 18 * mark.size,
            .height = 8,
            .age = age,
            .life = flare.life,
        });
        if (mark.kind == .coals) list.add(at, .{
            .radius = 8 + 2 * mark.high,
            .height = mark.high,
            .age = age,
            .life = mark.life,
        });
    }
    return list.lights.items.len;
}

// one for all her guns, where the last one went off: a light each would be seven at a place
fn guns(list: *List, captain: *const Captain, now: u32) void {
    var last: ?*const @TypeOf(captain.guns.list[0]) = null;
    for (&captain.guns.list) |*shot| {
        const age = shot.age(now) orelse continue;
        if (age < flash_life and (last == null or shot.tick >= last.?.tick)) last = shot;
    }
    const shot = last orelse return;
    // she hangs over the field, the ground she lights lies under her
    const shadow_px = 21;
    const down = shot.ball.line + shadow_px;
    list.add(.{ shot.ball.from[0], down }, .{
        .radius = 40,
        .height = @floatCast(down - shot.ball.from[1]),
        .age = shot.age(now) orelse return,
        .life = flash_life,
    });
}

// faint: the grass about his feet
fn pole(list: *List, game: *const Game, now: u32) void {
    const player = &game.player;
    const worn = player.form == .pirate and player.hats.set == .scarf and player.mode != .morph;
    if (!worn or blink.off(game)) return;
    const one = player_form_pirate.shown(player);
    const held = PoleInHands.of(player, one, now) orelse return;
    const head = fire_pole.point(held.grip, 0, 0);
    var high: f64 = 0;
    for (game.runs.captain.fires.high) |own| high += @min(1.4, own);
    list.add(.{ head[0], held.soles }, .{
        .radius = @floatCast(12 + 3 * high),
        .height = @floatCast(@max(2, held.soles - head[1])),
    });
}

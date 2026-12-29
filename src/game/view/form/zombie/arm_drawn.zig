//! the zombie's own arm on the view: in his hand, on whom it hangs, on its way home; what it leaves

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const cell = @import("engine:sheet/cell.zig");
const Sorted = @import("engine:Sorted.zig");
const Player = @import("../../../Player.zig");
const WeaponArm = @import("../../../system/weapon/Arm.zig");
const stored = @import("../../../art/base/stored.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const loose_arm = @import("../../../art/form/zombie/loose_arm.zig");
const loose_arm_px = @import("../../../art/form/zombie/loose_arm_px.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const player_form_zombie_arm = @import("../../../player/form/zombie/arm.zig");
const Layer = @import("../../fight/Layer.zig");
const key_bias = @import("../../key_bias.zig");
const dug = @import("dug.zig");
const laid = @import("laid.zig");
const TellySeen = @import("TellySeen.zig");

const Tables = zombie_pack.Tables;
const Limb = player_form_zombie_arm.Limb;

pub const max_sprites = 420;
pub const max_ground = 2 * WeaponArm.Dig.most;

/// what it leaves in the grass, and its hand thrown open over it
pub fn add_marks(sorted: *Sorted, run: *const WeaponArm) void {
    for (&run.dig.all) |*mark| {
        const frame = mark.at_frame() orelse continue;
        const at = [2]f32{ @floatFromInt(mark.at[0]), @floatFromInt(mark.at[1]) };
        const up: f32 = @floatFromInt(mark.up);
        for (Tables.pieces(frame)) |piece| {
            if (mark.lies()) {
                const drawn = player_form_zombie.placed_piece(dug.piece(piece, at), at, mark.flip);
                sorted.add_ground(cell.flat(drawn));
                continue;
            }
            const raised = [2]f32{ at[0], at[1] - up };
            const drawn = player_form_zombie.placed_piece(piece, raised, mark.flip);
            sorted.add_keyed(cell.unlit(stored.aloft(drawn, @intCast(mark.up))), at[1] + over_foe);
        }
    }
}

const over_foe = 3;

/// the streaks of its fingers, on the tick his picture is on
pub fn add(sorted: *Sorted, player: *const Player, at: [2]f32, feet_key: f32) void {
    const held = player_form_zombie_arm.held(player) orelse return;
    for (Tables.pieces(held.frame())) |piece| {
        const nudge: f32 = switch (@as(Limb.Layer, @fromBackingInt(@intCast(piece.layer)))) {
            .uair => -0.12,
            // one too wide for a cell comes in two
            .air, .airb => 0.12,
        };
        const drawn = player_form_zombie.placed_piece(piece, at, held.flip);
        sorted.add_keyed(cell.unlit(drawn), feet_key + nudge);
    }
}

/// `feet`: where his picture stands on this frame, `key` its row
pub const Seen = struct {
    player: *const Player,
    run: *const WeaponArm,
    feet: [2]f32,
    key: f32,
    cam: [2]f32,
    tick: u64,
};

pub fn add_arm(sorted: *Sorted, seen: Seen) void {
    const bones = &seen.run.bones;
    if (!bones.known) return;
    const player = seen.player;
    const where = player.zombie.arm.where;
    const level = player_form_zombie_arm.level_of(player);
    // in his hand it goes with his picture, between two ticks too
    const sim = fixed.to_float(player.feet_middle());
    const own = where == .in_hand;
    const lag: [2]f64 = if (own) .{ seen.feet[0] - sim[0], seen.feet[1] - sim[1] } else .{ 0, 0 };
    const joints = bones.joints.moved(lag);

    const wrist = joints.wrist();
    const row = if (own) seen.feet[1] else @max(wrist[1], lowest(&joints)) + 1;
    const corner = [2]f64{ @round(joints.root()[0]), @round(row) };
    const near = joints.moved(.{ -corner[0], -corner[1] });

    var shape: ZombieShape = undefined;
    shape.clear();
    loose_arm_px.draw(&shape, &near, .{
        .level = level,
        .hand = bones.hand,
        .open = bones.open,
        .frame = @intCast(seen.tick / 2 % 0x10000),
        .spark = sparks(seen, level),
        .held = where == .in_hand or where == .dragged,
        .walks = if (bones.is_up()) .{
            .step = 1,
            .to_right = trig.cos(bones.way * std.math.pi / 180.0) >= 0,
        } else null,
        .alive = if (stirs(player)) 0.16 else 0,
    });
    const at = [2]f32{ @floatCast(corner[0]), @floatCast(corner[1]) };
    const key = if (own)
        seen.key + @as(f32, if (bones.over) 0.1 else -0.1)
    else
        at[1] + key_bias.shot;

    var layer: Layer = undefined;
    layer.begin(seen.cam);
    loose_arm_px.shade(&near, Shade{ .pen = layer.lit_pen(), .at = at });
    layer.put(sorted, TellySeen.on_ground);
    layer.begin(seen.cam);
    laid.lay(&shape, layer.lit_pen(), at, false);
    layer.put(sorted, key);
}

fn lowest(joints: *const loose_arm.Joints) f64 {
    var out: f64 = -std.math.inf(f64);
    for (joints.all()) |at| out = @max(out, at[1]);
    return out;
}

// light runs down the last level's now and then, and when it got hold higher up
fn sparks(seen: Seen, level: u2) u32 {
    const none = loose_arm_px.Look.no_spark;
    if (level < 3) return none;
    const every = 34;
    const since: u64 = @min(seen.run.spark / 2, seen.tick / 2 % every);
    return @intCast(@min(none, since));
}

fn stirs(player: *const Player) bool {
    return switch (player.zombie.arm.where) {
        .in_hand => player.mode == .idle or player.mode == .walk,
        .away => true,
        .on_foe, .dragged => false,
    };
}

const Shade = struct {
    pen: Layer.Pen,
    at: [2]f32,

    pub fn put(self: Shade, x: i32, y: i32) void {
        const off = [2]f32{ @floatFromInt(x), @floatFromInt(y) };
        self.pen.put(self.at[0] + off[0], self.at[1] + off[1], .navy);
    }
};

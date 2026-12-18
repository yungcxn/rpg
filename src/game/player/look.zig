//! how the player's body is drawn: strip, frame, facing, pose, blade art, the sprite between ticks

const std = @import("std");
const fight_combat = @import("../fight/combat.zig");
const fight_class = @import("../fight/class.zig");
const Player = @import("../Player.zig");
const Pose = @import("Pose.zig");
const art_player = @import("../art/player.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

// a knock this hard flashes the hurt body
const flash_knock = 2.0;

pub fn strip(player: *const Player) EngineSheetStrip {
    if (player.mode == .morph) {
        const cells = player.drawn_form().cells(player.scariness);
        return cells.morph orelse cells.look.idle.get(.down);
    }
    const look = player.shape().cells(player.scariness).look;
    if (player.grip != null) return look.hurt_flash.get(player.dir);
    if (player.flinching()) {
        const flash = @abs(player.knock[0]) + @abs(player.knock[1]) > flash_knock;
        return (if (flash) look.hurt_flash else look.hurt).get(player.dir);
    }
    return switch (player.mode) {
        .idle => (if (holds_cat(player)) art_player.kitty.idle_body else look.idle).get(player.dir),
        .walk => (if (holds_cat(player)) art_player.kitty.move_body else look.move).get(player.dir),
        .run => (if (holds_cat(player)) art_player.kitty.run_body else look.run).get(player.dir),
        .roll => look.roll.get(player.dir),
        .attack => attack_body(player).get(shown_dir(player)),
        .morph => unreachable,
    };
}

// Kittygun's cat in the arms: its bodies stand in for the look's
fn holds_cat(player: *const Player) bool {
    return player.fighter() == .kittygun and !player.niche.cat_out;
}

/// the facing drawn: the body's own, or the quarter a round move has turned to (from the facing
/// clockwise back to it, as the rake strikes)
pub fn shown_dir(player: *const Player) EngineSheetStrip.Dir {
    const rounds = pose(player).rounds;
    if (player.mode != .attack or rounds == 0) return player.dir;
    const move_spec = player.spec();
    if (!move_spec.out(player.mode_ticks)) return player.dir;
    const clockwise = [_]EngineSheetStrip.Dir{ .right, .down, .left, .up };
    const from = std.mem.indexOfScalar(EngineSheetStrip.Dir, &clockwise, player.dir).?;
    const passed = player.mode_ticks - move_spec.windup;
    const quarters = (passed * 4 * rounds + move_spec.active / 2) / move_spec.active;
    return clockwise[(from + quarters) % 4];
}

fn attack_body(player: *const Player) EngineSheetStrip.Strips {
    const own = player.shape().cells(player.scariness).bodies.getPtrConst(player.spec().motion).*;
    return own orelse pose(player).body;
}

pub fn pose(player: *const Player) *const Pose {
    return Pose.poses.getPtrConst(player.spec().motion);
}

pub fn blade_block(player: *const Player) art_player.sword.Source {
    if (player.spec().motion == .pounce) return art_player.sword.pounce;
    const class = blade_class(player);
    const whirling = player.mode == .attack and player.spec().whirling(player.mode_ticks);
    if (whirling) if (art_player.sword.whirl(class)) |whirl| return whirl;
    return art_player.sword.block(class, pose(player).arc);
}

pub fn blade_class(player: *const Player) u8 {
    return blade_rows.get(player.fighter());
}

// each class's blade art row: its own by name, a scroll the hedgecutter's, the rest the claws'
const blade_rows = blk: {
    var rows: std.EnumArray(fight_combat.Weapon, u8) = .initFill(art_player.sword.claws);
    for (std.enums.values(fight_combat.Weapon)) |weapon| {
        const name = if (fight_class.is_scroll(weapon)) "hedgecutter" else @tagName(weapon);
        for (art_player.sword.weapons, 0..) |row, i| {
            if (std.mem.eql(u8, row, name)) rows.set(weapon, i);
        }
    }
    break :blk rows;
};

pub fn off_blade(player: *const Player) ?art_player.sword.Source {
    if (player.fighter() != .shears) return null;
    return art_player.sword.off_hand(pose(player).arc);
}

/// the fighter draws its own blade art (its level looks and hits), not a borrowed one
pub fn draws_own_blade(player: *const Player) bool {
    return fight_class.by_weapon.getPtrConst(player.fighter()).kind == .blade;
}

// the move's own crescent, when its class has one drawn
pub fn smeared(player: *const Player) ?art_player.sword.Source {
    if (player.spec().motion == .pounce) return null;
    return art_player.sword.smeared(blade_class(player), player.spec().smear);
}

pub fn frame(player: *const Player) u32 {
    const per: u32 = switch (player.mode) {
        .idle => player.shape().idle_ticks,
        .walk => Player.walk_frame_ticks,
        .run => Player.run_frame_ticks,
        .roll => return player.mode_ticks * strip(player).frames / player.rolling.ticks,
        .attack => {
            const move_pose = pose(player);
            if (!move_pose.strides) {
                return move_pose.frames[fight_combat.phase(player.spec(), player.mode_ticks)];
            }
            if (player.niche.run_ticks == 0) return 0;
            const stride_frames = strip(player).frames - 1;
            return 1 + player.niche.run_ticks / Player.run_frame_ticks % stride_frames;
        },
        .morph => {
            if (player.change_beats()) |beats| {
                return beats[EngineSheetStrip.beat_at(beats, player.mode_ticks -| 1)].frame;
            }
            const frames = strip(player).frames;
            const index = player.mode_ticks * frames / player.morph_len();
            return if (player.morph_to == .human) frames - 1 - index else index;
        },
    };
    return (player.mode_ticks / per) % strip(player).frames;
}

pub fn sprite(player: *const Player) engine_shader_layout.Sprite {
    return sprite_at(player, 1);
}

// FIXME perf: the player's look is worked out again at every call: sprite_at runs strip() directly
//   and again inside frame(), drawn() a third time; in attack mode each strip() calls Player.spec()
//   2-4 times (attack_body, pose, shown_dir, rounds), frame() adds 4 runtime u32 divisions; callers
//   a frame: view/camera.zig, view/world/light.zig, view/player.zig (x2), look.zig blade, and
//   kittygun, carry, onlooker, lantern, form/vampire; a tick: Game.zig step_player (x2),
//   system/card/worn.zig (x2), sound.footfalls (release asm: view.scene.sprites has 19 Player.spec
//   and 12 Player.fighter calls)
//   fix: one `Shown` (strip, frame, dir, *const Pose, motion) built from a single spec() value: the
//   view builds it once a frame into Seen (beside blade_look, view/fight.zig) and the tick once
//   after Player.update; sprite_at, drawn, blade_block and smeared take it
//   gain: an attack frame ~30-60 spec() calls: ~3-6 us release before the class.zig fix, 0.5-1 us
//   after; idle 10-20 strip() and 20-40 divisions (~0.1 us); debug ~10x
pub fn sprite_at(player: *const Player, alpha: f32) engine_shader_layout.Sprite {
    const x = player.prev_pos[0] + (player.pos[0] - player.prev_pos[0]) * alpha;
    const y = player.prev_pos[1] + (player.pos[1] - player.prev_pos[1]) * alpha;

    const cell = strip(player).cell(frame(player));
    return engine_sheet_cell.sprite(
        x - overhang(player),
        y,
        cell,
        player.drawn_form().tiles_wide,
        2,
    );
}

pub fn overhang(player: *const Player) f32 {
    return @as(
        f32,
        @floatFromInt(player.drawn_form().tiles_wide - 1),
    ) * engine_shader_layout.tile_px / 2;
}

pub fn drawn(
    player: *const Player,
    placed: engine_shader_layout.Sprite,
) engine_shader_layout.Sprite {
    const body = strip(player);
    const size: engine_shader_layout.Size = @bitCast(placed.size);
    const dx =
        @as(f32, @floatFromInt(@as(i32, body.w) - size.w)) * engine_shader_layout.tile_px / 2;
    const dy = @as(f32, @floatFromInt(@as(i32, body.h) - size.h)) * engine_shader_layout.tile_px;
    return engine_sheet_cell.sprite(placed.x - dx, placed.y - dy, placed.cell, body.w, body.h);
}

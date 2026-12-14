//! how the player's body is drawn: its strip and frame, the facing shown, the pose and the
// blade art of the move, the sprite between two ticks (the rules: Player.zig)

const std = @import("std");
const combat = @import("../fight/combat.zig");
const Player = @import("../Player.zig");
const Pose = @import("Pose.zig");
const art_player = @import("../art/player.zig");
const engine = @import("engine");

// a knock this hard flashes the hurt body
const flash_knock = 2.0;

pub fn strip(player: *const Player) engine.Strip {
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
        .idle => look.idle.get(player.dir),
        .walk => look.move.get(player.dir),
        .run => look.run.get(player.dir),
        .roll => look.roll.get(player.dir),
        .attack => attack_body(player).get(shown_dir(player)),
        .morph => unreachable,
    };
}

/// the facing drawn: the body's own, or the quarter a round move has turned to (from the facing
/// clockwise back to it, as the rake strikes)
pub fn shown_dir(player: *const Player) engine.Strip.Dir {
    const rounds = pose(player).rounds;
    if (player.mode != .attack or rounds == 0) return player.dir;
    const s = player.spec();
    if (!s.out(player.mode_ticks)) return player.dir;
    const clockwise = [_]engine.Strip.Dir{ .right, .down, .left, .up };
    const from = std.mem.indexOfScalar(engine.Strip.Dir, &clockwise, player.dir).?;
    const passed = player.mode_ticks - s.windup;
    return clockwise[(from + (passed * 4 * rounds + s.active / 2) / s.active) % 4];
}

pub fn attack_body(player: *const Player) engine.Strip.Strips {
    const own = player.shape().cells(player.scariness).bodies.get(player.spec().motion);
    return own orelse pose(player).body;
}

pub fn pose(player: *const Player) *const Pose {
    return Pose.poses.getPtrConst(player.spec().motion);
}

pub fn blade_block(player: *const Player) art_player.sword.Source {
    if (player.spec().motion == .pounce) return art_player.sword.pounce;
    const class = blade_class(player);
    const whirling = player.mode == .attack and player.spec().whirling(player.mode_ticks);
    if (whirling) if (art_player.sword.whirl(class)) |w| return w;
    return art_player.sword.block(class, pose(player).arc);
}

pub fn blade_class(player: *const Player) u8 {
    return blade_rows.get(player.fighter());
}

// each class's blade art row: its own by name, a scroll the hedgecutter's, the rest the claws'
const blade_rows = blk: {
    var t: std.EnumArray(combat.Weapon, u8) = .initFill(art_player.sword.claws);
    for (std.enums.values(combat.Weapon)) |w| {
        const name = if (combat.is_scroll(w)) "hedgecutter" else @tagName(w);
        for (art_player.sword.weapons, 0..) |row, i| {
            if (std.mem.eql(u8, row, name)) t.set(w, i);
        }
    }
    break :blk t;
};

/// Shears' second blade, in the off hand (none for every other fighter)
pub fn off_blade(player: *const Player) ?art_player.sword.Source {
    if (player.fighter() != .shears) return null;
    return art_player.sword.off_hand(pose(player).arc);
}

/// the fighter draws its own blade art (its level looks and hits), not a borrowed one
pub fn own_blade(player: *const Player) bool {
    return combat.classes.get(player.fighter()).kind == .blade;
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
            const at = pose(player);
            if (!at.strides) return at.frames[combat.phase(player.spec(), player.mode_ticks)];
            if (player.niche.running == 0) return 0;
            return 1 + player.niche.running / Player.run_frame_ticks % (strip(player).frames - 1);
        },
        .morph => {
            if (player.change_beats()) |beats| {
                return beats[engine.Strip.beat_at(beats, player.mode_ticks -| 1)].frame;
            }
            const n = strip(player).frames;
            const f = player.mode_ticks * n / player.morph_len();
            return if (player.morph_to == .human) n - 1 - f else f;
        },
    };
    return (player.mode_ticks / per) % strip(player).frames;
}

pub fn sprite(player: *const Player) engine.layout.Sprite {
    return sprite_at(player, 1);
}

pub fn sprite_at(player: *const Player, alpha: f32) engine.layout.Sprite {
    const x = player.prev_pos[0] + (player.pos[0] - player.prev_pos[0]) * alpha;
    const y = player.prev_pos[1] + (player.pos[1] - player.prev_pos[1]) * alpha;

    const cell = strip(player).cell(frame(player));
    return engine.cell.sprite(x - overhang(player), y, cell, player.drawn_form().tiles_wide, 2);
}

pub fn overhang(player: *const Player) f32 {
    return @as(f32, @floatFromInt(player.drawn_form().tiles_wide - 1)) * engine.layout.tile_px / 2;
}

pub fn drawn(player: *const Player, at: engine.layout.Sprite) engine.layout.Sprite {
    const s = strip(player);
    const size: engine.layout.Size = @bitCast(at.size);
    const dx = @as(f32, @floatFromInt(@as(i32, s.w) - size.w)) * engine.layout.tile_px / 2;
    const dy = @as(f32, @floatFromInt(@as(i32, s.h) - size.h)) * engine.layout.tile_px;
    return engine.cell.sprite(at.x - dx, at.y - dy, at.cell, s.w, s.h);
}

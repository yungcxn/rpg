//! how the player's body is drawn: its strip and frame, the facing shown, the pose and the
// blade art of the move, the sprite between two ticks (the rules: Player.zig)

const std = @import("std");
const combat = @import("../fight/combat.zig");
const Player = @import("../Player.zig");
const Pose = @import("Pose.zig");
const art_player = @import("../art/player.zig");
const engine = @import("engine");
const poses = Pose.poses;

const Dir = engine.Strip.Dir;
const Weapon = combat.Weapon;
const tile_px = engine.frame.tile_px;
// a knock this hard flashes the hurt body
const flash_knock = 2.0;

pub fn strip(self: *const Player) engine.Strip {
    if (self.mode == .morph) {
        const cells = self.drawn_form().cells(self.scariness);
        return cells.morph orelse cells.look.idle.get(.down);
    }
    const look = self.shape().cells(self.scariness).look;
    if (self.grip != null) return look.hurt_flash.get(self.dir);
    if (self.flinching()) {
        const flash = @abs(self.knock[0]) + @abs(self.knock[1]) > flash_knock;
        return (if (flash) look.hurt_flash else look.hurt).get(self.dir);
    }
    return switch (self.mode) {
        .idle => look.idle.get(self.dir),
        .walk => look.move.get(self.dir),
        .run => look.run.get(self.dir),
        .roll => look.roll.get(self.dir),
        .attack => attack_body(self).get(self.shown_dir()),
        .morph => unreachable,
    };
}

/// the facing drawn: the body's own, or the quarter a round move has turned to (from the facing
/// clockwise back to it, as the rake strikes)
pub fn shown_dir(self: *const Player) Dir {
    if (self.mode != .attack or !self.pose().round) return self.dir;
    const s = self.spec();
    if (!s.out(self.mode_ticks)) return self.dir;
    const clockwise = [_]Dir{ .right, .down, .left, .up };
    const from = std.mem.indexOfScalar(Dir, &clockwise, self.dir).?;
    const passed = self.mode_ticks - s.windup;
    return clockwise[(from + (passed * 4 + s.active / 2) / s.active) % 4];
}

pub fn attack_body(self: *const Player) engine.Strip.Strips {
    const own = self.shape().cells(self.scariness).bodies.get(self.spec().motion);
    return own orelse self.pose().body;
}

pub fn pose(self: *const Player) *const Pose {
    return poses.getPtrConst(self.spec().motion);
}

pub fn blade_block(self: *const Player) art_player.sword.Source {
    if (self.spec().motion == .pounce) return art_player.sword.pounce;
    return art_player.sword.block(self.blade_class(), self.pose().arc);
}

pub fn blade_class(self: *const Player) u8 {
    return blade_rows.get(self.fighter());
}

// each class's blade art row: its own by name, a scroll the hedgecutter's, the rest the claws'
const blade_rows = blk: {
    var t: std.EnumArray(Weapon, u8) = .initFill(art_player.sword.claws);
    for (std.enums.values(Weapon)) |w| {
        const name = if (combat.is_scroll(w)) "hedgecutter" else @tagName(w);
        for (art_player.sword.weapons, 0..) |row, i| {
            if (std.mem.eql(u8, row, name)) t.set(w, i);
        }
    }
    break :blk t;
};

/// Shears' second blade, in the off hand (none for every other fighter)
pub fn off_blade(self: *const Player) ?art_player.sword.Source {
    if (self.fighter() != .shears) return null;
    return art_player.sword.off_hand(self.pose().arc);
}

/// the fighter draws its own blade art (its level looks and hits), not a borrowed one
pub fn own_blade(self: *const Player) bool {
    return combat.classes.get(self.fighter()).kind == .blade;
}

// the move's own crescent, when its class has one drawn
pub fn smeared(self: *const Player) ?art_player.sword.Source {
    if (self.spec().motion == .pounce) return null;
    return art_player.sword.smeared(self.blade_class(), self.spec().smear);
}

pub fn frame(self: *const Player) u32 {
    const per: u32 = switch (self.mode) {
        .idle => self.shape().idle_ticks,
        .walk => Player.walk_frame_ticks,
        .run => Player.run_frame_ticks,
        .roll => return self.mode_ticks * self.strip().frames / Player.roll_ticks,
        .attack => {
            const at = self.pose();
            if (!at.strides) return at.frames[combat.phase(self.spec(), self.mode_ticks)];
            if (self.niche.running == 0) return 0;
            return 1 + self.niche.running / Player.run_frame_ticks % (self.strip().frames - 1);
        },
        .morph => {
            if (self.change_beats()) |beats| {
                return beats[engine.Strip.beat_at(beats, self.mode_ticks -| 1)].frame;
            }
            const n = self.strip().frames;
            const f = self.mode_ticks * n / self.morph_len();
            return if (self.morph_to == .human) n - 1 - f else f;
        },
    };
    return (self.mode_ticks / per) % self.strip().frames;
}

pub fn sprite(self: *const Player) engine.frame.Sprite {
    return self.sprite_at(1);
}

pub fn sprite_at(self: *const Player, alpha: f32) engine.frame.Sprite {
    const x = self.prev_pos[0] + (self.pos[0] - self.prev_pos[0]) * alpha;
    const y = self.prev_pos[1] + (self.pos[1] - self.prev_pos[1]) * alpha;

    const cell = self.strip().cell(self.frame());
    return engine.cell.sprite(x - self.overhang(), y, cell, self.drawn_form().tiles_wide, 2);
}

pub fn overhang(self: *const Player) f32 {
    return @as(f32, @floatFromInt(self.drawn_form().tiles_wide - 1)) * tile_px / 2;
}

pub fn drawn(self: *const Player, at: engine.frame.Sprite) engine.frame.Sprite {
    const s = self.strip();
    const size: engine.frame.Size = @bitCast(at.size);
    const dx = @as(f32, @floatFromInt(@as(i32, s.w) - size.w)) * tile_px / 2;
    const dy = @as(f32, @floatFromInt(@as(i32, s.h) - size.h)) * tile_px;
    return engine.cell.sprite(at.x - dx, at.y - dy, at.cell, s.w, s.h);
}

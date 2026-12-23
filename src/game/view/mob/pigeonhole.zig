//! the pigeonhole as a sprite: its frames by what it does, the catch and the filing

const std = @import("std");
const timing = @import("../timing.zig");
const Grip = @import("../../player/Grip.zig");
const art_mob_pigeonhole = @import("../../art/mob/pigeonhole.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const MobSeen = @import("Seen.zig");

const catch_ticks = 6;
const shake_ticks = 2;

pub const eye = [3]f32{ 16, 28, 33 };
pub const tiles = [2]usize{ art_mob_pigeonhole.w, art_mob_pigeonhole.h };
pub const on_feet = timing.feet_cells(
    &.{art_mob_pigeonhole.shut},
    &.{
        art_mob_pigeonhole.roll,              body_rows(art_mob_pigeonhole.spread),
        body_rows(art_mob_pigeonhole.catch_), art_mob_pigeonhole.file,
        art_mob_pigeonhole.jam,
    },
);

// a strip's bottom `h` rows: the body's top is measured there, the tongs reaching over it are
// no body (the poise bar keeps its place)
fn body_rows(strips: SheetStrip.Strips) SheetStrip.Strips {
    var out = strips;
    for (std.enums.values(SheetStrip.Dir)) |dir| {
        var strip = out.get(dir);
        strip.ty += strip.h - art_mob_pigeonhole.h;
        strip.h = art_mob_pigeonhole.h;
        out.set(dir, strip);
    }
    return out;
}

pub fn sprite(seen: MobSeen, i: usize) layout.Sprite {
    const mobs = seen.mobs;
    const tick = seen.tick;
    const dir = SheetStrip.facing(mobs.face[i]);
    const timer = mobs.timer[i];
    const anim: SheetStrip, const frame: u32 = switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{
            art_mob_pigeonhole.roll.get(dir),
            tick / timing.walk_ticks,
        },
        .windup => .{ art_mob_pigeonhole.spread.get(dir), 0 },
        .lunge => .{ art_mob_pigeonhole.catch_.get(dir), 0 },
        .recover => gripping(seen.grip, i, dir),
        .file => filing(mobs.row(i).decoy.?.file, timer, dir),
        .open, .stagger => .{ art_mob_pigeonhole.jam.get(dir), 0 },
        .down => .{ art_mob_pigeonhole.shut, 0 },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .own => unreachable,
    };
    const shaking = mobs.state[i] == .open and tick / shake_ticks % 2 == 1;
    const nudge: f32 = if (shaking) 1 else 0;
    const tiles_w: f32 = @floatFromInt(anim.w);
    const tiles_h: f32 = @floatFromInt(anim.h);
    const at = mobs.drawn_at(i);
    const x = at[0] + (mobs.size_px(i) - tiles_w * layout.tile_px) / 2 + nudge;
    const y = at[1] + mobs.size_px(i) - tiles_h * layout.tile_px;
    const sheet_cell = anim.cell(frame);
    const sprite_up = cell.sprite(x, y, sheet_cell, anim.w, anim.h);
    return cell.feet_up(sprite_up, art_mob_pigeonhole.feet_up);
}

// the catch's two frames, then the filing's five spread over the rest of the time
fn filing(ticks: u16, timer: u16, dir: SheetStrip.Dir) struct { SheetStrip, u32 } {
    const done: u32 = ticks - timer;
    if (done < 2 * catch_ticks) return .{ art_mob_pigeonhole.catch_.get(dir), done / catch_ticks };
    const frames = art_mob_pigeonhole.file.get(dir).frames;
    const step = (done - 2 * catch_ticks) * frames / (ticks - 2 * catch_ticks);
    return .{ art_mob_pigeonhole.file.get(dir), @min(step, frames - 1) };
}

const grip_shake_ticks = 3;
const release_ticks = 6;

// holding the player the tongs shudder with the body, open at the throw, then shut again
fn gripping(
    held: ?Grip,
    i: usize,
    dir: SheetStrip.Dir,
) struct { SheetStrip, u32 } {
    const grip = held orelse return .{ art_mob_pigeonhole.catch_.get(dir), 1 };
    if (grip.by != i) return .{ art_mob_pigeonhole.catch_.get(dir), 1 };
    return switch (grip.beat()) {
        .lift => .{ art_mob_pigeonhole.catch_.get(dir), 1 },
        .shake => .{ art_mob_pigeonhole.catch_.get(dir), grip.tick / grip_shake_ticks % 2 },
        .fly => if (grip.tick - Grip.hoist_ticks - Grip.shake_ticks < release_ticks)
            .{ art_mob_pigeonhole.spread.get(dir), 0 }
        else
            .{ art_mob_pigeonhole.catch_.get(dir), 1 },
    };
}

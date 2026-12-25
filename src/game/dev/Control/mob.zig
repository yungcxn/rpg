//! ctl commands that set the mobs: a state, a kind, a new one

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const tile_grid = @import("engine:tile/grid.zig");
const entity_mob = @import("../../entity/mob.zig");
const Shots = @import("../../entity/Shots.zig");
const Status = @import("../../entity/Status.zig");

const Control = @import("../Control.zig");

pub fn cmd_mob(call: Control.Call) ?[]const u8 {
    const mobs = &call.game.mobs;
    const mob = std.fmt.parseInt(usize, call.args.next() orelse "", 10) catch return "err bad mob";
    if (mob >= mobs.n) return "err no such mob";
    const state = std.meta.stringToEnum(@TypeOf(mobs.state[0]), call.args.next() orelse "") orelse
        return "err bad state";
    const ticks = std.fmt.parseInt(u16, call.args.next() orelse "", 10) catch
        return "err bad ticks";
    const attack = std.fmt.parseInt(u8, call.args.next() orelse "0", 10) catch
        return "err bad attack";
    const row = mobs.row(mob);
    if (attack >= row.attacks.len + @intFromBool(row.guard != null)) return "err no such attack";
    mobs.state[mob] = state;
    mobs.timer[mob] = ticks;
    mobs.pick[mob] = attack;
    mobs.aim[mob] = .{ 0, 0 };
    mobs.hp[mob] = if (state == .down) 0 else @max(mobs.hp[mob], 1);
    return "ok";
}

/// a mob's shot at the player from `dx` `dy` px off his feet
pub fn cmd_shoot(call: Control.Call) ?[]const u8 {
    const game = call.game;
    const kind = std.meta.stringToEnum(Shots.Kind, call.args.next() orelse "") orelse
        return "err bad kind";
    const dx = std.fmt.parseInt(i16, call.args.next() orelse "", 10) catch return "err bad dx";
    const dy = std.fmt.parseInt(i16, call.args.next() orelse "", 10) catch return "err bad dy";
    if (dx == 0 and dy == 0) return "err no way to fly";
    const off = fixed.from_px(.{ dx, dy });
    const up = fixed.from_px(.{ 0, Shots.specs.getPtrConst(kind).up });
    const at = game.player.feet_middle() + off - up;
    game.shots.spawn(kind, .mob, at, fixed.unit(-off), shot_damage);
    return "ok";
}

const shot_damage = 10;

/// mob i's shield cracked once more, as its own way would
pub fn cmd_crack(call: Control.Call) ?[]const u8 {
    const mobs = &call.game.mobs;
    const mob = std.fmt.parseInt(usize, call.args.next() orelse "", 10) catch return "err bad mob";
    if (mob >= mobs.n) return "err no such mob";
    mobs.shield[mob].crack();
    return "ok";
}

pub fn cmd_kind(call: Control.Call) ?[]const u8 {
    const mobs = &call.game.mobs;
    const mob = std.fmt.parseInt(usize, call.args.next() orelse "", 10) catch return "err bad mob";
    if (mob >= mobs.n) return "err no such mob";
    const kind = std.meta.stringToEnum(@TypeOf(mobs.kind[0]), call.args.next() orelse "") orelse
        return "err bad kind";
    mobs.kind[mob] = kind;
    mobs.join_tables(mob);
    mobs.hp[mob] = if (call.args.next()) |hp| std.fmt.parseInt(u16, hp, 10) catch
        return "err bad hp" else mobs.row(mob).hp;
    mobs.poise[mob] = mobs.row(mob).poise;
    mobs.state[mob] = .patrol;
    mobs.timer[mob] = 0;
    return "ok";
}

pub fn cmd_spawn(call: Control.Call) ?[]const u8 {
    const mobs = &call.game.mobs;
    const kind = std.meta.stringToEnum(@TypeOf(mobs.kind[0]), call.args.next() orelse "") orelse
        return "err bad kind";
    const tile_x = std.fmt.parseInt(i32, call.args.next() orelse "", 10) catch return "err bad tx";
    const tile_y = std.fmt.parseInt(i32, call.args.next() orelse "", 10) catch return "err bad ty";
    const mob = if (call.args.next()) |slot|
        std.fmt.parseInt(usize, slot, 10) catch return "err bad mob"
    else
        mobs.n;
    if (mob > mobs.n) return "err no such mob";
    if (mob == entity_mob.max) return "err every mob slot is taken";
    mobs.n = @max(mobs.n, @as(u8, @intCast(mob + 1)));
    mobs.kind[mob] = kind;
    mobs.home[mob] = fixed.from_px(tile_grid.corner_of(.{ tile_x, tile_y }));
    mobs.join_tables(mob);
    mobs.rest(mob);
    call.game.statuses.clear(Status.Carrier.mob(mob));
    return "ok";
}

/// every awake mob and loose thing, off the player's feet in px, as many as the line holds
pub fn cmd_around(call: Control.Call) ?[]const u8 {
    const mobs = &call.game.mobs;
    const loose = &call.game.loose;
    const feet = call.game.player.feet_middle();
    var line = std.Io.Writer.fixed(call.buf);
    for (0..mobs.n) |i| {
        if (mobs.asleep(i)) continue;
        const own = if (mobs.row(i).own) mobs.own.of(i).* else @TypeOf(mobs.own.of(i).*){};
        const off = fixed.px(mobs.feet(i) - feet);
        line.print("mob:{d}:{t}:{t}:{d}:{d}:{d}:{d}:{d}:{d} ", .{
            i,         mobs.kind[i],          mobs.state[i], mobs.timer[i], own.phase,
            own.count, mobs.shield[i].cracks, off[0],        off[1],
        }) catch return line.buffered();
    }
    for (0..loose.n) |k| {
        const off = fixed.px(loose.at[k] - feet);
        line.print("loose:{t}:{d}:{d}:{d}:{d} ", .{
            loose.kind[k], loose.age[k], loose.look[k], off[0], off[1],
        }) catch break;
    }
    return line.buffered();
}

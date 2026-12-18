//! ctl commands that set the mobs: a state, a kind, a new one

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const engine_tile_grid = @import("engine:tile/grid.zig");
const entity_mob = @import("../../entity/mob.zig");
const EntityStatus = @import("../../entity/Status.zig");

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
    mobs.home[mob] = engine_fixed.from_floats(.{
        engine_tile_grid.tile_pos(tile_x),
        engine_tile_grid.tile_pos(tile_y),
    });
    mobs.join_tables(mob);
    mobs.rest(mob);
    call.game.statuses.clear(EntityStatus.Carrier.mob(mob));
    return "ok";
}

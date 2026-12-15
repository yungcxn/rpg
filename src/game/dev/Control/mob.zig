//! ctl commands that set the mobs: a state, a kind

const std = @import("std");
const Game = @import("../../Game.zig");

const Control = @import("../Control.zig");

pub fn cmd_mob(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    const mobs = &game.mobs;
    const mob = std.fmt.parseInt(usize, args.next() orelse "", 10) catch return "err bad mob";
    if (mob >= mobs.n) return "err no such mob";
    const state = std.meta.stringToEnum(@TypeOf(mobs.state[0]), args.next() orelse "") orelse
        return "err bad state";
    const ticks = std.fmt.parseInt(u16, args.next() orelse "", 10) catch
        return "err bad ticks";
    const attack = std.fmt.parseInt(u8, args.next() orelse "0", 10) catch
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

pub fn cmd_kind(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    const mobs = &game.mobs;
    const mob = std.fmt.parseInt(usize, args.next() orelse "", 10) catch return "err bad mob";
    if (mob >= mobs.n) return "err no such mob";
    const kind = std.meta.stringToEnum(@TypeOf(mobs.kind[0]), args.next() orelse "") orelse
        return "err bad kind";
    mobs.kind[mob] = kind;
    mobs.join_tables(mob);
    mobs.hp[mob] = if (args.next()) |hp| std.fmt.parseInt(u16, hp, 10) catch
        return "err bad hp" else mobs.row(mob).hp;
    mobs.poise[mob] = mobs.row(mob).poise;
    mobs.state[mob] = .patrol;
    mobs.timer[mob] = 0;
    return "ok";
}

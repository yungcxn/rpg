//! ctl commands that set the mobs: a state, a kind

const std = @import("std");
const Game = @import("../../Game.zig");

const Control = @import("../Control.zig");

pub fn cmd_mob(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    const r = &game.mobs;
    const i = std.fmt.parseInt(usize, it.next() orelse "", 10) catch return "err bad mob";
    if (i >= r.n) return "err no such mob";
    const s = std.meta.stringToEnum(@TypeOf(r.state[0]), it.next() orelse "") orelse
        return "err bad state";
    const ticks = std.fmt.parseInt(u16, it.next() orelse "", 10) catch
        return "err bad ticks";
    const k = std.fmt.parseInt(u8, it.next() orelse "0", 10) catch
        return "err bad attack";
    const row = r.row(i);
    if (k >= row.attacks.len + @intFromBool(row.guard != null)) return "err no such attack";
    r.state[i] = s;
    r.timer[i] = ticks;
    r.pick[i] = k;
    r.aim[i] = .{ 0, 0 };
    r.hp[i] = if (s == .down) 0 else @max(r.hp[i], 1);
    return "ok";
}

pub fn cmd_kind(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    const r = &game.mobs;
    const i = std.fmt.parseInt(usize, it.next() orelse "", 10) catch return "err bad mob";
    if (i >= r.n) return "err no such mob";
    const k = std.meta.stringToEnum(@TypeOf(r.kind[0]), it.next() orelse "") orelse
        return "err bad kind";
    r.kind[i] = k;
    r.join_tables(i);
    r.hp[i] = if (it.next()) |hp| std.fmt.parseInt(u16, hp, 10) catch
        return "err bad hp" else r.row(i).hp;
    r.poise[i] = r.row(i).poise;
    r.state[i] = .patrol;
    r.timer[i] = 0;
    return "ok";
}

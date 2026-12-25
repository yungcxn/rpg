//! ctl commands that set the world: tp, clock, weather, cloud, stress, fx, ambience

const std = @import("std");
const weather = @import("../../world/weather.zig");
const Clouds = @import("../../world/Clouds.zig");

const Control = @import("../Control.zig");
const view_scene = @import("../../view/scene.zig");
const game_overworld = @import("../../overworld.zig");

pub fn cmd_tp(call: Control.Call) ?[]const u8 {
    const x = std.fmt.parseInt(i32, call.args.next() orelse "", 10) catch return "err bad x";
    const y = std.fmt.parseInt(i32, call.args.next() orelse "", 10) catch return "err bad y";
    call.game.teleport(x, y);
    return "ok";
}

pub fn cmd_clock(call: Control.Call) ?[]const u8 {
    const hour = std.fmt.parseFloat(f32, call.args.next() orelse "") catch return "err bad hour";
    call.game.counters.set_hour(hour);
    return "ok";
}

/// turns since high water, then since new moon, at the hour it is
pub fn cmd_tide(call: Control.Call) ?[]const u8 {
    const share = std.fmt.parseFloat(f32, call.args.next() orelse "") catch return "err bad share";
    call.game.counters.set_tide(share);
    if (call.args.next()) |word| {
        call.game.counters.set_moon(std.fmt.parseFloat(f32, word) catch return "err bad moon");
    }
    return "ok";
}

pub fn cmd_weather(call: Control.Call) ?[]const u8 {
    const name = call.args.next() orelse "";
    if (Control.eql(name, "auto")) {
        call.game.weather_forced = null;
        return "ok";
    }
    const kind = std.meta.stringToEnum(weather.Kind, name) orelse
        return "err weather clear rain storm fog windy auto";
    const strength = std.fmt.parseFloat(f32, call.args.next() orelse "1") catch
        return "err bad strength";
    call.game.weather_forced = .{ .kind = kind, .strength = std.math.clamp(strength, 0, 1) };
    return "ok";
}

pub fn cmd_cloud(call: Control.Call) ?[]const u8 {
    const kind = std.meta.stringToEnum(Clouds.Kind, call.args.next() orelse "") orelse
        return "err bad cloud kind";
    const tile_x = std.fmt.parseInt(i32, call.args.next() orelse "", 10) catch return "err bad tx";
    const tile_y = std.fmt.parseInt(i32, call.args.next() orelse "", 10) catch return "err bad ty";
    const amount = std.fmt.parseInt(u4, call.args.next() orelse "15", 10) catch
        return "err bad amount";
    const mid = [2]f32{ @floatFromInt(tile_x * 16 + 8), @floatFromInt(tile_y * 16 + 8) };
    call.game.clouds.add(&game_overworld.grids.cover, kind, mid, amount);
    return "ok";
}

pub fn cmd_stress(call: Control.Call) ?[]const u8 {
    const sprites = std.fmt.parseInt(u32, call.args.next() orelse "", 10) catch
        return "err bad sprite count";
    const lights = std.fmt.parseInt(u32, call.args.next() orelse "0", 10) catch
        return "err bad light count";
    call.control.stress_load = .{ .sprites = sprites, .lights = lights };
    return "ok";
}

pub fn cmd_fx(call: Control.Call) ?[]const u8 {
    const what = call.args.next() orelse "";
    const state_word = call.args.next() orelse "";
    const on = Control.eql(state_word, "on");
    if (!on and !Control.eql(state_word, "off")) return "err fx needs on or off";
    inline for (comptime std.meta.fieldNames(view_scene.Fx)) |name| if (Control.eql(what, name)) {
        @field(call.control.fx, name) = on;
        return "ok";
    };
    return "err fx shadows normals sun clouds wind impact";
}

pub fn cmd_ambience(call: Control.Call) ?[]const u8 {
    const word = call.args.next() orelse "";
    const on = Control.eql(word, "on");
    if (!on and !Control.eql(word, "off")) return "err ambience on|off";
    call.game.ambience_on = on;
    return "ok";
}

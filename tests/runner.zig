// runs a scenario file headless: same commands as the control socket, steps run instantly,
// verifiers check every tick, any `fail` or `err` reply fails the run
const std = @import("std");
const sim = @import("sim");
const verify = @import("verify.zig");

pub const view = [2]f32{ 320, 180 };

pub fn run(name: []const u8, script: []const u8) !void {
    var game = sim.Game.init(&sim.world.overworld);
    var ctl: sim.control.Control = .{};
    var buf: [512]u8 = undefined;
    var lines = std.mem.splitScalar(u8, script, '\n');
    var line_no: usize = 0;
    while (lines.next()) |raw| {
        line_no += 1;
        const line = sim.control.script_command(raw) orelse continue;
        const v: sim.control.View = .{
            .cam = sim.scene.camera(sim.scene.focus(&game), view),
            .view = view,
        };
        if (ctl.command(line, &game, v, &buf)) |reply| {
            if (std.mem.startsWith(u8, reply, "fail") or std.mem.startsWith(u8, reply, "err")) {
                std.log.err("{s}:{d}: {s} -> {s}", .{ name, line_no, line, reply });
                return error.ScenarioFailed;
            }
            continue;
        }
        if (ctl.probe_pending) {
            std.log.err("{s}:{d}: {s} needs the live game", .{ name, line_no, line });
            return error.LiveOnlyCommand;
        }
        while (true) {
            game.step(ctl.actions());
            verify.all(&game) catch |err| {
                std.log.err("{s}:{d}: {s} broke at tick {d}", .{ name, line_no, line, game.tick });
                return err;
            };
            if (ctl.ticked()) break;
        }
    }
}

//! the build: engine, sim and game modules, shaders, baked assets, tests and tool steps

const std = @import("std");

const shaders = @import("tool/shader.zig");
const tools_engine = @import("tool/engine.zig");
const blade_pack = @import("src/game/art/base/blade_pack.zig");

const name: []const u8 = "rpg";

pub fn build(b: *std.Build) void {
    const libs: Libs = .init(b);
    // the player release runs on any x86_64_v3 cpu (avx2, fma; kb/design/dev.txt), dev builds
    // on this one; -Dtarget or -Dcpu overrides both
    const release_floor: std.Target.Query = .{
        .cpu_model = .{ .explicit = &std.Target.x86.cpu.x86_64_v3 },
    };
    const default_target: std.Target.Query = if (libs.dev) .{} else release_floor;
    const target = b.standardTargetOptions(.{ .default_target = default_target });
    const optimize = b.standardOptimizeOption(.{});

    const engine = engine_tables(b, libs, target, optimize);
    const pngs = derive(b, libs, engine.host);
    const bakers = bake(b, libs, engine.host, pngs);
    const recipes = recipes_module(b, engine.game);
    const game_roots = GameRoots{
        .libs = libs,
        .blobs = bakers.blobs,
        .linked = .{
            data_object(b, "overworld_grids", bakers.grids, target),
            data_object(b, "body_store", bakers.body_store, target),
        },
        .engine = engine.game,
    };
    const game = game_roots.module(b, recipes, "src/game/main.zig", target, optimize);
    const sim = game_roots.module(b, recipes, "src/game/sim.zig", target, optimize);
    const library = game_roots.module(b, recipes, "src/game/lib.zig", target, optimize);
    // windows never reloads, so no library
    const reloads = libs.dev and target.result.os.tag != .windows;
    game_steps(b, game, if (reloads) library else null);

    // -Dbless: the scenario and grade tests rewrite their golden files and floors instead
    const test_options = b.addOptions();
    const bless = b.option(bool, "bless", "Rewrite test/golden from this run") orelse false;
    test_options.addOption(bool, "bless", bless);
    test_options.addOptionPathUntracked("golden_dir", b.path("test/golden"));
    test_options.addOptionPathUntracked("grades_dir", b.path("test/grade"));
    test_options.addOption([]const []const u8, "scenarios", names_in(b, "test/sim", ".txt"));
    const test_options_mod = test_options.createModule();
    // the headless scenario runner (test/runner.zig): the scenario tests and zig build listen
    const runner = b.createModule(.{
        .root_source_file = b.path("test/runner.zig"),
        .imports = &.{
            .{ .name = "sim", .module = sim },
            .{ .name = "test_options", .module = test_options_mod },
        },
    });
    tools_engine.import_all(engine.game, runner);
    const on_demand = tools(b, libs, engine, sim, runner, target, optimize);

    // the gate runs test-quick; the full set (test-quick, the walk shards, the exhaustive
    // walks optimized) runs in the commit hook through gate --full (the user 2026-12-07)
    const test_step = b.step("test", "Run all tests (the commit hook's gate --full)");
    const quick_step = b.step("test-quick", "The gate's tests: all but the exhaustive walks");
    test_step.dependOn(quick_step);
    quick_step.dependOn(on_demand.all);
    // a tool's tests run on a twin of its module, so the pngs they embed stay out of the tool
    const sheet_tests = twin(b, bakers.sheet, optimize);
    sheet_tests.addAnonymousImport("sheet_png", .{ .root_source_file = pngs.sheet });
    const menu_tests = twin(b, bakers.menu, optimize);
    menu_tests.addAnonymousImport("menu_png", .{ .root_source_file = pngs.menu });
    menu_tests.addAnonymousImport("sheet_png", .{ .root_source_file = pngs.sheet });
    const px_tests = twin(b, on_demand.px, optimize);
    const scenario_tests = b.createModule(.{
        .root_source_file = b.path("test/root.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "sim", .module = sim },
            .{ .name = "art", .module = libs.art },
            .{ .name = "runner", .module = runner },
            .{ .name = "listen", .module = on_demand.listen },
            .{ .name = "test_options", .module = test_options_mod },
        },
    });
    tools_engine.import_all(engine.game, scenario_tests);
    const recipes_tests = twin(b, recipes, optimize);
    const test_mods = [_]*std.Build.Module{
        game,
        scenario_tests,
        sheet_tests,
        menu_tests,
        px_tests,
        twin(b, libs.png, optimize),
        twin(b, libs.image, optimize),
        twin(b, libs.blob, optimize),
        twin(b, libs.art, optimize),
        twin(b, bakers.derive, optimize),
        twin(b, bakers.bodies, optimize),
        twin(b, bakers.ink, optimize),
        twin(b, bakers.limbs, optimize),
        twin(b, bakers.ways, optimize),
        twin(b, bakers.sword_places, optimize),
        twin(b, bakers.door_places, optimize),
        twin(b, bakers.spade_places, optimize),
        twin(b, bakers.plumb_places, optimize),
        twin(b, bakers.tube_places, optimize),
        twin(b, bakers.limb_places, optimize),
        twin(b, bakers.gibbet_places, optimize),
        twin(b, bakers.lamp_places, optimize),
        twin(b, bakers.rope_places, optimize),
        twin(b, on_demand.listen, optimize),
        twin(b, on_demand.loud, optimize),
        twin(b, on_demand.shot, optimize),
        twin(b, on_demand.page, optimize),
        twin(b, runner, optimize),
        recipes_tests,
        host_module(b, "tool/test_pool.zig", optimize, &.{}),
    };
    const pool = b.addExecutable(.{
        .name = "test_pool",
        .root_module = host_module(b, "tool/test_pool.zig", .safe, &.{}),
    });
    const only = b.option([]const u8, "only", "Parts of the names test-only runs: a,b");
    // each engine file with tests is a test root of its own (tool/engine.zig Table.tested)
    for (&[_][]const *std.Build.Module{ &test_mods, engine.game.tested }) |mods| for (mods) |mod| {
        const t = b.addTest(.{ .root_module = mod });
        // these two are most of the tests' time: over every core
        const pooled: ?[]const u8 = if (mod == game)
            "game"
        else if (mod == scenario_tests) "scenario" else null;
        const run = if (pooled) |of| pool_run(b, pool, t, of) else b.addRunArtifact(t);
        // the reach check and the golden files read from the build root
        run.setCwd(b.path("."));
        if (mod == game) reads(b, run, "src/game");
        if (mod == recipes_tests) reads(b, run, "src/game/audio");
        if (mod == scenario_tests) reads(b, run, "test");
        quick_step.dependOn(&run.step);
        if (mod != game) continue;
        // one part's tests in seconds, while it is built: -Donly="iron: ,saber: "; the same binary
        const picked = pool_run(b, pool, t, "game");
        picked.setCwd(b.path("."));
        picked.addArg(b.fmt("--only={s}", .{only orelse "no test"}));
        picked.has_side_effects = true;
        // zig ends a checked run that prints with "failed command", a green one too
        picked.stdio = .inherit;
        b.step("test-only", "The game's tests named by -Donly").dependOn(&picked.step);
    };
    walks(b, test_step, pool, sim, engine.game, target);
}

// silent and kept like a test's own run, its tests over every core (tool/test_pool.zig)
fn pool_run(
    b: *std.Build,
    pool: *std.Build.Step.Compile,
    tests: *std.Build.Step.Compile,
    of: []const u8,
) *std.Build.Step.Run {
    const run = b.addRunArtifact(pool);
    run.addArtifactArg(tests);
    run.addArg(b.fmt("--times=.zig-cache/test_times/{s}.tsv", .{of}));
    run.expectExitCode(0);
    return run;
}

// big baked data as an object of its own: embedded, every compile of the game would read it anew
fn data_object(
    b: *std.Build,
    object: []const u8,
    source: std.Build.LazyPath,
    target: std.Build.ResolvedTarget,
) *std.Build.Step.Compile {
    return b.addObject(.{
        .name = object,
        .root_module = b.createModule(.{
            .root_source_file = source,
            .target = target,
            .optimize = .fast,
            .pic = true,
        }),
    });
}

// the modules the bakes, the game and the tools share
const Libs = struct {
    palette: *std.Build.Module,
    // the png codec (golden frames, the sheet, every art tool), its own module so the game
    // imports it without the palette; tool/image.zig adds gif, files and palette lookups
    png: *std.Build.Module,
    image: *std.Build.Module,
    // comptime data as blobs (tool/blob.zig): a host tool writes, the game reads
    blob: *std.Build.Module,
    // the blade overlay cell's room: the game's sword overlay and the blade pack share it
    blade_room: *std.Build.Module,
    // the blade pack's names and layout (its blob is embedded lazily, so the bakes import it)
    blade_pack: *std.Build.Module,
    mob_pack: *std.Build.Module,
    vampire_pack: *std.Build.Module,
    pirate_pack: *std.Build.Module,
    crew_pack: *std.Build.Module,
    player_pack: *std.Build.Module,
    cyborg_pack: *std.Build.Module,
    // how a form's bodies are kept, over the sheets it has: every form's pack imports it
    form_pack: *std.Build.Module,
    wolf_pack: *std.Build.Module,
    alien_pack: *std.Build.Module,
    zombie_pack: *std.Build.Module,
    dragon_pack: *std.Build.Module,
    // the art libs (tool/art.zig) the build's bakes and the agent's tools share
    art: *std.Build.Module,
    // -Ddev (kb/design/code.txt dev mode): the exe plus the game library it reloads, F1/F2/F3,
    // ctl, the dev start; off is the player release, one exe with no dev code
    dev: bool,
    dev_options: *std.Build.Module,

    fn init(b: *std.Build) Libs {
        const palette = file_module(b, "src/game/art/base/palette.zig");
        const png = file_module(b, "tool/image/png.zig");
        const image = b.createModule(.{
            .root_source_file = b.path("tool/image.zig"),
            .imports = &.{
                .{ .name = "png", .module = png },
                .{ .name = "palette", .module = palette },
            },
        });
        const blob = file_module(b, "tool/blob.zig");
        const blade_room = file_module(b, "src/game/art/base/blade_room.zig");
        const form_pack = b.createModule(.{
            .root_source_file = b.path("src/game/art/form/form_pack.zig"),
            .imports = &.{
                .{ .name = "blob", .module = blob },
            },
        });
        const dev_flags = b.addOptions();
        const dev = b.option(bool, "dev", "Dev mode: F1/F2/F3, ctl, record, hot reload, the " ++
            "dev start (default on; off is the player release)") orelse true;
        dev_flags.addOption(bool, "dev", dev);
        const lang = b.option([]const u8, "lang", "The language the game shows, by its code " ++
            "(src/game/ui/text/; default en)") orelse "en";
        dev_flags.addOption([]const u8, "lang", lang);
        return .{
            .palette = palette,
            .png = png,
            .image = image,
            .blob = blob,
            .blade_room = blade_room,
            .blade_pack = b.createModule(.{
                .root_source_file = b.path("src/game/art/base/blade_pack.zig"),
                .imports = &.{
                    .{ .name = "blob", .module = blob },
                    .{ .name = "blade_room", .module = blade_room },
                },
            }),
            .mob_pack = b.createModule(.{
                .root_source_file = b.path("src/game/art/mob/pack.zig"),
                .imports = &.{
                    .{ .name = "blob", .module = blob },
                },
            }),
            .vampire_pack = b.createModule(.{
                .root_source_file = b.path("src/game/art/form/vampire/pack.zig"),
                .imports = &.{
                    .{ .name = "blob", .module = blob },
                },
            }),
            .pirate_pack = b.createModule(.{
                .root_source_file = b.path("src/game/art/form/pirate/pack.zig"),
                .imports = &.{
                    .{ .name = "blob", .module = blob },
                },
            }),
            .crew_pack = b.createModule(.{
                .root_source_file = b.path("src/game/art/form/pirate/crew_pack.zig"),
                .imports = &.{
                    .{ .name = "blob", .module = blob },
                },
            }),
            .cyborg_pack = b.createModule(.{
                .root_source_file = b.path("src/game/art/form/cyborg/worn_pack.zig"),
                .imports = &.{
                    .{ .name = "blob", .module = blob },
                },
            }),
            .player_pack = b.createModule(.{
                .root_source_file = b.path("src/game/art/player/pack.zig"),
                .imports = &.{
                    .{ .name = "blob", .module = blob },
                },
            }),
            .form_pack = form_pack,
            .wolf_pack = b.createModule(.{
                .root_source_file = b.path("src/game/art/form/wolf/pack.zig"),
                .imports = &.{
                    .{ .name = "form_pack", .module = form_pack },
                },
            }),
            .alien_pack = b.createModule(.{
                .root_source_file = b.path("src/game/art/form/alien/pack.zig"),
                .imports = &.{
                    .{ .name = "form_pack", .module = form_pack },
                },
            }),
            .zombie_pack = b.createModule(.{
                .root_source_file = b.path("src/game/art/form/zombie/pack.zig"),
                .imports = &.{
                    .{ .name = "form_pack", .module = form_pack },
                },
            }),
            .dragon_pack = b.createModule(.{
                .root_source_file = b.path("src/game/art/form/dragon/pack.zig"),
                .imports = &.{
                    .{ .name = "form_pack", .module = form_pack },
                },
            }),
            .art = b.createModule(.{
                .root_source_file = b.path("tool/art.zig"),
                .imports = &.{
                    .{ .name = "png", .module = png },
                    .{ .name = "image", .module = image },
                    .{ .name = "palette", .module = palette },
                    .{ .name = "blade_room", .module = blade_room },
                },
            }),
            .dev = dev,
            .dev_options = dev_flags.createModule(),
        };
    }
};

// the drawn pngs plus the art derived from them, from code and from the blade specs
const Pngs = struct {
    sheet: std.Build.LazyPath,
    normals: std.Build.LazyPath,
    elevation: std.Build.LazyPath,
    menu: std.Build.LazyPath,
    blade_pack: std.Build.LazyPath,
    mob_pack: std.Build.LazyPath,
    vampire_pack: std.Build.LazyPath,
    tool: *std.Build.Module,
};

// tool/derive.zig: every bake reads its outputs
fn derive(b: *std.Build, libs: Libs, engine: tools_engine.Table) Pngs {
    const tool = host_module(b, "tool/derive.zig", .fast, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "blade_room", .module = libs.blade_room },
        .{ .name = "blade_pack", .module = libs.blade_pack },
        .{ .name = "mob_pack", .module = libs.mob_pack },
        .{ .name = "vampire_pack", .module = libs.vampire_pack },
        .{ .name = "png", .module = libs.png },
        .{ .name = "image", .module = libs.image },
        .{ .name = "palette", .module = libs.palette },
        .{ .name = "art", .module = libs.art },
        .{ .name = "chunk", .module = file_module(b, "src/game/art/base/chunk.zig") },
        .{ .name = "digits", .module = file_module(b, "src/game/art/base/digits.zig") },
        .{ .name = "run", .module = file_module(b, "src/game/art/base/run.zig") },
        .{ .name = "Stamp", .module = file_module(b, "src/game/art/base/Stamp.zig") },
        engine.get("shader/dither.zig"),
        engine.get("shader/layout.zig"),
        .{ .name = "land_pack", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/land/pack.zig"),
            .imports = &.{
                .{ .name = "palette", .module = libs.palette },
                engine.get("shader/layout.zig"),
                engine.get("shader/hash.zig"),
                engine.get("sheet/cell.zig"),
            },
        }) },
        .{ .name = "cyborg_band", .module = file_module(b, "src/game/art/form/cyborg_band.zig") },
        .{
            .name = "arm_band",
            .module = file_module(b, "src/game/art/form/cyborg/arm_band.zig"),
        },
        .{ .name = "card_row", .module = file_module(b, "src/game/art/menu/card_row.zig") },
        .{ .name = "menu_atlas", .module = file_module(b, "src/game/art/menu/atlas.zig") },
        .{ .name = "card", .module = file_module(b, "src/game/card.zig") },
    });
    const run = b.addRunArtifact(b.addExecutable(.{ .name = "derive", .root_module = tool }));
    const pngs = [_][]const u8{ "sheet", "normals", "elevation", "menu", "land", "land_elevation" };
    for (pngs) |drawn| {
        const path = b.path(b.fmt("assets/{s}.png", .{drawn}));
        run.addPrefixedFileArg(b.fmt("--{s}=", .{drawn}), path);
    }
    run.addPrefixedFileArg("--derived=", b.path("assets/derived.txt"));
    for (blade_pack.specs) |spec| for (blade_pack.facings) |facing| {
        const path = b.fmt("assets/blades/{s}_{s}.txt", .{ spec.file, facing });
        run.addPrefixedFileArg("--blade=", b.path(path));
    };
    // an arm of the cyborg without its png yet: its band stays empty
    for (names_in(b, "assets/cyborg", ".png")) |arm| {
        run.addPrefixedFileArg("--bodies=", b.path(b.fmt("assets/cyborg/{s}.png", .{arm})));
    }
    for (names_in(b, "assets/mobs", ".png")) |mob| {
        run.addPrefixedFileArg("--mob=", b.path(b.fmt("assets/mobs/{s}.png", .{mob})));
    }
    for (names_in(b, "assets/vampire", ".png")) |level| {
        run.addPrefixedFileArg("--vampire=", b.path(b.fmt("assets/vampire/{s}.png", .{level})));
    }
    run.addPrefixedFileArg("--vampire_marks=", b.path("assets/vampire/marks.txt"));
    return .{
        .sheet = run.addPrefixedOutputFileArg("--out_sheet=", "sheet.png"),
        .normals = run.addPrefixedOutputFileArg("--out_normals=", "normals.png"),
        .elevation = run.addPrefixedOutputFileArg("--out_elevation=", "elevation.png"),
        .menu = run.addPrefixedOutputFileArg("--out_menu=", "menu.png"),
        .blade_pack = run.addPrefixedOutputFileArg("--out_blade_pack=", "blade_pack.bin"),
        .mob_pack = run.addPrefixedOutputFileArg("--out_mob_pack=", "mob_pack.bin"),
        .vampire_pack = run.addPrefixedOutputFileArg("--out_vampire_pack=", "vampire_pack.bin"),
        .tool = tool,
    };
}

const Bodies = struct {
    store: std.Build.LazyPath,
    pirate_pack: std.Build.LazyPath,
    crew_pack: std.Build.LazyPath,
    player_pack: std.Build.LazyPath,
    cyborg_pack: std.Build.LazyPath,
    wolf_clips: std.Build.LazyPath,
    wolf_frames: std.Build.LazyPath,
    alien_clips: std.Build.LazyPath,
    alien_frames: std.Build.LazyPath,
    zombie_clips: std.Build.LazyPath,
    zombie_frames: std.Build.LazyPath,
    dragon_clips: std.Build.LazyPath,
    dragon_frames: std.Build.LazyPath,
    tool: *std.Build.Module,
};

// tool/bodies.zig: the pngs of the bodies the game shows by number (engine sheet/body_runs.zig)
fn pack_bodies(b: *std.Build, libs: Libs, engine: tools_engine.Table) Bodies {
    const tool = host_module(b, "tool/bodies.zig", .fast, &.{
        .{ .name = "palette", .module = libs.palette },
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "png", .module = libs.png },
        .{ .name = "image", .module = libs.image },
        .{ .name = "art", .module = libs.art },
        .{ .name = "pirate_pack", .module = libs.pirate_pack },
        .{ .name = "crew_pack", .module = libs.crew_pack },
        .{ .name = "player_pack", .module = libs.player_pack },
        .{ .name = "cyborg_pack", .module = libs.cyborg_pack },
        .{ .name = "cyborg_band", .module = file_module(b, "src/game/art/form/cyborg_band.zig") },
        .{ .name = "palette", .module = libs.palette },
        engine.get("shader/dither.zig"),
        .{ .name = "form_pack", .module = libs.form_pack },
        .{ .name = "wolf_pack", .module = libs.wolf_pack },
        .{ .name = "alien_pack", .module = libs.alien_pack },
        .{ .name = "zombie_pack", .module = libs.zombie_pack },
        .{ .name = "dragon_pack", .module = libs.dragon_pack },
        engine.get("shader/layout.zig"),
        engine.get("sheet/body_runs.zig"),
    });
    const run = b.addRunArtifact(b.addExecutable(.{ .name = "bodies", .root_module = tool }));
    for (names_in(b, "assets/pirate", ".png")) |set| {
        run.addPrefixedFileArg("--pirate=", b.path(b.fmt("assets/pirate/{s}.png", .{set})));
        run.addPrefixedFileArg("--marks=", b.path(b.fmt("assets/pirate/{s}.txt", .{set})));
    }
    for ([_][2][]const u8{
        .{ "--swap_hats=", "hat_1" }, .{ "--swap_hats=", "hat_2" },
        .{ "--swap_hats=", "hat_3" }, .{ "--swap_pool=", "pool" },
    }) |loose| {
        const drawn, const picture = loose;
        run.addPrefixedFileArg(drawn, b.path(b.fmt("assets/pirate/swap/{s}.png", .{picture})));
        run.addPrefixedFileArg("--marks=", b.path(b.fmt("assets/pirate/swap/{s}.txt", .{picture})));
    }
    for (names_in(b, "assets/pirate/crew", ".png")) |set| {
        run.addPrefixedFileArg("--crew=", b.path(b.fmt("assets/pirate/crew/{s}.png", .{set})));
        run.addPrefixedFileArg("--marks=", b.path(b.fmt("assets/pirate/crew/{s}.txt", .{set})));
    }
    for (names_in(b, "assets/player", ".png")) |level| {
        run.addPrefixedFileArg("--player=", b.path(b.fmt("assets/player/{s}.png", .{level})));
    }
    run.addPrefixedFileArg("--player_marks=", b.path("assets/player/bodies.txt"));
    for (names_in(b, "assets/cyborg/worn", ".png")) |set| {
        run.addPrefixedFileArg("--cyborg=", b.path(b.fmt("assets/cyborg/worn/{s}.png", .{set})));
    }
    for ([_][]const u8{ "wolf", "alien", "zombie", "dragon" }) |form| {
        const folder = b.fmt("assets/{s}", .{form});
        for (names_in(b, folder, ".png")) |set| {
            const drawn = b.path(b.fmt("{s}/{s}.png", .{ folder, set }));
            run.addPrefixedFileArg(b.fmt("--{s}=", .{form}), drawn);
            run.addPrefixedFileArg("--marks=", b.path(b.fmt("{s}/{s}.txt", .{ folder, set })));
        }
    }
    return .{
        .store = run.addPrefixedOutputDirectoryArg("--out_bodies=", "bodies"),
        .pirate_pack = run.addPrefixedOutputFileArg("--out_pirate=", "pirate_pack.bin"),
        .crew_pack = run.addPrefixedOutputFileArg("--out_crew=", "crew_pack.bin"),
        .player_pack = run.addPrefixedOutputFileArg("--out_player=", "player_pack.bin"),
        .cyborg_pack = run.addPrefixedOutputFileArg("--out_cyborg=", "cyborg_pack.bin"),
        .wolf_clips = run.addPrefixedOutputFileArg("--out_wolf_clips=", "wolf_clips.bin"),
        .wolf_frames = run.addPrefixedOutputFileArg("--out_wolf_frames=", "wolf_frames.bin"),
        .alien_clips = run.addPrefixedOutputFileArg("--out_alien_clips=", "alien_clips.bin"),
        .alien_frames = run.addPrefixedOutputFileArg("--out_alien_frames=", "alien_frames.bin"),
        .zombie_clips = run.addPrefixedOutputFileArg("--out_zombie_clips=", "zombie_clips.bin"),
        .zombie_frames = run.addPrefixedOutputFileArg("--out_zombie_frames=", "zombie_frames.bin"),
        .dragon_clips = run.addPrefixedOutputFileArg("--out_dragon_clips=", "dragon_clips.bin"),
        .dragon_frames = run.addPrefixedOutputFileArg("--out_dragon_frames=", "dragon_frames.bin"),
        .tool = tool,
    };
}

// the baked files the game embeds, by import name
const Blobs = struct {
    sheet: std.Build.LazyPath,
    material: std.Build.LazyPath,
    menu: std.Build.LazyPath,
    ink: std.Build.LazyPath,
    spots: std.Build.LazyPath,
    sfx_adpcm: std.Build.LazyPath,
    overworld: std.Build.LazyPath,
    blade_pack: std.Build.LazyPath,
    mob_pack: std.Build.LazyPath,
    vampire_pack: std.Build.LazyPath,
    bodies_head: std.Build.LazyPath,
    pirate_pack: std.Build.LazyPath,
    crew_pack: std.Build.LazyPath,
    cyborg_pack: std.Build.LazyPath,
    player_pack: std.Build.LazyPath,
    wolf_clips: std.Build.LazyPath,
    wolf_frames: std.Build.LazyPath,
    alien_clips: std.Build.LazyPath,
    alien_frames: std.Build.LazyPath,
    alien_limbs: std.Build.LazyPath,
    alien_plumb_places: std.Build.LazyPath,
    shard_numbers: std.Build.LazyPath,
    zombie_clips: std.Build.LazyPath,
    zombie_frames: std.Build.LazyPath,
    dragon_clips: std.Build.LazyPath,
    dragon_frames: std.Build.LazyPath,
    zombie_ways: std.Build.LazyPath,
    zombie_sword_places: std.Build.LazyPath,
    zombie_door_places: std.Build.LazyPath,
    zombie_spade_places: std.Build.LazyPath,
    zombie_tube_places: std.Build.LazyPath,
    zombie_limb_places: std.Build.LazyPath,
    zombie_gibbet_places: std.Build.LazyPath,
    zombie_lamp_places: std.Build.LazyPath,
    zombie_rope_places: std.Build.LazyPath,

    fn embed(blobs: Blobs, m: *std.Build.Module) void {
        inline for (@typeInfo(Blobs).@"struct".field_names) |field| {
            m.addAnonymousImport(field, .{ .root_source_file = @field(blobs, field) });
        }
    }
};

const Bakers = struct {
    blobs: Blobs,
    // the zig root of the overworld's tile grids, linked beside the blobs
    grids: std.Build.LazyPath,
    // the zig root of the body store (engine sheet/body_runs.zig), linked too
    body_store: std.Build.LazyPath,
    derive: *std.Build.Module,
    bodies: *std.Build.Module,
    sheet: *std.Build.Module,
    menu: *std.Build.Module,
    ink: *std.Build.Module,
    limbs: *std.Build.Module,
    ways: *std.Build.Module,
    sword_places: *std.Build.Module,
    door_places: *std.Build.Module,
    spade_places: *std.Build.Module,
    plumb_places: *std.Build.Module,
    tube_places: *std.Build.Module,
    limb_places: *std.Build.Module,
    gibbet_places: *std.Build.Module,
    lamp_places: *std.Build.Module,
    rope_places: *std.Build.Module,
};

fn bake(b: *std.Build, libs: Libs, engine: tools_engine.Table, pngs: Pngs) Bakers {
    const bake_imports: []const std.Build.Module.Import = &.{
        .{ .name = "png", .module = libs.png },
        .{ .name = "image", .module = libs.image },
        .{ .name = "art", .module = libs.art },
        .{ .name = "palette", .module = libs.palette },
        engine.get("shader/normals.zig"),
        engine.get("shader/layout.zig"),
        engine.get("sheet/bevel.zig"),
        engine.get("draw.zig"),
        .{ .name = "blob", .module = libs.blob },
    };
    const sheet_tool = host_module(b, "tool/sheet.zig", .fast, bake_imports);
    const run_sheet = run_tool(b, "sheet", sheet_tool);
    run_sheet.addFileArg(pngs.sheet);
    run_sheet.addFileArg(pngs.normals);
    run_sheet.addFileArg(pngs.elevation);
    const sheet_bin = run_sheet.addOutputFileArg("colors.bin");
    const material_bin = run_sheet.addOutputFileArg("material.bin");

    const ink_tool = host_module(b, "tool/ink.zig", .fast, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "png", .module = libs.png },
        .{ .name = "art", .module = libs.art },
        .{ .name = "art_ink", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/base/ink.zig"),
            .imports = &.{.{ .name = "blob", .module = libs.blob }},
        }) },
    });
    const run_ink = run_tool(b, "ink", ink_tool);
    run_ink.addFileArg(pngs.sheet);

    const ways_tool = host_module(b, "tool/flights.zig", .debug, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "zombie_ways", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/form/zombie/crow_ways.zig"),
            .imports = &.{.{ .name = "blob", .module = libs.blob }},
        }) },
    });
    const run_ways = run_tool(b, "ways", ways_tool);
    const ways_bin = run_ways.addOutputFileArg("zombie_ways.bin");
    for (1..4) |level| run_ways.addFileArg(b.path(b.fmt("assets/zombie/ways_{d}.txt", .{level})));

    const places_tool = host_module(b, "tool/sword_places.zig", .debug, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "zombie_places", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/form/zombie/places.zig"),
            .imports = &.{.{ .name = "blob", .module = libs.blob }},
        }) },
    });
    const run_places = run_tool(b, "sword_places", places_tool);
    const places_bin = run_places.addOutputFileArg("zombie_sword_places.bin");
    const with_places = [_][]const u8{
        "him", "sword", "door", "shovel", "telly", "arm", "irons", "gallows", "candle", "plough",
        "box",
    };
    for (with_places) |sheet| for (1..4) |level| {
        run_places.addFileArg(b.path(b.fmt("assets/zombie/{s}_{d}.num.txt", .{ sheet, level })));
    };

    const door_tool = host_module(b, "tool/door_places.zig", .debug, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "zombie_door", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/form/zombie/door_places.zig"),
            .imports = &.{.{ .name = "blob", .module = libs.blob }},
        }) },
    });
    const run_door = run_tool(b, "door_places", door_tool);
    const door_bin = run_door.addOutputFileArg("zombie_door_places.bin");
    for (1..4) |level| {
        run_door.addFileArg(b.path(b.fmt("assets/zombie/doorslab_{d}.num.txt", .{level})));
    }
    run_door.addFileArg(b.path("assets/zombie/doorfx_3.num.txt"));
    run_door.addFileArg(b.path("assets/zombie/doorfx_3.txt"));

    const spade_tool = host_module(b, "tool/spade_places.zig", .debug, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "zombie_spade", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/form/zombie/spade_places.zig"),
            .imports = &.{.{ .name = "blob", .module = libs.blob }},
        }) },
    });
    const run_spade = run_tool(b, "spade_places", spade_tool);
    const spade_bin = run_spade.addOutputFileArg("zombie_spade_places.bin");
    for (1..4) |level| {
        run_spade.addFileArg(b.path(b.fmt("assets/zombie/spade_{d}.num.txt", .{level})));
    }

    const tube_tool = host_module(b, "tool/tube_places.zig", .debug, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "zombie_tube", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/form/zombie/tube_places.zig"),
            .imports = &.{.{ .name = "blob", .module = libs.blob }},
        }) },
    });
    const run_tube = run_tool(b, "tube_places", tube_tool);
    const tube_bin = run_tube.addOutputFileArg("zombie_tube_places.bin");
    for (1..4) |level| {
        run_tube.addFileArg(b.path(b.fmt("assets/zombie/tube_{d}.num.txt", .{level})));
    }

    const limb_tool = host_module(b, "tool/limb_places.zig", .debug, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "zombie_limb", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/form/zombie/limb_places.zig"),
            .imports = &.{.{ .name = "blob", .module = libs.blob }},
        }) },
    });
    const run_limb = run_tool(b, "limb_places", limb_tool);
    const limb_bin = run_limb.addOutputFileArg("zombie_limb_places.bin");
    for (1..4) |level| {
        run_limb.addFileArg(b.path(b.fmt("assets/zombie/limb_{d}.num.txt", .{level})));
    }

    const gibbet_tool = host_module(b, "tool/gibbet_places.zig", .debug, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "zombie_gibbet", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/form/zombie/gibbet_places.zig"),
            .imports = &.{.{ .name = "blob", .module = libs.blob }},
        }) },
    });
    const run_gibbet = run_tool(b, "gibbet_places", gibbet_tool);
    const gibbet_bin = run_gibbet.addOutputFileArg("zombie_gibbet_places.bin");
    run_gibbet.addFileArg(b.path("assets/zombie/gibbet.num.txt"));
    for (1..4) |level| {
        run_gibbet.addFileArg(b.path(b.fmt("assets/zombie/post_{d}.num.txt", .{level})));
    }

    const lamp_tool = host_module(b, "tool/lamp_places.zig", .debug, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "zombie_lamp", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/form/zombie/lamp_places.zig"),
            .imports = &.{.{ .name = "blob", .module = libs.blob }},
        }) },
    });
    const run_lamp = run_tool(b, "lamp_places", lamp_tool);
    const lamp_bin = run_lamp.addOutputFileArg("zombie_lamp_places.bin");
    run_lamp.addFileArg(b.path("assets/zombie/lamp.num.txt"));

    const rope_tool = host_module(b, "tool/rope_places.zig", .debug, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "zombie_rope", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/form/zombie/rope_places.zig"),
            .imports = &.{.{ .name = "blob", .module = libs.blob }},
        }) },
    });
    const run_rope = run_tool(b, "rope_places", rope_tool);
    const rope_bin = run_rope.addOutputFileArg("zombie_rope_places.bin");
    run_rope.addFileArg(b.path("assets/zombie/rope.num.txt"));

    const bodies = pack_bodies(b, libs, engine);
    const recipes = recipes_module(b, engine);
    const world = overworld(b, libs, engine, recipes, sheet_bin);

    const menu_tool = host_module(b, "tool/menu.zig", .fast, bake_imports);
    menu_tool.addImport("map_page", file_module(b, "src/game/art/menu/map_page.zig"));
    const run_menu = run_tool(b, "menu", menu_tool);
    run_menu.addFileArg(pngs.menu);
    run_menu.addFileArg(world.picture);

    const run_sfx = run_tool(b, "sfx", host_module(b, "tool/sfx.zig", .debug, &.{
        .{ .name = "recipe", .module = recipes },
        engine.get("audio/adpcm.zig"),
    }));

    // the skill tree's node spots: this tool parses menu_spots.txt, the game embeds its blob
    const run_spots = run_tool(b, "spots", host_module(b, "tool/spot.zig", .debug, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "spot_layout", .module = b.createModule(.{
            .root_source_file = b.path("src/game/skilltree/Spot.zig"),
            .imports = &.{.{ .name = "blob", .module = libs.blob }},
        }) },
    }));
    run_spots.addFileArg(b.path("assets/menu_spots.txt"));

    // the numbers of the alien's arms and legs (src/game/art/form/alien/limbs.zig)
    const limbs_tool = host_module(b, "tool/limbs.zig", .debug, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "limb_rows", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/form/alien/limb_rows.zig"),
        }) },
    });
    const run_limbs = run_tool(b, "limbs", limbs_tool);
    const limbs_bin = run_limbs.addOutputFileArg("alien_limbs.bin");
    for (1..4) |level| {
        run_limbs.addFileArg(b.path(b.fmt("assets/alien/arms_{d}.num.txt", .{level})));
    }

    // where Plumb's stone and splinters are (src/game/art/form/alien/plumb_places.zig)
    const plumb_tool = host_module(b, "tool/plumb_places.zig", .debug, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "alien_plumb", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/form/alien/plumb_places.zig"),
            .imports = &.{.{ .name = "blob", .module = libs.blob }},
        }) },
    });
    const run_plumb = run_tool(b, "plumb_places", plumb_tool);
    const plumb_bin = run_plumb.addOutputFileArg("alien_plumb_places.bin");
    for (1..4) |level| {
        run_plumb.addFileArg(b.path(b.fmt("assets/alien/plumb_{d}.num.txt", .{level})));
    }

    // and those of what the Shard holds (src/game/art/form/alien/shard_numbers.zig)
    const held_tool = host_module(b, "tool/shard_numbers.zig", .debug, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "shard_rows", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/form/alien/shard_rows.zig"),
        }) },
    });
    const run_held = run_tool(b, "shard_numbers", held_tool);
    const held_bin = run_held.addOutputFileArg("shard_numbers.bin");
    for (names_in(b, "assets/alien", ".num.txt")) |set| {
        if (!std.mem.startsWith(u8, set, "shard")) continue;
        run_held.addFileArg(b.path(b.fmt("assets/alien/{s}.num.txt", .{set})));
    }

    return .{
        .blobs = .{
            .sheet = sheet_bin,
            .material = material_bin,
            .menu = run_menu.addOutputFileArg("menu.bin"),
            .ink = run_ink.addOutputFileArg("ink.bin"),
            .spots = run_spots.addOutputFileArg("spots.bin"),
            .sfx_adpcm = run_sfx.addOutputFileArg("sfx.adpcm"),
            .overworld = world.lists,
            .blade_pack = pngs.blade_pack,
            .mob_pack = pngs.mob_pack,
            .vampire_pack = pngs.vampire_pack,
            .bodies_head = bodies.store.path(b, "head.bin"),
            .pirate_pack = bodies.pirate_pack,
            .crew_pack = bodies.crew_pack,
            .player_pack = bodies.player_pack,
            .cyborg_pack = bodies.cyborg_pack,
            .wolf_clips = bodies.wolf_clips,
            .wolf_frames = bodies.wolf_frames,
            .alien_clips = bodies.alien_clips,
            .alien_frames = bodies.alien_frames,
            .alien_limbs = limbs_bin,
            .alien_plumb_places = plumb_bin,
            .shard_numbers = held_bin,
            .zombie_clips = bodies.zombie_clips,
            .zombie_frames = bodies.zombie_frames,
            .dragon_clips = bodies.dragon_clips,
            .dragon_frames = bodies.dragon_frames,
            .zombie_ways = ways_bin,
            .zombie_sword_places = places_bin,
            .zombie_door_places = door_bin,
            .zombie_spade_places = spade_bin,
            .zombie_tube_places = tube_bin,
            .zombie_limb_places = limb_bin,
            .zombie_gibbet_places = gibbet_bin,
            .zombie_lamp_places = lamp_bin,
            .zombie_rope_places = rope_bin,
        },
        .grids = world.grids,
        .body_store = bodies.store.path(b, "store.zig"),
        .derive = pngs.tool,
        .bodies = bodies.tool,
        .sheet = sheet_tool,
        .menu = menu_tool,
        .ink = ink_tool,
        .limbs = limbs_tool,
        .ways = ways_tool,
        .sword_places = places_tool,
        .door_places = door_tool,
        .spade_places = spade_tool,
        .plumb_places = plumb_tool,
        .tube_places = tube_tool,
        .limb_places = limb_tool,
        .gibbet_places = gibbet_tool,
        .lamp_places = lamp_tool,
        .rope_places = rope_tool,
    };
}

const OverworldFiles = struct {
    lists: std.Build.LazyPath,
    grids: std.Build.LazyPath,
    picture: std.Build.LazyPath,
};

// map.zig runs natively in tool/overworld.zig, the game embeds its lists and links its grids; the
// tool roots a host sim, but analysis is lazy: the map reaches the sheet blob alone (tile
// emptiness)
fn overworld(
    b: *std.Build,
    libs: Libs,
    engine: tools_engine.Table,
    recipes: *std.Build.Module,
    sheet_bin: std.Build.LazyPath,
) OverworldFiles {
    const sim_host = b.createModule(.{
        .root_source_file = b.path("src/game/sim.zig"),
        .imports = &.{
            .{ .name = "build_options", .module = libs.dev_options },
            .{ .name = "palette", .module = libs.palette },
            .{ .name = "blade_room", .module = libs.blade_room },
            .{ .name = "recipe", .module = recipes },
            .{ .name = "blob", .module = libs.blob },
            .{ .name = "form_pack", .module = libs.form_pack },
        },
    });
    tools_engine.import_all(engine, sim_host);
    sim_host.addAnonymousImport("sheet", .{ .root_source_file = sheet_bin });
    // debug: 1 s slower to run, 16 s faster to compile, and all else waits for it
    const run = run_tool(b, "overworld", host_module(b, "tool/overworld.zig", .debug, &.{
        .{ .name = "blob", .module = libs.blob },
        .{ .name = "sim", .module = sim_host },
        .{ .name = "image", .module = libs.image },
    }));
    run.addFileArg(b.path("assets/map.png"));
    run.addFileArg(b.path("assets/map_height.png"));
    run.addFileArg(b.path("assets/map_floor.png"));
    return .{
        .lists = run.addOutputFileArg("overworld.bin"),
        .grids = run.addOutputDirectoryArg("grids").path(b, "grids.zig"),
        .picture = run.addOutputFileArg("picture.bin"),
    };
}

const EngineTables = struct {
    // the game's target and mode, libc, vulkan, glfw and the shaders: the game, its tests
    game: tools_engine.Table,
    // target-less (each root's own): the bakes, the host tools and the spirv shaders
    host: tools_engine.Table,
};

fn engine_tables(
    b: *std.Build,
    libs: Libs,
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
) EngineTables {
    const files = tools_engine.walk(b);
    const png: std.Build.Module.Import = .{ .name = "png", .module = libs.png };
    const host = tools_engine.table(b, files, .{ .imports = &.{png} });
    // vulkan and glfw's C headers as the engine's c_vk_glfw import
    const vk_glfw = b.addTranslateC(.{
        .root_source_file = b.path("cdeps/vk_glfw.h"),
        .target = target,
        .optimize = optimize,
    });
    const windows = target.result.os.tag == .windows;
    if (!windows) {
        vk_glfw.linkSystemLibrary("vulkan", .{ .needed = true });
        vk_glfw.linkSystemLibrary("glfw", .{ .needed = true });
        // the window's map state (Platform.hidden): i3 withdraws a window glfw sees no change in
        vk_glfw.linkSystemLibrary("X11", .{ .needed = true });
    }
    const c_vk_glfw = vk_glfw.createModule();
    if (windows) link_windows(b, vk_glfw, c_vk_glfw);
    const game = tools_engine.table(b, files, .{
        .target = target,
        .optimize = optimize,
        .link_libc = true,
        .imports = &.{ png, .{ .name = "c_vk_glfw", .module = c_vk_glfw } },
        .embeds = shaders.build(b, files, host, optimize),
    });
    return .{ .game = game, .host = host };
}

// windows has no system dirs, and translate-c reads no --search-prefix: both libs by their folder
fn link_windows(b: *std.Build, headers: *std.Build.Step.TranslateC, m: *std.Build.Module) void {
    const sdk = b.option([]const u8, "vulkan", "Windows: the Vulkan SDK " ++
        "(default %VULKAN_SDK%)") orelse b.graph.environ_map.get("VULKAN_SDK");
    const glfw = b.option([]const u8, "glfw", "Windows: GLFW's folder, with include and lib");
    for ([_]?[]const u8{ sdk, glfw }) |found| {
        const dir = found orelse std.process.fatal("windows needs -Dvulkan and -Dglfw", .{});
        headers.addIncludePath(.{ .cwd_relative = b.pathJoin(&.{ dir, "include" }) });
        m.addLibraryPath(.{ .cwd_relative = b.pathJoin(&.{ dir, "lib" }) });
    }
    // glfw inside the exe, no glfw3.dll to carry along; gdi32 is its own
    m.linkSystemLibrary("glfw3", .{ .preferred_link_mode = .static });
    for ([_][]const u8{ "vulkan-1", "gdi32" }) |lib| m.linkSystemLibrary(lib, .{});
}

// the sound recipes: the game embeds their render, tool/sfx.zig renders them
fn recipes_module(b: *std.Build, engine: tools_engine.Table) *std.Build.Module {
    return b.createModule(.{
        .root_source_file = b.path("src/game/audio/recipe.zig"),
        .imports = &.{
            engine.get("Rng.zig"),
            engine.get("audio/synth.zig"),
            engine.get("audio/segment.zig"),
            engine.get("audio/layered.zig"),
            engine.get("audio/made/signal.zig"),
            engine.get("audio/made/Throat.zig"),
            engine.get("audio/made/Call.zig"),
            engine.get("audio/made/Gorge.zig"),
            engine.get("audio/made/matter.zig"),
            engine.get("audio/made/machine.zig"),
            engine.get("audio/made/machine/Maker.zig"),
            engine.get("dev/test_reach.zig"),
        },
    });
}

// the game binary roots at main.zig, the dev build's library at lib.zig, the headless tests at
// sim.zig (sim, no window)
const GameRoots = struct {
    libs: Libs,
    blobs: Blobs,
    // the overworld's tile grids and the body store
    linked: [2]*std.Build.Step.Compile,
    engine: tools_engine.Table,

    fn module(
        roots: GameRoots,
        b: *std.Build,
        recipes: *std.Build.Module,
        root: []const u8,
        target: std.Build.ResolvedTarget,
        optimize: std.lang.Optimize,
    ) *std.Build.Module {
        const m = b.createModule(.{
            .root_source_file = b.path(root),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "build_options", .module = roots.libs.dev_options },
                .{ .name = "palette", .module = roots.libs.palette },
                .{ .name = "blade_room", .module = roots.libs.blade_room },
                .{ .name = "recipe", .module = recipes },
                .{ .name = "blob", .module = roots.libs.blob },
                .{ .name = "form_pack", .module = roots.libs.form_pack },
                .{ .name = "art", .module = roots.libs.art },
            },
        });
        tools_engine.import_all(roots.engine, m);
        roots.blobs.embed(m);
        for (roots.linked) |object| m.addObject(object);
        return m;
    }
};

// install (./rpg in the repo root, not zig-out/bin; a dev build ./librpg.so beside it, which
// the running exe reloads when an install rewrites it), run the installed pair, check
fn game_steps(b: *std.Build, game: *std.Build.Module, library: ?*std.Build.Module) void {
    const root_dir: std.Build.InstallDir = .{ .custom = ".." };
    const exe = b.addExecutable(.{ .name = name, .root_module = game });
    b.getInstallStep().dependOn(&b.addInstallArtifact(exe, .{
        .dest_dir = .{ .override = root_dir },
    }).step);
    const check = b.step("check", "Compile-check the application");
    check.dependOn(&b.addExecutable(.{ .name = name, .root_module = game }).step);
    if (library) |root| {
        const lib = b.addLibrary(.{ .name = name, .linkage = .dynamic, .root_module = root });
        b.getInstallStep().dependOn(&b.addInstallArtifact(lib, .{
            .dest_dir = .{ .override = root_dir },
        }).step);
        check.dependOn(&b.addLibrary(.{
            .name = name,
            .linkage = .dynamic,
            .root_module = root,
        }).step);
    }

    const windows = game.resolved_target.?.result.os.tag == .windows;
    const run_exe = b.addSystemCommand(&.{if (windows) ".\\" ++ name ++ ".exe" else "./" ++ name});
    run_exe.setCwd(b.path("."));
    run_exe.addPassthruArgs();
    run_exe.step.dependOn(b.getInstallStep());
    b.step("run", "Run the application").dependOn(&run_exe.step);
}

const OnDemand = struct {
    px: *std.Build.Module,
    loud: *std.Build.Module,
    listen: *std.Build.Module,
    all: *std.Build.Step,
    shot: *std.Build.Module,
    page: *std.Build.Module,
};

fn tools(
    b: *std.Build,
    libs: Libs,
    engine: EngineTables,
    sim: *std.Build.Module,
    runner: *std.Build.Module,
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
) OnDemand {
    const all = b.step("tools", "The agent's tools into zig-out/bin");
    // today's ambience as wav clips to listen to: zig build listen [-- <dir>] (tool/listen.zig)
    const listen = b.createModule(.{
        .root_source_file = b.path("tool/listen.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "sim", .module = sim },
            .{ .name = "runner", .module = runner },
        },
    });
    tools_engine.import_all(engine.game, listen);
    tool_step(b, all, "listen", listen, "Ambience clips as wav, see tool/listen.zig");

    // the pixel art tool: zig build px -- <cmd> (agent/tool/px.zig)
    const vampire_drawn = file_module(b, "src/game/art/form/vampire/drawn.zig");
    vampire_drawn.addImport("palette", libs.palette);
    const trig = engine.host.get("trig.zig");
    vampire_drawn.addImport(trig.name, trig.module);
    const cyborg_drawn = file_module(b, "src/game/art/form/cyborg/drawn.zig");
    cyborg_drawn.addImport("palette", libs.palette);
    for ([_][]const u8{ "sheet/Strip.zig", "shader/dither.zig", "ease.zig", "trig.zig" }) |path| {
        const import = engine.host.get(path);
        cyborg_drawn.addImport(import.name, import.module);
    }
    // one group of the cyborg's arsenal page alone (agent/tool/px/form/cyborg_arsenal.zig)
    const arsenal = b.option([]const u8, "arsenal", "px: one idea group of the cyborg's " ++
        "arsenal page alone, a debug build") orelse "";
    const px = host_module(b, "agent/tool/px.zig", if (arsenal.len > 0) .debug else .fast, &.{
        .{ .name = "png", .module = libs.png },
        .{ .name = "image", .module = libs.image },
        .{ .name = "palette", .module = libs.palette },
        .{ .name = "art", .module = libs.art },
        .{ .name = "blade_room", .module = libs.blade_room },
        engine.host.get("vecmath.zig"),
        engine.host.get("ease.zig"),
        .{ .name = "swing_frame", .module = file_module(b, "src/game/art/base/swing_frame.zig") },
        engine.host.get("shader/dither.zig"),
        .{ .name = "menu_atlas", .module = file_module(b, "src/game/art/menu/atlas.zig") },
        .{ .name = "font_face", .module = file_module(b, "src/game/art/base/font_face.zig") },
        .{ .name = "vampire_drawn", .module = vampire_drawn },
        .{ .name = "cyborg_drawn", .module = cyborg_drawn },
    });
    const arsenal_options = b.addOptions();
    arsenal_options.addOption([]const u8, "arsenal", arsenal);
    px.addOptions("arsenal_options", arsenal_options);
    tool_step(b, all, "px", px, "Pixel art tool, see agent/tool/px.zig");

    // how loud a raw recording is: zig build loud -- <file.raw> <rate> <channels> [secs]
    const loud = host_module(b, "agent/tool/sound/loud.zig", .fast, &.{
        engine.host.get("dev/Meter.zig"),
    });
    tool_step(b, all, "loud", loud, "Loudness of a raw recording, see agent/tool/sound/loud.zig");

    // a finished step's images for the work history: zig build shot -- <id> <png>..
    const shot = host_module(b, "agent/tool/shot.zig", .debug, &.{
        .{ .name = "image", .module = libs.image },
    });
    tool_step(b, all, "shot", shot, "Work history images, see agent/tool/shot.zig");
    // a review page from its spec and captures: zig build page -- <spec.txt> [--check]
    const page = host_module(b, "agent/tool/page.zig", .fast, &.{
        .{ .name = "image", .module = libs.image },
    });
    tool_step(b, all, "page", page, "Review page of a spec, see agent/tool/page.zig");
    return .{ .px = px, .loud = loud, .listen = listen, .shot = shot, .page = page, .all = all };
}

// the exhaustive walks (test/walk.zig): optimized, safety checks kept, one after the other, each
// over every core (test/walk/frontier.zig); the tests' binary holds no line numbers: it stays the
// same and its run is kept until code it walks changes, test-walk names the lines of a fault
fn walks(
    b: *std.Build,
    test_step: *std.Build.Step,
    pool: *std.Build.Step.Compile,
    sim: *std.Build.Module,
    engine: tools_engine.Table,
    target: std.Build.ResolvedTarget,
) void {
    const lined = b.step("test-walk", "The exhaustive walks, a fault with its lines");
    for ([_]*std.Build.Step{ test_step, lined }) |step| {
        const walks_mod = b.createModule(.{
            .root_source_file = b.path("test/walk.zig"),
            .target = target,
            .optimize = .safe,
            .strip = step == test_step,
            .imports = &.{.{ .name = "sim", .module = sim }},
        });
        tools_engine.import_all(engine, walks_mod);
        const walk = b.addTest(.{ .root_module = walks_mod });
        const run = if (step == test_step)
            kept_run(b, pool, walk, "walk")
        else
            b.addRunArtifact(walk);
        step.dependOn(&run.step);
    }
    // the exhaustive walks (src/engine/dev/exhaustive.zig, tests named "exhaustive: ") in
    // release safe beside the debug build: minutes in debug, seconds optimized; filtered, as
    // llvm crashes on some other sim test optimized (2026-12-07)
    const sim_safe = twin(b, sim, .safe);
    sim_safe.strip = true;
    const exhaustive = b.addTest(.{ .root_module = sim_safe, .filters = &.{"exhaustive: "} });
    test_step.dependOn(&kept_run(b, pool, exhaustive, "exhaustive").step);
}

// not run again while the binary is the same, wherever the build put it (zig keys a run by the
// path): only for tests that read no file
fn kept_run(
    b: *std.Build,
    pool: *std.Build.Step.Compile,
    tests: *std.Build.Step.Compile,
    of: []const u8,
) *std.Build.Step.Run {
    const run = pool_run(b, pool, tests, of);
    run.addArgs(&.{ "--workers=1", "--limit=300" });
    run.addArg(b.fmt("--green=.zig-cache/test_times/{s}.green", .{of}));
    return run;
}

fn file_module(b: *std.Build, path: []const u8) *std.Build.Module {
    return b.createModule(.{ .root_source_file = b.path(path) });
}

fn host_module(
    b: *std.Build,
    path: []const u8,
    optimize: std.lang.Optimize,
    imports: []const std.Build.Module.Import,
) *std.Build.Module {
    return b.createModule(.{
        .root_source_file = b.path(path),
        .target = b.graph.host,
        .optimize = optimize,
        .imports = imports,
    });
}

// a build step's tool run, its args and outputs added by the caller
fn run_tool(b: *std.Build, tool: []const u8, root: *std.Build.Module) *std.Build.Step.Run {
    return b.addRunArtifact(b.addExecutable(.{ .name = tool, .root_module = root }));
}

// the same root and imports at another mode, for tests
fn twin(b: *std.Build, m: *std.Build.Module, optimize: std.lang.Optimize) *std.Build.Module {
    const copy = b.createModule(.{
        .root_source_file = m.root_source_file,
        .target = m.resolved_target orelse b.graph.host,
        .optimize = optimize,
    });
    for (m.import_table.keys(), m.import_table.values()) |key, module| {
        copy.addImport(key, module);
    }
    copy.link_objects = m.link_objects.clone(b.allocator) catch @panic("OOM");
    return copy;
}

// an on demand tool: the tests compile it too (one only run on demand broke unseen), a build to
// play does not wait for it; run from the repo root with the args after --
fn tool_step(
    b: *std.Build,
    all: *std.Build.Step,
    tool: []const u8,
    root: *std.Build.Module,
    help: []const u8,
) void {
    const exe = b.addExecutable(.{ .name = tool, .root_module = root });
    all.dependOn(&b.addInstallArtifact(exe, .{}).step);
    const run = b.addRunArtifact(exe);
    run.setCwd(b.path("."));
    run.addPassthruArgs();
    run.has_side_effects = true;
    b.step(tool, help).dependOn(&run.step);
}

// a run that opens the files under `path` itself: a changed or a new one runs it again
fn reads(b: *std.Build, run: *std.Build.Step.Run, path: []const u8) void {
    b.dependOnDirectoryContents(b.path(path));
    const io = b.graph.io;
    var dir = b.root.openDir(io, path, .{ .iterate = true }) catch |err|
        std.debug.panic("{s}: {t}", .{ path, err });
    defer dir.close(io);
    var it = dir.iterate();
    while (it.next(io) catch |err| std.debug.panic("{s}: {t}", .{ path, err })) |entry| {
        const inner = b.fmt("{s}/{s}", .{ path, entry.name });
        switch (entry.kind) {
            .directory => reads(b, run, inner),
            else => run.addFileInput(b.path(inner)),
        }
    }
}

// a folder's files by their stems, sorted: a new file is taken without a line of code
fn names_in(b: *std.Build, path: []const u8, ending: []const u8) []const []const u8 {
    // else the cached configuration never sees a new file
    b.dependOnDirectoryContents(b.path(path));
    const io = b.graph.io;
    var dir = b.root.openDir(io, path, .{ .iterate = true }) catch |err|
        std.debug.panic("{s}: {t}", .{ path, err });
    defer dir.close(io);
    var names: std.ArrayList([]const u8) = .empty;
    var it = dir.iterate();
    while (it.next(io) catch |err| std.debug.panic("{s}: {t}", .{ path, err })) |entry| {
        const stem = std.mem.cutSuffix(u8, entry.name, ending) orelse continue;
        names.append(b.allocator, b.dupe(stem)) catch @panic("OOM");
    }
    std.mem.sort([]const u8, names.items, {}, struct {
        fn less(_: void, x: []const u8, y: []const u8) bool {
            return std.mem.lessThan(u8, x, y);
        }
    }.less);
    return names.items;
}

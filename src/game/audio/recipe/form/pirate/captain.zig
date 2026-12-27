//! the pirate's captain without his ship: the pole, what falls from the sky, the arms of the deep

const machine = @import("engine:audio/made/machine.zig");
const fly_by = @import("captain/fly_by.zig");
const order = @import("captain/order.zig");
const powder = @import("captain/powder.zig");
const sea = @import("captain/sea.zig");
const struck = @import("captain/struck.zig");
const tentacle = @import("captain/tentacle.zig");
const throat = @import("captain/throat.zig");

const makers = sea.makers ++ tentacle.makers ++ throat.makers ++ fly_by.makers ++ powder.makers ++
    struck.makers ++ order.makers;

pub const sounds = machine.sounds_with("captain", &makers, &.{
    .{
        .seconds = &.{ 0.09747, 0.13572, 0.19250 },
        .line =
        \\stab db -3.6 glue .1 = made deep.water [.1|.25|.4] [.1|.14|.2] .3 2
        \\ + made deep.jet 1 [.08|.11|.15] [1300|1050|850] v .7
        ,
    },
    .{
        .seconds = &.{ 0.29822, 0.38572, 0.51813 },
        .line =
        \\swing db -7.6 glue 0 = made deep.shingle [.13|.16|.2] 1 [.6|.8|.9] .2
        \\ + made deep.shingle [.2|.26|.36] 0 [.5|.6|.8] [.3|.5|.9] at [110|140|180]
        ,
    },
    .{
        .seconds = &.{ 0.27963, 0.39138, 0.55978 },
        .line =
        \\butt db -3 glue 0 = made deep.gulp [190|150|112] [.3|.42|.6] [.2|.5|1]
        \\ + made deep.water [.2|.35|.6] [.2|.3|.5] .4 1 v .5
        \\ + 3+made deep.shingle .32 1 1 .7 at 90 v .6
        ,
    },
    .{
        .seconds = &.{ 0.24228, 0.26422, 0.31694 },
        .line =
        \\breach db -7.5 glue 0 = made deep.snort [.16|.2|.26] [430|360|290] .8
        \\ + made deep.earth .3 [40|60|80] 170 900 [.5|.7|1] v .7
        \\ + 3+made deep.snort .2 380 .9 1 at 110 v .6
        ,
    },
    .{
        .seconds = &.{ 0.45347, 0.53153, 0.98475 },
        .line =
        \\lash db -0.5 glue 0 = made deep.whip .008 .8 230 v .7
        \\ + made deep.flesh [.35|.7|1] [.02|.035|.05] [170|142|118] .4
        \\ + made deep.earth [.2|.3|.5] [50|70|90] [220|180|140] 1100 .6 v [.5|.6|.7]
        \\ + made deep.claps [2|3|5] [12|12.5|13.5] [230|195|160] .5 at [120|120|430]
        \\    v [.35|.4|.45]
        \\ + made deep.bellow [185|160|135] [.22|.34|.5] [.4|.5|.62] hp 170 .7 pk 750 1.2
        \\    at [110|110|100] v [.5|.6|.7]
        ,
    },
    .{
        .seconds = &.{ 0.53850, 0.62916, 0.61388 },
        .line =
        \\grip db -7.5 glue 0 = made deep.flesh .5 .09 160 .8 v .7
        \\ + 3+made deep.bellow 165 .35 .55 hp 170 .7 pk 750 1.2 at 60 v .6
        \\ + made deep.claps [2|3|3] [15|13|15] [250|210|175] 1.4 at 90 v .8
        \\ + 2+made deep.hide 50 120 .3 330 v .4
        ,
    },
    .{
        .seconds = &.{ 0.37131, 0.61272, 1.36334 },
        .line =
        \\slam db 2.5 glue 0 room .5 .08 1500
        \\    = made deep.flesh 1 [.004|.008|.012] [128|110|92] .3
        \\ + 2+made deep.earth [.3|.4|.7] [50|60|70] [150|130|100] 700 1 v .8
        \\ + 2+made deep.bellow [150|150|118] [.4|.4|.75] [.5|.5|.7] hp 170 .7 pk 750 1.2
        \\    at 130 v [.6|.6|.75]
        \\ + 3+made deep.claps 5 8.5 140 .9 at 560 v .5
        ,
    },
    .{
        .seconds = &.{ 0.46444, 0.57131, 0.59525 },
        .line =
        \\arm db -4.5 glue 0 = made deep.claps [2|3|4] [11|11|12] [220|190|165] .6
        \\ + made deep.snort .15 400 .8 1 at [210|300|350] v .4
        ,
    },
    // only the third level has it: one sound, as that level makes it
    .{
        .seconds = &.{0.47241},
        .line =
        \\arm2 db -5.5 glue 0 = made deep.claps 3 14 250 .4
        \\ + made deep.flesh .4 .02 180 .4 v .7
        ,
    },
    .{
        .seconds = &.{ 0.29916, 0.30034, 0.30659 },
        .line =
        \\fall db -12.5 glue .1 = made sky.bomb [300|250|210] [13|11|9] [.7|.6|.5] .297
        ,
    },
    .{
        .seconds = &.{ 0.29694, 0.30247, 0.30384 },
        .line =
        \\fall2 db -12 glue .1 = made sky.bomb [380|320|270] [16|14|12] .8 .297
        ,
    },
    .{
        .seconds = &.{0.30659},
        .line =
        \\fall3 db -10.5 glue .1 = made sky.bomb 150 7 .5 .297
        ,
    },
    .{
        .seconds = &.{ 0.34169, 0.45938, 0.62103 },
        .line =
        \\land db -2 hp 76 glue .2 = made sky.tonk [250|210|176] .09 .1 v .34
        \\ + made sky.bury 120 5 .5 .12 0 v .4
        \\ + made sky.burst [6|9|12] [.26|.36|.5] [3200|2800|2400] 8 at [76|86|96] v 1.1
        \\ + 2+made sky.whizz [3|5|8] 800 2300 [.26|.34|.45] at 130 v .3
        ,
    },
    .{
        .seconds = &.{ 0.42872, 0.46478, 0.51988 },
        .line =
        \\land2 db -2 hp 62 glue .2 = made sky.iron [420|360|300] .1 .6 v .4
        \\ + made sky.bury 100 5 .4 .12 0 v .3
        \\ + made sky.burst [7|9|11] [.24|.32|.42] [4600|4200|3800] 2 at [58|64|70] v 1.1
        \\ + made sky.breaks [8|12|16] .16 500 2600 .02 at [66|72|80] v .5
        \\ + made sky.whizz [4|6|9] 600 1900 .4 at 110 v .35
        ,
    },
    .{
        .seconds = &.{1.40091},
        .line =
        \\land3 db 1 hp 62 glue .2 room .6 .1 1400 = made sky.tonk 136 .1 .1 v .36
        \\ + made sky.bury 90 6 .5 .12 0 v .4
        \\ + made sky.burst 18 .95 1600 30 at 140 v 1.2
        \\ + made sky.breaks 18 .2 300 1700 .03 at 190 v .4
        \\ + made sky.whizz 13 500 2100 .75 at 200 v .34
        \\ + made sky.roll 1.5 1100 6 .3 v .4
        ,
    },
    .{
        .seconds = &.{1.24650},
        .line =
        \\comet db -4.5 hp 62 glue .2 = made sky.vents .297 540 7 85 v .55
        \\ + made sky.furnace .297 15 230 70 v .4
        \\ + made sky.tonk 150 .08 .1 at 297 v .4
        \\ + made sky.burst 16 .8 2200 5 at 346 v 1.2
        \\ + made sky.whizz 11 600 2200 .6 at 390 v .34
        \\ + made sky.roll 1.2 800 4 .5 v .35
        ,
    },
    .{
        .seconds = &.{ 0.31634, 0.52403, 0.67547 },
        .line =
        \\raise db -12 glue .1 = noise bp 700>1900@80 .9 a 50 h 20 d 50 v .3
        \\ + made sky.draw .045 .08 .16 [3100|2850|2600] 0 .8 .05 at 40
        \\ + made sky.draw .04 .12 .2 [2650|2400|2200] 0 .9 .06 at [84|88|92]
        \\ + made sky.draw .045 .15 .28 [2200|1950|1750] 0 1.4 [.1|.14|.2] at [126|134|142]
        \\    v 1.3
        \\ + 2+ticks [30>44@200|30>44@200|26>52@300] [3600|3400|3200] 9 h [160|180|300] d 20
        \\    at [330|330|360] v .3
        ,
    },
    .{
        .seconds = &.{ 0.66563, 1.04197, 1.29659 },
        .line =
        \\loose db -7 glue 0 room .6 .08 2400 = made sky.bell [930|860|790] [.7|1|1.3] .25 .1
        \\ + made sky.bell [930|860|790] [.7|1|1.3] .3 .1 at [190|205|220] v .8
        \\ + 2+made sky.word 4 [270|285|300] .85 .8 lp 1700 .7 at [300|320|340] v [.3|.36|.5]
        ,
    },
    .{
        .seconds = &.{ 0.68559, 0.98969, 1.76997 },
        .line =
        \\struck db 0 glue .05 room .8 .1 1800
        \\    = made sky.bell [330|246|172] [.9|1.4|2.2] [.4|.6|.9] [.2|.4|.6]
        \\ + made sky.breaks [6|10|16] [.06|.1|.16] [700|540|400] 2500 .024 v .6
        \\ + made sky.bury [110|96|82] 8 .8 [.24|.3|.4] 0 v .5
        \\ + 2+made sky.iron [700|600|500] .3 .3 at 4 v .35
        \\ + 3+made sky.bell 129 2.2 1.4 .3 at 190 v .7
        ,
    },
    // the bow tapped on and on: a second take of all four
    .{
        .seconds = &.{ 0.29563, 0.41913, 0.53147, 0.28547, 0.40447, 0.53444 },
        .line =
        \\puff db -13 = made sky.quake [.3|.42|.55] [10|14|20] [150|125|105] .1
        \\    lp [700|600|520] .7
        \\ + made sky.steam [.25|.4|.5] [1500|1200|1000] .4 8 v .4
        \\ + 3+made sky.word 4 250 .62 .7 lp 1700 .7 at 110 v 1.6
        ,
    },
    .{
        .seconds = &.{ 0.22528, 0.34675, 0.34691, 0.22347, 0.33881, 0.33875 },
        .line =
        \\bow db -11 glue .1 = made sky.links [.2|.22|.24] [9|13|18] [620|540|470] .06 .1
        \\ + made sky.timber .22 [15|13|11] 20 [330|280|230] v .8
        \\ + 2+made sky.bury 140 12 0 .2 0 at 190 v .5
        ,
    },
    .{
        .seconds = &.{ 0.23400, 0.26475, 0.84641, 0.23400, 0.26966, 0.85122 },
        .line =
        \\shot db -2.5 hp 60 glue .1 = made sky.tonk [220|188|162] [.18|.24|.34] [.5|.8|1.1]
        \\    pk 520 .8
        \\ + made sky.gun [5|7|9] .1 [.16|.22|.3] 1100 5 v [.4|.5|.6]
        \\ + made sky.bomb [420|360|300] 13 .7 .2 rev at 30 v .3
        \\ + 3+made sky.roll .9 420 4 .12 v .4
        ,
    },
    .{
        .seconds = &.{ 0.39172, 0.57675, 1.11975, 0.39216, 0.56891, 1.14619 },
        .line =
        \\bite db 1 hp 62 glue .2 = made sky.burst [6|8|11] [.26|.36|.5] [5200|4600|4000] 1
        \\ + made sky.roll [.4|.6|.9] [2000|1800|1600] 3 .05 v .35
        \\ + made sky.whizz [5|9|14] 500 2300 [.3|.4|.55] at 40 v .45
        \\ + made sky.breaks [6|10|16] [.2|.3|.4] 500 2400 .02 at [90|110|130] v .5
        \\ + 3+made sky.burst 13 .6 1900 8 at 170 v .9
        \\ + 3+made sky.roll 1.2 1100 5 .3 v .45
        ,
    },
});

test {
    _ = fly_by;
    _ = order;
    _ = powder;
    _ = sea;
    _ = struck;
    _ = tentacle;
    _ = throat;
}

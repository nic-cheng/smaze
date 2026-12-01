module main (CLOCK_50, SW, KEY, PS2_CLK, PS2_DAT, VGA_R, VGA_G, VGA_B, VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK,
             AUD_ADCDAT, AUD_BCLK, AUD_ADCLRCK, AUD_DACLRCK, FPGA_I2C_SDAT, AUD_XCK, AUD_DACDAT, FPGA_I2C_SCLK, HEX3, HEX2, HEX1, HEX0);
    input wire CLOCK_50;
    input wire [9:0] SW;
    input wire [3:0] KEY;

    // PS2
    inout wire PS2_CLK;
    inout wire PS2_DAT;

    wire [1:0] kb_dir, snake_dir;
    wire [1:0] start_dir = 2'd3;
    wire moving, spacebar;
    wire level;

    // VGA
    output wire [7:0] VGA_R, VGA_G, VGA_B;
    output wire VGA_HS;
    output wire VGA_VS;
    output wire VGA_BLANK_N;
    output wire VGA_SYNC_N;
    output wire VGA_CLK;

    // Audio
    input wire AUD_ADCDAT;
    inout wire AUD_BCLK, AUD_ADCLRCK, AUD_DACLRCK, FPGA_I2C_SDAT;
    output wire AUD_XCK, AUD_DACDAT, FPGA_I2C_SCLK;

    // Timer
    output wire [6:0] HEX3, HEX2, HEX1, HEX0;
    timer T (CLOCK_50, ~KEY[0] | spacebar, game, HEX3, HEX2, HEX1, HEX0);

    // Game
    wire game, tick;
    clock_counter cc (CLOCK_50, KEY[0], tick);
    wire snake_enable = tick & game;

    wire [32:0] start_pos;
    wire [10:0] end_pos;
    wire [32:0] pos_list;
    wire exit_reached = (pos_list[32:22] == end_pos);

    audio_interface #(.SAMPLE_COUNT(12000), .SAMPLE_RATE(48000), .ADDR_WIDTH(14)) audio (
        .clock(CLOCK_50),
        .resetn(KEY[0]),
        .trigger(exit_reached),
        .AUD_ADCDAT(AUD_ADCDAT),
        .AUD_BCLK(AUD_BCLK),
        .AUD_ADCLRCK(AUD_ADCLRCK),
        .AUD_DACLRCK(AUD_DACLRCK),
        .FPGA_I2C_SDAT(FPGA_I2C_SDAT),
        .AUD_XCK(AUD_XCK),
        .AUD_DACDAT(AUD_DACDAT),
        .FPGA_I2C_SCLK(FPGA_I2C_SCLK)
    );

    maze_metadata_rom metadata (
        .CLOCK_50       (CLOCK_50),
        .start_pos      (start_pos),
        .end_pos        (end_pos),
        .level          (level)
    );

    kb_interface kbi (
        .CLOCK_50   (CLOCK_50),
        .resetn     (KEY[0]),
        .PS2_CLK    (PS2_CLK),
        .PS2_DAT    (PS2_DAT),
        .snake_dir  (snake_dir),
        .moving     (moving),
        .kb_dir     (kb_dir),
        .spacebar   (spacebar)
    );

    snake s (
        .CLOCK_50       (CLOCK_50),
        .resetn         (KEY[0] & game & ~spacebar),
        .snake_enable   (snake_enable),
        .moving         (moving),
        .start_pos      (start_pos),
        .start_dir      (start_dir),
        .kb_dir         (kb_dir),
        .level          (level),
        .pos_list       (pos_list),
        .snake_dir      (snake_dir)
    );

    vga_display vga(
        .CLOCK_50       (CLOCK_50),
        .KEY            (KEY),
        .pos_list       (pos_list),
        .spacebar       (spacebar),
        .VGA_R          (VGA_R),
        .VGA_G          (VGA_G),
        .VGA_B          (VGA_B),
        .VGA_HS         (VGA_HS),
        .VGA_VS         (VGA_VS),
        .VGA_BLANK_N    (VGA_BLANK_N),
        .VGA_SYNC_N     (VGA_SYNC_N),
        .VGA_CLK        (VGA_CLK),
        .game           (game),
        .end_pos        (end_pos),    //replace with end_pos after it is clocked
        .level          (level)                 //new: use to help call maze_rom
    );
endmodule

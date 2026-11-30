/* 
 * The code uses a VGA adapter to send pixel colors to the VGA window.
 *  This is a full working version of a game where users complete two levels to get a snake through a maze. 
*/
module vga_display(CLOCK_50, KEY, pos_list, spacebar, VGA_R, VGA_G, VGA_B,
                VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK, game, end_pos, level);

    input wire CLOCK_50;
    input wire [3:0] KEY;
    input wire [32:0] pos_list;
    input wire spacebar;            // active-high: 1 = pressed
    output wire [7:0] VGA_R;
    output wire [7:0] VGA_G;
    output wire [7:0] VGA_B;
    output wire VGA_HS;
    output wire VGA_VS;
    output wire VGA_BLANK_N;
    output wire VGA_SYNC_N;
    output wire VGA_CLK;
    output wire game; // 1 = game running
    input wire [10:0] end_pos;

    wire resetn = KEY[0];

    wire end_reached = (pos_list[32:22] == end_pos); //see if head is at end_pos (exit detection)
    output wire level; //level so you can call the right maze_rom
    wire [2:0] state;

    screen_fsm fsm(CLOCK_50, resetn, spacebar, end_reached, game, level, state);

    wire [7:0] x;
    wire [6:0] y;
    wire [4:0] row;
    wire wall, write;
    wire [8:0] maze_color;

    //MAZE MIF
    maze_draw m1(CLOCK_50, resetn, level, x, y, row, wall, write, maze_color);

    //OTHER SCREEN MIFS (start, proceed, win)
    wire [8:0] start_color, proceed_color, win_color;
    screen_rom_draw screen(CLOCK_50, x, y, start_color, proceed_color, win_color);

    //SNAKE
    wire [8:0] snake_color;
    wire snake;
    snake_draw s1(x, y, pos_list, snake, snake_color);
    
    //STAR MIF
    wire draw_star;
    wire [8:0] star_color;
    star_draw star(game, x, y, end_pos, draw_star, star_color);

    // Update final_color
    parameter start = 3'b000, level1 = 3'b001, proceed = 3'b010, level2 = 3'b011, win = 3'b100;
    reg [8:0] final_color;
    always @ (*) begin
        if (state == start)         final_color = start_color;
        else if (state == proceed)  final_color = proceed_color;
        else if (state == win)      final_color = win_color;
        else begin
            if (snake)          final_color = snake_color;
            else if (draw_star) final_color = star_color;
            else                final_color = maze_color;
        end
    end

    vga_adapter VGA (
        .resetn(KEY[0]),
        .clock(CLOCK_50),
        .color(final_color),
        .x(x),
        .y(y),
        .write(write),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .VGA_HS(VGA_HS),
        .VGA_VS(VGA_VS),
        .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N),
        .VGA_CLK(VGA_CLK));
        defparam VGA.RESOLUTION = "160x120";
endmodule

//states are start, level1, proceed, level2, win
module screen_fsm (clock, resetn, spacebar, end_reached, game, level, y_Q);
    
    input clock, resetn, spacebar, end_reached;
    output game, level;

    output reg [2:0] y_Q; // y_Q = current state, Y_D = next state
    reg [2:0] Y_D;
    parameter start = 3'b000, level1 = 3'b001, proceed = 3'b010, level2 = 3'b011, win = 3'b100;

    always @(*)
    begin
        Y_D = y_Q;
        case (y_Q)
            start:      if (spacebar) Y_D = level1;
            level1:     if (end_reached) Y_D = proceed;
            proceed:    if (spacebar) Y_D = level2;
            level2:     if (end_reached) Y_D = win;
            win:        ;
            default:    Y_D = start;
        endcase
    end // state_table

    always @(posedge clock)
    begin
        if (resetn == 1'b0)
            y_Q <= start;
        else
            y_Q <= Y_D;
    end // state_FFS
    
   assign game = (y_Q == level1) | (y_Q == level2);
   assign level = (y_Q == proceed) | (y_Q == level2);

endmodule

module screen_rom_draw(clock, x, y, start_color, proceed_color, win_color);
    input wire clock;
    input wire [7:0] x;
    input wire [6:0] y;
    output wire [8:0] start_color;
    output wire [8:0] proceed_color;
    output wire [8:0] win_color;

    // address = y*160 + x = y*128 + y*32 + x
    wire [14:0] y15 = {8'b0, y};
    wire [14:0] x15 = {7'b0, x};
    wire [14:0] address = (y15 << 7) + (y15 << 5) + x15;

    start_rom   r1 (.clock(clock), .address(address), .Q(start_color));
    proceed_rom r2 (.clock(clock), .address(address), .Q(proceed_color));
    win_rom     r3 (.clock(clock), .address(address), .Q(win_color));
endmodule

//create maze, tell the vga adapter what colour to draw at each pixel
module maze_draw(clock, resetn, level, x, y, row, wall, write, maze_color);
    input wire clock, resetn;
    input wire level;
    output reg [7:0] x;
    output reg [6:0] y;
    output reg [4:0] row;        // row aligned with registered x/y
    output wire wall;
    output [8:0] maze_color;
    output reg write;

    reg [7:0] x_;
    reg [6:0] y_;

    wire [39:0] row_data1, row_data2;
    maze1_rom rom1 (.clock(clock), .address({1'b0, y_[6:2]}), .Q(row_data1));
    maze2_rom rom2 (.clock(clock), .address({1'b0, y_[6:2]}), .Q(row_data2));

    wire [39:0] row_data = level ? row_data2 : row_data1;

    assign wall = row_data[39 - x[7:2]];

    always @ (posedge clock)
    begin
        if (resetn == 1'b0)
        begin
            x_ <= 8'b0;
            y_ <= 7'b0;
        end
        else if (x_ == 8'd159)
        begin
            x_ <= 8'b0;
            if (y_ == 7'd119)
                y_ <= 7'b0;
            else
                y_ <= y_ + 1'b1;
        end
        else
            x_ <= x_ + 1'b1;
    end

    always @(posedge clock)
    begin
        if (resetn == 1'b0)
        begin
            x <= 8'b0;
            y <= 7'b0;
            row <= 5'b0;
            write <= 1'b0;
        end
        else
        begin
            x <= x_;
            y <= y_;
            row <= y_[6:2];
            write <= 1'b1;
        end
    end

    assign maze_color = wall ? 9'b000_000_000 : 9'b111_111_111;
endmodule

//draw snake based on inputs
module snake_draw(x, y, pos_list, snake, snake_color);
    input [7:0] x;
    input [6:0] y;
    input [32:0] pos_list; // [32:22] head, [21:11] mid, [10:0] tail, out of that - [10:5] x, [4:0] y
    output snake;
    output [8:0] snake_color;

    wire [4:0] row = y[6:2];
    wire [5:0] col = x[7:2]; //drop bottom two bits to scale it
    wire [10:0] block = {col, row};

    assign snake = (block == pos_list[32:22]) | (block == pos_list[21:11]) | (block == pos_list[10:0]);
    assign snake_color = 9'b101_000_111;

endmodule

module star_draw (game, x, y, end_pos, draw_star, star_color);
    input game;
    input [7:0] x;
    input [6:0] y;
    input [10:0] end_pos;
    output draw_star;

    //position
    wire [5:0] star_col = end_pos[10:5];
    wire [4:0] star_row = end_pos[4:0];

    wire in_star_tile = (x[7:2] == star_col) && (y[6:2] == star_row);

    wire [1:0] star_dx   = x[1:0];
    wire [1:0] star_dy   = y[1:0];
    wire [3:0] star_addr = {star_dy, star_dx};

    output [8:0] star_color;
    star_rom s (
        .address (star_addr),
        .Q       (star_color)
    );

    assign draw_star = game & in_star_tile;
endmodule

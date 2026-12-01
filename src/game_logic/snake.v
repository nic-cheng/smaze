// pos 40 x 30
// 6 bit x 5 bit
module snake (CLOCK_50, resetn, snake_enable, moving, start_pos, start_dir, kb_dir, level, pos_list, snake_dir);
    input wire CLOCK_50, resetn, snake_enable, moving, level;
    input wire [32:0] start_pos;
    input wire [1:0] start_dir, kb_dir;
    output reg [32:0] pos_list; // [32:22] head, [21:11] mid, [10:0] tail
    output reg [1:0] snake_dir;

    wire [10:0] head_pos = pos_list[32:22];
    wire [5:0] head_x = head_pos[10:5];
    wire [4:0] head_y = head_pos[4:0];

    parameter D_UP = 2'd0, D_LEFT = 2'd1, D_DOWN = 2'd2, D_RIGHT = 2'd3;

    // Movement vectors
    reg [10:0] next_pos;  // [10:5] x, [4:0] y

    // Out of bounds handled by walls
    always @(*) begin
        case (kb_dir)
            D_UP:       next_pos = {head_x       , head_y - 5'b1};
            D_LEFT:     next_pos = {head_x - 6'b1, head_y       };
            D_DOWN:     next_pos = {head_x       , head_y + 5'b1};
            D_RIGHT:    next_pos = {head_x + 6'b1, head_y       };
            default:    next_pos = head_pos; // Shouldn't be possible
        endcase
    end
    
    // Instantiate maze and check for walls
    wire [5:0] next_x = next_pos[10:5];
    wire [4:0] next_y = next_pos[4:0];
    wire [39:0] row1;
    wire [39:0] row2;
    maze1_rom m1 (CLOCK_50, next_y, row1);
    maze2_rom m2 (CLOCK_50, next_y, row2);
    
    reg can_move;

    // Shift if enabled and not running into a wall
    always @(posedge CLOCK_50) begin
        if (level == 1'b0) can_move = !row1[39 - next_x];
        else can_move = !row2[39 - next_x];

        if (!resetn) begin
            pos_list <= start_pos;
            snake_dir <= start_dir;
        end else if (snake_enable && moving && can_move) begin
            pos_list <= {next_pos, pos_list[32:11]};
            snake_dir <= kb_dir;
        end
    end
endmodule

// Read metadata through the same single-address ROM interface used by the maze.
module maze_metadata_rom(CLOCK_50, start_pos, end_pos, level);
    input wire CLOCK_50, level;
    output reg [32:0] start_pos;
    output reg [10:0] end_pos;

    wire [39:0] head_word1, mid_word1, tail_word1, end_word1;
    wire [39:0] head_word2, mid_word2, tail_word2, end_word2;

    maze1_rom head_rom1 (CLOCK_50, 6'd30, head_word1);
    maze1_rom mid_rom1  (CLOCK_50, 6'd31, mid_word1);
    maze1_rom tail_rom1 (CLOCK_50, 6'd32, tail_word1);
    maze1_rom exit_rom1 (CLOCK_50, 6'd33, end_word1);

    maze2_rom head_rom2 (CLOCK_50, 6'd30, head_word2);
    maze2_rom mid_rom2  (CLOCK_50, 6'd31, mid_word2);
    maze2_rom tail_rom2 (CLOCK_50, 6'd32, tail_word2);
    maze2_rom exit_rom2 (CLOCK_50, 6'd33, end_word2);

    always @(posedge CLOCK_50) begin
        if (level == 1'b0) begin
            start_pos <= {head_word1[10:0], mid_word1[10:0], tail_word1[10:0]};
            end_pos <= end_word1[10:0];
        end else begin
            start_pos <= {head_word2[10:0], mid_word2[10:0], tail_word2[10:0]};
            end_pos <= end_word2[10:0];
        end
    end
endmodule

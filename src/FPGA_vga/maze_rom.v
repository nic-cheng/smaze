// Maze 1 ROM: 30 rows x 40 bits
module maze1_rom(clock, address, Q);
    input wire clock;
    input wire [5:0] address;
    output reg [39:0] Q;

    (* ram_init_file = "maze1.mif" *) reg [39:0] memory [0:33];

    always @(posedge clock)
        Q <= memory[address];
endmodule

// Maze 2 ROM: same shape, different file
module maze2_rom(clock, address, Q);
    input wire clock;
    input wire [5:0] address;
    output reg [39:0] Q;

    (* ram_init_file = "maze2.mif" *) reg [39:0] memory [0:33];

    always @(posedge clock)
        Q <= memory[address];
endmodule

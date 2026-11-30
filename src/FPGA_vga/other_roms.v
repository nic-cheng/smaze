// Start screen: 160x120 bitmap, 9-bit colour
module start_rom(clock, address, Q);
    input wire clock;
    input wire [14:0] address;      // y*160 + x
    output reg [8:0] Q;

    (* ram_init_file = "start.mif" *) reg [8:0] memory [0:19199];

    always @(posedge clock)
        Q <= memory[address];
endmodule

// Proceed-to-level-2 screen
module proceed_rom(clock, address, Q);
    input wire clock;
    input wire [14:0] address;
    output reg [8:0] Q;

    (* ram_init_file = "proceed.mif" *) reg [8:0] memory [0:19199];

    always @(posedge clock)
        Q <= memory[address];
endmodule

// Win screen
module win_rom(clock, address, Q);
    input wire clock;
    input wire [14:0] address;
    output reg [8:0] Q;

    (* ram_init_file = "win.mif" *) reg [8:0] memory [0:19199];

    always @(posedge clock)
        Q <= memory[address];
endmodule
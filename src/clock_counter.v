module clock_counter(Clk, resetn, tick); //big counter

    input Clk, resetn;
    reg [22:0] Q;
    output reg tick;

    always @ (*) begin
        if (Q == 23'd4_999_999)
            tick = 1'b1;
        else
            tick = 1'b0;
    end

    always @(posedge Clk) begin
        if (tick || !resetn)
            Q <= 23'b0;
        else
            Q <= Q + 1'b1;
    end

endmodule
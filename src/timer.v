module timer (CLOCK_50, reset, enable, HEX3, HEX2, HEX1, HEX0);
    input wire CLOCK_50, reset, enable;
    output wire [6:0] HEX3, HEX2, HEX1, HEX0;

    reg [18:0] count;
    reg hundredth_clock;

    always @(posedge CLOCK_50) begin
        if (reset) begin
            count <= 19'b0;
            hundredth_clock <= 1'b0;
        end else if (enable) begin
            if (count >= 19'd499_999) begin
                count <= 19'b0;
                hundredth_clock <= 1'b1;
            end else begin
                count <= count + 19'b1;
                hundredth_clock <= 1'b0;
            end
        end
    end

    wire [3:0] D3, D2, D1, D0;

    bcd_counter bcd_c (CLOCK_50, hundredth_clock, reset, enable, {D3, D2, D1, D0});

    seg7 S3 (D3, HEX3);
    seg7 S2 (D2, HEX2);
    seg7 S1 (D1, HEX1);
    seg7 S0 (D0, HEX0);
endmodule

module bcd_counter (CLOCK_50, hundredth_clock, reset, enable, digits);
    input wire CLOCK_50, hundredth_clock, reset, enable;
    reg [3:0] D3, D2, D1, D0;
    output wire [15:0] digits = {D3, D2, D1, D0};

    always @(posedge CLOCK_50) begin
        if (reset) {D3, D2, D1, D0} <= 16'd0;
        else if (enable && hundredth_clock) begin
            D0 <= D0 + 1;
            if (D0 == 4'd9) begin
                D0 <= 4'd0;
                D1 <= D1 + 1;
            end
            
            if (D1 == 4'd9 && D0 == 4'd9) begin
                D1 <= 4'd0;
                D2 <= D2 + 1;
            end
            
            if (D2 == 4'd9 && D1 == 4'd9 && D0 == 4'd9) begin
                D2 <= 4'd0;
                D3 <= D3 + 1;
            end

            if (D3 == 4'd9 && D2 == 4'd9 && D1 == 4'd9 && D0 == 4'd9) D3 <= 4'd0;
        end
    end
endmodule

module seg7 (dec, seg);
    input  wire [3:0] dec;
    output reg  [6:0] seg;

    always @(*) begin
        case (dec)
            4'd0: seg = 7'b100_0000;
            4'd1: seg = 7'b111_1001;
            4'd2: seg = 7'b010_0100;
            4'd3: seg = 7'b011_0000;
            4'd4: seg = 7'b001_1001;
            4'd5: seg = 7'b001_0010;
            4'd6: seg = 7'b000_0010;
            4'd7: seg = 7'b111_1000;
            4'd8: seg = 7'b000_0000;
            4'd9: seg = 7'b001_0000;
            default: seg = 7'b111_1111; // Blank
        endcase
    end
endmodule

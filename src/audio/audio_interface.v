// One-shot PCM player for the DE1-SoC audio codec.
// Samples are signed 16-bit mono PCM, stored as a Quartus MIF and sent to
// both codec channels at SAMPLE_RATE. The ROM is synchronous (one-cycle read).
module audio_interface #(
    parameter integer SAMPLE_COUNT = 12000,
    parameter integer SAMPLE_RATE = 48000,
    parameter integer CLOCK_HZ = 50000000,
    parameter INIT_FILE = "success_tone.mif",
    parameter integer ADDR_WIDTH = 14
)(
    input wire clock,
    input wire resetn,
    input wire trigger,
    input wire AUD_ADCDAT,
    inout wire AUD_BCLK,
    inout wire AUD_ADCLRCK,
    inout wire AUD_DACLRCK,
    inout wire FPGA_I2C_SDAT,
    output wire AUD_XCK,
    output wire AUD_DACDAT,
    output wire FPGA_I2C_SCLK
);
    localparam integer SAMPLE_DIVISOR = CLOCK_HZ / SAMPLE_RATE;

    reg [31:0] sample_divider;
    reg [ADDR_WIDTH-1:0] sample_address;
    reg [15:0] rom_data;
    reg playing;
    reg trigger_d;
    reg sample_valid;
    wire audio_out_allowed;

    wire [31:0] sample_word = {rom_data, 16'b0};
    wire write_audio_out = sample_valid & audio_out_allowed;

    // Audio clip ROM
    (* ram_init_file = INIT_FILE *) reg [15:0] sample_memory [0:SAMPLE_COUNT-1];

    always @(posedge clock)
        rom_data <= sample_memory[sample_address];

    always @(posedge clock) begin
        if (!resetn) begin
            sample_divider <= 0;
            sample_address <= 0;
            playing <= 1'b0;
            trigger_d <= 1'b0;
            sample_valid <= 1'b0;
        end else begin
            trigger_d <= trigger;
            sample_valid <= 1'b0;

            // A rising trigger starts one playback. Holding trigger high does
            // not restart it; a later exit can trigger again after it falls.
            if (trigger && !trigger_d && !playing) begin
                playing <= 1'b1;
                sample_address <= 0;
                sample_divider <= SAMPLE_DIVISOR - 1;
            end else if (playing) begin
                if (sample_divider == 0) begin
                    sample_divider <= SAMPLE_DIVISOR - 1;
                    if (audio_out_allowed) begin
                        sample_valid <= 1'b1;
                        if (sample_address == SAMPLE_COUNT - 1) begin
                            playing <= 1'b0;
                            sample_address <= 0;
                        end else begin
                            sample_address <= sample_address + 1'b1;
                        end
                    end
                end else begin
                    sample_divider <= sample_divider - 1'b1;
                end
            end
        end
    end

    Audio_Controller codec (
        .CLOCK_50(clock),
        .reset(~resetn),
        .clear_audio_in_memory(1'b0),
        .read_audio_in(1'b0),
        .clear_audio_out_memory(1'b0),
        .left_channel_audio_out(sample_word),
        .right_channel_audio_out(sample_word),
        .write_audio_out(write_audio_out),
        .AUD_ADCDAT(AUD_ADCDAT),
        .AUD_BCLK(AUD_BCLK),
        .AUD_ADCLRCK(AUD_ADCLRCK),
        .AUD_DACLRCK(AUD_DACLRCK),
        .left_channel_audio_in(),
        .right_channel_audio_in(),
        .audio_in_available(),
        .audio_out_allowed(audio_out_allowed),
        .AUD_XCK(AUD_XCK),
        .AUD_DACDAT(AUD_DACDAT)
    );

    avconf #(.USE_MIC_INPUT(1)) codec_config (
        .FPGA_I2C_SCLK(FPGA_I2C_SCLK),
        .FPGA_I2C_SDAT(FPGA_I2C_SDAT),
        .CLOCK_50(clock),
        .reset(~resetn)
    );
endmodule

`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07/12/2025 06:48:19 PM
// Design Name: 
// Module Name: su_padding_delay3
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module su_padding_delay3 #(
    parameter DATAWIDTH = 8,
    parameter filtersize = 13,
    parameter prev_filtersize = 3,
    parameter padding = filtersize/2,
    parameter WIDTH = 5,
    parameter HEIGHT = 5,
    parameter DEPTH = 3,
    parameter PER_ROW_DELAY = prev_filtersize * padding * DEPTH,
    parameter BASE_DELAY = (padding*(WIDTH+2*padding)+padding)*DEPTH-20,
    parameter MAX_DELAY = BASE_DELAY + PER_ROW_DELAY * (HEIGHT - 1)
)(
    // Clock and reset
    input axi_clk,
    input axi_reset_n,

    // AXI4-Stream slave i/f
    input s_axis_valid,
    input [DATAWIDTH-1:0] s_axis_data,
    output s_axis_ready,

    // AXI4-Stream master i/f
    output reg m_axis_valid,
    output reg [DATAWIDTH-1:0] m_axis_data,
    input m_axis_ready


);

reg [DATAWIDTH-1:0] shift_reg [0:MAX_DELAY-1];
(* keep = "true" *)reg [DATAWIDTH-1:0] shift_reg1 [0:MAX_DELAY-1];
//(* keep = "true" *)reg [DATAWIDTH-1:0] shift_reg2 [0:MAX_DELAY-1];
reg [0:MAX_DELAY-1] valid_reg;
(* keep = "true" *)reg [0:MAX_DELAY-1] valid_reg1;
//(* keep = "true" *)reg [0:MAX_DELAY-1] valid_reg2;
reg [$clog2(MAX_DELAY)-1:0] delay_values [0:MAX_DELAY-1];

reg [DATAWIDTH-1:0] debug_base_delay_r;
reg [DATAWIDTH-1:0] debug_pix_cnt_r;
reg [DATAWIDTH-1:0] debug_dynamic_delay_r;

reg [DATAWIDTH-1:0] beta;
reg [DATAWIDTH-1:0] gama;
reg [DATAWIDTH-1:0] running_mean;
reg [DATAWIDTH-1:0] running_variance_root;

reg check;
integer i;
integer pix_cnt, pix_out_cnt;
integer row_idx, row_idx_in;
integer dynamic_delay;

assign s_axis_ready = m_axis_ready;



always @(posedge axi_clk) begin
    if (!axi_reset_n) begin
        for (i = 0; i < MAX_DELAY; i = i + 1) begin
            shift_reg[i] <= 0;
            valid_reg[i] <= 0;
            delay_values[i] <= 0;
        end
        pix_cnt <= 0;
        pix_out_cnt <= 0;
        m_axis_valid <= 0;
        m_axis_data <= 0;
        check <= 0;
        
        beta <= 1;
        gama <= 1;
        running_mean <= 1;
        running_variance_root <= 1;
        m_axis_valid <= 0;

        // Reset debug values
        debug_base_delay_r <= 200;
        debug_pix_cnt_r <= pix_cnt;
        debug_dynamic_delay_r <= dynamic_delay;
    end else if (m_axis_ready && BASE_DELAY>0) begin
        // Shift register logic
        for (i = MAX_DELAY - 1; i > 0; i = i - 1) begin
            shift_reg[i] <= shift_reg[i - 1];
            valid_reg[i] <= valid_reg[i - 1];
            delay_values[i] <= delay_values[i - 1];
        end

        row_idx = pix_out_cnt / (WIDTH * DEPTH);
        row_idx_in = pix_cnt / (WIDTH * DEPTH);
        dynamic_delay = BASE_DELAY + PER_ROW_DELAY * row_idx;

        if (dynamic_delay >= MAX_DELAY)
            dynamic_delay = MAX_DELAY - 1;

        // Store debug versions
        debug_base_delay_r <= BASE_DELAY;
        debug_pix_cnt_r <= pix_cnt;
        debug_dynamic_delay_r <= dynamic_delay;

        // Insert new data
        if (s_axis_valid && s_axis_ready) begin
            shift_reg[0] <= gama*((s_axis_data-running_mean)/running_variance_root) + beta;
            valid_reg[0] <= 1;
            delay_values[0] <= BASE_DELAY + PER_ROW_DELAY * row_idx_in;
            pix_cnt <= pix_cnt + 1;
        end else begin
            shift_reg[0] <= 0;
            valid_reg[0] <= 0;
        end

        // Output logic
        if (delay_values[dynamic_delay] == dynamic_delay || delay_values[dynamic_delay] == MAX_DELAY) begin
            m_axis_data <= shift_reg[dynamic_delay];
            m_axis_valid <= valid_reg[dynamic_delay];
            if (valid_reg[dynamic_delay]) begin
                pix_out_cnt <= pix_out_cnt + 1;
            end
        end else begin
            m_axis_data <= 0;
            m_axis_valid <= 0;
        end
    end else begin
        m_axis_data <= 0;
        m_axis_valid <= 0;
    end
end

endmodule


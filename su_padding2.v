`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07/12/2025 06:10:21 PM
// Design Name: 
// Module Name: su_padding2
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


module su_padding2 #(parameter H=5, W=5, D=3, DATAWIDTH=8, filtersize=17)(
    //AXI4-Stream clk and reset
    input axi_clk,
    input axi_reset_n,
    
    //AXI4-Stream slave i/f
    input s_axis_valid,
    input [DATAWIDTH-1:0] s_axis_data,
    output s_axis_ready,
        
    //AXI4-Stream master i/f
    output m_axis_valid,
    output [DATAWIDTH-1:0] m_axis_data,
    input m_axis_ready,
    
    input start_padding
    
//    output [$clog2(13*13*D):0] padding_debug_pix_cnt,
//    output [$clog2(13):0] padding_debug_col,
//    output [$clog2(D):0] padding_debug_depth,
//    output [$clog2(13):0] padding_debug_row
    );
  
localparam padding = filtersize/2;
localparam H_padded = H+2*padding, W_padded=W+2*padding;  
  
//integer row, col, depth, pix_cnt;
wire [$clog2(H_padded):0] row;
wire [$clog2(W_padded):0] col;
wire [$clog2(D):0] depth;
reg [$clog2(H_padded*W_padded*D):0] pix_cnt;
reg [$clog2(D):0] depth_out_idx;
reg [DATAWIDTH-1:0] param [0:D-1];


assign depth = pix_cnt%D;
assign row = (pix_cnt/D)/W_padded;
assign col = (pix_cnt/D)%W_padded;
assign s_axis_ready = m_axis_ready;
//assign s_axis_ready = m_axis_ready;
//reg [DATAWIDTH-1:0] linebuff [0:D-1][0:W-1];
//assign padding_debug_row = row;
//assign padding_debug_col = col;
//assign padding_debug_depth = depth;
//assign padding_debug_pix_cnt = pix_cnt;

reg [DATAWIDTH-1:0] m_axis_data_r;
(* keep = "true" *)reg [DATAWIDTH-1:0] m_axis_data_r1;
//(* keep = "true" *)reg [DATAWIDTH-1:0] m_axis_data_r2;
reg m_axis_valid_r;
(* keep = "true" *)reg m_axis_valid_r1;
//(* keep = "true" *)reg m_axis_valid_r2;
reg pending_data;  // New flag
reg [$clog2(D):0] i;

assign m_axis_data = m_axis_data_r;
assign m_axis_valid = m_axis_valid_r;

always @(posedge axi_clk) begin
    if (!axi_reset_n) begin
        pix_cnt <= 0;
        m_axis_data_r <= 0;
        m_axis_valid_r <= 0;
        pending_data <= 0;
        for(i=0;i<D;i=i+1)begin
            param[i] <= 0;
        end
    end else if (start_padding) begin
        // If we have pending valid output, wait until it is accepted
        if (m_axis_valid_r && !s_axis_ready) begin
            // Hold data and valid
            pending_data <= 1;
        end else begin
            // Either no valid pending, or it just got accepted (m_axis_valid && m_axis_ready)
            pending_data <= 0;
            

            if(row<H+2*padding && col < W+2*padding)begin
                if (row < padding || row >= H + padding ||
                    col < padding || col >= W + padding) begin
                    // Padding region
                    m_axis_data_r <= 0;
                    m_axis_valid_r <= 1;
                    depth_out_idx <= depth;
                    pix_cnt <= pix_cnt + 1;
                end else if (s_axis_valid) begin
                    // Valid data
                    if(s_axis_data[DATAWIDTH-1]) begin
                        m_axis_data_r <= param[depth]*s_axis_data;
                    end else begin
                        m_axis_data_r <= s_axis_data;
                    end
                    m_axis_valid_r <= 1;
                    depth_out_idx <= depth;
                    pix_cnt <= pix_cnt + 1;
                end else begin
                    m_axis_valid_r <= 0;
                end
            end else begin
                m_axis_valid_r <= 0;
            end
        end
    end else begin
        m_axis_valid_r <= 0;
        pending_data <= 0;
    end
end


endmodule


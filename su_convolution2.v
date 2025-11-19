`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07/12/2025 09:40:40 PM
// Design Name: 
// Module Name: su_convolution2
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


module su_convolution2 #(parameter W=5, H=5, D=120, DATAWIDTH=8, filsize=1, num_filters=120, stride=1, dilation_rate=1)(
    input axi_clk,
    input axi_reset_n,
    
    //AXI4-S slave i/f
    input s_axis_valid,
    input [DATAWIDTH-1:0] s_axis_data,
    output s_axis_ready,
    
    //AXI4-S master i/f
    output m_axis_valid,
    output [DATAWIDTH-1:0] m_axis_data,
    input m_axis_ready,

    output start_padding
    

    );
    
    
localparam filtersize = filsize + (filsize-1)*(dilation_rate-1);
// Line Buffers: [filtersize-2][D][W]
//reg [DATAWIDTH-1:0] linebuff [0:filtersize-2][0:D-1][0:W-1];
// Window: [D][filtersize][filtersize]
//reg [DATAWIDTH-1:0] window [0:D-1][0:filtersize-1][0:filtersize-1];
// Kernel: [num_filters][D][filtersize][filtersize]
reg [DATAWIDTH-1:0] kernel [0:num_filters-1][0:D-1][0:filsize-1][0:filsize-1];
(* keep = "true", mark_debug = "true" *) reg sending_outputs;
(* keep = "true", mark_debug = "true" *) reg [$clog2(num_filters)-1:0] depth_out_idx;
reg [$clog2(num_filters)-1:0] actual_depth_out_idx;
reg [DATAWIDTH-1:0] out_feature_all_ch [0:num_filters-1];
reg [DATAWIDTH-1:0] actual_output_feature_all_ch [0:num_filters-1];
reg accumulation_done;
//I don't think aacumulation_done is being used in thie updated version of the code. So it can be removed int eh fututre.


integer d, i, j, k, m, n, f;
reg [$clog2(H*W*D):0] pix_cnt;
wire [$clog2(W):0] col;
wire [$clog2(D):0] depth;
wire [$clog2(H):0] row;
 

assign s_axis_ready = m_axis_ready & axi_reset_n;
//assign s_axis_ready = axi_reset_n & m_axis_ready1 & m_axis_ready2;
//assign s_axis_ready = axi_reset_n & m_axis_ready;
assign debug_pix_cnt = pix_cnt;
assign depth = pix_cnt%D;
assign row = (pix_cnt/D)/W;
assign col = (pix_cnt/D)%W;

assign m_axis_data = actual_output_feature_all_ch[depth_out_idx];
assign m_axis_valid = sending_outputs & (depth_out_idx<num_filters);
assign start_padding = pix_cnt>0;

always @(posedge axi_clk)begin
    if(!axi_reset_n)begin
        pix_cnt <= 0;
        for (f = 0; f < num_filters; f = f + 1) begin
            for (d = 0; d < D; d = d + 1) begin
                for (i = 0; i < filsize; i = i + 1) begin
                    for (j = 0; j < filsize; j = j + 1) begin
                        kernel[f][d][i][j] <= ((i == filsize / 2) && (j == filsize / 2)) ? 1 : 0;
                    end
                end
            end
        end 
    end else if ((s_axis_valid & s_axis_ready) || pix_cnt==H*W*D || pix_cnt==H*W*D+1)begin
    
        if(depth==0)begin
            for(i=0;i<num_filters;i=i+1)begin
                out_feature_all_ch[i]<= s_axis_data*kernel[i][depth][0][0]; 
            end
        end else begin
            for(i=0;i<num_filters;i=i+1)begin
                out_feature_all_ch[i]<= out_feature_all_ch[i] + s_axis_data*kernel[i][depth][0][0]; 
            end
        end
        
        
       
        pix_cnt <= pix_cnt + 1;        
    end
end

always @(posedge axi_clk)begin
    if(!axi_reset_n)begin
        accumulation_done <= 0;
        for(j=0;j<num_filters;j=j+1)begin
            actual_output_feature_all_ch[j]<= 0; 
        end
    end else begin
        if(depth==D-1)begin
            accumulation_done <= 1;
            for(j=0;j<num_filters;j=j+1)begin
                actual_output_feature_all_ch[j]<= out_feature_all_ch[j] + s_axis_data *kernel[j][depth][0][0]; 
            end
        end else begin
            accumulation_done <= 0;
        end
    end
end


always @(posedge axi_clk)begin
    if(!axi_reset_n)begin
        sending_outputs <= 0;
        depth_out_idx <= 0;
    end else if (sending_outputs && m_axis_ready && axi_reset_n)begin
        if(depth_out_idx<num_filters)begin
            actual_depth_out_idx <= depth_out_idx;
            depth_out_idx <= depth_out_idx + 1;
            
            if(depth_out_idx==num_filters-1)begin
                if(depth==D-1 && pix_cnt<H*D*W)begin
                    sending_outputs <= 1;
                    depth_out_idx <= 0;
                end else begin
                    sending_outputs <= 0;
                    depth_out_idx <= 0;
                end
            end
        end else begin
            depth_out_idx <= 0;
            sending_outputs <= 0;
        end
    end else begin
        if(depth==D-1 && pix_cnt<H*D*W)begin
            sending_outputs <= 1;
            depth_out_idx <= 0;
        end else begin
            sending_outputs <= 0;
            depth_out_idx <= 0;
        end
    end
end
endmodule

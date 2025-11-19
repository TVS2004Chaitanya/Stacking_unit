`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07/12/2025 06:18:37 PM
// Design Name: 
// Module Name: su_dilated_convolution2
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


module su_dilated_convolution2 #(parameter W=21, H=21, D=3, DATAWIDTH=8, filsize=5, num_filters=3, stride=1, dilation_rate=4)(
    input axi_clk,
    input axi_reset_n,
    
    //AXI4-S slave i/f
    input s_axis_valid,
    input [DATAWIDTH-1:0] s_axis_data,
    output s_axis_ready,
    
    //AXI4-S master i/f
    output m_axis_valid,
    output [DATAWIDTH-1:0] m_axis_data,
    input m_axis_ready

//    output start_padding
    

    );
    
    
localparam filtersize = filsize + (filsize-1)*(dilation_rate-1);
localparam num_filters_per_group = num_filters/D;
// Line Buffers: [filtersize-2][D][W]
reg [DATAWIDTH-1:0] linebuff [0:filtersize-2][0:D-1][0:W-1];
reg [DATAWIDTH-1:0] linebuff1 [0:filtersize-2][0:D-1][0:W-1];
//(* keep = "true" *)reg [DATAWIDTH-1:0] linebuff2 [0:filtersize-2][0:D-1][0:W-1];
// Window: [D][filtersize][filtersize]
reg [DATAWIDTH-1:0] window [0:D-1][0:filtersize-1][0:filtersize-1];
reg [DATAWIDTH-1:0] window1 [0:D-1][0:filtersize-1][0:filtersize-1];
//(* keep = "true" *)reg [DATAWIDTH-1:0] window2 [0:D-1][0:filtersize-1][0:filtersize-1];
// Kernel: [num_filters][D][filtersize][filtersize]
reg [DATAWIDTH-1:0] kernel [0:num_filters-1][0:filsize-1][0:filsize-1];
reg [DATAWIDTH-1:0] out_feature_all_filters_per_group [0:num_filters_per_group-1];
reg [DATAWIDTH-1:0] out_feature_all_filters_per_group1 [0:num_filters_per_group-1];
//(* keep = "true" *)reg [DATAWIDTH-1:0] out_feature_all_filters_per_group2 [0:num_filters_per_group-1];
reg sending_outputs;
reg [$clog2(num_filters_per_group):0] depth_out_idx;



reg [$clog2(H*W*D):0] pix_cnt;
wire [$clog2(W):0] col;
wire [$clog2(D):0] depth;
wire [$clog2(H):0] row;
integer i, j, k, m, n;

assign depth = pix_cnt%D;
assign row = (pix_cnt/D)/W;
assign col = (pix_cnt/D)%W;
assign s_axis_ready = m_axis_ready;
//assign start_padding = pix_cnt>0;
assign m_axis_data = out_feature_all_filters_per_group[depth_out_idx];
assign m_axis_valid = sending_outputs & (depth_out_idx<num_filters_per_group);

always @(posedge axi_clk)begin
    if(!axi_reset_n)begin
        pix_cnt <= 0;
        for(i=0;i<num_filters;i=i+1)begin
            for(j=0;j<filsize;j=j+1)begin
                for(k=0;k<filsize;k=k+1)begin
                    kernel[i][j][k] <= ((j == filsize / 2) && (k == filsize / 2)) ? 1 : 0;
                end
            end
        end
    end else if ((s_axis_valid && s_axis_ready) ||  pix_cnt==H*D*W)begin
        if(col<W)begin
            for (m = 0; m < filtersize; m = m + 1) begin
                for (n = 0; n < filtersize-1; n = n + 1) begin
                    window[depth][m][n] <= window[depth][m][n+1];
                    window1[depth][m][n] <= window1[depth][m][n+1];
                end
            end

            // Fill last column of window with new data
            if (filtersize > 1) begin
                for (m = 0; m < filtersize-1; m = m + 1) begin
                    window[depth][m][filtersize-1] <= linebuff[m][depth][col];
                    window1[depth][m][filtersize-1] <= linebuff1[m][depth][col];
                end
                window[depth][filtersize-1][filtersize-1] <= s_axis_data;
                window1[depth][filtersize-1][filtersize-1] <= s_axis_data;
            end else begin
                window[depth][0][0] <= s_axis_data;
                window1[depth][0][0] <= s_axis_data;
            end

           // Shift line buffers
            if (filtersize > 1) begin
                for (m = 0; m < filtersize-2; m = m + 1) begin
                    linebuff[m][depth][col] <= linebuff[m+1][depth][col];
                    linebuff1[m][depth][col] <= linebuff1[m+1][depth][col];
                end
                linebuff[filtersize-2][depth][col] <= s_axis_data;
                linebuff1[filtersize-2][depth][col] <= s_axis_data;
            end
        end
        
        if(row>=filtersize-1 && col>=filtersize-1)begin
           if((col + 1 - filtersize)%stride==0 && (row + 1 - filtersize)%stride==0)begin
                for(i=0;i<num_filters_per_group;i=i+1)begin
                    out_feature_all_filters_per_group[i] <= window[depth][0*dilation_rate][0*dilation_rate+1]*kernel[num_filters_per_group*depth+i][0][0] + window[depth][0*dilation_rate][1*dilation_rate+1]*kernel[num_filters_per_group*depth+i][0][1] + window[depth][0*dilation_rate][2*dilation_rate+1]*kernel[num_filters_per_group*depth+i][0][2] + window[depth][0*dilation_rate][3*dilation_rate+1]*kernel[num_filters_per_group*depth+i][0][3] + linebuff[0][depth][4]*kernel[num_filters_per_group*depth+i][0][4] + 
                                    window[depth][1*dilation_rate][0*dilation_rate+1]*kernel[num_filters_per_group*depth+i][1][0] + window[depth][1*dilation_rate][1*dilation_rate+1]*kernel[num_filters_per_group*depth+i][1][1] + window[depth][1*dilation_rate][2*dilation_rate+1]*kernel[num_filters_per_group*depth+i][1][2] + window[depth][1*dilation_rate][3*dilation_rate+1]*kernel[num_filters_per_group*depth+i][1][3] + linebuff[1][depth][4]*kernel[num_filters_per_group*depth+i][1][4] + 
                                    window[depth][2*dilation_rate][0*dilation_rate+1]*kernel[num_filters_per_group*depth+i][2][0] + window[depth][2*dilation_rate][1*dilation_rate+1]*kernel[num_filters_per_group*depth+i][2][1] + window[depth][2*dilation_rate][2*dilation_rate+1]*kernel[num_filters_per_group*depth+i][2][2] + window[depth][2*dilation_rate][3*dilation_rate+1]*kernel[num_filters_per_group*depth+i][2][3] + linebuff[2][depth][4]*kernel[num_filters_per_group*depth+i][2][4] +
                                    window[depth][3*dilation_rate][0*dilation_rate+1]*kernel[num_filters_per_group*depth+i][3][0] + window[depth][3*dilation_rate][1*dilation_rate+1]*kernel[num_filters_per_group*depth+i][3][1] + window[depth][3*dilation_rate][2*dilation_rate+1]*kernel[num_filters_per_group*depth+i][3][2] + window[depth][3*dilation_rate][3*dilation_rate+1]*kernel[num_filters_per_group*depth+i][3][3] + linebuff[3][depth][4]*kernel[num_filters_per_group*depth+i][3][4] + 
                                    window[depth][4*dilation_rate][0*dilation_rate+1]*kernel[num_filters_per_group*depth+i][4][0] + window[depth][4*dilation_rate][1*dilation_rate+1]*kernel[num_filters_per_group*depth+i][4][1] + window[depth][4*dilation_rate][2*dilation_rate+1]*kernel[num_filters_per_group*depth+i][4][2] + window[depth][4*dilation_rate][3*dilation_rate+1]*kernel[num_filters_per_group*depth+i][4][3] + linebuff[4][depth][4]*kernel[num_filters_per_group*depth+i][4][4] ;
                end
           end 
        end 
        pix_cnt <= pix_cnt + 1;
    end    
end


always @(posedge axi_clk)begin
    if(!axi_reset_n)begin
        sending_outputs <= 0;
        depth_out_idx <= 0;
    end else if (sending_outputs && m_axis_ready)begin
        if(depth_out_idx < num_filters_per_group)begin
//            m_axis_data <= out_feature_all_filters_per_group[depth_out_idx];
//            m_axis_valid <= 1;
            depth_out_idx <= depth_out_idx + 1;
        end
        
        if (depth_out_idx == num_filters_per_group-1)begin
            if(row>=filtersize-1 && col>=filtersize-1)begin
               if((col + 1 - filtersize)%stride==0 && (row + 1 - filtersize)%stride==0)begin
                  sending_outputs <= 1;
                  depth_out_idx <= 0;
               end else begin
                  sending_outputs <= 0;
                  depth_out_idx <= 0;
               end 
            end else begin
                sending_outputs <= 0;
                depth_out_idx <= 0;
            end
        end
    end else begin
        if(row>=filtersize-1 && col>=filtersize-1)begin
           if((col + 1 - filtersize)%stride==0 && (row + 1 - filtersize)%stride==0)begin
              sending_outputs <= 1;
              depth_out_idx <= 0;
           end else begin
              sending_outputs <= 0;
              depth_out_idx <= 0;
           end 
        end else begin
            sending_outputs <= 0;
            depth_out_idx <= 0;
        end
    end
end

//always @(posedge axi_clk)begin
//    if(!axi_reset_n)begin
//        m_axis_valid <= 0;
////        m_axis_data <= 0;
//    end else begin
////        m_axis_data <= out_feature_all_filters_per_group[depth_out_idx];
//        m_axis_valid <= sending_outputs & (depth_out_idx<num_filters_per_group);
//    end
//end

endmodule


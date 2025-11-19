`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07/12/2025 08:14:06 PM
// Design Name: 
// Module Name: su_read_write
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


module su_read_write #(parameter DATAWIDTH=8, H=5, W=5, D=120)(
    //Clock and reset signal
    input axi_clk,
    input axi_reset_n,
    
    input [DATAWIDTH-1:0] s_axis_data1,
    input s_axis_valid1, 
    output s_axis_ready1,
    
    input [DATAWIDTH-1:0] s_axis_data2,
    input s_axis_valid2, 
    output s_axis_ready2,
    
    input [DATAWIDTH-1:0] s_axis_data3,
    input s_axis_valid3,
    output s_axis_ready3,
    
    input m_axis_ready,
    output m_axis_valid1,
    output [DATAWIDTH-1:0] m_axis_data1,
    
    output m_axis_valid2,
    output [DATAWIDTH-1:0] m_axis_data2,
    
    output m_axis_valid3,
    output [DATAWIDTH-1:0] m_axis_data3
    );
    

reg [$clog2(H*D*W):0] write_pix_cnt1, read_pix_cnt, write_pix_cnt2;
wire [DATAWIDTH-1:0] doutb1, doutb2;



blk_mem_gen_0 dil_conv1 (
  .clka(axi_clk),    // input wire clka
  .ena(s_axis_valid1),      // input wire ena
  .wea(s_axis_valid1),      // input wire [0 : 0] wea
  .addra(write_pix_cnt1),  // input wire [9 : 0] addra
  .dina(s_axis_data1),    // input wire [31 : 0] dina
  
  .clkb(axi_clk),    // input wire clkb
  .enb(s_axis_valid2),      // input wire enb
  .addrb(read_pix_cnt),  // input wire [9 : 0] addrb
  .doutb(doutb1)  // output wire [31 : 0] doutb
);


blk_mem_gen_1 dil_conv3 (
  .clka(axi_clk),    // input wire clka
  .ena(s_axis_valid3),      // input wire ena
  .wea(s_axis_valid3),      // input wire [0 : 0] wea
  .addra(write_pix_cnt2),  // input wire [9 : 0] addra
  .dina(s_axis_data3),    // input wire [31 : 0] dina
  
  .clkb(axi_clk),    // input wire clkb
  .enb(s_axis_valid2),      // input wire enb
  .addrb(read_pix_cnt),  // input wire [9 : 0] addrb
  .doutb(doutb2)  // output wire [31 : 0] doutb
);

reg [DATAWIDTH-1:0] bram_pipeline_data1, bram_pipeline_data2, bram_pipeline_data3, bram_pipeline_data4;
reg bram_pipeline_valid1, bram_pipeline_valid2, bram_pipeline_valid3, bram_pipeline_valid4; 

assign s_axis_ready1 = m_axis_ready;
assign s_axis_ready2 = m_axis_ready;
assign s_axis_ready3 = m_axis_ready;

assign m_axis_data1 = doutb1;
assign m_axis_valid1 = m_axis_valid2;

assign m_axis_data2 = bram_pipeline_data2;
assign m_axis_valid2 = bram_pipeline_valid2;

assign m_axis_data3 = doutb2;
assign m_axis_valid3 = m_axis_valid2;



always @(posedge axi_clk)begin
    if(!axi_reset_n)begin
        read_pix_cnt <= 0;
    end else begin
        bram_pipeline_data1 <= s_axis_data2;
        bram_pipeline_valid1 <= s_axis_valid2;
        
        bram_pipeline_data2 <= bram_pipeline_data1;
        bram_pipeline_valid2 <= bram_pipeline_valid1;
        
        
        if(s_axis_valid2)begin
            read_pix_cnt <= read_pix_cnt + 1;
        end
    end
end


always @(posedge axi_clk)begin
    if(!axi_reset_n)begin
       write_pix_cnt1 <= 0;
    end else if (s_axis_valid1)begin
       write_pix_cnt1 <= write_pix_cnt1 + 1;
    end   
end

always @(posedge axi_clk)begin
    if(!axi_reset_n)begin
       write_pix_cnt2 <= 0;
    end else if (s_axis_valid3)begin
       write_pix_cnt2 <= write_pix_cnt2 + 1;
    end   
end

endmodule

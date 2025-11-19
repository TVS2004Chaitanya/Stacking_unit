`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07/12/2025 08:23:58 PM
// Design Name: 
// Module Name: su_adder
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


module su_adder #(parameter DATAWIDTH=8)(
    input axi_clk,
    input axi_reset_n,
    
    //AXI4-Stream slave i/f
    input s_axis_valid1, 
    input [DATAWIDTH-1:0] s_axis_data1,
    output s_axis_ready,
    
    input s_axis_valid2, 
    input [DATAWIDTH-1:0] s_axis_data2,
    
    input s_axis_valid3, 
    input [DATAWIDTH-1:0] s_axis_data3,
    
    //AXI4-Stream master i/f
    output reg m_axis_valid,
    output reg [DATAWIDTH-1:0] m_axis_data,
    input m_axis_ready
    );
    
assign s_axis_ready = m_axis_ready;


always @(posedge axi_clk)begin
    if(!axi_reset_n)begin
        m_axis_valid <= 0;
        m_axis_data <= 0;
    end else if (s_axis_valid1 && s_axis_valid2 && s_axis_valid3 && s_axis_ready)begin
        m_axis_valid <= 1;
        m_axis_data <= s_axis_data1 + s_axis_data2 + s_axis_data3; 
    end else begin
        m_axis_valid <= 0;
    end
end   
 

endmodule

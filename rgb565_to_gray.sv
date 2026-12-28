`timescale 1ns/1ps
// Three registers: sample at n, output after n+2. One pixel per clock.
module rgb565_to_gray(input logic clk,rst,valid_in,
 input logic [15:0] rgb565_in, output logic [7:0] gray_out,
 output logic valid_out);
 logic [7:0] r8,g8,b8;
 logic [15:0] pr,pg,pb;
 logic v1,v2;
 wire [15:0] sum=pr+pg+pb+16'd128;
 always_ff @(posedge clk) begin
  if(rst) begin
   r8<=0;g8<=0;b8<=0;pr<=0;pg<=0;pb<=0;
   v1<=0;v2<=0;valid_out<=0;gray_out<=0;
  end else begin
   r8<={rgb565_in[15:11],rgb565_in[15:13]};
   g8<={rgb565_in[10:5],rgb565_in[10:9]};
   b8<={rgb565_in[4:0],rgb565_in[4:2]};
   pr<={8'd0,r8}*16'd77;pg<={8'd0,g8}*16'd150;pb<={8'd0,b8}*16'd29;
   gray_out<=sum[15:8];v1<=valid_in;v2<=v1;valid_out<=v2;
  end
 end
endmodule

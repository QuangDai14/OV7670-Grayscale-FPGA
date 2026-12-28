`timescale 1ns/1ps
module gray_video(input logic clk,rst_n,active,hs,vs,
 input logic [15:0] pixel,input logic [1:0] x,y,
 input logic gray_en,dither_en,
 output logic [3:0] r,g,b,output logic h_out,v_out);
 logic vs_d,gray_frame,dither_frame;
 logic [2:0] hp,vp,mp,dp;
 logic [11:0] cp[0:2];
 logic [3:0] pos[0:2];
 wire [7:0] gray;
 wire gray_valid;
 wire [3:0] cr,cg,cb;
 rgb565_to_gray convert(.clk(clk),.rst(!rst_n),.valid_in(active),
  .rgb565_in(pixel),.gray_out(gray),.valid_out(gray_valid));
 rgb565_dither color(.pixel(pixel),.x(x),.y(y),.enable(dither_frame),
  .active(active),.r(cr),.g(cg),.b(cb));
 always_ff @(posedge clk) begin
  if(!rst_n) begin
   vs_d<=1;gray_frame<=0;dither_frame<=0;
   hp<=7;vp<=7;mp<=0;dp<=0;
   for(int i=0;i<3;i++) begin cp[i]<=0;pos[i]<=0;end
  end else begin
   vs_d<=vs;
   if(vs_d && !vs) begin gray_frame<=gray_en;dither_frame<=dither_en;end
   hp<={hp[1:0],hs};vp<={vp[1:0],vs};
   mp<={mp[1:0],gray_frame};dp<={dp[1:0],dither_frame};
   cp[0]<={cr,cg,cb};pos[0]<={y,x};
   for(int i=1;i<3;i++) begin cp[i]<=cp[i-1];pos[i]<=pos[i-1];end
  end
 end
 logic [3:0] threshold,level;
 logic [4:0] count;
 always_comb begin
  case(pos[2])
   0:threshold=0;1:threshold=8;2:threshold=2;3:threshold=10;
   4:threshold=12;5:threshold=4;6:threshold=14;7:threshold=6;
   8:threshold=3;9:threshold=11;10:threshold=1;11:threshold=9;
   12:threshold=15;13:threshold=7;14:threshold=13;15:threshold=5;
  endcase
  // Equal channels, including identical dither decisions: never colored gray.
  count=5'(((int'(gray)%17)*16+8)/17);
  level=dp[2] ? (4'(gray/17)+4'(count>threshold)) : gray[7:4];
  if(!gray_valid) begin r=0;g=0;b=0;end
  else if(mp[2]) begin r=level;g=level;b=level;end
  else begin r=cp[2][11:8];g=cp[2][7:4];b=cp[2][3:0];end
 end
 assign h_out=hp[2];assign v_out=vp[2];
endmodule

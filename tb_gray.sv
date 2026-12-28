`timescale 1ns/1ps
module tb_gray;
 logic clk=0,rst_n=0,active=0,hs=1,vs=1,gray_en=0,dither_en=0;
 logic [15:0] pixel=0;
 logic [1:0] x=0,y=0;
 wire [3:0] r,g,b;
 wire h_out,v_out;
 wire [7:0] gray;
 wire valid;
 gray_video dut(.*);
 rgb565_to_gray core(.clk(clk),.rst(!rst_n),.valid_in(active),
  .rgb565_in(pixel),.gray_out(gray),.valid_out(valid));
 always #5 clk=~clk;
 int checks=0,max_error=0,error_sum=0;
 int hist[0:2]='{0,0,0};
 int matrix[0:15]='{0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5};
 function automatic int refgray(input logic [15:0] p);
  int rr,gg,bb;
  rr=(p>>11)*8+(p>>13);gg=((p>>5)&63)*4+((p>>9)&3);bb=(p&31)*8+((p>>2)&7);
  return (77*rr+150*gg+29*bb+128)/256;
 endfunction
 function automatic int quant(input int c,m,th,input bit en);
  int base,frac;
  if(!en) return c>>(m==63?2:1);
  base=c*15/m;frac=((c*15%m)*16+m/2)/m;
  return base+(th<frac);
 endfunction
 logic [11:0] eq[0:2];
 int yq[0:2];
 logic [2:0] aq=0,hq=7,vq=7;
 bit gm=0,dm=0,last_vs=1;
 int yy,rr,gg,bb,th,level,reference,err;
 always @(posedge clk) begin
  if(!rst_n) begin
   aq=0;hq=7;vq=7;gm=0;dm=0;last_vs=1;
   for(int j=0;j<3;j++) begin eq[j]=0;yq[j]=0;end
  end else begin
   for(int j=2;j>0;j--) begin eq[j]=eq[j-1];yq[j]=yq[j-1];end
   aq={aq[1:0],active};hq={hq[1:0],hs};vq={vq[1:0],vs};
   yy=refgray(pixel);yq[0]=yy;th=matrix[{y,x}];
   rr=pixel[15:11];gg=pixel[10:5];bb=pixel[4:0];
   if(!active) eq[0]=0;
   else if(gm) begin
    level=dm?(yy/17+(th<((yy%17)*16+8)/17)):(yy/16);
    eq[0]={4'(level),4'(level),4'(level)};
   end else eq[0]={4'(quant(rr,31,th,dm)),4'(quant(gg,63,th,dm)),4'(quant(bb,31,th,dm))};
   if(last_vs && !vs) begin gm=gray_en;dm=dither_en;end
   last_vs=vs;
  end
  #1;
  if(valid!==aq[2] || h_out!==hq[2] || v_out!==vq[2]) $fatal(1,"latency/valid/sync mismatch");
  if({r,g,b}!==eq[2]) $fatal(1,"output mismatch at %d got %h expected %h",checks,{r,g,b},eq[2]);
  if(valid && gray!==yq[2]) $fatal(1,"gray arithmetic mismatch");
  checks++;
 end
 initial begin
  repeat(4) @(negedge clk);rst_n=1;
  // All RGB565 words, all dither positions, both modes, both quantizers.
  for(int mode=0;mode<4;mode++) begin
   @(negedge clk);gray_en=mode[1];dither_en=mode[0];vs=0;
   repeat(4) @(negedge clk);vs=1;
   for(int p=0;p<65536;p++) begin
    for(int pos=0;pos<16;pos++) begin
     @(negedge clk);pixel=16'(p);x=2'(pos);y=2'(pos>>2);active=1;hs=1;
    end
    if(mode==0) begin
     rr=(p>>11)*8+(p>>13);gg=((p>>5)&63)*4+((p>>9)&3);bb=(p&31)*8+((p>>2)&7);
     reference=(299*rr+587*gg+114*bb+500)/1000;
     err=refgray(16'(p))-reference;
     if(err>1 || err< -1) $fatal(1,"BT.601 error exceeds one");
     hist[err+1]++;error_sum+=err;if((err<0?-err:err)>max_error) max_error=(err<0?-err:err);
    end
   end
  end
  // Switches change mid-frame, gaps, blanking, synchronous resets in flight.
  for(int i=0;i<10000;i++) begin
   @(negedge clk);pixel=16'($urandom);active=($urandom_range(0,3)!=0);
   hs=(i%100>5);vs=(i%1000>5);gray_en=$urandom_range(0,1);dither_en=$urandom_range(0,1);
   rst_n=(i%997!=0);x=2'(i);y=2'(i>>2);
  end
  @(negedge clk);rst_n=1;active=0;
  repeat(6) @(negedge clk);
  $display("PASS GRAY: %d pipeline checks; exhaustive RGB565 x16 positions x4 modes; gaps, reset, frame-latched switches, RGB/sync alignment",checks);
  $display("ERROR vs rounded 0.299/0.587/0.114: max_abs=%d; counts(-1,0,+1)=%d,%d,%d; signed_sum=%d",max_error,hist[0],hist[1],hist[2],error_sum);
  $finish;
 end
 initial begin #100000000;$fatal(1,"timeout");end
endmodule

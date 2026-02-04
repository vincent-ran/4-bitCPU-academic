/**
 * Author: vincent-ran
 * Project: 4-bitCPU
 * Date Last Modified: 05/04/25
 */

module cpu (Instruction, WriteData, CLK);
   input [8:0] Instruction;
   input CLK;
   output [3:0] WriteData;
   wire [8:0] IR;
   wire [3:0] A,B,Result;
   wire [2:0] ALUctl;
   instr_reg instr(Instruction,IR,CLK);
   control ctl (IR[8:6],Sel,ALUctl);
   quad2x1mux mux(IR[5:2],Result,Sel,WriteData);
   regfile regs(IR[5:4],IR[3:2],IR[1:0],WriteData,A,B,CLK);
   ALU alu (A,B,ALUctl,Result,Zero,Overflow);
endmodule

module instr_reg (Instruction,IR,CLK);
   input [8:0] Instruction;
   input CLK;
   output [8:0] IR;
   D_flip_flop DFF0 (Instruction[0], CLK, IR[0]); // r3
   D_flip_flop DFF1 (Instruction[1], CLK, IR[1]); // r3
   D_flip_flop DFF2 (Instruction[2], CLK, IR[2]); // r2
   D_flip_flop DFF3 (Instruction[3], CLK, IR[3]); // r2
   D_flip_flop DFF4 (Instruction[4], CLK, IR[4]); // r1
   D_flip_flop DFF5 (Instruction[5], CLK, IR[5]); // r1
   D_flip_flop DFF6 (Instruction[6], CLK, IR[6]); // Op
   D_flip_flop DFF7 (Instruction[7], CLK, IR[7]); // Op
   D_flip_flop DFF8 (Instruction[8], CLK, IR[8]); // Op
endmodule

module D_flip_flop(D,CLK,Q);
   input D,CLK; 
   output Q; 
   wire CLK1, Y;
   not  not1 (CLK1,CLK);
   D_latch D1(D,CLK, Y),
           D2(Y,CLK1,Q);
endmodule 

module D_latch(D,C,Q);
   input D,C; 
   output Q;
   wire x,y,D1,Q1; 
   nand nand1 (x,D, C), 
        nand2 (y,D1,C), 
        nand3 (Q,x,Q1),
        nand4 (Q1,y,Q); 
   not  not1  (D1,D);
endmodule

module control (Op, Sel, ALUctl);
  input [2:0] Op;
  output Sel;
  output [2:0] ALUctl;

  // NOT gates for decoder
  not not1(n0, Op[0]);
  not not2(n1, Op[1]);
  not not3(n2, Op[2]);

  // AND gates for decoder
  and ADD(D0, n2, n1, n0);       // 000
  and SUB(D1, n2, n1, Op[0]);    // 001
  and AND1(D2, n2, Op[1], n0);   // 010
  and OR1(D3, n2, Op[1], Op[0]); // 011
  and SLT(D4, Op[2], n1, n0);    // 100
  and LI(D5, Op[2], n1, Op[0]);  // 101

  // OR gates for Sel
  or or1(Sel, D0, D1, D2, D3, D4);

  // OR gates for ALUctl
  or or2(ALUctl[2], D1, D4);        // SUB and SLT
  or or3(ALUctl[1], D0, D1, D4);    // ADD, SUB, and SLT
  or or4(ALUctl[0], D3, D4);        // OR and SLT

endmodule

module quad2x1mux (I0,I1,Sel,Out);
    input [3:0] I0,I1;
    input Sel;
    output [3:0] Out;
    
    // NOT gate for selection
    not not1(notSel,Sel);

    // AND gates for selection
    and and1(i00,notSel,I0[0]),
        and2(i01,notSel,I0[1]),
        and3(i02,notSel,I0[2]),
        and4(i03,notSel,I0[3]), 
        and5(i10,Sel,I1[0]),
        and6(i11,Sel,I1[1]),
        and7(i12,Sel,I1[2]),
        and8(i13,Sel,I1[3]);

    // OR gates to combine
    or or1(Out[0],i00,i10),
       or2(Out[1],i01,i11),
       or3(Out[2],i02,i12),
       or4(Out[3],i03,i13);
       
endmodule

module regfile (ReadReg1,ReadReg2,WriteReg,WriteData,ReadData1,ReadData2,CLK);
  input [1:0] ReadReg1,ReadReg2,WriteReg;
  input [3:0] WriteData;
  input CLK;
  output [3:0] ReadData1,ReadData2;
  reg [3:0] Regs[0:3]; 
  assign ReadData1 = Regs[ReadReg1];
  assign ReadData2 = Regs[ReadReg2];
  initial Regs[0] = 0;
  always @(negedge CLK)
     Regs[WriteReg] = WriteData;
endmodule

module ALU(A,B,Op,Result,Zero,Overflow);
    input [3:0] A,B;
    input [2:0] Op;
    output [3:0] Result;
    output Zero,Overflow;
    
    nor nor1(Zero,Result[0],Result[1],Result[2],Result[3]);
                     
    ALU1    A0(A[0],B[0],Op[2],Op[1:0],Op[2],C1,Result[0],Set),
            A1(A[1],B[1],Op[2],Op[1:0],C1,C2,Result[1],1'b0),
            A2(A[2],B[2],Op[2],Op[1:0],C2,C3,Result[2],1'b0);
    ALU2    A3(A[3],B[3],Op[2],Op[1:0],C3,C4,Result[3],1'b0,Set,Overflow);
            
endmodule

module ALU1(a,b,Binv,Op,Cin,Cout,Result,Less);
    input a,b,Binv,Cin,Less;
    input [1:0] Op;
    output Cout,Result;
    
    not notB(nb,b);
    mux2x1 m2(b,nb,Binv,b1);
    
    and g1(x,a,b1);
    or g2(y,a,b1);
    fulladder fa(a,b1,Cin,Cout,z);
    mux4x1 m4(x,y,z,Less,Op,Result);
    
endmodule

module ALU2(a,b,Binv,Op,Cin,Cout,Result,Less,Set,Overflow);
    input a,b,Binv,Cin,Less;
    input [1:0] Op;
    output Cout,Result,Set,Overflow;
    
    not notB(nb,b);
    mux2x1 m2(b,nb,Binv,b1);
    
    and g1(x,a,b1);
    or g2(y,a,b1);
    fulladder fa(a,b1,Cin,Cout,Set);
    mux4x1 m4(x,y,Set,Less,Op,Result);
    
    // Overflow detection
    xor g3(w,Cin,Cout);
    and g4(Overflow,w,Op[1]);
    
endmodule

module fulladder(A,B,Cin,Cout,Result);
    input A,B,Cin;
    output Cout,Result;
    
    halfadder ha1(A,B,s1,c1);
    halfadder ha2(s1,Cin,Result,c2);
    
    or or1 (Cout,c1,c2);
    
endmodule

module halfadder(x,y,S,C);
    input x,y;
    output S,C;
    
    xor xor1(S,x,y);
    and and1(C,x,y);
    
endmodule

module mux2x1(x,y,z,OUT);
    input x,y,z;
    output OUT;
    
    not z1(notZ,z);
    and and1(A,x,notZ),
        and2(B,y,z);
    or or1(OUT,A,B);
    
endmodule

module mux4x1 (i0,i1,i2,i3,select,OUT);
   input i0,i1,i2,i3;
   input [1:0] select;
   output OUT;

   not n0(not0,select[0]);
   not n1(not1,select[1]);

   and and1(w,i0,not0,not1);  // select = 00
   and and2(x,i1,select[0], not1); // select = 01
   and and3(y,i2,not0,select[1]); // select = 10
   and and4(z,i3,select[0],select[1]); // select = 11

   or or1(OUT,w,x,y,z);  // Combine the outputs
   
endmodule

module test_cpu;
   reg [8:0] Instruction;
   reg CLK;
   wire [3:0] WriteData;
   cpu cpu1 (Instruction, WriteData, CLK);
   initial
   begin
     $display("\nCLK Instruction WriteData\n-------------------------"); 
     $monitor("%b   %b   %d (%b)", CLK,Instruction,WriteData,WriteData);
     #1 Instruction = 9'b101_0111_01; // li $1, 7 # $1 = 7
        CLK=1;
     #1 CLK=0; // Negative edge - execute instruction
     #1 Instruction = 9'b101_0101_10; // li $2, 5 # $2 = 5 
        CLK=1;
     #1 CLK=0;
     #1 Instruction = 9'b001_01_10_11; // sub $3, $1, $2 # $3 = 2
        CLK=1;
     #1 CLK=0;
     #1 Instruction = 9'b101_10_10_11; // li $3, 10 # $3 = 10
        CLK=1;
     #1 CLK=0;
     #1 Instruction = 9'b011_10_11_10; // or $2, $2, $3 # $2 = 15
        CLK=1;
     #1 CLK=0;
     #1 Instruction = 9'b010_10_11_11; // and $3, $2, $3 # $3 = 10
        CLK=1;
     #1 CLK=0;
     #1 Instruction = 9'b100_11_10_10; // slt $2, $3, $2 # $2 = 1
        CLK=1;
     #1 CLK=0;
     #1 Instruction = 9'b000_11_10_10; // add $2, $3, $2 # $2 = 11
        CLK=1;
     #1 CLK=0;
     #1 Instruction = 9'b000_01_10_11; // add $3, $1, $2 # $3 = 2
        CLK=1;
     #1 CLK=0;
     #1 Instruction = 9'b100_10_11_01; // slt $1, $2, $3 # $1 = 0 
        CLK=1; 
     #1 CLK=0;
   end
endmodule
// Convert the register to a string, or empty string if unknown
export fn strreg(reg: u8) str = switch(reg){
case 0 =>
	yield "zero";
case 1 =>
	yield "at";
case 2 =>
	yield "v0";
case 3 =>
	yield "v1";
case 4 =>
	yield "a0";
case 5 =>
	yield "a1";
case 6 =>
	yield "a2";
case 7 =>
	yield "a3";
case 8 =>
	yield "t0";
case 9 =>
	yield "t1";
case 10 =>
	yield "t2";
case 11 =>
	yield "t3";
case 12 =>
	yield "t4";
case 13 =>
	yield "t5";
case 14 =>
	yield "t6";
case 15 =>
	yield "t7";
case 16 =>
	yield "s0";
case 17 =>
	yield "s1";
case 18 =>
	yield "s2";
case 19 =>
	yield "s3";
case 20 =>
	yield "s4";
case 21 =>
	yield "s5";
case 22 =>
	yield "s6";
case 23 =>
	yield "s7";
case 24 =>
	yield "t8";
case 25 =>
	yield "t9";
case 26 =>
	yield "k0";
case 27 =>
	yield "k1";
case 28 =>
	yield "gp";
case 29 =>
	yield "sp";
case 30 =>
	yield "fp";
case 31 =>
	yield "ra";
case =>
	yield "";
};

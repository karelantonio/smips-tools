

def ADDI: u8 = 0x08;
def SLL: u8 = 0x00;
def ORI: u8 = 0x0D;
def LUI: u8 = 0x0F;
def ADD: u8 = 0x20;
def SLT: u8 = 0x2A;
def BEQ: u8 = 0x04;
def BNE: u8 = 0x05;

// Some registers

def R_AT = 1;
def R_ZERO = 0;

fn make_imm(opc: u8, rt: u8, rs: u8, imm: u16) [4]u8 =
	word_to_bytes(
		  ((opc:u32&0x3f)<<26)
		| ((rs:u32&0x1f)<<11)
		| ((rt:u32&0x1f)<<16)
		| ((imm:u32)&0xffff)
	);


fn make_rinstr(funct: u8, rd: u8, rs: u8, rt: u8, shamt: u8) [4]u8 =
	word_to_bytes(
		  ((rs:u32&0x1f)<<21)
		| ((rt:u32&0x1f)<<16)
		| ((rd:u32&0x1f)<<11)
		| ((shamt:u32&0x1f)<<6)
		| (funct:u32&0x3f)
	);


fn word_to_bytes(w: u32) [4]u8 =
	[((w>>0)&0xff):u8,
	 ((w>>8)&0xff):u8,
	 ((w>>16)&0xff):u8,
	 ((w>>24)&0xff):u8];


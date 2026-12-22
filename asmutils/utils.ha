

def ADDI: u8 = 0x08;
def ORI: u8 = 0x0D;
def LUI: u8 = 0x0F;

// Some registers

def R_AT = 1;
def R_ZERO = 0;

fn make_imm(opc: u8, rt: u8, rs: u8, imm: u16) [4]u8 =
	word_to_bytes(
		  (opc:u32<<26)
		| (rs:u32<<11)
		| (rt:u32<<16)
		| (imm:u32)
	);


fn word_to_bytes(w: u32) [4]u8 =
	[((w>>0)&0xff):u8,
	 ((w>>8)&0xff):u8,
	 ((w>>16)&0xff):u8,
	 ((w>>24)&0xff):u8];


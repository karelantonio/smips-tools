use fmt;

export type instruction = struct {
	addr: u32,
	imm: u16,
	op: u8,
	rs: u8,
	rt: u8,
	rd: u8,
	shamt: u8,
	funct: u8,
};

export fn decode(wd: u32) instruction =
	instruction {
		op = ((wd >> 26u32) & 0b111111): u8,
		rs = ((wd >> 21) & 0b11111): u8,
		rt = ((wd >> 16) & 0b11111): u8,
		rd = ((wd >> 11) & 0b11111): u8,
		shamt = ((wd >> 6) & 0b11111): u8,
		funct = (wd & 0b111111): u8,

		imm = (wd & 0xffff): u16,
		addr = (wd & 0x3ffffff): u32,
	};

// Represent this instruction as a disassembled version
// e.g:
// sll $a0, $t5, 8
export fn strinstr(instr: *instruction) str = {
	static let buf: [1024]u8 = @undefined;

	let o = instr.op;
	let f = instr.funct;

	let s = if(o==0x00 && f==0x20) {
		yield fmt::bsprintf(buf, "and ${}, ${}, ${}", strreg(instr.rd), strreg(instr.rs), strreg(instr.rt));
	}else if(o==0x00 && f==0x22) {
		yield fmt::bsprintf(buf, "sub ${}, ${}, ${}", strreg(instr.rd), strreg(instr.rs), strreg(instr.rt));
	}else if(o==0x00 && f==0x24) {
		yield fmt::bsprintf(buf, "and ${}, ${}, ${}", strreg(instr.rd), strreg(instr.rs), strreg(instr.rt));
	}else if(o==0x00 && f==0x25) {
		yield fmt::bsprintf(buf, "or ${}, ${}, ${}", strreg(instr.rd), strreg(instr.rs), strreg(instr.rt));
	}else if(o==0x00 && f==0x2a) {
		yield fmt::bsprintf(buf, "slt ${}, ${}, ${}", strreg(instr.rd), strreg(instr.rs), strreg(instr.rt));
	}else if(o==0x00 && f==0x00) {
		yield fmt::bsprintf(buf, "sll ${}, ${}, {}", strreg(instr.rd), strreg(instr.rs), instr.shamt);
	}else if(o==0x00 && f==0x02) {
		yield fmt::bsprintf(buf, "srl ${}, ${}, {}", strreg(instr.rd), strreg(instr.rs), instr.shamt);
	}else if(o==0x00 && f==0x22) {
		yield fmt::bsprintf(buf, "sub ${}, ${}, ${}", strreg(instr.rd), strreg(instr.rs), strreg(instr.rt));
	}else if(o==0x08) {
		yield fmt::bsprintf(buf, "addi ${}, ${}, {}", strreg(instr.rt), strreg(instr.rs), instr.imm);
	}else if(o==0x0A) {
		yield fmt::bsprintf(buf, "slti ${}, ${}, {}", strreg(instr.rt), strreg(instr.rs), instr.imm);
	}else if(o==0x0C) {
		yield fmt::bsprintf(buf, "andi ${}, ${}, {}", strreg(instr.rt), strreg(instr.rs), instr.imm);
	}else if(o==0x0D) {
		yield fmt::bsprintf(buf, "ori ${}, ${}, {}", strreg(instr.rt), strreg(instr.rs), instr.imm);
	}else if(o==0x0F) {
		yield fmt::bsprintf(buf, "lui ${}, {}", strreg(instr.rt), instr.imm);
	}else if(o==0x23) {
		yield fmt::bsprintf(buf, "lw ${}, {}(${})", strreg(instr.rt), instr.imm, strreg(instr.rs));
	}else if(o==0x2B) {
		yield fmt::bsprintf(buf, "sw ${}, {}(${})", strreg(instr.rt), instr.imm, strreg(instr.rs));
	}else if(o==0x20) {
		yield fmt::bsprintf(buf, "lb ${}, {}(${})", strreg(instr.rt), instr.imm, strreg(instr.rs));
	}else if(o==0x24) {
		yield fmt::bsprintf(buf, "lbu ${}, {}(${})", strreg(instr.rt), instr.imm, strreg(instr.rs));
	}else if(o==0x28) {
		yield fmt::bsprintf(buf, "sb ${}, {}(${})", strreg(instr.rt), instr.imm, strreg(instr.rs));
	}else if(o==0x04) {
		yield fmt::bsprintf(buf, "beq ${}, ${}, {}", strreg(instr.rs), strreg(instr.rt), instr.imm);
	}else if(o==0x05) {
		yield fmt::bsprintf(buf, "bne ${}, ${}, {}", strreg(instr.rs), strreg(instr.rt), instr.imm);
	}else if(o==0x02) {
		yield fmt::bsprintf(buf, "j {}", instr.addr);
	}else if(o==0x03) {
		yield fmt::bsprintf(buf, "jal {}", instr.addr);
	}else if(o==0x00 && f==0x08) {
		yield fmt::bsprintf(buf, "jr ${}", strreg(instr.rs));
	}else if(o==0x00 && f==0x0C) {
		yield fmt::bsprintf(buf, "syscall");
	}else if(o==0x00 && f==0x21) {
		yield fmt::bsprintf(buf, "addu ${}, ${}, ${}", strreg(instr.rd), strreg(instr.rs), strreg(instr.rt));
	}else if(o==0x09) {
		yield fmt::bsprintf(buf, "addiu ${}, ${}, {}", strreg(instr.rt), strreg(instr.rs), instr.imm);
	}else{
		yield fmt::bsprintf(buf, "");
	};

	return s!;
};

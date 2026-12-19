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
		yield fmt::bsprintf(buf, "and $%s, $%s, $%s", strreg(instr.rd), strreg(instr.rs), strreg(instr.rt));
	}else if(o==0x00 && f==0x22) {
		yield fmt::bsprintf(buf, "sub $%s, $%s, $%s", strreg(instr.rd), strreg(instr.rs), strreg(instr.rt));
	}else if(o==0x00 && f==0x24) {
		yield fmt::bsprintf(buf, "and $%s, $%s, $%s", strreg(instr.rd), strreg(instr.rs), strreg(instr.rt));
	}else if(o==0x00 && f==0x25) {
		yield fmt::bsprintf(buf, "or $%s, $%s, $%s", strreg(instr.rd), strreg(instr.rs), strreg(instr.rt));
	}else if(o==0x00 && f==0x2a) {
		yield fmt::bsprintf(buf, "slt $%s, $%s, $%s", strreg(instr.rd), strreg(instr.rs), strreg(instr.rt));
	}else if(o==0x00 && f==0x00) {
		yield fmt::bsprintf(buf, "sll $%s, $%s, %d", strreg(instr.rd), strreg(instr.rs), instr.shamt);
	}else if(o==0x00 && f==0x02) {
		yield fmt::bsprintf(buf, "srl $%s, $%s, %d", strreg(instr.rd), strreg(instr.rs), instr.shamt);
	}else if(o==0x00 && f==0x22) {
		yield fmt::bsprintf(buf, "sub $%s, $%s, $%s", strreg(instr.rd), strreg(instr.rs), strreg(instr.rt));
	}else if(o==0x08) {
		yield fmt::bsprintf(buf, "addi $%s, $%s, %d", strreg(instr.rt), strreg(instr.rs), instr.imm);
	}else if(o==0x0A) {
		yield fmt::bsprintf(buf, "slti $%s, $%s, %d", strreg(instr.rt), strreg(instr.rs), instr.imm);
	}else if(o==0x0C) {
		yield fmt::bsprintf(buf, "andi $%s, $%s, %d", strreg(instr.rt), strreg(instr.rs), instr.imm);
	}else if(o==0x0D) {
		yield fmt::bsprintf(buf, "ori $%s, $%s, %d", strreg(instr.rt), strreg(instr.rs), instr.imm);
	}else if(o==0x0F) {
		yield fmt::bsprintf(buf, "lui $%s, %d", strreg(instr.rt), instr.imm);
	}else if(o==0x23) {
		yield fmt::bsprintf(buf, "lw $%s, %d($%s)", strreg(instr.rt), instr.imm, strreg(instr.rs));
	}else if(o==0x2B) {
		yield fmt::bsprintf(buf, "sw $%s, %d($%s)", strreg(instr.rt), instr.imm, strreg(instr.rs));
	}else if(o==0x20) {
		yield fmt::bsprintf(buf, "lb $%s, %d($%s)", strreg(instr.rt), instr.imm, strreg(instr.rs));
	}else if(o==0x24) {
		yield fmt::bsprintf(buf, "lbu $%s, %d($%s)", strreg(instr.rt), instr.imm, strreg(instr.rs));
	}else if(o==0x28) {
		yield fmt::bsprintf(buf, "sb $%s, %d($%s)", strreg(instr.rt), instr.imm, strreg(instr.rs));
	}else if(o==0x04) {
		yield fmt::bsprintf(buf, "beq $%s, $%s, %d", strreg(instr.rs), strreg(instr.rt), instr.imm);
	}else if(o==0x05) {
		yield fmt::bsprintf(buf, "bne $%s, $%s, %d", strreg(instr.rs), strreg(instr.rt), instr.imm);
	}else if(o==0x02) {
		yield fmt::bsprintf(buf, "j %d", instr.addr);
	}else if(o==0x03) {
		yield fmt::bsprintf(buf, "jal %d", instr.addr);
	}else if(o==0x00 && f==0x08) {
		yield fmt::bsprintf(buf, "jr $%s", strreg(instr.rs));
	}else if(o==0x00 && f==0x0C) {
		yield fmt::bsprintf(buf, "syscall");
	}else if(o==0x00 && f==0x21) {
		yield fmt::bsprintf(buf, "addu $%s, $%s, $%s", strreg(instr.rd), strreg(instr.rs), strreg(instr.rt));
	}else if(o==0x09) {
		yield fmt::bsprintf(buf, "addiu $%s, $%s, %d", strreg(instr.rt), strreg(instr.rs), instr.imm);
	}else{
		yield fmt::bsprintf(buf, "");
	};

	return s!;
};

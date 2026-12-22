use image;
use io;

export type machine = struct {
	mem: []u8,
	pc: u32,
	regs: [32]u32,
	def_pc: u32,
	def_sp: u32,
	def_gp: u32,
	outp: (io::handle | void),
	flush: bool,
	halted: bool,
};


// create a new instance of a machine
export fn new(memsz: u32 = 1<<14, img: ([]u8 | void) = void) machine = machine {
	mem = init_memory(alloc([0...], memsz)!, img),
	pc = 0,
	regs = [0...],
	def_pc = 0,
	def_sp = 0x3ffc,
	def_gp = 0x1800,
	outp = void,
	halted = false,
	flush = false,
};

fn init_memory(mem: []u8, img: ([]u8 | void)) []u8 = {
	match(img){
	case let b: []u8 =>
		let min = if(len(mem)<len(b)) len(mem) else len(b);
		mem[..min] = b[..min];
	case => void;
	};
	return mem;
};

// resets the state of the machine, i.e: set all registers to zero
// except the stack and global pointers (which are set to their default values)
// and the pc is set to its default value
// also sets the halted state to false
export fn reset(m: *machine) void = {
	m.pc = m.def_pc;
	m.regs[..] = [0...];
	m.regs[28] = m.def_gp;
	m.regs[29] = m.def_sp;
	m.halted = false;
};

// peek a word from memory, if the address is not 4-aligned then the
// returned word is the one containing that address. if the address
// if bigger than the memory size then it is MOD-ed first.
export fn peekw(m: *machine, addr: u32) u32 = {
	let base = (addr%len(m.mem))&~0b11;
	let base = m.mem[base..];

	let bld = 0u32;
	for(let i = 0u32; i<4; i+=1)
		bld |= base[i]:u32<<(8u32*i);

	return bld;
};

// peek a byte from memory. it is NOT sign-extended
export fn peekb(m: *machine, addr: u32) u32 =
	m.mem[addr%len(m.mem)];

// poke a byte into the memory, the actual written data is the
// least significative 8 bits
export fn pokeb(m: *machine, addr: u32, data: u32) void = {
	m.mem[addr%len(m.mem)] = data: u8;
};

// poke a word into the memory, if the address is not 4-aligned, then the
// modified word is the one containing that address, not the trivial one
export fn pokew(m: *machine, addr: u32, data: u32) void = {
	let base = m.mem[(addr%len(m.mem))&~0b11..];
	for(let i = 0u32; i<4; i+=1){
		base[i] = ((data>>(8*i))&0xffu32):u8;
	};
};

// peek the currenlty pointed instruction
export fn peeki(m: *machine) instruction =
	decode(peekw(m, m.pc));


fn handle_syscall(m: *machine) void = {
	switch(m.regs[2]){
	case 11 =>
		match(m.outp){
		case let outp: io::handle =>
			io::writeall(outp, [(m.regs[4]&0x7f): u8]: []u8)!;
		case => void;
		};
	case 10 =>
		m.halted = true;
	case => void;
	};
};

// execute the current instruction, sets halt on done
export fn step(m: *machine) void = {
	let i = peeki(m);

	m.pc += 4;

	let o = i.op;
	let f = i.funct;
	let rd = i.rd;
	let rs = i.rs;
	let rt = i.rt;
	let imm = i.imm;
	let shamt = i.shamt;

	if(o==0) {
		// Arithmetic on registers

		switch(f) {
		case 0x20 => // add
			m.regs[rd] = m.regs[rs] + m.regs[rt];
		case 0x21 => // addu
			m.regs[rd] = m.regs[rs] + m.regs[rt];
		case 0x22 => // sub
			m.regs[rd] = m.regs[rs] - m.regs[rt];
		case 0x24 => // and
			m.regs[rd] = m.regs[rs] & m.regs[rt];
		case 0x25 => // or
			m.regs[rd] = m.regs[rs] | m.regs[rt];
		case 0x2A => // slt
			m.regs[rd] = if(m.regs[rs]:i32 < m.regs[rt]:i32) 1u32 else 0u32;
		case 0x00 => // sll
			m.regs[rd] = m.regs[rt] << shamt;
		case 0x02 => // srl
			m.regs[rd] = m.regs[rt] >> shamt;
		case 0x08 => // jr
			m.pc = m.regs[rs];
		case 0x0C => // syscall
			handle_syscall(m);
		case =>
			// Invalid instruction
			m.halted = true;
		};


		m.regs[0] = 0;
		
		return;
	};

	// Others
	switch(o) {
	case 0x08 => // addi
		m.regs[rt] = m.regs[rs] + sign_ext(imm);
	case 0x0A => // slti
		m.regs[rt] = if(m.regs[rs]:i32 < sign_ext(imm):i32) 1 else 0;
	case 0x0C => // andi
		m.regs[rt] = m.regs[rs] & zero_ext(imm);
	case 0x0D => // ori
		m.regs[rt] = m.regs[rs] | zero_ext(imm);
	case 0x0F => // lui
		m.regs[rt] = (imm:u32<<16);
	case 0x23 => // lw
		m.regs[rt] = peekw(m, sign_ext(imm) + m.regs[rs]);
	case 0x2B => // sw
		pokew(m, sign_ext(imm) + m.regs[rs], m.regs[rt]);
	case 0x20 => // lb
		m.regs[rt] = sign_ext8(peekb(m, sign_ext(imm) + m.regs[rs]));
	case 0x24 => // lbu
		m.regs[rt] = peekb(m, sign_ext(imm) + m.regs[rs]);
	case 0x28 => // sb
		pokeb(m, sign_ext(imm) + m.regs[rs], m.regs[rt]&0xff);
	case 0x04 => // beq
		if(m.regs[rs] == m.regs[rt]) {
			m.pc += sign_ext(imm)<<2;
		};
	case 0x05 => // bne
		if(m.regs[rs] != m.regs[rt]) {
			m.pc += sign_ext(imm)<<2;
		};
	case 0x02 => // jump
		m.pc = (m.pc & (0b1111<<28)) | (i.addr<<2);
	case 0x03 => // jal
		m.regs[31] = m.pc;
		m.pc = (m.pc & (0b1111<<28)) | (i.addr<<2);
	case 0x09 => // addiu
		m.regs[rt] = m.regs[rs] + sign_ext(imm);
	case =>
		// Invalid instruction
		m.halted = true;
	};

	m.regs[0] = 0;
};


fn sign_ext(n: u32) u32 = {
	let bit = (n>>15)&1;
	return ((-bit)<<16) | n&0xffff;
};

fn zero_ext(n: u32) u32 = n&0xffff;

fn sign_ext8(n: u32) u32 = {
	let bit = (n>>7)&1;
	return ((-bit)<<8) | n&0xf;
};

fn zero_ext8(n: u32) u32 = n&0xff;

// Free the resources associated with the machine (just free
// the memory), the output stream is not closed, but flushed (TODO)
export fn finish(m: *machine) void = {
	free(m.mem);
};

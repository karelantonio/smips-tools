use image;

export type machine = struct {
	mem: []u8,
	pc: u32,
	regs: [32]u32,
	def_pc: u32,
	def_sp: u32,
	def_gp: u32,
};


// create a new instance of a machine
export fn new(memsz: u32 = 1<<14, img: ([]u8 | void) = void) machine = machine {
	mem = init_memory(alloc([0...], memsz)!, img),
	pc = 0,
	regs = [0...],
	def_pc = 0,
	def_sp = 0x3ffc,
	def_gp = 0x1800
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
export fn reset(m: *machine) void = {
	m.pc = m.def_pc;
	m.regs[..] = [0...];
	m.regs[28] = m.def_gp;
	m.regs[29] = m.def_sp;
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

use getopt;
use bufio;
use os;
use log;
use strconv;
use fs;
use image;
use io;
use vm;
use utils::{stoi32ab};

export fn main() void = {
	let cmd = getopt::parse(os::args,
		"S-MIPS simulator and debugger",
		('m', "MEMSZ", "Set the memory size (must be a power of 2 gte. to 4)"),
		('p', "PC", "Set the default program counter"),
		('s', "SP", "Set the default stack pointer"),
		('g', "GP", "Set the default global pointer"),
		('i', "INSTR", "Stop if execution takes at most INSTR instructions"),
		('q', "Disable syscall 11 (print)"),
		('f', "Flush after syscall 11 (print)"),
		('v', "Enable verbose mode"),
		"image.hex"
	);
	defer getopt::finish(&cmd);

	let memsz = 1u32<<14;
	let defpc = 0u32;
	let defsp = 0x3ffcu32;
	let defgp = 0x1800u32;
	let maxinstr: i32 = -1;
	let verbose = false;
	let quiet = false;
	let flushwr = false;

	for(let opt .. cmd.opts) {
		switch(opt.0){
		case 'm' =>
			match(stoi32ab(opt.1)){
			case let n: i32 => {
				memsz = n: u32;

				if((memsz&-memsz) != memsz || memsz < 4){
					log::fatalf("Invalid memory size: {} (is not a power of 2 gteq. 4)", memsz);
				};
			};
			case => log::fatalf("Invalid memory size: {}", opt.1);
			};
		case 'p' =>
			match(stoi32ab(opt.1)){
			case let n: i32 => defpc = n: u32;
			case => log::fatalf("Invalid PC: {}", opt.1);
			};
		case 's' =>
			match(stoi32ab(opt.1)){
			case let n: i32 => defsp = n: u32;
			case => log::fatalf("Invalid SP: {}", opt.1);
			};
		case 'g' =>
			match(stoi32ab(opt.1)){
			case let n: i32 => defgp = n: u32;
			case => log::fatalf("Invalid GP: {}", opt.1);
			};
		case 'i' =>
			match(stoi32ab(opt.1)){
			case let n: i32 => maxinstr = n;
			case => log::fatalf("Invalid max instructions: {}", opt.1);
			};
		case 'v' =>
			verbose = true;
		case 'q' =>
			quiet = true;
		case 'f' =>
			flushwr = true;
		case => abort("unreachable");
		};
	};

	// Open the image
	if(len(cmd.args) == 0) {
		log::fatal("Image file not specified");
	}else if(len(cmd.args) > 1){
		log::fatal("Too many arguments");
	};
	let imagepath = cmd.args[0];

	// For buffering
	let rbuf: [os::BUFSZ]u8 = @undefined;
	let wbuf: []u8 = [];

	// Open for reading
	let imagefile = if(imagepath=="-"){
		// I know, i know; os::stdin is already a buffered stream
		// but meh
		yield bufio::init(os::stdin, rbuf, wbuf);
	}else{
		let f = match(os::open(imagepath)){
		case let f: io::file => yield f;
		case let err: fs::error =>
			log::fatal("Could not open file");
		};
		yield bufio::init(f, rbuf, wbuf, bufio::flag::MANAGED_HANDLE);
	};
	defer io::close(&imagefile)!;

	// Parse the image file
	let img = match(image::read(&imagefile)){
	case let data: []u8 => yield data;
	case let err: io::error =>
		log::fatal("Could not read image:", io::strerror(err));
	case let err: image::parse_error =>
		log::fatal("Could not read image:", image::strerror(err));
	};
	defer free(img);

	// Create the machine
	let machine = vm::new(memsz, img);
	defer vm::finish(&machine);

	// Reset
	if(!quiet) machine.outp = os::stdout;
	machine.flush = flushwr;
	machine.def_pc = defpc;
	machine.def_gp = defgp;
	machine.def_sp = defsp;
	vm::reset(&machine);

	// Run the instructions
	let cnt = 0: i32;
	for(!machine.halted){
		if(cnt >= maxinstr && maxinstr >= 0) {
			log::println("Ran out of instructions, stopping");
			break;
		};
		cnt += 1;

		if(verbose){
			let i = vm::peeki(&machine);
			
			log::printfln("-> {} -- PC={}, ${}={}, ${}={}, ${}={}", vm::strinstr(&i), machine.pc,
					vm::strreg(i.rd), machine.regs[i.rd], vm::strreg(i.rs), machine.regs[i.rs],
					vm::strreg(i.rt), machine.regs[i.rd]);
		};

		vm::step(&machine);
	};

	if(verbose)
		log::println("Total instructions ran so far:", cnt);
};

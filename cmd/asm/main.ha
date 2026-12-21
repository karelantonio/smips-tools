use getopt;
use bufio;
use io;
use os;
use fs;
use log;

export fn main() void = {
	let cmd = getopt::parse(os::args,
		"tiny S-MIPS assember",
		('o', "OUT", "Output hex file"),
		"file.asm"
	);

	let wrbuf: [os::BUFSZ]u8 = @undefined;
	let output = bufio::init(os::stdout, []: []u8, wrbuf);
	for(let opt .. cmd.opts){
		switch(opt.0){
		case 'o' =>
			io::close(&output)!;

			// Open the file
			match(os::open(opt.1, fs::flag::WRONLY)){
			case let f: io::file =>
				output = bufio::init(f, []: []u8, wrbuf, bufio::flag::MANAGED_HANDLE);
			case let err: io::error =>
				log::fatalf("Could not open file {}: {}", opt.1, io::strerror(err));
			};
		case => abort("unreachable");
		};
	};
	defer io::close(output)!;

	// Check the args
	if(len(cmd.args)==0){
		log::fatal("No input file were specified");
	}else if(len(cmd.args)>1){
		log::fatal("Too many args");
	};

	// Read the file
	let input = match(os::open(cmd.args[0])){
	case let f: io::file =>
		output = bufio::init(f, []: []u8, );
	case =>
		
	};
	

	// Open the input
	

	// Read the whole file
	let txt = match(io::readall(&o)){};
};

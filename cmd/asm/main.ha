use getopt;
use bufio;
use io;
use os;
use fs;
use log;
use strings;
use asmutils;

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
	defer io::close(&output)!;

	// Check the args
	if(len(cmd.args)==0){
		log::fatal("No input file were specified");
	}else if(len(cmd.args)>1){
		log::fatal("Too many args");
	};

	// Open the input
	let input = if(cmd.args[0] == "-"){
		yield os::stdin;
	}else{
		yield match(os::open(cmd.args[0])){
		case let f: io::file => yield f: io::handle;
		case let err: io::error =>
			log::fatal("Could not open input file:", io::strerror(err));
		};
	};


	// Read the whole file
	let data: []u8 = [];
	defer free(data);
	let rdbuf: [os::BUFSZ]u8 = @undefined;
	for(true){
		match(io::read(input, rdbuf)){
		case let sz: size =>
			append(data, rdbuf[..sz]...)!;
		case io::EOF =>
			break;
		case let err: io::error =>
			log::fatal("Could not read input file:", io::strerror(err));
		};
	};

	// Convert to strings
	let txt = match(strings::fromutf8(data)){
	case let t: str => yield t;
	case => log::fatal("Text contains invalid utf-8 characters");
	};

	// Now parse the file
	let items = match(asmutils::parse(txt)){
	case let itms: []asmutils::item =>
		yield itms;
	case let err: asmutils::parse_error =>
		log::fatal("Could not parse file:", asmutils::strerror(err));
	};
	defer free(items);

	for(let item .. items){
		match(item){
		case asmutils::instruction => log::println("instruction");
		case asmutils::data_section => log::println(".data");
		case asmutils::text_section => log::println(".text");
		case asmutils::label => log::println(item as asmutils::label: str, ":");
		};
	};

};

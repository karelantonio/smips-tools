use getopt;
use bufio;
use io;
use os;
use fs;
use log;
use strings;
use asmutils;
use image;
use utils::{stoi32ab};

export fn main() void = {
	let cmd = getopt::parse(os::args,
		"tiny S-MIPS assember",
		('t', "OFF", "Text section offset (default to 0)"),
		('d', "OFF", "Data section offset (default to 0x2000)"),
		('o', "OUT", "Output hex file"),
		"file.asm"
	);

	let wrbuf: [os::BUFSZ]u8 = @undefined;
	let output = bufio::init(os::stdout, []: []u8, wrbuf);
	let data_off: u32 = 0x2000;
	let text_off: u32 = 0x0;

	for(let opt .. cmd.opts){
		switch(opt.0){
		case 'o' =>
			io::close(&output)!;

			// Open the file
			match(os::create(opt.1, 0o666)){
			case let f: io::file =>
				output = bufio::init(f, []: []u8, wrbuf, bufio::flag::MANAGED_HANDLE);
			case let err: fs::error =>
				log::fatalf("Could not open file {}: {}", opt.1, fs::strerror(err));
			};
		case 't' =>
			match(stoi32ab(opt.1)){
			case let n: i32 => text_off = n:u32;
			case => log::fatal("Text offset is invalid");
			};
		case 'd' =>
			match(stoi32ab(opt.1)){
			case let n: i32 => data_off = n:u32;
			case => log::fatal("Data offset is invalid");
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
	defer io::close(input)!;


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

	// The sections
	let sections: [][]u8 = [
		[], // text
		[]  // data
	];
	let sectionsoff: []u32 = [
		text_off,
		data_off
	];
	let section = 0;
	let labels: [](str, size) = [];

	// First pass is for detecting the labels
	for(let item .. items){
		let szhint: size = 0;
		match(item){
		case let instr: asmutils::instruction =>
			// TODO: consider alignment?
			match(asmutils::assemble(instr, labels, sectionsoff[section]+len(sections[section]), &szhint)){
			case let b: []u8 =>
				sectionsoff[section] += len(b):u32;
			case let err: asmutils::parse_error =>
				if(szhint <= 0)
					log::fatal("Could not assemble:", asmutils::strerror(err));
				sectionsoff[section] += szhint:u32; // ignore
			};
		case asmutils::text_section => section = 0;
		case asmutils::data_section => section = 1;
		case let wds: asmutils::word_directive =>
			// TODO: consider the alignment?
			sectionsoff[section] += 4*len(wds):u32;
		case let lbl: asmutils::label =>
			append(labels, (lbl:str, sectionsoff[section]))!;
		case let algn: asmutils::align_directive =>
			let algn = algn:u32;
			let realpos = (len(sections[section]) + sectionsoff[section]);
			let nextaligned = if(realpos%algn==0) realpos else realpos - (realpos%algn) + algn;
			let diff = (nextaligned - realpos):u32;
			sectionsoff[section] += diff;
		};
	};

	// Reset the offsets
	sectionsoff[..] = [text_off, data_off];
	
	for(let item .. items){
		let szhint: size = 0;
		match(item){
		case let instr: asmutils::instruction =>
			// TODO: align
			match(asmutils::assemble(instr, labels, sectionsoff[section]+len(sections[section]), &szhint)){
			case let b: []u8 =>
				append(sections[section], b...)!;
			case let err: asmutils::parse_error =>
				log::fatal("Could not assemble:", asmutils::strerror(err));
			};
		case asmutils::text_section => section = 0;
		case asmutils::data_section => section = 1;
		case let wds: asmutils::word_directive =>
			// TODO: align
			for(let wd .. wds){
				let n = wd:u32;
				let bs: [4]u8 = [((n>>0)&0xff):u8,
						 ((n>>8)&0xff):u8,
						 ((n>>16)&0xff):u8,
						 ((n>>24)&0xff):u8];
				append(sections[section], bs...)!;
			};
		case let lbl: asmutils::label =>
			// append(labels, (lbl:str, sectionsoff[section]))!;
			// nothing to be done here anymore
			void;
		case let algn: asmutils::align_directive =>
			let algn = algn:u32;
			let realpos = (len(sections[section]) + sectionsoff[section]);
			let nextaligned = if(realpos%algn==0) realpos else realpos - (realpos%algn) + algn;
			let diff = nextaligned - realpos;
			if(diff > 0) append(sections[section], [0...], diff)!;
		};
	};

	// no need to free those buffers :p
	let full: []u8 = [];
	let sz1 = data_off + len(sections[1]);
	let sz2 = text_off + len(sections[0]);
	let mxsz = if(sz1>sz2) sz1 else sz2;
	append(full, [0...], mxsz)!;
	full[data_off..data_off+len(sections[1])] = sections[1];
	full[text_off..text_off+len(sections[0])] = sections[0];

	// write the image
	match(image::write(full, &output)){
	case => void;
	};
};

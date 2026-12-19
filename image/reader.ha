use bufio;
use bytes;
use io;
use strings;
use strconv;

export type parse_error = enum {
	INVALID_HEADER,
	EARLY_EOF,
	UNSUPPORTED_VERSION,
	INVALID_CONTENT,
};

// Read an image file from the handle
// It supports only v2.0 format
export fn read(in: io::handle) ([]u8 | !io::error | !parse_error) = {
	// First read the header line
	let header = match(bufio::read_line(in)){
	case io::EOF => return parse_error::EARLY_EOF;
	case let err: io::error => return err;
	case let data: []u8 => yield data;
	};
	defer free(header);

	// Convert to string
	let header = match(strings::fromutf8(header)){
	case let s: str => yield s;
	case => return parse_error::INVALID_HEADER;
	};

	// Tokenize the data
	let tk = strings::tokenize(header, " \t\r");

	// First, read the version
	let ver = match(next_token_nws(&tk)){
	case let b: str => yield b;
	case =>
		return parse_error::INVALID_HEADER;
	};

	// Call the correct function to parse that version
	if(ver=="v2.0") {
		return read_v2_0(in, &tk);
	}else{
		return parse_error::UNSUPPORTED_VERSION;
	};
};


// Read a v2.0 file, it asserts that the v2.0 token was read
fn read_v2_0(in: io::handle, header: *strings::tokenizer) ([]u8 | !io::error | !parse_error) = {
	// Expect 'raw' after the version
	match(next_token_nws(header)){
	case let s: str =>
		if(s!="raw"){
			return parse_error::INVALID_HEADER;
		};
	case => return parse_error::EARLY_EOF;
	};

	// Expect nothing after the version
	match(next_token_nws(header)){
	case done => void; // ok
	case => return parse_error::INVALID_HEADER;
	};

	// Start parsing the file
	let bld: []u8 = [];
	let ok = false;
	defer if(!ok) free(bld);
	
	for(true) {
		let line = match(bufio::read_line(in)?){
		case let d: []u8 => yield d;
		case io::EOF => break;
		case => abort("unreachable");
		};
		defer free(line);

		// Convert to string
		let line = match(strings::fromutf8(line)){
		case let s: str => yield s;
		case => return parse_error::INVALID_CONTENT;
		};

		// Ignore comments
		let (line, _) = strings::cut(line, "#");

		// Tokenize
		let tks = strings::tokenize(line, " \r\t");

		// First should be an offset
		for(let item => read_v2_item(&tks)?){
			match(item){
			case let n: i32 =>
				// if(n>=256) {
				// 	return parse_error::INVALID_CONTENT;
				// };
				// silently ignore, this is not the end of the world
				append(bld, n: u8)!;
			case let rep: (i32, i32) =>
				// if(rep.0>=256) {
				// 	return parse_error::INVALID_CONTENT;
				// };
				for(let i = 0i32; i<rep.1; i+=1) {
					append(bld, rep.0: u8)!;
				};
			case => abort("unreachable");
			};
		};
	};

	ok = true;
	return bld;
};

// read an item (version v2.0), i.e: either a single byte
// or a repeated byte
fn read_v2_item(tk: *strings::tokenizer) (i32 | (i32, i32) | !parse_error | done) = {
	let s = match(next_token_nws(tk)){
	case let s: str => yield s;
	case done => return done;
	};

	let (l, r) = strings::cut(s, "*");

	// Convert the left one to an integer
	if(r=="") {
		match(strconv::stoi32(l, strconv::base::HEX)){
		case let n: i32 => return n;
		case => return parse_error::INVALID_CONTENT;
		};
	}else{
		// Repeated byte
		let amount = match(strconv::stoi32(l, strconv::base::DEC)){
		case let n: i32 => yield n;
		case => return parse_error::INVALID_CONTENT;
		};
		
		match(strconv::stoi32(r, strconv::base::HEX)){
		case let num: i32 => return (num, amount);
		case => return parse_error::INVALID_CONTENT;
		};
	};
};


// Returns the next token that is not a whitespace, or done if reached end
// of the string
fn next_token_nws(tk: *strings::tokenizer) (str | done) = {
	for(true){
		match(strings::next_token(tk)){
		case let s: str =>
			if(s=="") {
				continue;
			};
			return s;
		case done => return done;
		};
	};
};

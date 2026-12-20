use bufio;
use bytes;
use io;
use strings;
use strconv;

export type parse_error = enum {
	INVALID_HEADER,
	UNSUPPORTED_VERSION,
	INVALID_CONTENT,
};

// Read an image file from the handle
// It supports only v2.0 format
export fn read(in: io::handle) ([]u8 | !io::error | !parse_error) = {
	// First read the header line
	let header = match(bufio::read_line(in)){
	case io::EOF => return parse_error::INVALID_HEADER;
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
	if(ver=="v2.0"){
		return read_v2_0(in, &tk);
	}else if(ver=="v3.0"){
		return read_v3_0(in, &tk);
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
	case => return parse_error::INVALID_HEADER;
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
			case let n: u32 =>
				// if(n>=256) {
				// 	return parse_error::INVALID_CONTENT;
				// };
				// silently ignore, this is not the end of the world
				append(bld, n: u8)!;
			case let rep: (u32, u32) =>
				// if(rep.0>=256) {
				// 	return parse_error::INVALID_CONTENT;
				// };
				for(let i = 0u32; i<rep.1; i+=1) {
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
fn read_v2_item(tk: *strings::tokenizer) (u32 | (u32, u32) | !parse_error | done) = {
	let s = match(next_token_nws(tk)){
	case let s: str => yield s;
	case done => return done;
	};

	let (l, r) = strings::cut(s, "*");

	// Convert the left one to an integer
	if(r=="") {
		match(strconv::stou32(l, strconv::base::HEX)){
		case let n: u32 => return n;
		case => return parse_error::INVALID_CONTENT;
		};
	}else{
		// Repeated byte
		let amount = match(strconv::stou32(l, strconv::base::DEC)){
		case let n: u32 => yield n;
		case => return parse_error::INVALID_CONTENT;
		};
		
		match(strconv::stou32(r, strconv::base::HEX)){
		case let num: u32 => return (num, amount);
		case => return parse_error::INVALID_CONTENT;
		};
	};
};


type wdsize = enum { WORDS, BYTES };


// Read a v3 file, it is a bit more flexible than the v2, e.g it allows
// words and offsets
fn read_v3_0(in: io::handle, header: *strings::tokenizer) ([]u8 | !io::error | !parse_error) = {
	// Read the base
	match(next_token_nws(header)){
	case let s: str =>
		if(s!="hex")
			return parse_error::INVALID_HEADER;
	case done =>
		return parse_error::INVALID_HEADER;
	};

	// Read the size
	let siz = match(next_token_nws(header)){
	case let s: str =>
		if(s == "bytes")
			yield wdsize::BYTES;
		if(s == "words")
			yield wdsize::WORDS;
		return parse_error::INVALID_HEADER;
	case done => return parse_error::INVALID_HEADER;
	};

	// Read the offset support: (plain|addressed)
	let addressed = match(next_token_nws(header)) {
	case let s: str =>
		if(s=="addressed")
			yield true;
		if(s=="plain")
			yield true;
		return parse_error::INVALID_HEADER;
	case done => return parse_error::INVALID_HEADER;
	};

	// Read the endianness
	let little = match(next_token_nws(header)){
	case let s: str =>
		if(siz==wdsize::WORDS)
			return parse_error::INVALID_HEADER; // does not need endianness
		if(s=="little-endian")
			yield true;
		// if(s=="big-endian")
		// 	yield false;
		// not supported rn
		return parse_error::INVALID_HEADER;
	case done =>
		if(siz==wdsize::BYTES)
			return parse_error::INVALID_HEADER; // requires endianness
		yield true;
	};

	// Now read the content
	let data: []u8 = [];
	let ok = false;
	defer if(!ok) free(data);

	let ptr = 0u32;
	let cnt: u32 = if(siz==wdsize::WORDS) 4 else 1;

	for(true){
		let line = match(bufio::read_line(in)?){
		case let l: []u8 => yield l;
		case io::EOF => break;
		};

		// Convert to string
		let line = match(strings::fromutf8(line)){
		case let l: str => yield l;
		case => return parse_error::INVALID_CONTENT;
		};

		// Ignore comments
		let (line, _) = strings::cut(line, "#");

		// Check for offset
		let (left, right) = strings::cut(line, ":");

		let line = if(len(right)==0) {
			// There is no offset
			yield left;
		}else{
			// Process offset
			match(strconv::stou32(left, strconv::base::HEX)){
			case let n: u32 => ptr = n * (if(siz==wdsize::WORDS) 4u32 else 1u32);
			case => return parse_error::INVALID_CONTENT;
			};

			yield right;
		};

		// Iter over the words
		let words = strings::tokenize(line, " \r\t");

		for(let word => next_token_nws(&words)){
			// Convert to a number
			// TODO: Strip prefix (0x)
			match(strconv::stou32(word, strconv::base::HEX)){
			case let n: u32 => write_word(&data, ptr, n: u32, siz);
			case => return parse_error::INVALID_CONTENT;
			};

			ptr += cnt;
		};
	};
	ok = true;
	return data;
};


// Write the given data to that address, maybe expanding the given
// array
fn write_word(arr: *[]u8, ptr: u32, data: u32, siz: wdsize) void = {
	let cnt: u32 = if(siz==wdsize::WORDS) 4 else 1;

	if(len(arr)<ptr+cnt){
		// Need to reserve more space
		append(arr, [0...], ptr+cnt-len(arr))!;
	};

	arr[ptr..ptr+cnt] = word_to_bytes(data, siz, true);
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

// Word to bytes, statically allocated
fn word_to_bytes(val: u32, siz: wdsize, littleendiann: bool) []u8 = {
	static let DATA: [4]u8 = @undefined;

	switch(siz){
	case wdsize::BYTES =>
		DATA[0] = (val&0xff): u8;
		return DATA[0..1];
	case wdsize::WORDS =>

		// Depending on endianness
		if(littleendiann){
			DATA[0] = ((val>>0)&0xff): u8;
			DATA[1] = ((val>>8)&0xff): u8;
			DATA[2] = ((val>>16)&0xff): u8;
			DATA[3] = ((val>>24)&0xff): u8;
		}else{
			DATA[3] = ((val>>0)&0xff): u8;
			DATA[2] = ((val>>8)&0xff): u8;
			DATA[1] = ((val>>16)&0xff): u8;
			DATA[0] = ((val>>24)&0xff): u8;
		};
	
		return DATA[..];
	case => abort("unreachable");
	};
};

use strings;
use fmt;

// error type, see [[parse_error]]
export type parse_error_ty = enum {
	UNKNOWN_DIRECTIVE,
	DIRECTIVE_RECEIVES_NO_ARGS,
	UNKNOWN_REGISTER_NAME,
	UNKNOWN_INSTRUCTION,
	RINSTRUCTION_REQS_3_ARGS
};

// An error while parsing, no need to free anything, data
// is borrowed
export type parse_error = struct {
	line: size,
	msg: parse_error_ty,
	arg: str,
};

export type item = (instruction | data_section | text_section | label);

// parse the given string into a list of items
export fn parse(text: str) ([]item | !parse_error) = {
	// Here we store the result
	let items = []: []item;
	let ok = false;
	defer if(!ok) free(items);

	// Lets iterate over the lines
	let linetk = strings::tokenize(text, "\r\n");
	let lineno: size = 0;
	
	for(let line => strings::next_token(&linetk)){
		lineno += 1;

		// Now lets ignore the comment part, if any
		let (line, _) = strings::cut(line, "#");

		// Check for labels
		let (left, right) = strings::cut(strings::trim(line), ":");
		let line = if(len(right)!=0) {
			append(items, left: label)!; // should check if this is a 'valid' label
			yield right;
		}else{
			yield left;
		};

		// Now lets tokenize by spaces/strings
		let wordtk = strings::tokenize(strings::trim(line), " ,\t");

		// First item, if any
		let first = match(strings::next_token(&wordtk)){
		case let s: str => yield s;
		case done => continue;
		};

		// check if is a directive
		match(splitdirective(first)){
		case let name: str =>
			append(items, handledirective(name, &wordtk, lineno)?)!;
			continue;
		case => void;
		};

		// it should be an instruction
		append(items, instruction { name=first, args=strings::remaining_tokens(&wordtk), line = lineno })!;
	};

	ok = true;
	return items;
};

fn handledirective(name: str, args: *strings::tokenizer, lineno: size) (item | !parse_error) = {
	if(name=="text"){
		if(!(strings::next_token(args) is done)){
			return parse_error { line=lineno, msg=parse_error_ty::DIRECTIVE_RECEIVES_NO_ARGS, arg=name };
		};
		return void: text_section;
	}else if(name=="data"){
		if(!(strings::next_token(args) is done)){
			return parse_error { line=lineno, msg=parse_error_ty::DIRECTIVE_RECEIVES_NO_ARGS, arg=name };
		};
		return void: data_section;
	}else{
		return parse_error { line=lineno, msg=parse_error_ty::UNKNOWN_DIRECTIVE, arg=name };
	};
};

fn splitdirective(s: str) (str | void) = {
	let itr = strings::iter(s);
	
	let fst = match(strings::next(&itr)){
	case let c: rune => yield c;
	case => return;
	};

	if(fst!='.'){
		return;
	};

	return strings::iterstr(&itr);
};


// Convert error to string, statically allocated, may be
// rewritten in subsequent calls
export fn strerror(err: parse_error) str = {
	static let buf: [1024]u8 = @undefined;

	return switch(err.msg){
	case parse_error_ty::UNKNOWN_DIRECTIVE =>
		yield fmt::bsprintf(buf, "(line {}) unknown directive: {}", err.line, err.arg)!;
	case parse_error_ty::DIRECTIVE_RECEIVES_NO_ARGS =>
		yield fmt::bsprintf(buf, "(line {}) directive .{} receives no args", err.line, err.arg)!;
	case parse_error_ty::UNKNOWN_REGISTER_NAME =>
		yield fmt::bsprintf(buf, "(line {}) unknown register name: {}", err.line, err.arg)!;
	case parse_error_ty::UNKNOWN_INSTRUCTION =>
		yield fmt::bsprintf(buf, "(line {}) unknown instruction: {}", err.line, err.arg)!;
	case parse_error_ty::RINSTRUCTION_REQS_3_ARGS =>
		yield fmt::bsprintf(buf, "(line {}) instruction {} requires exactly 3 arguments", err.line, err.arg)!;
	case => abort("unreachable");
	};
};

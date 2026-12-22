use strings;
use fmt;
use utils::{next_nws, stoi32ab};

// error type, see [[parse_error]]
export type parse_error_ty = enum {
	UNKNOWN_DIRECTIVE,
	DIRECTIVE_RECEIVES_NO_ARGS,
	DIRECTIVE_RECEIVES_ONE_ARG,
	UNKNOWN_REGISTER_NAME,
	UNKNOWN_INSTRUCTION,
	RINSTRUCTION_REQS_3_ARGS,
	WORD_DIRECTIVE_EXPECT_NUMBER,
	LUI_HAS_TWO_ARGS,
	INVALID_NUMERIC_VALUE,
	IINSTRUCTION_REQS_3_ARGS,
	INSTRUCTION_REQS_NO_ARGS,
	MEMINSTRUCTION_BAD_FORMAT,
	MEMINSTRUCTION_BAD_DELTA,
	LABEL_NOT_FOUND,
	BRANCH_REQS_3_ARGS,
	INVALID_SHAMT,
	PSEUDO_REQUIRES_TWO_ARGS,
	MOVE_REQUIRES_TWO_REGISTERS,
	NOP_REQUIRES_NO_ARGS,
	ALIGN_REQUIRES_ONE_ARG
};

// An error while parsing, no need to free anything, data
// is borrowed
export type parse_error = struct {
	line: size,
	msg: parse_error_ty,
	arg: str,
};

export type item = (instruction | data_section | text_section | label | word_directive | align_directive);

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
		
		let line = if(strings::contains(line, ':')){
			append(items, left: label)!; // should check if this is a 'valid' label
			yield right;
		}else{
			yield left;
		};

		// Now lets tokenize by spaces/strings
		let wordtk = strings::tokenize(strings::trim(line), " ,\t");

		// First item, if any
		let first = match(next_nws(&wordtk)){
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
		if(!(next_nws(args) is done)){
			return parse_error { line=lineno, msg=parse_error_ty::DIRECTIVE_RECEIVES_NO_ARGS, arg=name };
		};
		return void: text_section;
	}else if(name=="data"){
		if(!(next_nws(args) is done)){
			return parse_error { line=lineno, msg=parse_error_ty::DIRECTIVE_RECEIVES_NO_ARGS, arg=name };
		};
		return void: data_section;
	}else if(name=="word"){
		// convert value to a numeric one
		let nums: []i32 = [];
		
		for(let wd => next_nws(args)){
			match(stoi32ab(wd)){
			case let nn: i32 => append(nums, nn)!;
			case => return parse_error { line=lineno, msg=parse_error_ty::WORD_DIRECTIVE_EXPECT_NUMBER, arg=name };
			};
		};

		return nums: word_directive;
	}else if(name=="align"){
		// convert value to a numeric one
		let szstr = match(next_nws(args)){
		case let s: str => yield s;
		case => return parse_error { line=lineno, msg=parse_error_ty::ALIGN_REQUIRES_ONE_ARG, arg="" };
		};
		let sz = match(stoi32ab(szstr)){
		case let nn: i32 => yield nn;
		case => return parse_error { line=lineno, msg=parse_error_ty::ALIGN_REQUIRES_ONE_ARG, arg=name };
		};

		// no more args
		match(next_nws(args)){
		case done => void;
		case => return parse_error { line=lineno, msg=parse_error_ty::ALIGN_REQUIRES_ONE_ARG, arg=name };
		};

		if((sz&-sz) != sz || sz<=1) {
			return parse_error { line=lineno, msg=parse_error_ty::ALIGN_REQUIRES_ONE_ARG, arg=name };
		};

		return sz: align_directive;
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
	case parse_error_ty::DIRECTIVE_RECEIVES_ONE_ARG =>
		yield fmt::bsprintf(buf, "(line {}) directive .{} receives exactly one arg", err.line, err.arg)!;
	case parse_error_ty::UNKNOWN_REGISTER_NAME =>
		yield fmt::bsprintf(buf, "(line {}) unknown register name: {}", err.line, err.arg)!;
	case parse_error_ty::UNKNOWN_INSTRUCTION =>
		yield fmt::bsprintf(buf, "(line {}) unknown instruction: {}", err.line, err.arg)!;
	case parse_error_ty::RINSTRUCTION_REQS_3_ARGS =>
		yield fmt::bsprintf(buf, "(line {}) instruction {} requires exactly 3 arguments", err.line, err.arg)!;
	case parse_error_ty::WORD_DIRECTIVE_EXPECT_NUMBER =>
		yield fmt::bsprintf(buf, "(line {}) .word directive expects at least one (valid) number", err.line)!;
	case parse_error_ty::LUI_HAS_TWO_ARGS =>
		yield fmt::bsprintf(buf, "(line {}) 'lui' instruction requires exactly 2 arguments", err.line)!;
	case parse_error_ty::INVALID_NUMERIC_VALUE =>
		yield fmt::bsprintf(buf, "(line {}) invalid numeric value: {}", err.line, err.arg)!;
	case parse_error_ty::IINSTRUCTION_REQS_3_ARGS =>
		yield fmt::bsprintf(buf, "(line {}) instruction {} requires exactly 3 arguments", err.line, err.arg)!;
	case parse_error_ty::INSTRUCTION_REQS_NO_ARGS =>
		yield fmt::bsprintf(buf, "(line {}) instruction {} requires no arguments", err.line, err.arg)!;
	case parse_error_ty::MEMINSTRUCTION_BAD_FORMAT =>
		yield fmt::bsprintf(buf, "(line {}) instruction {} must match the format: {} $REGISTER, DELTA($BASE)", err.line, err.arg, err.arg)!;
	case parse_error_ty::MEMINSTRUCTION_BAD_DELTA =>
		yield fmt::bsprintf(buf, "(line {}) memory instruction has a bad delta (immediate): {}, must be a valid number", err.line, err.arg)!;
	case parse_error_ty::LABEL_NOT_FOUND =>
		yield fmt::bsprintf(buf, "(line {}) label {} not found", err.line, err.arg)!;
	case parse_error_ty::BRANCH_REQS_3_ARGS =>
		yield fmt::bsprintf(buf, "(line {}) branch requires 3 args (two registers and a label)", err.line)!;
	case parse_error_ty::INVALID_SHAMT =>
		yield fmt::bsprintf(buf, "(line {}) invalid shift amount: {}", err.line, err.arg)!;
	case parse_error_ty::PSEUDO_REQUIRES_TWO_ARGS =>
		yield fmt::bsprintf(buf, "(line {}) '{}' instruction requires exactly two args", err.line, err.arg)!;
	case parse_error_ty::MOVE_REQUIRES_TWO_REGISTERS =>
		yield fmt::bsprintf(buf, "(line {}) 'move' pseudoinstruction accepts exactly two registers", err.line, err.arg)!;
	case parse_error_ty::NOP_REQUIRES_NO_ARGS =>
		yield fmt::bsprintf(buf, "(line {}) 'nop' pseudoinstruction accepts no arguments", err.line)!;
	case parse_error_ty::ALIGN_REQUIRES_ONE_ARG =>
		yield fmt::bsprintf(buf, "(line {}) 'align' directive accepts exactly one argument and its a number power of 2 greater than 1", err.line)!;
	case => abort("unreachable");
	};
};

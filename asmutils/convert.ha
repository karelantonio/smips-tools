use strings;
use fmt;

def RINSTR_ARITHM_LOG: [](str, u8) = [
	("add", 0x20),
	("sub", 0x22),
	("and", 0x24),
	("or", 0x25),
	("slt", 0x2A),
	("sll", 0x00),
	("srl", 0x02)
];

export fn assemble(val: instruction) ([]u8 | !parse_error) = {
	static let buf: [12]u8 = @undefined;
	for(let rinstral .. RINSTR_ARITHM_LOG){
		if(val.name == rinstral.0){
			buf[..4] = word_to_bytes(parse_rinstr_arithm_log(val, rinstral.1)?);
			return buf[..4];
		};
	};

	return parse_error { arg = val.name, line = val.line, msg = parse_error_ty::UNKNOWN_INSTRUCTION };
};

fn word_to_bytes(w: u32) [4]u8 = {
	return [((w>>0)&0xff):u8,
		((w>>8)&0xff):u8,
		((w>>16)&0xff):u8,
		((w>>24)&0xff):u8];
};

fn parse_rinstr_arithm_log(val: instruction, func: u8) (u32 | !parse_error) = {
	// split the args
	let tk = strings::tokenize(strings::trim(val.args, ' ', ',', '\t'), " ,\t");

	let fst = match(next_nonws(&tk)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::RINSTRUCTION_REQS_3_ARGS };
	};

	let snd = match(next_nonws(&tk)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::RINSTRUCTION_REQS_3_ARGS };
	};

	let trd = match(next_nonws(&tk)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::RINSTRUCTION_REQS_3_ARGS };
	};

	match(next_nonws(&tk)){
	case done => void;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::RINSTRUCTION_REQS_3_ARGS };
	};

	let isshift = func==0 || func==2;

	// build the instruction
	let bld = 0u32;
	bld = (bld<<5) | snd; // rs
	bld = (bld<<5) | trd; // rt
	bld = if(isshift) bld<<5 else (bld<<5) | fst; //rd
	bld = if(isshift) (bld<<5) | fst else bld<<5; // shamt
	bld = (bld<<6) | func;

	return bld;
};

fn next_nonws(tk: *strings::tokenizer) (str | done) = {
	for(let s => strings::next_token(tk)) {
		if(len(s)==0) continue;
		return s;
	};
	return done;
};

def REGS: []str = [
	"$zero", "$at", "$v0", "$v1",
	"$a0", "$a1", "$a2", "$a3",
	"$t0", "$t1", "$t2", "$t3",
	"$t4", "$t5", "$t6", "$t7",
	"$s0", "$s1", "$s2", "$s3",
	"$s4", "$s5", "$s6", "$s7",
	"$t8", "$t9", "$k0", "$k1",
	"$gp", "$sp", "$fp", "$ra"
];

fn regfromstr(s: str, line: size) (u8 | !parse_error) = {

	let i = 0u8;
	for(let reg .. REGS) {
		if(reg==s) return i;
		i += 1;
	};
	return parse_error { line = line, msg = parse_error_ty::UNKNOWN_REGISTER_NAME, arg = s };
};

use strings;
use fmt;
use utils::{next_nws, stoi32ab};

def RINSTR_ARITHM_LOG: [](str, u8) = [
	("add", 0x20),
	("addu", 0x21),
	("sub", 0x22),
	("and", 0x24),
	("or", 0x25),
	("slt", 0x2A),
	("sll", 0x00),
	("srl", 0x02)
];

def IMM_ARITHM_LOG: [](str, u8) = [
	("addi", 0x08),
	("addiu", 0x09),
	("slti", 0x0A),
	("andi", 0x0C),
	("ori", 0x0D)
];

def MEMINSTR: [](str, u8) = [
	("lw", 0x23),
	("sw", 0x2B),
	("lb", 0x20),
	("lbu", 0x24),
	("sb", 0x28)
];


def PSEUDOBRANCH: [](str, bool, u8) = [
	// blt $a0, $a1, label
	// |
	// V
	// slt $at, $a0, $a1
	// bne $zero, $at, label
	// (INSTR, SWAP, BRANCHOP)
	("blt", false, BNE),
	("bge", false, BEQ),
	("bgt", true, BNE),
	("ble", true, BEQ)
];

export fn assemble(val: instruction, lbls: [](str, size), pos: size, sizehint: *size) ([]u8 | !parse_error) = {
	static let buf: [12]u8 = @undefined;

	// check for arithmetic/logic
	for(let rinstral .. RINSTR_ARITHM_LOG){
		if(val.name == rinstral.0){
			buf[..4] = word_to_bytes(parse_rinstr_arithm_log(val, rinstral.1)?);
			return buf[..4];
		};
	};

	// check for immediate arithmetic/logic
	for(let imm .. IMM_ARITHM_LOG){
		if(val.name == imm.0){
			buf[..4] = word_to_bytes(parse_imm_airthm_log(val, imm.1)?);
			return buf[..4];
		};
	};

	// check for lui
	if(val.name == "lui"){
		buf[..4] = word_to_bytes(parse_lui(val)?);
		return buf[..4];
	};

	// check for syscall
	if(val.name == "syscall"){
		buf[..4] = word_to_bytes(parse_syscall(val)?);
		return buf[..4];
	};


	// check for memory instruction
	for(let mi .. MEMINSTR){
		if(mi.0 == val.name){
			buf[..4] = word_to_bytes(parse_meminstr(val, mi.1)?);
			return buf[..4];
		};
	};


	// check for jump/jal
	if(val.name == "j"){
		buf[..4] = word_to_bytes(parse_jump(val, lbls, 0x02, sizehint)?);
		return buf[..4];
	};
	if(val.name == "jal"){
		buf[..4] = word_to_bytes(parse_jump(val, lbls, 0x03, sizehint)?);
		return buf[..4];
	};

	// Check for JR
	if(val.name == "jr"){
		buf[..4] = word_to_bytes(parse_jr(val)?);
		return buf[..4];
	};

	// Check for branches
	if(val.name == "beq"){
		buf[..4] = word_to_bytes(parse_branch(val, lbls, 0x04, pos, sizehint)?);
		return buf[..4];
	};
	if(val.name == "bne"){
		buf[..4] = word_to_bytes(parse_branch(val, lbls, 0x05, pos, sizehint)?);
		return buf[..4];
	};

	// Some pseudoinstructions

	// Handle la (load address)
	if(val.name == "la"){
		buf[..4] = word_to_bytes(parse_la(val, lbls, sizehint)?);
		return buf[..4];
	};

	// Handle li (load immediate)
	if(val.name == "li"){
		let res = parse_li(val)?;
		buf[..len(res)] = res;
		return buf[..len(res)];
	};

	// Handle move
	if(val.name == "move"){
		buf[..4] = parse_move(val)?;
		return buf[..4];
	};


	// Handle nop (no operation)
	if(val.name == "nop"){
		buf[..4] = parse_nop(val)?;
		return buf[..4];
	};


	// Handle pseudo branches
	for(let br .. PSEUDOBRANCH){
		if(br.0 == val.name){
			buf[..8] = parse_pseudobranch(val, pos, lbls, br.1, br.2, sizehint)?;
			return buf[..8];
		};
	};
	

	return parse_error { arg = val.name, line = val.line, msg = parse_error_ty::UNKNOWN_INSTRUCTION };
};



fn parse_pseudobranch(val: instruction, currinstr: size, lbls: [](str, size), swapargs: bool, opc: u8, szhint: *size) ([8]u8 | !parse_error) = {
	*szhint = 8;

	// tokenize the args
	let tk = strings::tokenize(strings::trim(val.args, ' ', ',', '\t'), " ,\t");

	let fst = match(next_nws(&tk)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::BRANCH_REQS_3_ARGS };
	};

	let snd = match(next_nws(&tk)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::BRANCH_REQS_3_ARGS };
	};

	let arg = match(next_nws(&tk)){
	case let s: str => yield s;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::BRANCH_REQS_3_ARGS };
	};

	// find the label
	let pos: (void|size) = void;
	for(let lbl .. lbls){
		if(lbl.0==arg){
			pos = lbl.1;
			break;
		};
	};
	
	let pos = match(pos){
	case let p: size => yield (p:i32)/4;
	case => return parse_error { line = val.line, arg = arg, msg = parse_error_ty::LABEL_NOT_FOUND };
	};

	// The difference is respective to the next instruction (+4 because
	// we generate two instructions)
	let pos = pos - (currinstr:i32+4+4)/4;

	let res: [8]u8 = @undefined;

	if(swapargs) res[..4] = make_rinstr(SLT, R_AT, snd, fst, 0)
	else         res[..4] = make_rinstr(SLT, R_AT, fst, snd, 0);

	res[4..] = make_imm(opc, R_AT, R_ZERO, pos:u16);

	return res;
};


fn parse_la(val: instruction, lbls: [](str, size), sizehint: *size) (u32 | !parse_error) = {
	*sizehint = 4;

	// Expect just two args
	let tks = strings::tokenize(val.args, " ,\t");

	let reg = match(next_nws(&tks)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { arg = val.name, line = val.line, msg = parse_error_ty::PSEUDO_REQUIRES_TWO_ARGS };
	};

	let name = match(next_nws(&tks)){
	case let s: str => yield s;
	case => return parse_error { arg = val.name, line = val.line, msg = parse_error_ty::PSEUDO_REQUIRES_TWO_ARGS };
	};

	match(next_nws(&tks)){
	case done => void;
	case => return parse_error { arg = val.name, line = val.line, msg = parse_error_ty::PSEUDO_REQUIRES_TWO_ARGS };
	};

	// Search that label
	let pos: (void|size) = void;
	for(let lbl .. lbls){
		if(lbl.0==name){
			pos = lbl.1;
			break;
		};
	};
	
	let pos = match(pos){
	case let p: size => yield p:u32;
	case => return parse_error { line = val.line, arg = name, msg = parse_error_ty::LABEL_NOT_FOUND };
	};

	// Generate an "addi"
	let bld:u32 = 8;
	bld <<= 5;
 	bld = (bld<<5) | (reg:u32);
	bld = (bld<<16) | (pos&0xffff);
	return bld;
};


fn parse_li(val: instruction) ([]u8 | !parse_error) = {
	static let buf: [8]u8 = [0...];

	// Expect a register and a constant, nothing more
	let tks = strings::tokenize(val.args, " ,\t");

	let reg = match(next_nws(&tks)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { arg = val.name, line = val.line, msg = parse_error_ty::PSEUDO_REQUIRES_TWO_ARGS };
	};

	let imm = match(next_nws(&tks)){
	case let s: str => yield s;
	case => return parse_error { arg = val.name, line = val.line, msg = parse_error_ty::PSEUDO_REQUIRES_TWO_ARGS };
	};
	let imm = match(stoi32ab(imm)){
	case let s: i32 => yield s;
	case => return parse_error { arg = val.name, line = val.line, msg = parse_error_ty::PSEUDO_REQUIRES_TWO_ARGS };
	};
	
	match(next_nws(&tks)){
	case done => void;
	case => return parse_error { arg = val.name, line = val.line, msg = parse_error_ty::PSEUDO_REQUIRES_TWO_ARGS };
	};

	match(splitnumifnecessary(imm)){
	case let n: u32 =>
		buf[..4] = make_imm(ADDI, reg, R_ZERO, n:u16);
		return buf[..4];
	case let nn: (u32, u32) =>
		if(nn.0==0){
			// We only need one ORI
			buf[..4] = make_imm(ORI, reg, R_ZERO, nn.1:u16);
			return buf[..4];
		}else{
			buf[..4] = make_imm(LUI, R_AT, 0, nn.0:u16);
			buf[4..] = make_imm(ORI, reg, R_AT, nn.1:u16);
		};
		return buf[..];
	};
};


fn parse_move(val: instruction) ([4]u8 | !parse_error) = {
	// Expect a register and a constant, nothing more
	let tks = strings::tokenize(val.args, " ,\t");

	let dest = match(next_nws(&tks)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { arg = val.name, line = val.line, msg = parse_error_ty::MOVE_REQUIRES_TWO_REGISTERS };
	};
	
	let reg = match(next_nws(&tks)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { arg = val.name, line = val.line, msg = parse_error_ty::MOVE_REQUIRES_TWO_REGISTERS };
	};

	match(next_nws(&tks)){
	case done => void;
	case => return parse_error { arg = val.name, line = val.line, msg = parse_error_ty::MOVE_REQUIRES_TWO_REGISTERS };
	};

	return make_rinstr(ADD, dest, reg, R_ZERO, 0);
};


fn parse_nop(val: instruction) ([4]u8 | !parse_error) = {
	// Expect no args
	let tks = strings::tokenize(val.args, " ,\t");

	match(next_nws(&tks)){
	case done => void;
	case => return parse_error { arg = val.name, line = val.line, msg = parse_error_ty::NOP_REQUIRES_NO_ARGS };
	};

	// sll, so the whole instruction will be
	// 0x00000000
	return make_imm(SLL, 0, 0, 0);
};


fn parse_rinstr_arithm_log(val: instruction, func: u8) (u32 | !parse_error) = {
	// split the args
	let tk = strings::tokenize(strings::trim(val.args, ' ', ',', '\t'), " ,\t");

	let fst = match(next_nws(&tk)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::RINSTRUCTION_REQS_3_ARGS };
	};

	let snd = match(next_nws(&tk)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::RINSTRUCTION_REQS_3_ARGS };
	};


	let isshift = func==0 || func==2;

	if(isshift){
		// third one is a number
		let trd = match(next_nws(&tk)){
		case let s: str => yield s;
		case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::RINSTRUCTION_REQS_3_ARGS };
		};

		let trd = match(stoi32ab(trd)){
		case let n: i32 => yield n:u32;
		case => return parse_error { line = val.line, arg = trd, msg = parse_error_ty::INVALID_SHAMT };
		};
	
		let bld = 0u32;
		bld = (bld<<5); // rs
		bld = (bld<<5) | snd; // rt
		bld = (bld<<5) | fst; //rd
		bld = (bld<<5) | trd&0b11111; // shamt
		bld = (bld<<6) | func;

		return bld;
	};

	let trd = match(next_nws(&tk)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::RINSTRUCTION_REQS_3_ARGS };
	};

	match(next_nws(&tk)){
	case done => void;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::RINSTRUCTION_REQS_3_ARGS };
	};

	// build the instruction
	let bld = 0u32;
	bld = (bld<<5) | snd; // rs
	bld = (bld<<5) | trd; // rt
	bld = (bld<<5) | fst; //rd
	bld =  bld<<5; // shamt
	bld = (bld<<6) | func;

	return bld;
};


fn parse_imm_airthm_log(val: instruction, opc: u8) (u32 | !parse_error) = {
	// tokenize the args
	let tk = strings::tokenize(strings::trim(val.args, ' ', ',', '\t'), " ,\t");

	let rt = match(next_nws(&tk)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::IINSTRUCTION_REQS_3_ARGS };
	};

	let rs = match(next_nws(&tk)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::IINSTRUCTION_REQS_3_ARGS };
	};

	let vals = match(next_nws(&tk)){
	case let s: str => yield s;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::IINSTRUCTION_REQS_3_ARGS };
	};

	match(next_nws(&tk)){
	case done => void;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::IINSTRUCTION_REQS_3_ARGS };
	};

	let num = match(stoi32ab(vals)){
	case let n: i32 => yield n:u32&0xffff;
	case => return parse_error { line = val.line, arg = vals, msg = parse_error_ty::INVALID_NUMERIC_VALUE };
	};

	return (( (opc:u32<<10) | (rs:u32<<5) | rt:u32 ) << 16) | num;
};


fn parse_lui(val: instruction) (u32 | !parse_error) = {
	// tokenize the args, again
	let tk = strings::tokenize(strings::trim(val.args, ' ', ',', '\t'), " ,\t");

	let reg = match(next_nws(&tk)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { line = val.line, arg = "", msg = parse_error_ty::LUI_HAS_TWO_ARGS };
	};
	
	let vals = match(next_nws(&tk)){
	case let s: str => yield s;
	case => return parse_error { line = val.line, arg = "", msg = parse_error_ty::LUI_HAS_TWO_ARGS };
	};

	match(next_nws(&tk)){
	case done => void;
	case => return parse_error { line = val.line, arg = "", msg = parse_error_ty::LUI_HAS_TWO_ARGS };
	};

	let num = match(stoi32ab(vals)){
	case let n: i32 => yield n:u32&0xffff;
	case => return parse_error { line = val.line, arg = vals, msg = parse_error_ty::INVALID_NUMERIC_VALUE };
	};

	return (( (0xfu32 << 10) | reg:u32 )<<16) | num;
};



fn parse_syscall(val: instruction) (u32 | !parse_error) = {
	// tokenize the args, again, again
	let tk = strings::tokenize(strings::trim(val.args, ' ', ',', '\t'), " ,\t");

	match(next_nws(&tk)){
	case done => void;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::INSTRUCTION_REQS_NO_ARGS };
	};

	return 0x0c;
};

fn parse_meminstr(val: instruction, opc: u8) (u32 | !parse_error) = {
	// tokenize the args, again, again, AGAIN
	let tk = strings::tokenize(strings::trim(val.args, ' ', ',', '\t'), " ,\t");

	// First expect the target
	let rt = match(next_nws(&tk)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::MEMINSTRUCTION_BAD_FORMAT };
	};

	// Then we trim the unnecesary and split by parentheses
	let rem = strings::trim(strings::remaining_tokens(&tk), ' ', ',', '\t');

	// Cut by the first parentheses
	if(!strings::contains(rem, '(')){
		return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::MEMINSTRUCTION_BAD_FORMAT };
	};
	let (imm, rem) = strings::cut(rem, "(");
	let imm = strings::trim(imm, ' ', ',', '\t');

	// Cut by the second parentheses
	if(!strings::contains(rem, ')')){
		return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::MEMINSTRUCTION_BAD_FORMAT };
	};
	let (base, rem) = strings::cut(rem, ")");
	let base = strings::trim(base, ' ', ',', '\t');

	if(len(strings::trim(rem, ' ', ',', '\t'))!=0){
		return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::MEMINSTRUCTION_BAD_FORMAT };
	};

	// Now do the mappings
	let imm = match(stoi32ab(imm)){
	case let n: i32 => yield n: u32;
	case => return parse_error { line = val.line, arg = imm, msg = parse_error_ty::MEMINSTRUCTION_BAD_DELTA };
	};

	let base = regfromstr(base, val.line)?;

	// Now build the instruction
	return (( (opc:u32<<10) | (base:u32<<5) | rt:u32 ) << 16) | (imm&0xffff);
};


fn parse_jump(val: instruction, lbls: [](str, size), opc: u8, sizehint: *size) (u32 | !parse_error) = {
	*sizehint = 4;
	
	let arg = strings::trim(val.args, ' ', ',', '\t');

	// search for that label
	let pos: (void|size) = void;
	for(let lbl .. lbls){
		if(lbl.0==arg){
			pos = lbl.1;
			break;
		};
	};
	
	let pos = match(pos){
	case let p: size => yield (p:u32)/4;
	case => return parse_error { line = val.line, arg = arg, msg = parse_error_ty::LABEL_NOT_FOUND };
	};

	return (opc:u32<<26) | (pos&0x3ffffff);
};


fn parse_jr(val: instruction) (u32 | !parse_error) = {
	let arg = strings::trim(val.args, ' ', ',', '\t');
	let rs = regfromstr(arg, val.line)?;
	return ( rs:u32<<21 ) | 8;
};


fn parse_branch(val: instruction, lbls: [](str,size), opc: u8, currinstr: size, sizehint: *size) (u32 | !parse_error) = {
	*sizehint = 4;
	
	// tokenize the args
	let tk = strings::tokenize(strings::trim(val.args, ' ', ',', '\t'), " ,\t");

	let rt = match(next_nws(&tk)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::BRANCH_REQS_3_ARGS };
	};

	let rs = match(next_nws(&tk)){
	case let s: str => yield regfromstr(s, val.line)?;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::BRANCH_REQS_3_ARGS };
	};

	let arg = match(next_nws(&tk)){
	case let s: str => yield s;
	case => return parse_error { line = val.line, arg = val.name, msg = parse_error_ty::BRANCH_REQS_3_ARGS };
	};

	// find the label
	let pos: (void|size) = void;
	for(let lbl .. lbls){
		if(lbl.0==arg){
			pos = lbl.1;
			break;
		};
	};
	
	let pos = match(pos){
	case let p: size => yield (p:i32)/4;
	case => return parse_error { line = val.line, arg = arg, msg = parse_error_ty::LABEL_NOT_FOUND };
	};

	// The difference is respective to the next instruction
	let pos = pos - (currinstr:i32+4)/4;

	return (( (opc:u32<<10) | (rs:u32<<5) | (rt:u32) ) << 16) | (pos:u32&0xffff);
};


fn splitnumifnecessary(n: i32) (u32 | (u32, u32)) = {
	if(n<(1<<15) && -n<(1<<15)){
		return n:u32&0xffff;
	};
	let n = n:u32;
	return ((n>>16)&0xffff, n&0xffff);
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

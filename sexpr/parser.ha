use ascii;
use strings;
use fmt;
use encoding::utf8;
use utils::{stoi64ab};

export type parse_error_ty = enum { TRAILING_ITEMS, EARLY_EOF, UNMATCHED_PAR, UNMATCHED_QUOTE };


// arg is borrowed
export type parse_error = struct { ty: parse_error_ty, arg: str, line: size };


// owned
export type lit_str = str;


// owned
export type ident = str;


export type lit_num = i64;


export type item = struct {
	value: (ident | lit_str | lit_num | []item),
	startline: size,
	endline: size
};


fn parse_rec(txt: str, line: *size) ((item, str) | !parse_error) = {
	// Pop spaces
	let itr = strings::iter(txt);
	let prev = itr;
	for(let c => strings::next(&itr)){
		if(c==' ' || c=='\t' || c=='\r' || c=='\n') {
			if(c=='\n') *line += 1;
			prev = itr;
		}else break;
	};
	itr = prev;

	match(strings::next(&prev)){
	case let c: rune =>
		if(ascii::isdigit(c)) {
			// Numeric
			return parse_rec_numeric(strings::iterstr(&itr), line);
		}else if(c=='('){
			// a list, here prev bcoz we want to ignore the first (
			return parse_rec_list(strings::iterstr(&prev), line);
		}else if(c=='"'){
			// A quoted strings, as before, ignore the quote
			return parse_rec_quoted(strings::iterstr(&prev), line);
		}else if(c==')'){
			// An unmatched right par
			return parse_error { ty = parse_error_ty::UNMATCHED_PAR, arg = strings::iterstr(&itr), line = *line };
		}else{
			// Hopefully an identifier (like "hello", "xd" or "*+")
			return parse_rec_ident(strings::iterstr(&itr), line);
		};
	case done =>
		return parse_error { ty = parse_error_ty::EARLY_EOF, arg = "", line = *line };
	};
};


fn parse_rec_list(txt: str, line: *size) ((item, str) | !parse_error) = {
	let items: []item = [];
	let ok = false;
	defer if(!ok) {
		for(let itm .. items)
			finish(&itm);
		free(items);
	};

	let start = *line;

	for(true){
		match(parse_rec(txt, line)){
		case let oka: (item, str) =>
			append(items, oka.0)!;
			txt = oka.1;
		case let err: parse_error =>
			if(err.ty == parse_error_ty::UNMATCHED_PAR){
				txt = strings::bytesub(err.arg, 1)!;
						break;
			}else return err;
		};
	};
	

	ok = true;
	return (item { value = items, startline = start, endline = *line }, txt);
};


fn parse_rec_numeric(txt: str, line: *size) ((item, str) | !parse_error) = {
	let (itm, rem) = parse_rec_ident(txt, line)?;

	return match(stoi64ab(itm.value as ident: str)){
	case let n: i64 =>
		finish(&itm);
		itm.value = n: lit_num;
		yield (itm, rem);
	case => yield (itm, rem);
	};
};


fn parse_rec_ident(txt: str, line: *size) ((item, str) | !parse_error) = {
	let start = *line;

	let bld: []u8 = [];

	let itr = strings::iter(txt);
	let prev = itr;

	for(let c => strings::next(&itr)){
		if(c=='(' || c==')' || c==' ' || c=='\t' || c=='\r' || c=='"' || c=='\n'){
			itr = prev;
			break;
		};
		append(bld, utf8::encoderune(c)...)!;
		prev = itr;
	};

	return (item { value = strings::fromutf8(bld): ident, startline = start, endline = *line }, strings::iterstr(&itr));
};


fn parse_rec_quoted(txt: str, line: *size) ((item, str) | !parse_error) = {
	let start = *line;

	// Assume first quote was consumed
	let itr = strings::iter(txt);
	let bld: []u8 = [];
	let ok = false;
	defer if(!ok) free(bld);
	let escape = false;

	for(let c => strings::next(&itr)){
		if(c=='\n') *line += 1;

	
		if(escape){
			escape = false;
			append(bld, utf8::encoderune(c)...)!;
			continue;
		};

		if(c=='"'){
			ok = true;
			break; // Done
		}else if(c=='\\'){
			escape = true;
		}else{
			append(bld, utf8::encoderune(c)...)!;
		};
	};

	if(!ok) {
		return parse_error { ty = parse_error_ty::UNMATCHED_QUOTE, arg = "", line = *line };
	};

	// Rebuild the strings
	// This shouldnt panic, we've been building this from scratch
	// using valid runes
	let final = strings::fromutf8(bld)!;

	return (item { value = final:lit_str, startline = start, endline = *line }, strings::iterstr(&itr));
};


export fn parse(txt: str) (item | !parse_error) = {
	let line: size = 1;

	let (item, rem) = parse_rec(txt, &line)?;

	if(len(strings::trim(rem)) != 0){
		return parse_error { line = line, arg = "", ty = parse_error_ty::TRAILING_ITEMS };
	};

	return item;
};

// Free the given tree, does not free the borrowed strings
export fn finish(it: *item) void = {
	match(it.value){
	case let s: ident => free(s: str);
	case let s: lit_str => free(s: str);
	case lit_num => void;
	case let lst: []item =>
		for(let item .. lst)
			finish(&item);
		free(lst);
	};
};

use strconv;
use strings;

export fn stoi32ab(s: str) (i32 | strconv::invalid | strconv::overflow) = {
	let itr = strings::iter(s);

	let fst = strings::next(&itr);
	let snd = strings::next(&itr);

	if(fst is rune && fst == '0'){

		let snd = match(snd){
		case let r: rune => yield r;
		case => return 0;
		};

		if(snd == 'x' || snd == 'X'){
			return strconv::stoi32(strings::iterstr(&itr), strconv::base::HEX);
		}else if(snd == 'o' || snd == 'O'){
			return strconv::stoi32(strings::iterstr(&itr), strconv::base::OCT);
		}else if(snd == 'b' || snd == 'B'){
			return strconv::stoi32(strings::iterstr(&itr), strconv::base::BIN);
		};
		
	};

	return strconv::stoi32(s);
};

export fn stoi64ab(s: str) (i64 | strconv::invalid | strconv::overflow) = {
	let itr = strings::iter(s);

	let fst = strings::next(&itr);
	let snd = strings::next(&itr);

	if(fst is rune && fst == '0'){

		let snd = match(snd){
		case let r: rune => yield r;
		case => return 0;
		};

		if(snd == 'x' || snd == 'X'){
			return strconv::stoi64(strings::iterstr(&itr), strconv::base::HEX);
		}else if(snd == 'o' || snd == 'O'){
			return strconv::stoi64(strings::iterstr(&itr), strconv::base::OCT);
		}else if(snd == 'b' || snd == 'B'){
			return strconv::stoi64(strings::iterstr(&itr), strconv::base::BIN);
		};
		
	};

	return strconv::stoi64(s);
};

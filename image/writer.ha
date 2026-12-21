use io;
use fmt;

export fn write(data: []u8, out: io::handle) (void | io::error) = {
	fmt::fprintln(out, "v2.0 raw")?;
	
	let last: ( (u8, size) | void ) = void;
	for(let b .. data){
		match(last){
		case let p: (u8, size) =>
			let (pb, rep) = p;
			if(pb==b){
				last = (pb, rep+1);
			}else{
				if(rep!=1){
					fmt::fprintf(out, "{}*", rep)?;
				};
				fmt::fprintf(out, "{:x} ", pb)?;
				
				last = (b, 1);
			};
		case void =>
			last = (b, 1);
		};
	};

	match(last){
	case let p: (u8, size) =>
		let (pb, rep) = p;
		if(rep!=1){
			fmt::fprintf(out, "{}*", rep)?;
		};
		fmt::fprintf(out, "{:x} ", pb)?;
	case => void;
	};

	fmt::fprintln(out)?;
};

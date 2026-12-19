use strings;
use memio;
use bytes;
use fmt;

@test
fn test_read_v2_basic() void = {
	match(read(s(""))){
	case let e: parse_error =>
		assert(e == parse_error::INVALID_HEADER);
	case => abort();
	};

	
	match(read(s("v-1.0"))){
	case let e: parse_error =>
		assert(e == parse_error::UNSUPPORTED_VERSION);
	case => abort();
	};


	match(read(s("v2.0"))){
	case let e: parse_error =>
		assert(e == parse_error::INVALID_HEADER);
	case => abort();
	};


	match(read(s("v2.0 raw"))){
	case let r: []u8 =>
		assert(bytes::equal(r, []: []u8));
	case => abort();
	};


	match(read(s("v2.0 raw\n00"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [0]: []u8));
	case => abort();
	};


	match(read(s("v2.0 raw\n00 01 02"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [0, 1, 2]: []u8));
	case => abort();
	};


	match(read(s("v2.0 raw\n1*3"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [3]: []u8));
	case => abort();
	};


	match(read(s("v2.0 raw\n3*1"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [1, 1, 1]: []u8));
	case => abort();
	};


	match(read(s("v2.0 raw\n10*10"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [16, 16, 16, 16, 16, 16, 16, 16, 16, 16]: []u8));
	case => abort();
	};


	match(read(s("v2.0 raw\n10*0"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]: []u8));
	case => abort();
	};

	
	match(read(s("v2.0 raw\n0*10"))){
	case let r: []u8 =>
		assert(bytes::equal(r, []: []u8));
	case => abort();
	};

	
	match(read(s("v2.0 raw\n1 2*2 3 4*4"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [1, 2, 2, 3, 4, 4, 4, 4]: []u8));
	case => abort();
	};

	
	match(read(s("v2.0 raw\n1 2*2 3 # 4*4"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [1, 2, 2, 3]: []u8));
	case => abort();
	};

	
	match(read(s("v2.0 raw\n1 2*2 3 # \n 4*4"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [1, 2, 2, 3, 4, 4, 4, 4]: []u8));
	case => abort();
	};
};


@test
fn test_read_v3_basic() void = {
	match(read(s("v3.0"))){
	case let r: parse_error =>
		assert(r == parse_error::INVALID_HEADER);
	case => abort();
	};


	match(read(s("v3.0 hex"))){
	case let r: parse_error =>
		assert(r == parse_error::INVALID_HEADER);
	case => abort();
	};


	match(read(s("v3.0  hex"))){
	case let r: parse_error =>
		assert(r == parse_error::INVALID_HEADER);
	case => abort();
	};


	match(read(s("v3.0  hex words"))){
	case let r: parse_error =>
		assert(r == parse_error::INVALID_HEADER);
	case => abort();
	};


	match(read(s("v3.0  hex bytes"))){
	case let r: parse_error =>
		assert(r == parse_error::INVALID_HEADER);
	case => abort();
	};


	match(read(s("v3.0  hex words addressed"))){
	case let r: []u8 =>
		assert(bytes::equal(r, []: []u8));
	case => abort();
	};


	match(read(s("v3.0  hex words addressed\n00"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [0, 0, 0, 0]: []u8));
	case => abort();
	};


	match(read(s("v3.0  hex words addressed\n00000010"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [16, 0, 0, 0]: []u8));
	case => abort();
	};


	match(read(s("v3.0  hex words addressed\n1: 00"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [0, 0, 0, 0, 0, 0, 0, 0]: []u8));
	case => abort();
	};


	match(read(s("v3.0  hex words addressed\n01020304"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [4, 3, 2, 1]: []u8));
	case => abort();
	};


	match(read(s("v3.0  hex words addressed\n010203#04\n"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [3, 2, 1, 0]: []u8));
	case => abort();
	};


	match(read(s("v3.0  hex words addressed\n01020304\n1:01020304"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [4, 3, 2, 1, 4, 3, 2, 1]: []u8));
	case => abort();
	};


	match(read(s("v3.0  hex words addressed\n01020304 01020304"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [4, 3, 2, 1, 4, 3, 2, 1]: []u8));
	case => abort();
	};



	match(read(s("v3.0  hex bytes addressed\n01020304 01020304"))){
	case let err: parse_error =>
		assert(err == parse_error::INVALID_HEADER);
	case => abort();
	};



	match(read(s("v3.0  hex bytes addressed little-endian\n01020304 01020304"))){
	case let r: []u8 =>
		assert(bytes::equal(r, [4, 4]: []u8));
	case => abort();
	};


};

fn s(a: str) *memio::stream =
	alloc(memio::fixed(b(a)))!;

fn b(a: str) []u8 = strings::toutf8(a);

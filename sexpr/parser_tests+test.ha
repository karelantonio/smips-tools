@test
fn test_basic_parsing() void = {
	let res = parse("()")!.value as []item;
	assert(len(res)==0);

	let res = parse("(())")!.value as []item;
	assert(len(res)==1);
	assert(res[0].value is []item);
	assert(len(res[0].value as []item)==0);

	let res = parse("(() ())")!.value as []item;
	assert(len(res)==2);
	assert(res[0].value is []item);
	assert(res[1].value is []item);
	assert(len(res[0].value as []item)==0);
	assert(len(res[1].value as []item)==0);

	let res = parse("(() (\"hel\\lo\"))")!.value as []item;
	assert(len(res)==2);
	assert(res[0].value is []item);
	assert(res[1].value is []item);
	assert(len(res[0].value as []item)==0);
	assert(len(res[1].value as []item)==1);
	assert((res[1].value as []item)[0].value is lit_str);
	assert((res[1].value as []item)[0].value as lit_str:str == "hello");

	let res = parse("\"HALL\\\"o\"")!.value as lit_str;
	assert(res:str == "HALL\"o");
};

@test
fn test_parsing_mixed() void = {
	let res = parse("\"HALLO\"")!.value as lit_str;
	assert(res:str == "HALLO");
	
	let res = parse("0x10")!.value as lit_num;
	assert(res:i64 == 16);

	let res = (parse("(123 )")!.value as []item)[0].value as lit_num;
	assert(res:i64 == 123);
	
	let res = (parse("( 123)")!.value as []item)[0].value as lit_num;
	assert(res:i64 == 123);
	
	let res = (parse("(123)")!.value as []item)[0].value as lit_num;
	assert(res:i64 == 123);

	let res = (parse("(123a)")!.value as []item)[0].value as ident;
	assert(res:str == "123a");
	
	let res = (parse("(a123)")!.value as []item)[0].value as ident;
	assert(res:str == "a123");

	let res = (parse("(a123)")!.value as []item)[0].value as ident;
	assert(res:str == "a123");

	let res = (parse("(a123)")!.value as []item)[0].value as ident;
	assert(res:str == "a123");

	let res = parse("(a123 0x123)")!.value as []item;
	assert(res[0].value is ident);
	assert(res[0].value as ident:str == "a123");
	assert(res[1].value is lit_num);
	assert(res[1].value as lit_num:i64 == 0x123);
};

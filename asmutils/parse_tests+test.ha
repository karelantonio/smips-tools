use fmt;

@test
fn test_basic() void = {
	let res = parse("\n\n\n")!;
	assert(len(res) == 0);

	let res = parse("\n\r.text\n\n")!;
	assert(len(res) == 1);
	assert(res[0] is text_section);
	
	assert(parse("\n\r.idk\n\n") is !parse_error);

	let res = parse("addi 1, 2, 3\n")!;
	assert((res[0] as instruction).name == "addi");
	assert((res[0] as instruction).args == "1, 2, 3");
	
	let res = parse("addi 1, 2, 3\n.data")!;
	assert((res[0] as instruction).name == "addi");
	assert((res[0] as instruction).args == "1, 2, 3");
	assert(res[1] is data_section);
	
	let res = parse("addi 1, 2, 3\n.data\n\rlui $zero#, 1")!;
	assert((res[0] as instruction).name == "addi");
	assert((res[0] as instruction).args == "1, 2, 3");
	assert(res[1] is data_section);
	assert((res[2] as instruction).name == "lui");
	assert((res[2] as instruction).args == "$zero");
	
	let res = parse("addi 1, 2, 3\n.data\n\rlui $zero#, 1\r\n\r\nsw#")!;
	assert((res[0] as instruction).name == "addi");
	assert((res[0] as instruction).args == "1, 2, 3");
	assert(res[1] is data_section);
	assert((res[2] as instruction).name == "lui");
	assert((res[2] as instruction).args == "$zero");
	assert((res[3] as instruction).name == "sw");
	assert((res[3] as instruction).args == "");
};

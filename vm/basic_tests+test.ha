use fmt;

@test
fn test_rw() void = {
	let m = new(1024);
	reset(&m);

	pokeb(&m, 0, 0);
	pokeb(&m, 1, 1);
	pokeb(&m, 2, 2);
	pokeb(&m, 3, 3);
	assert(peekw(&m, 1) == 0x03020100);

	pokew(&m, 1, 0xaabbccdd);
	assert(peekb(&m, 0) == 0xdd);
	assert(peekb(&m, 1) == 0xcc);
	assert(peekb(&m, 2) == 0xbb);
	assert(peekb(&m, 3) == 0xaa);
	assert(peekb(&m, 1024+0) == 0xdd);
	assert(peekb(&m, 1024+1) == 0xcc);
	assert(peekb(&m, 1024+2) == 0xbb);
	assert(peekb(&m, 1024+3) == 0xaa);
};

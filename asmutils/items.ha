// fields are borrowed from the input string
// addi $t0, $s0, 1
export type instruction = struct {
	name: str,
	args: str
};

// .data
export type data_section = void;

// .text
export type text_section = void;

export fn strinstr(i: instruction) str = {
	abort();
};

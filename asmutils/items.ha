// fields are borrowed from the input string
// addi $t0, $s0, 1
export type instruction = struct {
	name: str,
	args: str,
	line: size
};

// .data
export type data_section = void;

// .text
export type text_section = void;

// .text
export type label = str;

// .word VALUE [... VALUE]
export type word_directive = []i32;

// .align SIZE
export type align_directive = size;


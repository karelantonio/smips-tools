use strings;

// Get the next non-empty token, or DONE
export fn next_nws(tk: *strings::tokenizer) (str | done) = {
	for(let tok => strings::next_token(tk)){
		if(len(tok)!=0){
			return tok;
		};
	};
	return done;
};

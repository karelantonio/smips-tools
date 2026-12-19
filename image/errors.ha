// Convert the given error to a string
export fn strerror(err: parse_error) str = {
	switch(err){
	case parse_error::INVALID_HEADER =>
		return "parse error: invalid header";
	case parse_error::EARLY_EOF =>
		return "parse error: received end of file too early";
	case parse_error::UNSUPPORTED_VERSION =>
		return "parse error: version is not supported";
	case parse_error::INVALID_CONTENT =>
		return "parse error: content is malformed";
	case =>
		return "parse error: unknown error";
	};
};

final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

bool validEmail(String e) => _emailRegex.hasMatch(e);

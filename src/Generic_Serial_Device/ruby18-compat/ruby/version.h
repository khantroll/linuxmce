/*
 * Compatibility shim for Ruby 1.8 headers.
 * SWIG >= 4.1 generates '#include <ruby/version.h>' in its Ruby wrappers, but
 * Ruby 1.8 installs version.h directly in its arch include dir (no ruby/ subdir).
 * Ruby 1.8 also lacks RUBY_API_VERSION_CODE; derive it from the 1.8 version macros.
 */
#include <version.h>
#ifndef RUBY_API_VERSION_CODE
#define RUBY_API_VERSION_CODE (RUBY_VERSION_MAJOR * 10000 + RUBY_VERSION_MINOR * 100 + RUBY_VERSION_TEENY)
#endif

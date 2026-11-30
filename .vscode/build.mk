CC := gcc
CXX := g++
AR := ar
SHELL := $(STC_BUILD_SH)

CFLAGS := -std=c11 -Iinclude -O3 -Wall -Wextra -Wconversion -Wswitch-enum -Wno-missing-field-initializers
CXXFLAGS := -std=c++20 -Iinclude -O3 -Wall
LDLIBS := -fopenmp
BUILD := build/vscode-gcc
LIB := $(BUILD)/libstc.a

LIB_SRCS := $(addprefix src/,cregex.c cspan.c cstr_core.c cstr_misc.c cstr_io.c cstr_utf8.c utf8_misc.c csview.c fmt.c random.c stc_core.c)
LIB_OBJS := $(patsubst %.c,$(BUILD)/%.o,$(LIB_SRCS))
TEST_SRCS := $(wildcard tests/*_test.c) tests/main.c
TEST_OBJS := $(patsubst %.c,$(BUILD)/%.o,$(TEST_SRCS))
C_EXAMPLES := $(wildcard examples/*/*.c)
CPP_EXAMPLES := $(wildcard examples/*/*.cpp)
C_EXES := $(patsubst %.c,$(BUILD)/%.exe,$(C_EXAMPLES))
CPP_EXES := $(patsubst %.cpp,$(BUILD)/%-cpp.exe,$(CPP_EXAMPLES))
SERDE_EXES := $(BUILD)/tests/serde_load_sample.exe $(BUILD)/tests/serde_save_sample.exe

.PHONY: all
.DELETE_ON_ERROR:

all: $(LIB) $(BUILD)/tests/test_all.exe $(SERDE_EXES) $(C_EXES) $(CPP_EXES)

$(LIB): $(LIB_OBJS)
	@mkdir -p "$(@D)"
	$(AR) rcs "$@" $(LIB_OBJS)

$(BUILD)/%.o: %.c
	@mkdir -p "$(@D)"
	$(CC) $(CFLAGS) -MMD -MP -c "$<" -o "$@"

$(BUILD)/tests/test_all.exe: $(TEST_OBJS) $(LIB)
	$(CC) $(TEST_OBJS) "$(LIB)" $(LDLIBS) -o "$@"

$(BUILD)/tests/%.exe: tests/%.c $(LIB)
	@mkdir -p "$(@D)"
	$(CC) $(CFLAGS) "$<" "$(LIB)" $(LDLIBS) -o "$@"

$(BUILD)/examples/%.exe: examples/%.c $(LIB)
	@mkdir -p "$(@D)"
	$(CC) $(CFLAGS) "$<" "$(LIB)" $(LDLIBS) -o "$@"

$(BUILD)/examples/%-cpp.exe: examples/%.cpp $(LIB)
	@mkdir -p "$(@D)"
	$(CXX) $(CXXFLAGS) "$<" "$(LIB)" $(LDLIBS) -o "$@"

-include $(LIB_OBJS:.o=.d) $(TEST_OBJS:.o=.d)

# Compiler
CC = gcc

# Compiler flags
CFLAGS = -Wall -Wextra -std=c11

# Source and header files
SRC = backtrace.c
HDR = input_sequences.h

# Output executable
OUT = backtrace

# Default target
all: $(OUT)

# Compile the main program
$(OUT): $(SRC) $(HDR)
	$(CC) $(CFLAGS) -o $(OUT) $(SRC)

# Clean up
clean:
	rm -f $(OUT)

PROJECT    := blink
SRC        := src
INC_DIR    := include
BUILD      := build

# ---------------------------------------------------------------------------
# Tools (Fedora names)
# ---------------------------------------------------------------------------
CC         := sdcc-sdcc
AS         := sdcc-sdasstm8
FLASHER    := stm8flash

MCU        := stm8s103f3
PROGRAMMER := stlinkv2

# ---------------------------------------------------------------------------
# Sources: every .c and .s under src/ (any depth). main.c is always linked
# first, because SDCC requires the file containing main() to come first.
# ---------------------------------------------------------------------------
MAIN       := $(SRC)/main.c
C_SRCS     := $(MAIN) $(filter-out $(MAIN),$(sort $(shell find $(SRC) -type f -name '*.c' 2>/dev/null)))
S_SRCS     := $(sort $(shell find $(SRC) -type f -name '*.s' 2>/dev/null))

# Every directory under include/ becomes a -I path, so headers can be
# included by bare name: #include "gpio.h"
INCLUDES   := $(addprefix -I,$(shell find $(INC_DIR) -type d 2>/dev/null))

# Objects mirror the src/ tree. C and asm get separate trees so a .c and a
# .s with the same name never overwrite each other's .rel/.lst files.
C_OBJS     := $(C_SRCS:$(SRC)/%.c=$(BUILD)/c/%.rel)
S_OBJS     := $(S_SRCS:$(SRC)/%.s=$(BUILD)/s/%.rel)
DEPS       := $(C_OBJS:.rel=.d)

TARGET     := $(BUILD)/$(PROJECT).ihx

CFLAGS     := -mstm8 $(INCLUDES)
ASFLAGS    := -lo $(INCLUDES)
LDFLAGS    := -mstm8 --out-fmt-ihx

.DEFAULT_GOAL := help 
.PHONY: all flash clean list help 

all: $(TARGET) ## build everything 

help: ## help command 
	@awk 'BEGIN {FS = ":.*##"; printf "\nAvailable commands:\n"} \
	/^[a-zA-Z_-]+:.*##/ { printf "  %-15s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

$(TARGET): $(C_OBJS) $(S_OBJS)
	$(CC) $(LDFLAGS) -o $@ $^
# writes to dependency file , writes headers C src uses, editing headers rebuilds the files that use it
$(BUILD)/c/%.rel: $(SRC)/%.c  # Compiles 
	mkdir -p $(@D)
	$(CC) $(CFLAGS) -MM $< | sed 's|^[^:]*:|$@:|' > $(@:.rel=.d)
	$(CC) $(CFLAGS) -c $< -o $@

# assembles 
$(BUILD)/s/%.rel: $(SRC)/%.s 
	mkdir -p $(@D)
	$(AS) $(ASFLAGS) $@ $<

flash: $(TARGET) ## flashes device 
	$(FLASHER) -c $(PROGRAMMER) -p $(MCU) -w $<

# Show what the Makefile found.
list: ## Lists C source files, assembly source files, and includes 

	@echo "C sources:   $(C_SRCS)"
	@echo "asm sources: $(S_SRCS)"
	@echo "includes:    $(INCLUDES)"

clean: ## removes build directory 
	rm -rf $(BUILD)

erase: ## erases program on the device
	@mkdir -p $(BUILD)
	@printf '\252' > $(BUILD)/rop_on.bin
	$(FLASHER) -c $(PROGRAMMER) -p $(MCU) -s opt -w $(BUILD)/rop_on.bin
	$(FLASHER) -c $(PROGRAMMER) -p $(MCU) -u

%.h: ;

-include $(DEPS)

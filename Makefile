GNAT_BUILDER ?= gprbuild
PROJECT := blastfield.gpr
MAIN := src/blastfield.adb
TARGET := blastfield
OBJDIR := obj

.PHONY: all clean

all: $(TARGET)

$(TARGET):
	mkdir -p $(OBJDIR)
ifeq ($(GNAT_BUILDER),gprbuild)
	$(GNAT_BUILDER) -q -P $(PROJECT)
else ifeq ($(GNAT_BUILDER),gnatmake)
	$(GNAT_BUILDER) -q -Isrc -D $(OBJDIR) -o $(TARGET) $(MAIN)
else
	@echo Unsupported GNAT_BUILDER: $(GNAT_BUILDER)
	@echo Use GNAT_BUILDER=gprbuild or GNAT_BUILDER=gnatmake
	@false
endif

clean:
	rm -f $(TARGET) $(OBJDIR)/*.ali $(OBJDIR)/*.o

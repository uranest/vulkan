# vulkan
NAME     := vulkan
HAS      := vulkan
COPY     := vulkan
APT      := libvulkan1 libvulkan-dev
DNF      := vulkan-loader vulkan-loader-devel
PACMAN   := vulkan-icd-loader
ZYPPER   := libvulkan1 vulkan-devel
APK      := vulkan-loader vulkan-loader-dev
BREW     := molten-vk
CHOCO    := 
WINGET   := 
SCOOP    := 
INSTALL  := pkg
OPTIONAL := 1
LLAMA    ?= /tmp/llama.cpp
OSNOTE   := linux macos windows, every arch

# Native C libraries for this ura package.
#   make / make native   install the C library if it is missing
#   make check           report os, arch, and whether the library is present
#   make clean           drop ./native copies

.PHONY: all native check clean help

all: native

help:
	@echo "make         install the C library if it is missing ($(OSNOTE))"
	@echo "make check   report os, arch, and whether the library is present"
	@echo "make clean   remove ./native copies"

native:
	@HAS="$(HAS)" APT="$(APT)" DNF="$(DNF)" PACMAN="$(PACMAN)" ZYPPER="$(ZYPPER)" \
	 APK="$(APK)" BREW="$(BREW)" CHOCO="$(CHOCO)" WINGET="$(WINGET)" SCOOP="$(SCOOP)" \
	 COPY="$(COPY)" NAME="$(NAME)" INSTALL="$(INSTALL)" OPTIONAL="$(OPTIONAL)" \
	 LLAMA="$(LLAMA)" LIBDIRS="$(LIBDIRS)" sh "$(CURDIR)/native.sh"

check:
	@HAS="$(HAS)" CHECK=1 NAME="$(NAME)" LLAMA="$(LLAMA)" LIBDIRS="$(LIBDIRS)" sh "$(CURDIR)/native.sh"

clean:
	rm -rf native/*.so native/*.so.* native/*.dylib native/*.dll native/*.a native/*.lib

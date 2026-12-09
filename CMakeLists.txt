cmake_minimum_required(VERSION 3.16)

set(ZOS_TOOLCHAIN z88dk)
include($ENV{ZOS_PATH}/cmake/zos_init.cmake)

project(freemem ASM)
add_executable(freemem "src/main.asm")

# If the project needs to override the default LINKER_FLAGS, uncomment this line:
# set(CMAKE_EXE_LINKER_FLAGS "")

# Then it's possible to set a linker script for example
# target_link_options(main PUBLIC "-TPath_to_file.ld")

# Tell z88dk linker to relocate the flat binary to 0x4000 without splitting _TEXT.bin
target_link_options(freemem PUBLIC "-r0x4000")

# Add ZOS output, i.e. generate a raw binary out of the copmiled ELF
zos_add_outputs(freemem)

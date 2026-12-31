cmake_minimum_required(VERSION 3.21)
project(FourHammer NONE)

include(CTest)
option(BUILD_GAME "Configure the python wrapper, the interface, the fuzzer and the documentation" ON)
if (BUILD_TESTING)
	# of the program that runs the assertions
	enable_language(C)
	include(cmake/RuleTests.cmake)
endif()
if (NOT BUILD_GAME)
	return()
endif()

# rlc from the virtual environment, unless -Drlc_DIR says otherwise
find_package(rlc REQUIRED HINTS "${CMAKE_CURRENT_SOURCE_DIR}/.venv/share/rlc/cmake")

set(RULES ${CMAKE_CURRENT_SOURCE_DIR}/src/full_game.rl)
set(UI ${CMAKE_CURRENT_SOURCE_DIR}/src/game_ui.rl)
set(SRC ${CMAKE_CURRENT_SOURCE_DIR}/src)
set(CHECKS --emit-precondition-checks --emit-bound-checks)

rlc(python_wrapper
	OPTIMIZE
	PYTHON skirmish.py
	INPUT ${RULES}
	# what rlc-learn and rlc-play need
	ENTRIES learn
	EXTRA_ARGS ${CHECKS}
)

# what building without a target makes, beside the documentation
add_custom_target(game ALL)
add_dependencies(game python_wrapper)

# plays legal actions, as the bytes of its input say
rlc(rlc_rules_fuzzer
	OPTIMIZE
	DEBUG_INFO
	FUZZ
	FUZZ_MODE legal
	INPUT ${RULES}
	OUTPUT rules_fuzzer
	EXTRA_ARGS ${CHECKS} --sanitize
)

###########
#   ui    #
###########

# ninja run opens the game in a window, ninja run-preview draws run.png
if (TARGET rlc::pygame)
	rlc_add_pygame(run INPUT ${UI} INCLUDES ${SRC})
	add_dependencies(game run-files)

	find_package(Python3 COMPONENTS Interpreter)
	add_test(NAME ui
		COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/tests/test_ui.py --rlc $<TARGET_FILE:rlc::rlc>)
endif()

# ninja web writes the game as a web page into web/, which any static web
# server can serve. It needs the linker of LLVM for WebAssembly, which is in the
# package lld.
set(WASM_LD_NAMES wasm-ld)
foreach (VERSION RANGE 30 14 -1)
	list(APPEND WASM_LD_NAMES wasm-ld-${VERSION})
endforeach()
find_program(WASM_LD NAMES ${WASM_LD_NAMES})
if (NOT WASM_LD)
	message(STATUS "There is no target web, since wasm-ld is not in PATH. Install lld")
else()
	set(WEB ${CMAKE_CURRENT_BINARY_DIR}/web)
	set(OBJECTS ${CMAKE_CURRENT_BINARY_DIR}/web-objects)
	set(STDLIB ${RLC_PREFIX}/lib/rlc/stdlib)
	file(GLOB_RECURSE RULE_FILES CONFIGURE_DEPENDS ${SRC}/*.rl)

	add_custom_command(OUTPUT ${OBJECTS}/game.o
		COMMAND ${CMAKE_COMMAND} -E make_directory ${OBJECTS}
		COMMAND rlc::rlc ${UI} --entry=learn -i ${SRC} --target wasm32-unknown-emscripten -O2 --compile -o ${OBJECTS}/game.o
		DEPENDS ${RULE_FILES} VERBATIM)
	add_custom_command(OUTPUT ${WEB}/game.js
		COMMAND ${CMAKE_COMMAND} -E make_directory ${WEB}
		COMMAND rlc::rlc ${UI} --entry=learn -i ${SRC} --javascript -o ${WEB}/game.js
		DEPENDS ${RULE_FILES} VERBATIM)
	add_custom_command(OUTPUT ${WEB}/ui.mjs
		COMMAND ${CMAKE_COMMAND} -E make_directory ${WEB}
		COMMAND rlc::rlc ${UI} -i ${SRC} --interpret=canvas -o ${WEB}/ui.mjs
		DEPENDS ${RULE_FILES} VERBATIM)
	# what is undefined is given by module.mjs
	add_custom_command(OUTPUT ${WEB}/module.wasm
		COMMAND ${CMAKE_COMMAND} -E make_directory ${WEB}
		COMMAND ${WASM_LD} ${OBJECTS}/game.o -o ${WEB}/module.wasm --no-entry --export-all
			--allow-undefined --stack-first -z stack-size=8388608 --max-memory=2147483648 -O2
		DEPENDS ${OBJECTS}/game.o VERBATIM)
	set(PAGE ${CMAKE_CURRENT_SOURCE_DIR}/web/index.html ${CMAKE_CURRENT_SOURCE_DIR}/web/module.mjs
		${STDLIB}/ui/canvas/base.mjs)
	add_custom_command(OUTPUT ${WEB}/index.html ${WEB}/module.mjs ${WEB}/base.mjs
		COMMAND ${CMAKE_COMMAND} -E make_directory ${WEB}
		COMMAND ${CMAKE_COMMAND} -E copy ${PAGE} ${WEB}
		DEPENDS ${PAGE} VERBATIM)
	add_custom_target(web DEPENDS
		${WEB}/index.html ${WEB}/base.mjs ${WEB}/ui.mjs ${WEB}/game.js ${WEB}/module.mjs ${WEB}/module.wasm)
endif()

###########
#   doc   #
###########

find_program(RLC_DOC rlc-doc HINTS ${RLC_PREFIX}/bin)

function(gen_doc file)
	add_custom_command(OUTPUT ${CMAKE_CURRENT_SOURCE_DIR}/doc/${file}.html
		COMMAND ${CMAKE_COMMAND} -E make_directory ${CMAKE_CURRENT_SOURCE_DIR}/doc
		COMMAND ${RLC_DOC} ${SRC}/${file}.rl -o ${CMAKE_CURRENT_SOURCE_DIR}/doc/${file}.html
		DEPENDS ${SRC}/${file}.rl)
	add_custom_target(${file}_doc ALL DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/doc/${file}.html)
endfunction()

if (RLC_DOC)
	gen_doc(board)
	gen_doc(units)
	gen_doc(rules)
	gen_doc(stats)
	gen_doc(weapons)
	gen_doc(vector2d)
endif()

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

	find_package(Python3 COMPONENTS Interpreter)
	add_test(NAME ui
		COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/tests/test_ui.py --rlc $<TARGET_FILE:rlc::rlc>)
endif()

# ninja web writes the game as a web page into web/, which any static web
# server can serve. It needs emcc.
find_program(EMCC emcc)
if (EMCC)
	set(WEB ${CMAKE_CURRENT_BINARY_DIR}/web)
	set(OBJECTS ${CMAKE_CURRENT_BINARY_DIR}/web-objects)
	set(STDLIB ${RLC_PREFIX}/lib/rlc/stdlib)
	file(GLOB RULE_FILES CONFIGURE_DEPENDS ${SRC}/*.rl)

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
	add_custom_command(OUTPUT ${WEB}/module.mjs ${WEB}/module.wasm
		COMMAND ${EMCC} ${OBJECTS}/game.o ${RLC_INCLUDE_DIR}/rlc/runtime/Runtime.c -I ${RLC_INCLUDE_DIR}
			-O2 -o ${WEB}/module.mjs -sMODULARIZE -sSTACK_SIZE=8MB -sEXPORT_ES6 -sALLOW_MEMORY_GROWTH
			-sEXPORT_ALL -Wl,--export-all -sEXPORTED_FUNCTIONS=_malloc,_free -sEXPORTED_RUNTIME_METHODS=HEAPU8
		DEPENDS ${OBJECTS}/game.o VERBATIM)
	add_custom_command(OUTPUT ${WEB}/index.html ${WEB}/base.mjs
		COMMAND ${CMAKE_COMMAND} -E copy ${CMAKE_CURRENT_SOURCE_DIR}/web/index.html ${STDLIB}/ui/canvas/base.mjs ${WEB}
		DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/web/index.html ${STDLIB}/ui/canvas/base.mjs VERBATIM)
	add_custom_target(web DEPENDS
		${WEB}/index.html ${WEB}/base.mjs ${WEB}/ui.mjs ${WEB}/game.js ${WEB}/module.mjs)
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

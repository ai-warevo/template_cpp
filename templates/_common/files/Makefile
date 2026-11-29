VERSION ?= 0.0.1
PRESET  ?= gcc-15-debug

CLANG_FORMAT ?= clang-format-18
LINT_PRESET  ?= clang18-libcxx-debug
CLANG_TIDY   ?= clang-tidy-18
CLANG_TIDY_WARNINGS_AS_ERRORS ?= --warnings-as-errors='*'

COVERAGE_PRESET ?= gcc-15-coverage
COVERAGE_GCOV   ?= gcov-15
COVERAGE_XML    ?= coverage.xml
COVERAGE_HTML   ?= htmlcov
GCOVR_FILTERS   ?= src include tests
GCOVR_EXCLUDES  ?= _deps examples
GCOVR_OPTS      ?= --gcov-ignore-errors=no_working_dir_found --exclude-unreachable-branches --exclude-throw-branches --print-summary

ASAN_PRESET ?= gcc-15-asan
TSAN_PRESET ?= gcc-15-tsan
TSAN_SETARCH ?= setarch $$(uname -m) -R

CPP_EXTS      := cpp cxx c hpp hxx h
CPP_FIND_ARGS := $(patsubst %,-o -name '*.%',$(CPP_EXTS))
CPP_EXT_REGEX := \.($(subst $(eval) ,|,$(CPP_EXTS)))$$
SRC_EXTS      := cpp cxx c

CPP_FILES        = $(shell find src include tests examples -type f \( -false $(CPP_FIND_ARGS) \) 2>/dev/null)
STAGED_CPP_FILES = $(shell git diff --cached --name-only --diff-filter=ACMR 2>/dev/null | grep -E '$(CPP_EXT_REGEX)' || true)
CPP_SOURCE_FILES = $(shell find src -type f \( -false $(patsubst %,-o -name '*.%',$(SRC_EXTS)) \) 2>/dev/null)

.PHONY: help format format-staged lint lint-staged build test asan tsan coverage clean

help:
	@echo "C++23 project (default PRESET=$(PRESET))"
	@echo ""
	@echo "Targets:"
	@echo "  make format         Format all C/C++ files with clang-format"
	@echo "  make format-staged  Format staged C/C++ files and re-add them"
	@echo "  make lint           Run clang-format check and clang-tidy"
	@echo "  make lint-staged    Run lint checks on staged C/C++ files"
	@echo "  make build          Configure and build (uses PRESET)"
	@echo "  make test           Run ctest (uses PRESET)"
	@echo "  make asan           Build and test with ASan + UBSan"
	@echo "  make tsan           Build and test with TSan"
	@echo "  make coverage       Build, test, and generate XML/HTML coverage"
	@echo "  make clean          Remove build/ and coverage output"

format:
	@if [ -n "$(CPP_FILES)" ]; then $(CLANG_FORMAT) -i $(CPP_FILES); fi

format-staged:
	@if [ -n "$(STAGED_CPP_FILES)" ]; then \
		$(CLANG_FORMAT) -i $(STAGED_CPP_FILES); \
		git add $(STAGED_CPP_FILES); \
	else \
		echo "No staged C/C++ files to format"; \
	fi

lint:
	@if ! command -v $(CLANG_FORMAT) >/dev/null 2>&1 || ! command -v $(CLANG_TIDY) >/dev/null 2>&1; then \
		echo "SKIP: lint tools not found"; \
		exit 0; \
	fi; \
	if [ ! -f "build/$(LINT_PRESET)/compile_commands.json" ]; then \
		cmake --preset $(LINT_PRESET); \
	fi; \
	if [ -n "$(CPP_FILES)" ]; then $(CLANG_FORMAT) --dry-run --Werror $(CPP_FILES); fi; \
	if [ -n "$(CPP_SOURCE_FILES)" ]; then \
		$(CLANG_TIDY) -p build/$(LINT_PRESET) $(CLANG_TIDY_WARNINGS_AS_ERRORS) $(CPP_SOURCE_FILES); \
	else \
		echo "OK (no source files to lint)"; \
	fi

lint-staged:
	@STAGED="$$(git diff --cached --name-only --diff-filter=ACMR 2>/dev/null | grep -E '$(CPP_EXT_REGEX)' || true)"; \
	if [ -n "$$STAGED" ]; then \
		$(CLANG_FORMAT) --dry-run --Werror $$STAGED; \
		if [ ! -f "build/$(LINT_PRESET)/compile_commands.json" ]; then cmake --preset $(LINT_PRESET); fi; \
		STAGED_SRC=$$(echo "$$STAGED" | tr ' ' '\n' | grep -E '\.(cpp|cxx|c)$$' || true); \
		if [ -n "$$STAGED_SRC" ]; then $(CLANG_TIDY) -p build/$(LINT_PRESET) $(CLANG_TIDY_WARNINGS_AS_ERRORS) $$STAGED_SRC; fi; \
	else \
		echo "No staged C/C++ files to lint"; \
	fi

build:
	cmake --preset $(PRESET)
	cmake --build --preset $(PRESET) --parallel

test:
	ctest --preset $(PRESET) --output-on-failure

asan:
	$(MAKE) build PRESET=$(ASAN_PRESET)
	$(MAKE) test PRESET=$(ASAN_PRESET)

tsan:
	$(MAKE) build PRESET=$(TSAN_PRESET)
	@if command -v setarch >/dev/null 2>&1; then \
		$(TSAN_SETARCH) $(MAKE) test PRESET=$(TSAN_PRESET); \
	else \
		$(MAKE) test PRESET=$(TSAN_PRESET); \
	fi

coverage:
	@if ! command -v gcovr >/dev/null 2>&1; then echo "ERROR: gcovr not found"; exit 1; fi
	$(MAKE) build PRESET=$(COVERAGE_PRESET)
	$(MAKE) test PRESET=$(COVERAGE_PRESET)
	@GCOV_CMD=$(COVERAGE_GCOV); \
	if ! command -v $$GCOV_CMD >/dev/null 2>&1; then echo "ERROR: $$GCOV_CMD not found"; exit 1; fi; \
	mkdir -p $(COVERAGE_HTML); \
	set -f; \
	FILTER_ARGS=""; \
	for d in $(GCOVR_FILTERS); do FILTER_ARGS="$$FILTER_ARGS --filter $$(pwd)/$$d/"; done; \
	EXCLUDE_ARGS=""; \
	for d in $(GCOVR_EXCLUDES); do EXCLUDE_ARGS="$$EXCLUDE_ARGS --exclude .*/$$d/.*"; done; \
	gcovr -r . build/$(COVERAGE_PRESET) --gcov-executable $$GCOV_CMD \
		$$FILTER_ARGS $$EXCLUDE_ARGS $(GCOVR_OPTS) \
		--xml $(COVERAGE_XML) --html-details $(COVERAGE_HTML)/index.html

clean:
	rm -rf build $(COVERAGE_HTML) $(COVERAGE_XML)

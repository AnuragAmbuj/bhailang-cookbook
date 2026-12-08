# Bhailang Cookbook
#
# Builds every project with the bhaic compiler. bhaic uses fixed temporary
# file names, so compilation is deliberately serial (.NOTPARALLEL).
#
#   make                 # build every project into build/
#   make test            # build + run the cookbook end-to-end suite
#   BHAIC=/path/to/bhaic make
#
# If bhaic is not on PATH the default points at the sibling language checkout
# used to develop this cookbook.

BHAIC ?= $(shell command -v bhaic 2>/dev/null || echo ../../HerdrWorkspace/checkrubix/bhailang/bhaic)

BUILD := build
PROJECTS := \
	01_calculator \
	02_log_analyzer \
	03_json_lint \
	04_http_client \
	05_http_server \
	06_rest_todo \
	07_udp_metrics \
	08_csv_to_json \
	09_dns_stub

BINS := $(addprefix $(BUILD)/,$(PROJECTS))

.PHONY: all test clean list
.NOTPARALLEL:

all: $(BINS)

$(BUILD)/%: projects/%/main.bhai | $(BUILD)
	$(BHAIC) $< -o $@

$(BUILD):
	mkdir -p $(BUILD)

test: all
	BHAIC="$(BHAIC)" ./run-tests.sh

list:
	@printf '%s\n' $(PROJECTS)

clean:
	rm -rf $(BUILD) .__bhaic_tmp.* out.s a.out

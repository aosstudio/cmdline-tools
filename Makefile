PYTHON ?= python3
BUILD_COMMON_PYTHON := $(abspath build-common/python)
export PYTHON
export PYTHONPATH := $(BUILD_COMMON_PYTHON)$(if $(PYTHONPATH),:$(PYTHONPATH))
export PYTHONDONTWRITEBYTECODE := 1

ifeq ($(shell uname -s),Darwin)
BUILD_LOCK := lockf -k out/build.lock
else
BUILD_LOCK := flock out/build.lock
endif

.PHONY: check fetch build verify package-name

check: check-scripts
	$(PYTHON) -m json.tool locks/inputs.json >/dev/null

package-name:
	@$(PYTHON) scripts/build.py --package-name

fetch:
	mkdir -p out
	$(BUILD_LOCK) $(PYTHON) scripts/inputs.py

build:
	mkdir -p out
	$(BUILD_LOCK) $(PYTHON) scripts/build.py $(if $(BASE_PACKAGE),--base-package "$(BASE_PACKAGE)")

verify:
	$(BUILD_LOCK) $(PYTHON) scripts/verify.py $(if $(VERIFY_HOST),--host "$(VERIFY_HOST)")

check-scripts: export MYPYPATH := $(BUILD_COMMON_PYTHON)$(if $(MYPYPATH),:$(MYPYPATH))
include build-common/mk/check.mk

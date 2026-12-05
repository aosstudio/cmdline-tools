PYTHON ?= python3
BUILD_COMMON_PYTHON := $(abspath build-common/python)
export PYTHON
export PYTHONPATH := $(BUILD_COMMON_PYTHON)$(if $(PYTHONPATH),:$(PYTHONPATH))
export PYTHONDONTWRITEBYTECODE := 1

.PHONY: check fetch build verify package-name

check: check-scripts
	$(PYTHON) -m json.tool locks/inputs.json >/dev/null

package-name:
	@$(PYTHON) scripts/build.py --package-name

fetch:
	mkdir -p out
	flock out/build.lock $(PYTHON) scripts/inputs.py

build:
	mkdir -p out
	flock out/build.lock $(PYTHON) scripts/build.py $(if $(BASE_PACKAGE),--base-package "$(BASE_PACKAGE)")

verify:
	flock out/build.lock $(PYTHON) scripts/verify.py

check-scripts: export MYPYPATH := $(BUILD_COMMON_PYTHON)$(if $(MYPYPATH),:$(MYPYPATH))
include build-common/mk/check.mk

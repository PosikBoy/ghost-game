PYTHON ?= $(shell command -v python3.11 || command -v python3)
export PATH := $(CURDIR)/.venv/bin:$(PATH)

.PHONY: setup lint format unit functional smoke build test screenshots update-screenshots check
.NOTPARALLEL:

check: lint test
	.venv/bin/python tools/quality.py screenshots --imported

setup:
	"$(PYTHON)" -m venv .venv
	.venv/bin/python -m pip install -r tools/requirements.txt

lint format unit functional smoke build test screenshots update-screenshots:
	@test -x .venv/bin/python || (echo "Run make setup first" && exit 1)
	.venv/bin/python tools/quality.py $@

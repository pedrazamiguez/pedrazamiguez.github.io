.PHONY: help setup build build-all doctor link-tracker

GDRIVE_TRACKER_DIR := $(HOME)/My Drive/job-applications
TRACKER_LINK := applications

help: ## Show available commands
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

setup: ## Set up Python .venv and Playwright Chromium for CV builds
	python3 -m venv .venv
	.venv/bin/pip install -r requirements.txt
	.venv/bin/playwright install chromium

build: ## Compile master CV (index.html + CV_andres_pedraza_miguez.pdf)
	python3 scripts/build_cv.py

build-all: ## Compile master CV and all tailored CVs
	python3 scripts/build_cv.py --all

link-tracker: ## Symlink private applications folder from Google Drive
	@if [ ! -d "$(GDRIVE_TRACKER_DIR)" ]; then \
		echo "✗ Google Drive folder not found: $(GDRIVE_TRACKER_DIR)"; \
		echo "  Ensure Google Drive Desktop is running and synced."; \
		exit 1; \
	fi
	@if [ -L "$(TRACKER_LINK)" ]; then \
		echo "✓ $(TRACKER_LINK) is already symlinked -> $$(readlink "$(TRACKER_LINK)")"; \
	elif [ -e "$(TRACKER_LINK)" ]; then \
		echo "✗ $(TRACKER_LINK) already exists as a regular file/directory. Move its contents to '$(GDRIVE_TRACKER_DIR)' first."; \
		exit 1; \
	else \
		ln -s "$(GDRIVE_TRACKER_DIR)" "$(TRACKER_LINK)"; \
		echo "✓ Linked $(TRACKER_LINK) -> $(GDRIVE_TRACKER_DIR)"; \
	fi

doctor: ## Check local environment, CV build dependencies, and Google Drive tracker link
	@status=0; \
	echo "Running workspace doctor..."; \
	echo ""; \
	if [ -x ".venv/bin/python" ] && .venv/bin/python -c "import markdown, playwright" 2>/dev/null; then \
		echo "✓ Python .venv & CV compiler dependencies installed"; \
	else \
		echo "✗ Missing .venv or dependencies (run: make setup)"; \
		status=1; \
	fi; \
	if [ -L "$(TRACKER_LINK)" ]; then \
		target="$$(readlink "$(TRACKER_LINK)")"; \
		if [ "$$target" = "$(GDRIVE_TRACKER_DIR)" ] && [ -d "$(TRACKER_LINK)" ]; then \
			echo "✓ Private tracker linked to Google Drive ($$target)"; \
		else \
			echo "✗ $(TRACKER_LINK) symlink is broken or unexpected (points to: $$target)"; \
			echo "  Expected: $(GDRIVE_TRACKER_DIR)"; \
			status=1; \
		fi; \
	elif [ -d "$(TRACKER_LINK)" ]; then \
		echo "⚠ $(TRACKER_LINK) is a local folder (NOT linked to Google Drive)"; \
		echo "  Move contents to '$(GDRIVE_TRACKER_DIR)' and run: make link-tracker"; \
		status=1; \
	else \
		echo "✗ $(TRACKER_LINK) not found (run: make link-tracker)"; \
		status=1; \
	fi; \
	if git check-ignore -q "$(TRACKER_LINK)"; then \
		echo "✓ $(TRACKER_LINK) is strictly ignored by Git"; \
	else \
		echo "✗ WARNING: $(TRACKER_LINK) is NOT ignored by Git! Check .gitignore"; \
		status=1; \
	fi; \
	echo ""; \
	if [ $$status -eq 0 ]; then \
		echo "All checks passed."; \
	else \
		echo "One or more checks need attention."; \
		exit $$status; \
	fi

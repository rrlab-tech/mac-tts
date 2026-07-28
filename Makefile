.PHONY: build install clean test

# Build tts_pipe binary
build:
	swiftc -o tts_pipe tts_pipe.swift -framework AVFoundation
	@echo "Built tts_pipe ($(shell ls -lh tts_pipe | awk '{print $$5}'))"

# Install to /usr/local/bin (requires sudo)
install: build
	sudo cp tts_pipe /usr/local/bin/tts_pipe
	sudo chmod 755 /usr/local/bin/tts_pipe
	@echo "Installed to /usr/local/bin/tts_pipe"

# Uninstall
uninstall:
	sudo rm -f /usr/local/bin/tts_pipe
	@echo "Uninstalled"

# Quick smoke test
test: build
	@echo "Running smoke test..."
	@./tts_pipe --stdin com.apple.voice.compact.zh-CN.Tingting 0.5 < /dev/null 2>&1 | head -c 100 > /dev/null && echo "PASS" || echo "FAIL"

# Clean build artifacts
clean:
	rm -f tts_pipe
	rm -rf rrtts/.dart_tool rrtts/build rrtts/pubspec.lock

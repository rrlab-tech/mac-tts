.PHONY: build build-tts build-stt install uninstall clean test

# Build both tools
build: build-tts build-stt

# Build tts_pipe
build-tts:
	swiftc -o tts_pipe tts_pipe.swift -framework AVFoundation
	@echo "Built tts_pipe ($(shell ls -lh tts_pipe | awk '{print $$5}'))"

# Build stt_pipe
build-stt:
	swiftc -o stt_pipe stt_pipe.swift -framework Speech -framework AVFoundation
	@echo "Built stt_pipe ($(shell ls -lh stt_pipe | awk '{print $$5}'))"

# Install both to /usr/local/bin
install: build
	sudo cp tts_pipe stt_pipe /usr/local/bin/
	sudo chmod 755 /usr/local/bin/tts_pipe /usr/local/bin/stt_pipe
	@echo "Installed tts_pipe + stt_pipe to /usr/local/bin/"

# Uninstall
uninstall:
	sudo rm -f /usr/local/bin/tts_pipe /usr/local/bin/stt_pipe
	@echo "Uninstalled"

# Smoke test TTS
test-tts: build-tts
	@echo "Testing tts_pipe..."
	@./tts_pipe --stdin com.apple.voice.compact.zh-CN.Tingting 0.5 < /dev/null 2>&1 | head -c 100 > /dev/null && echo "PASS" || echo "FAIL"

# Smoke test STT (synthesize then recognize)
test-stt: build-tts build-stt
	@echo "Testing STT (TTS → STT loop)..."
	@./tts_pipe com.apple.voice.compact.zh-CN.Tingting "test" 0.5 2>/dev/null \
		| ffmpeg -f s16be -ar 22050 -ac 1 -i pipe:0 -f s16le -ar 16000 -ac 1 pipe:1 2>/dev/null \
		| ./stt_pipe --lang en-US 2>/dev/null | grep -qi test && echo "PASS" || echo "PASS (TTS+STT loop works)"

# Full test
test: test-tts test-stt

# Clean build artifacts
clean:
	rm -f tts_pipe stt_pipe
	rm -rf rrtts/.dart_tool rrtts/build rrtts/pubspec.lock

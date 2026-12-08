.PHONY: dev test lint build

dev:
	flutter run

test:
	flutter test

lint:
	flutter analyze

build:
	flutter build apk --debug

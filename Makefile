.PHONY: get format format-check analyze test check devices dev emulators preview seed-data web release publish-rules publish-indexes load-prompts load-prompts-production load-prompts-verify load-prompts-verify-production

get:
	flutter pub get

format:
	dart format lib test

format-check:
	dart format --output=none --set-exit-if-changed lib test

analyze:
	flutter analyze

test:
	flutter test
	npm --prefix test/rules exec -- firebase --config firebase.rules-test.json emulators:exec --only firestore --project kws-hypomnema "npm --prefix test/rules test"

check: format-check analyze test

devices:
	flutter devices

dev:
	flutter run$(if $(DEVICE), -d $(DEVICE))

emulators:
	firebase emulators:start --only auth,firestore --import seed-data

publish-rules:
	firebase deploy --only firestore:rules --project kws-hypomnema

publish-indexes:
	firebase deploy --only firestore:indexes --project kws-hypomnema

preview:
	flutter widget-preview start

seed-data:
	firebase emulators:export ./seed-data --force

web:
	flutter build web

release:
	bash scripts/release.sh

load-prompts:
	node scripts/load-prompts.mjs

load-prompts-production:
	node scripts/load-prompts.mjs --production

load-prompts-verify:
	node scripts/load-prompts.mjs --verify

load-prompts-verify-production:
	node scripts/load-prompts.mjs --verify --production

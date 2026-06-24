#!/bin/bash
set -e

echo "🔧 Applying dependency overrides..."

# Fix pubspec.yaml - add overrides if they don't exist
if ! grep -q "dependency_overrides:" pubspec.yaml; then
    echo -e "\n\ndependency_overrides:\n  device_info_plus: 13.1.0\n  win32_registry: 1.1.5\n  win32: 5.5.0\n  sqflite_common: 2.5.4\n  ffi: 2.1.0" >> pubspec.yaml
else
    echo "⚠️  dependency_overrides already exists - please add manually if needed"
fi

echo "🧹 Cleaning..."
flutter clean
rm -rf pubspec.lock .dart_tool/

echo "📦 Getting packages with overrides..."
flutter pub get

echo "🔧 Fixing stacktrace error..."
cd ../../security-monitoring-bridge/apps/mobile-sdk/
sed -i '' 's/stackTrace: StackTrace.current,/stackTrace: StackTrace.current.toString(),/g' lib/src/error_monitoring_service.dart || true
cd - > /dev/null

echo "🍎 Rebuilding iOS dependencies..."
cd ios
rm -rf Pods Podfile.lock
pod install --repo-update
cd ..

echo "✅ Final build..."
flutter clean
flutter pub get
flutter run

echo "🎉 Complete! If the build still fails, run: flutter run --verbose"

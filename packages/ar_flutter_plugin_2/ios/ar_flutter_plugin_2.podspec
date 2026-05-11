#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint ar_flutter_plugin_2.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'ar_flutter_plugin_2'
  s.version          = '0.6.2'
  s.summary          = 'A Flutter plugin for shared AR experiences.'
  s.description      = <<-DESC
A Flutter plugin for shared AR experiences supporting Android and iOS.
                       DESC
  s.homepage         = 'https://uhg0.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Hugo Lefèvre' => 'contact@uhg0.com' }
  s.source           = { :path => '.' }
  s.source_files = 'Classes/**/*'
  s.dependency 'Flutter'
  s.dependency 'GLTFSceneKit'
  s.dependency 'SwiftJWT'
  s.static_framework = true
  # ARCoreNanoPbUpdated pinned Firebase/RemoteConfig ~> 11.2 and conflicted with FlutterFire /
  # firebase_core (Firebase iOS SDK 12.x). Official ARCore 1.54+ declares RemoteConfig ">= 11.0".
  # If nanopb conflicts reappear vs Firebase, revisit ARCoreNanoPbUpdated or Google's release notes.
  s.dependency 'ARCore/CloudAnchors', '~> 1.54.0'
  s.platform = :ios, '13.0'


  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end

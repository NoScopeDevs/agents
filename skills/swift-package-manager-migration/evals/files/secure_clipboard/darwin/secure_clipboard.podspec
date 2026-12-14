Pod::Spec.new do |s|
  s.name                = 'secure_clipboard'
  s.version             = '0.9.0'
  s.summary             = 'Copy sensitive text to the clipboard with an expiry.'
  s.homepage            = 'https://github.com/example/secure_clipboard'
  s.license             = { :file => '../LICENSE' }
  s.author              = { 'Secure Clipboard Authors' => 'dev@example.com' }
  s.source              = { :path => '.' }
  s.source_files        = 'Classes/**/*.{h,m}'
  s.public_header_files = 'Classes/**/*.h'
  s.ios.dependency 'Flutter'
  s.osx.dependency 'FlutterMacOS'
  s.ios.deployment_target = '13.0'
  s.osx.deployment_target = '10.15'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end

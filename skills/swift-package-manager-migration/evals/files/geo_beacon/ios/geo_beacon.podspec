Pod::Spec.new do |s|
  s.name             = 'geo_beacon'
  s.version          = '1.4.2'
  s.summary          = 'Scan for nearby BLE beacons and report their distance.'
  s.homepage         = 'https://github.com/example/geo_beacon'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Geo Beacon Authors' => 'dev@example.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*.swift'
  s.resource_bundles = {
    'geo_beacon_privacy' => ['Resources/PrivacyInfo.xcprivacy'],
    'geo_beacon_assets' => ['Assets/regions.json'],
  }
  s.dependency 'Flutter'
  s.platform         = :ios, '13.0'
  s.swift_version    = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end

Pod::Spec.new do |s|
  s.name             = 'neolabs_flutter'
  s.version          = '0.1.0'
  s.summary          = 'Native macOS parts of the shared NeoLabs Flutter library.'
  s.homepage         = 'https://github.com/NeoLabs-Systems/neolabs-flutter'
  s.license          = { :file => '../LICENSE' }
  s.author           = 'NeoLabs'
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'FlutterMacOS'
  s.platform         = :osx, '10.15'
  s.swift_version    = '5.0'
end

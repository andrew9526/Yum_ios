platform :ios, '16.0'

target 'Yum' do
  use_frameworks!

  # Firebase - essentials only
  pod 'Firebase/Auth'
  pod 'Firebase/Firestore'
  
  # Google Sign-In
  pod 'GoogleSignIn', '~> 7.0'

  target 'YumTests' do
    inherit! :search_paths
  end

  target 'YumUITests' do
  end
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.0'
      config.build_settings['ENABLE_USER_SCRIPT_SANDBOXING'] = 'NO'
    end
  end
end

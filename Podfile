minimum_ios = '15.0'
platform :ios, minimum_ios

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      settings = config.build_settings
      if settings['IPHONEOS_DEPLOYMENT_TARGET'].to_f < minimum_ios.to_f
        settings['IPHONEOS_DEPLOYMENT_TARGET'] = minimum_ios
      end
    end
  end
end

target 'PhotoBook' do
  use_frameworks!

  pod 'RxCocoa', '~> 5.0.0'
  pod 'RxSwift', '~> 5.0.0'
  pod 'RxSwiftExt'
  
  # TEMPORARY - Change to cocoapod format before merging to master.
  pod 'Parallaxer/RxSwift',
    :git => 'https://github.com/Parallaxer/Parallaxer.git',
    :branch => 'combine'
end

target 'PhotoBook-SwiftUI' do
  use_frameworks!
  
  # TEMPORARY - Change to cocoapod format before merging to master.
  pod 'Parallaxer/Combine',
    :git => 'https://github.com/Parallaxer/Parallaxer.git',
    :branch => 'combine'
end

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

  # TEMPORARY - Change to cocoapod format before merging to master.
  pod 'Parallaxer/RxSwift',
    :git => 'https://github.com/Parallaxer/Parallaxer.git',
    :branch => 'combine'
end

['PhotoBook-SwiftUI', 'PhotoBook-Iris'].each do |app|
  target app do
    use_frameworks!

    pod 'Parallaxer/Combine',
      :git => 'https://github.com/Parallaxer/Parallaxer.git',
      :branch => 'combine'
  end
end

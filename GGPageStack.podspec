#
# Be sure to run `pod lib lint GGPageStack.podspec' to ensure this is a
# valid spec before submitting.
#
# Any lines starting with a # are optional, but their use is encouraged
# To learn more about a Podspec see https://guides.cocoapods.org/syntax/podspec.html
#

Pod::Spec.new do |s|
  s.name             = 'GGPageStack'
  s.version          = '1.0.0'
  s.summary          = 'GGPageStack，轻量页面栈操作组件，管理push/present页面回溯，无router，适配多Scene、iPad分屏'

# This description is used to generate tags and improve search results.
#   * Think: What does it do? Why did you write it? What is the focus?
#   * Try to keep it short, snappy and to the point.
#   * Write the description between the DESC delimiters below.
#   * Finally, don't worry about the indent, CocoaPods strips it!

  s.description      = <<-DESC
  GGPageStack 是轻量页面栈组件，负责页面入栈、出栈、栈内搜寻回溯，
  只遍历navigationController.viewControllers + presentedViewController链路，
  支持按类名、自定义identifier回退页面，兼容OC老项目。
                       DESC

  s.homepage         = 'https://github.com/github6022244/GGPageStack'
  # s.screenshots     = 'www.example.com/screenshots_1', 'www.example.com/screenshots_2'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'github6022244' => '1563084860@qq.com' }
  s.source           = { :git => 'https://github.com/github6022244/GGPageStack.git', :tag => s.version.to_s }
  # s.social_media_url = 'https://twitter.com/<TWITTER_USERNAME>'

  s.ios.deployment_target = '15.0'

  s.source_files = 'GGPageStack/Classes/**/*'
  
  # s.resource_bundles = {
  #   'GGPageStack' => ['GGPageStack/Assets/*.png']
  # }

  # s.public_header_files = 'Pod/Classes/**/*.h'
  s.frameworks = 'UIKit'
  # s.dependency 'AFNetworking', '~> 2.3'
end

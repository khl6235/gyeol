#!/usr/bin/env ruby
# frozen_string_literal: true

require 'fileutils'
require 'xcodeproj'

PROJECT_NAME = 'Gyeol'
PROJECT_PATH = File.expand_path('../Gyeol.xcodeproj', __dir__)
ROOT = File.expand_path('..', __dir__)
APP_ROOT = File.join(ROOT, 'ios', 'GyeolApp')

swift_sources = Dir.glob(File.join(APP_ROOT, '**', '*.swift')).sort

abort('No iOS swift source files found under ios/GyeolApp') if swift_sources.empty?

FileUtils.rm_rf(PROJECT_PATH)
project = Xcodeproj::Project.new(PROJECT_PATH)

project.root_object.attributes['LastSwiftUpdateCheck'] = '1600'
project.root_object.attributes['LastUpgradeCheck'] = '1600'

app_target = project.new_target(:application, PROJECT_NAME, :ios, '17.0')
app_target.product_reference.name = "#{PROJECT_NAME}.app"

main_group = project.main_group
ios_group = main_group.find_subpath('ios', true)
ios_group.set_source_tree('SOURCE_ROOT')
app_group = ios_group.find_subpath('GyeolApp', true)

groups_by_folder = {}

def group_for_file(root_group, full_path, app_root, groups_by_folder)
  relative = full_path.sub(app_root + '/', '')
  folder = File.dirname(relative)
  return root_group if folder == '.'

  groups_by_folder[folder] ||= begin
    current = root_group
    path_acc = []
    folder.split('/').each do |part|
      path_acc << part
      key = path_acc.join('/')
      groups_by_folder[key] ||= current.find_subpath(part, true)
      current = groups_by_folder[key]
    end
    current
  end
end

swift_sources.each do |file|
  group = group_for_file(app_group, file, APP_ROOT, groups_by_folder)
  relative_path = Pathname.new(file).relative_path_from(Pathname.new(ROOT)).to_s
  file_ref = group.new_file(relative_path)
  app_target.add_file_references([file_ref])
end

# Add SQLite3 system library for import SQLite3 linkage.
sqlite_ref = project.frameworks_group.new_file('usr/lib/libsqlite3.tbd', 'SDKROOT')
app_target.frameworks_build_phase.add_file_reference(sqlite_ref)

# Local Swift package reference to this repository's Package.swift
package_ref = project.new(Xcodeproj::Project::Object::XCLocalSwiftPackageReference)
package_ref.path = '.'
project.root_object.package_references << package_ref

product_dependency = project.new(Xcodeproj::Project::Object::XCSwiftPackageProductDependency)
product_dependency.product_name = 'GyeolCore'
product_dependency.package = package_ref
app_target.package_product_dependencies << product_dependency

package_build_file = project.new(Xcodeproj::Project::Object::PBXBuildFile)
package_build_file.product_ref = product_dependency
app_target.frameworks_build_phase.files << package_build_file

app_target.build_configurations.each do |config|
  config.build_settings['PRODUCT_NAME'] = '$(TARGET_NAME)'
  config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.gyeol.app'
  config.build_settings['INFOPLIST_FILE'] = 'ios/GyeolApp/App/Info.plist'
  config.build_settings['SWIFT_VERSION'] = '5.0'
  config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
  config.build_settings['TARGETED_DEVICE_FAMILY'] = '1,2'
  config.build_settings['CODE_SIGN_STYLE'] = 'Automatic'
  config.build_settings['DEVELOPMENT_ASSET_PATHS'] = '"ios/GyeolApp/Preview Content"'
  config.build_settings['ENABLE_PREVIEWS'] = 'YES'
  config.build_settings['GENERATE_INFOPLIST_FILE'] = 'NO'
end

project.save
puts "Generated: #{PROJECT_PATH}"

require 'fileutils'
require 'tmpdir'

# Pulsar reads HOME when it loads, and the specs empty ~/.pulsar/tmp.
home = Dir.mktmpdir('pulsar-specs')
ENV['HOME'] = home

RSpec.configure do |config|
  config.after(:suite) { FileUtils.rm_rf(home) }
end

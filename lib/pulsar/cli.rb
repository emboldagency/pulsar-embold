if ENV['COVERAGE']
  ENV['FEATURE_TESTS'] = 'true'
  require_relative '../../spec/support/coverage_setup'
end

module Pulsar
  class CLI < Thor
    map %w[--version -v] => :__print_version

    def self.exit_on_failure?
      true
    end

    class_option :verbose, type: :boolean, aliases: '-V', desc: 'Echo Rake/FileUtils commands'

    desc 'install [DIRECTORY]', 'Install initial repository in DIRECTORY'
    long_desc <<-LONGDESC
      `pulsar install` will install the initial pulsar repository in the
      current working directory.

      You can optionally specify a second parameter, which will be the
      destination directory in which to install the repository.
    LONGDESC
    def install(directory = './pulsar-conf')
      set_verbosity
      result = Pulsar::Install.call(directory: directory)

      if result.success?
        puts 'Successfully created intial repo!'
      else
        puts 'Failed to create intial repo.'
        puts result.error
        exit 1
      end
    end

    desc 'list', 'List available applications and environments'
    long_desc <<-LONGDESC
      `pulsar list` will list the applications and environments available in
      the configured pulsar repository.
    LONGDESC
    option :conf_repo, aliases: '-c'
    option :conf_branch, aliases: '-b'
    def list
      set_verbosity
      load_config
      result = Pulsar::List.call(
        repository: load_option_or_env!(:conf_repo),
        branch: load_option_or_env(:conf_branch),
      )

      if result.success?
        result.applications.each do |app, stages|
          puts "#{app}: #{stages.join(', ')}"
        end
      else
        puts 'Failed to list application and environments.'
        puts result.error
        exit 1
      end
    end

    desc 'deploy APPLICATION ENVIRONMENT', 'Run Capistrano to deploy APPLICATION on ENVIRONMENT'
    long_desc <<-LONGDESC
      `pulsar deploy APPLICATION ENVIRONMENT` will generate the configuration for the
      specified APPLICATION on ENVIRONMENT from the configuration repo and run
      Capistrano on it.
    LONGDESC
    option :conf_repo, aliases: '-c'
    option :conf_branch, aliases: '-b'
    def deploy(application, environment)
      set_verbosity
      load_config
      result = Pulsar::Task.call(
        repository: load_option_or_env!(:conf_repo),
        branch: load_option_or_env(:conf_branch),
        application: application, environment: environment,
        task: 'deploy',
      )

      if result.success?
        puts "Deployed #{Pulsar::AppLabel.for(application)} on #{environment}!"
      else
        puts "Failed to deploy #{Pulsar::AppLabel.for(application)} on #{environment}."
        puts result.error
        exit 1
      end
    end

    desc 'task APPLICATION ENVIRONMENT TASK', 'Run Capistrano task for APPLICATION on ENVIRONMENT'
    option :conf_repo, aliases: '-c'
    option :conf_branch, aliases: '-b'
    def task(application, environment, task)
      set_verbosity
      load_config
      result = Pulsar::Task.call(
        repository: load_option_or_env!(:conf_repo),
        branch: load_option_or_env(:conf_branch),
        application: application, environment: environment,
        task: task,
      )

      if result.success?
        puts "Executed task #{task} for #{Pulsar::AppLabel.for(application)} on #{environment}!"
      else
        puts "Failed to execute task #{task} for #{Pulsar::AppLabel.for(application)} on #{environment}."
        puts result.error
        exit 1
      end
    end

    desc "--version, -v", "print the version"
    def __print_version
      puts Pulsar::VERSION
    end

    private

    def set_verbosity
      return unless options.key?(:verbose)

      Rake::FileUtilsExt.verbose_flag = options[:verbose]
    end

    def load_config
      return if ENV['PULSAR_SKIP_CONFIG_LOAD']
      return unless File.exist?(PULSAR_CONF) && File.stat(PULSAR_CONF).readable?

      Dotenv.load(PULSAR_CONF) # Load configurations for Pulsar
    end

    # Optional sibling of load_option_or_env! — returns nil instead of raising.
    def load_option_or_env(option)
      options[option] || ENV["PULSAR_#{option.upcase}"]
    end

    def load_option_or_env!(option)
      option_name    = "--#{option.to_s.tr!('_', '-')}"
      env_option     = "PULSAR_#{option.upcase}"
      exception_text = "No value provided for required options '#{option_name}'"
      option_value   = options[option] || ENV[env_option]

      if option_value.nil? || option_value.empty?
        fail RequiredArgumentMissingError, exception_text
      end

      option_value
    end
  end
end

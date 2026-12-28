source = File.expand_path('../../lib/pulsar/generators/initial_repo', __dir__)
repo   = File.join(Dir.home, 'conf-repo')
git    = "git -C #{repo} -c user.name=Pulsar -c user.email=pulsar@example.com"

FileUtils.cp_r(source, repo)
system("#{git} init --quiet", exception: true)
system("#{git} add --all", exception: true)
system("#{git} commit --quiet --message 'Initial repo'", exception: true)

# Git serves the local repo for this URL, in this process and its children only.
ENV['GIT_CONFIG_COUNT']   = '1'
ENV['GIT_CONFIG_KEY_0']   = "url.file://#{repo}.insteadOf"
ENV['GIT_CONFIG_VALUE_0'] = 'git@github.com:emboldagency/pulsar-conf-dummy.git'

#!/usr/bin/env zsh

disable log

alias cpu='sysctl -n machdep.cpu.brand_string'
alias battery='pmset -g batt' mem='memory_pressure' macos='sw_vers'
alias mute='osascript -e "set volume output muted true"'
alias unmute='osascript -e "set volume output muted false"'
alias localip='ipconfig getifaddr en0'

alias sys.get.computername='scutil --get ComputerName'
alias sys.get.localhostname='scutil --get LocalHostName'
alias sys.get.hostname='scutil --get HostName'
alias sys.get.dns='scutil --dns' sys.get.proxy='scutil --proxy'
alias sys.get.network.interface='scutil --nwi'
alias sys.pkg.list='pkgutil --pkgs'
alias sys.uti.file='mdls -name kMDItemContentTypeTree'

alias launch.list='launchctl list' launch.getenv='launchctl getenv'
alias launch.load='launchctl load' launch.unload='launchctl unload'
alias launch.start='launchctl start' launch.stop='launchctl stop'

() {
  local core=/System/Library/Frameworks/CoreServices.framework
  local services=$core/Frameworks/LaunchServices.framework
  local spotlight=/.Spotlight-V100/VolumeConfiguration.plist
  local service=com.apple.metadata.mds

  alias lsregister="$services/Support/lsregister"
  alias spotlight.exclusion.show="sudo defaults read $spotlight Exclusions"
  alias spotlight.exclusion.add="sudo defaults write $spotlight Exclusions \
-array-add"
  alias spotlight.indexing.stop="sudo launchctl stop $service"
  alias spotlight.indexing.start="sudo launchctl start $service"
  alias spotlight.indexing.restart="spotlight.indexing.stop && \
spotlight.indexing.start"
}

alias rmdsstore='rm_ds_store'
alias json-plist='json_to_plist' plist-json='plist_to_json'

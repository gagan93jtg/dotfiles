# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your oh-my-zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time oh-my-zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME="agnoster"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(git rails sublime)

source $ZSH/oh-my-zsh.sh

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='mvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch x86_64"

# Set personal aliases, overriding those provided by oh-my-zsh libs,
# plugins, and themes. Aliases can be placed here, though oh-my-zsh
# users are encouraged to define aliases within the ZSH_CUSTOM folder.
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"

alias cb="git rev-parse --abbrev-ref HEAD"
eval "$(rbenv init -)"
export RUBY_YJIT_ENABLE=1
export LDFLAGS="$LDFLAGS -L$HOMEBREW_PREFIX/lib"
export CPPFLAGS="$CPPFLAGS -I$HOMEBREW_PREFIX/include"
export PATH="${HOMEBREW_PREFIX}/opt/openjdk@11/bin:$PATH"
export JAVA_HOME="/Library/Java/JavaVirtualMachines/openjdk-11.jdk/Contents/Home"
alias be="bundle exec"
alias mac="mv ~/Downloads/credentials ~/.aws/credentials"
export LOG_LEVEL=debug
alias test='bundle exec rspec'
alias itest='LOG_LEVEL=info test'

# for branch server
###export RAILS_USE_ADVANCED_SNEAKERS=true
export RAILS_MAX_THREADS=1

# Move alias definition *before* any function and use single quotes
alias relaunch_rails='kill -9 $(ps aux | grep "[p]uma" | awk "{print \$2}") && rails s'


# Dump DB
ddb() {
  echo "Dumping existing Database"
  pg_dump -Fc branch_development -f ~/Desktop/pg.dump
  echo "✅ Dumping completed!"
}

unalias rdb 2>/dev/null
# Restore DB
rdb() {
  echo "Killing connections...."
  psql postgres -c "
    SELECT pg_terminate_backend(pid)
    FROM pg_stat_activity
    WHERE datname in ('branch_development', 'branch_events_development') AND pid <> pg_backend_pid();
  "
  echo "Dropping existing database..."
  psql branch_events_development -c "DROP DATABASE IF EXISTS branch_development;"

  echo "Creating new database..."
  psql branch_events_development -c "CREATE DATABASE branch_development;"

  echo "Restoring from dump..."
  pg_restore -d branch_development ~/Desktop/pg.dump
  # echo "flushall" |  redis-cli

  echo "✅ Restore completed!"
}

export PATH=~/.adaptive/bin/:$PATH
export PATH=~/.adaptive/bin/:$PATH


export PATH="$HOME/.local/bin:$PATH"
export PATH=~/.adaptive/bin/:$PATH

export PATH="/Users/gagan/.local/bin:$PATH"
export PATH=/Users/gagan/.adaptive/bin/:$PATH

alias cdb='cd ~/sources/branch/BranchServer/BranchServer'

# Claude Code: Sonnet main session (uses the advisor agent for hard calls)
alias cs="claude --model sonnet"

# Secrets: not in git. See secrets.zsh.example.
[ -f ~/.secrets.zsh ] && source ~/.secrets.zsh

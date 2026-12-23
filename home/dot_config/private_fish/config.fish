if status is-interactive
    # Commands to run in interactive sessions can go here
end

set -x GPG_TTY (tty)
export GPG_TTY

set -x SUDO_PROMPT "["(set_color blue)"sudo"(set_color normal)"]["(set_color green)"%p"(set_color normal)"->"(set_color yellow)"%U"(set_color normal)"] Password : "(set_color -r)"  secret "(set_color normal)

set -x SSH_AUTH_SOCK (gpgconf --list-dirs agent-ssh-socket 2>/dev/null; or echo "/run/user/(id -u)/keyring/ssh")

# Kubectl
set -l kubeconfigs ~/.kube/config*
set --export KUBECONFIG (string join : $kubeconfigs)

set --export JQ_COLORS "1;37:0;31:0;35:0;36:0;32:1;37:1;37"

source /usr/share/doc/find-the-command/ftc.fish noupdate quiet su

abbr --add dc docker compose
abbr --add k kubectl
abbr --add glissues 'glab myissues'
abbr --add glrepos 'glab myrepos'
abbr --add glreviews 'glab myreviews'
abbr --add pull git pull
abbr --add push git push --force-with-lease
